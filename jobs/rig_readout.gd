extends RefCounted
## Read only. Attachment eligibility is shared with the physics code. Never
## perform a second grab, clearance query or mutation from the HUD.
const V = preload("res://jobs/vehicle_art.gd")
const Field = preload("res://jobs/field.gd")
const D = preload("res://jobs/chassis.gd")
const Flatbed = preload("res://jobs/flatbed.gd")
const Winch = preload("res://jobs/winch.gd")
enum { NORMAL, READY, CAUTION }
const LOW := [V.DIGGER,V.LOADER,V.LOGGER,V.DOZER,V.AUGER]

static func card(title: String,line: String,progress:=-1.,level:=NORMAL) -> Dictionary:
	return {"title":title,"line":line,"fraction":clampf(progress,-1.,1.),"level":level}

static func exit_reason(code: int,bindings) -> Dictionary:
	match code:
		Field.Exit.MOVING: return card("주행 중","정차하면 내릴 수 있어요",-1.,CAUTION)
		Field.Exit.CARRIED: return card("차량 운반 중","정차 후 "+bindings.label("recover")+" 비상 하차",-1.,CAUTION)
		Field.Exit.LOWER: return card("발판이 높아요","장비를 접어 주세요",-1.,CAUTION)
		Field.Exit.DOCK: return card("배에서 내리기","부두에 붙여 주세요",-1.,CAUTION)
		Field.Exit.DOOR: return card("내릴 곳이 없어요","차 옆을 비워 주세요",-1.,CAUTION)
		Field.Exit.FALL: return card("공중에 있어요","착지 후 하차할 수 있어요",-1.,CAUTION)
		Field.Exit.ROLL: return card("차량 전복",bindings.label("recover")+"  바로 세우기",-1.,CAUTION)
		Field.Exit.BUSY: return card("비상 하차 대기","운반 차량이 움직여요",-1.,CAUTION)
	return {}

static func lift(r) -> Dictionary:
	var dyn = r.dynamics
	var forks: bool = r.kind==V.FORK
	var capacity: float = D.FORK_LIMIT if forks else D.HOOK_LIMIT
	var car = dyn.load_body(r)
	if car:
		var weight: float = car.dynamics.mass(car)
		var risk := absf(dyn.weight_shift(r,r.turn_rate()*r.speed))
		var note := "감속  ·  쏠림 주의" if risk>.84 else "포크 운반 중" if forks else "차량 인양 중"
		return card(note,"%.2f / %.2f t"%[weight*.001,capacity*.001],weight/capacity,CAUTION if risk>.84 or weight>capacity else READY)
	if not r.operating: return {}
	if dyn.standing:
		return card("발판 위에 동료가 있어요","높이  %.2f m"%r.height,r.height/2.69 if forks else r.height/6.92,CAUTION)
	if dyn.load_kg>0. or r.snare>=0:
		return card("화물  ·  %d kg"%roundi(dyn.load_kg),"높이  %.2f m"%r.height,dyn.load_kg/capacity)
	var target = dyn.fork_target(r) if forks else dyn.hook_target(r)
	if not target: target = dyn.fork_target(r,INF) if forks else dyn.hook_target(r,INF)
	if target:
		var kg: float = target.dynamics.mass(target)
		var heavy := kg>capacity
		return card("하중 초과" if heavy else "양쪽 포크 정렬" if forks else "후크 연결 가능","%.2f / %.2f t"%[kg*.001,capacity*.001],kg/capacity,CAUTION if heavy else READY)
	if forks:
		return card("포크  %.2f m"%r.height,"기울기  %+.0f°"%rad_to_deg(r.tilt),r.height/2.69)
	return card("붐  %.1f m"%r.reach,"후크 높이  %.2f m"%r.height,r.reach/6.92)

# Use the same world positions on both screens. This is a measurement
# only. The tool has to touch the vehicle before it can apply a force.
static func recovery_height(r) -> Dictionary:
	var fork: bool = r.kind==V.FORK
	var point: Vector3 = r.plate.to_global(Vector3(0,0,-.79)) if fork else r.bucket.global_position
	var nearest
	var radius := 3.35*3.35
	for car in r.site.rigs:
		if car.dynamics.mode!=D.OVERTURNED or not car.available or not car.visible: continue
		var distance := point.distance_squared_to(car.global_position)
		if distance<radius:
			nearest = car
			radius = distance
	if not nearest: return {}
	var base: float = r.site.game.floor_at(nearest.position)+r.site.global_position.y
	var name := "포크" if fork else "버킷 축"
	var axle: float = nearest.global_position.y
	var label := "바퀴 끝"
	if not nearest.wheels.is_empty():
		axle = nearest.wheels[0][0].global_position.y
		label = "상대 차축"
	return card(name+"  %.2f m"%(point.y-base),label+"  %.2f m"%(axle-base))

static func status(r,pn: int,bindings) -> Dictionary:
	var dyn = r.dynamics
	var reason: int = r.site.denial(pn)
	# These warnings are already derived from the current snapshot.
	# A late denial must not persist after the wheels land.
	if dyn.mode==D.AIR and (reason==Field.Exit.FALL or dyn.lodged()):
		return card("착지 후 하차","장비에 걸리면 잠시 후 "+bindings.label("recover")+" 복구",-1.,CAUTION)
	if reason in [Field.Exit.ROLL,Field.Exit.FALL]: reason = Field.Exit.OK
	if reason and (reason!=Field.Exit.CARRIED or dyn.supported()):
		return exit_reason(reason,bindings)
	if dyn.mode==D.OVERTURNED or r.pinned: return exit_reason(Field.Exit.ROLL,bindings)
	if dyn.mode==D.FLIGHT:
		var clearance: float = maxf(0.,r.position.y-r.site.game.floor_at(r.position))
		return card("바퀴가 떠 있어요","지면에서 %.1f m"%clearance)
	if dyn.mode==D.AIR: return exit_reason(Field.Exit.FALL,bindings)
	if dyn.supported():
		var transport = dyn.support(r)
		if not transport: return {}
		var ground: float = r.site.game.floor_at(r.position)
		return card(V.NAMES[transport.kind]+" 운반 중","지면에서  %.1f m"%maxf(0.,r.position.y-ground))
	if dyn.tow_id>=0 or dyn.tow_owner>=0:
		var tug = r if dyn.tow_id>=0 else Winch.truck(r)
		if tug:
			var car = Winch.other(tug)
			var load: float = tug.dynamics.strain
			var line: String = "윈치  %.1f m"%tug.reach if r==tug else "견인 중"
			var stress := "장력  %d%%"%roundi(load*100)
			if load>.82: return card("줄 끊김 주의",stress,load,CAUTION)
			if car and Winch.resistance(car): return card(line,"견인 차량 제동 중",load,CAUTION)
			if car and r==tug and tug.operating:
				if not Flatbed.fits(car): return card(line,"크기·하중 제한  ·  견인 전용",load)
				if tug.reach<2.5:
					if not Flatbed.aligned(tug,car): return card(line,"두 차를 일렬로 맞추세요",load,CAUTION)
					return card(line,"계속 감으면 데크에 올라요",load,READY)
			return card(line,stress if load>.025 else "줄 느슨함",load,READY)
	if dyn.blocked:
		if r.kind in [V.LADDER,V.SKYLIFT] and not r.operating and r.tool.raised():
			return card("접는 길이 막혔어요","Q  다시 펼쳐 옆으로 이동",-1.,CAUTION)
		return card("장비가 닿았어요","반대 방향으로 조작",-1.,CAUTION)
	if r.kind==V.TOW and r.attached:
		var car = dyn.load_body(r)
		if not car: return {}
		var mass: float = car.dynamics.mass(car)*.001
		var percent := clampf(1.-r.reach/(Flatbed.END+car.spec[1]*.5),0.,1.)
		if not r.operating:
			return card("데크 고정 중" if r.height>0. else "차량 운반 중","%.2f / 2.25 t"%mass,1.-r.height,READY)
		if r.height<1.: return card("경사판 펼치는 중","%.2f t"%mass,r.height)
		var title := "자유 하역" if r.magnetic else "데크 하역" if r.yaw_arm>0. else "데크 적재"
		if r.reach<=Flatbed.CRADLE and not r.magnetic: return card("데크 고정 가능","%.2f t"%mass,1.,READY)
		return card(title,"%.2f t   ·   %d%%"%[mass,roundi(percent*100.)],percent)
	if not r.site.tie_down.motion.is_empty():
		var count: int = r.site.tie_down.free_count(r)
		if r.site.tie_down.tightening(r):
			return card("짐 고정 중","끈이 당겨지고 있어요",-1.,NORMAL)
		if count>0:
			if not r.site.tie_down.tail_clear(r) and absf(r.speed)<.35:
				return card("뒤판에 짐이 걸쳐 있어요",bindings.label("ride")+" 꾹  다시 묶기",-1.,CAUTION)
			var note: String = "뒤판 열림   ·   이탈 주의" if r.site.tie_down.gate_open(r) else "정차 후 "+bindings.label("ride")+" 꾹  다시 묶기"
			return card("짐 %d개 고정 풀림"%count,note,-1.,CAUTION)
	if r.operating and r.kind in [V.DIGGER,V.LOADER,V.FORK] and dyn.load_id<0:
		var nearby := recovery_height(r)
		if nearby: return nearby
	if r.kind in [V.FORK,V.CRANE]: return lift(r)
	if r.kind==V.TIPPER and (r.operating or dyn.load_id>=0):
		var label := "뒤판 열림" if r.open else "뒤판 닫힘"
		return card("적재함  %.0f°"%rad_to_deg(r.height),label+"   %.2f t"%(dyn.load_kg*.001),r.height/.949,CAUTION if r.height>.25 and r.open else NORMAL)
	if not r.operating and not (r.tool and r.tool.raised()): return {}
	if r.kind in [V.LADDER,V.SKYLIFT]:
		var rise: float = r.bucket.global_position.y-r.global_position.y
		var detail := "사다리  %.1f m"%r.reach if r.kind==V.LADDER else "돌출  %.1f m"%r.reach
		return card("발판  %.1f m"%rise,detail,(r.reach-4.159)/6.542 if r.kind==V.LADDER else r.height/6.341)
	if r.kind in LOW:
		var name := "버킷" if r.kind in [V.DIGGER,V.LOADER] else "집게" if r.kind==V.LOGGER else "블레이드" if r.kind==V.DOZER else "드릴"
		var tip = r.tool.tip_position() if r.tool else r.bucket.global_position-r.site.global_position
		var h: float = tip.y-r.site.game.floor_at(tip)
		return card(name+"  %+.2f m"%h,"회전  %+.0f°"%rad_to_deg(r.yaw_arm) if r.kind==V.DIGGER else "기울기  %+.0f°"%rad_to_deg(r.tilt))
	if r.kind==V.TOW:
		var line := "연결됨" if r.snare>=0 else "데크 내림"
		if Winch.available(r):
			var targets := Winch.candidate(r)
			if not targets: targets = Winch.candidate(r,INF)
			if targets:
				var kg: float = targets[0].dynamics.mass(targets[0])
				if kg>Winch.MAX_KG: return card("견인 하중 초과","%.2f / 7.60 t"%(kg*.001),1.,CAUTION)
				return card("차량 연결 가능","뒤 고리" if targets[1] else "앞 고리",r.reach/Winch.MAX_LEN,READY)
		return card("윈치  %.1f m"%r.reach,line,r.reach/Winch.MAX_LEN)
	if r.kind in [V.FIRE,V.MIXER]:
		return card("물탱크" if r.kind==V.FIRE else "드럼","잔량  %d%%"%roundi(100*r.sway.x),r.sway.x,CAUTION if r.sway.x<.15 else NORMAL)
	return {}
