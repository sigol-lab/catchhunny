extends "res://village/dateplay.gd"
## Positions are expressed in permanent street coordinates, not relative to
## a host's current job lot. Either player can leave independently.
func advance(dt: float):
	if not prepared or not is_instance_valid(area): return
	game_time += dt
	layout_timer -= dt
	if layout_timer<=0.:
		layout_timer = .22
		refresh_camp()
		visual.stream(self)
	if control[0]<0 and control[1]<0: return
	var host := authority()
	var both: bool = control[0]==control[1]
	for p in 2:
		if not active(p): continue
		var a: Dictionary = duties[p]
		var mode: int = control[p]
		a.t += dt
		if not host:
			if mode==WHEEL: a.angle = fposmod(a.angle+dt*(.165 if not a.step else .31),TAU)
			if mode==CAROUSEL: a.angle = fposmod(a.angle+dt*.608,TAU)
			continue
		var u = game.current(p)
		if not u.on_road(p) or u.seat[p] or not u.road_origin().is_finite():
			leave(p)
			continue
		var stick: Vector2 = game.motion[p].limit_length()
		match mode:
			WHEEL: a.angle = fposmod(a.angle+dt*(.165 if not a.step else .31),TAU)
			CAROUSEL: a.angle = fposmod(a.angle+dt*.608,TAU)
			ARCADE:
				if absf(stick.x)>.5 and a.t>a.speed:
					a.stage = clampi(int(a.stage)+signi(int(signf(stick.x))),0,2)
					a.speed = a.t+.24
				if a.t>=a.next+1.29:
					a.step = (int(a.step)+1+randi()%2)%3
					a.next = a.t+.23
					changed = true
			BOWL:
				if not bowling.ready(p):
					bowling.setup(self,p)
					a.stage = 0
				if a.stage==0:
					a.angle = clampf(a.angle+stick.x*dt*.087,-.129,.129)
				elif a.stage==1 and a.t>=a.next:
					a.score = bowling.score(p)
					a.stage = 2
					changed = true
					game.life.broadcast(game.CREW[p]+("  ·  스트라이크!" if a.score==10 else "  ·  %d핀!"%a.score))
			FISH,DEEP:
				if a.stage==1 and a.t>a.next+2.68:
					a.stage = 0
					changed = true
					say(p,"입질이 끝나고 찌가 떠올랐어요.")
			PICNIC,CAMP,COOK,PITCH,CAMPER:
				if a.stage==1 and a.t>a.next+2.21:
					a.stage = 0
					changed = true
					say(p,"노릇하게 굽다가 살짝 탔어요. 다시 해 볼까요?")
			STARS: a.pos = (a.pos+stick*dt*2.68).clamp(Vector2(-3,-1.7),Vector2(3,3.2))
			KAYAK,SWAN,SWIM:
				if not both or mode==SWIM or p==0: water(p,stick,dt)
			CASTLE:
				if a.score>0 and a.score<8 and a.t-a.last>=8.:
					a.score -= 1
					a.last = a.t
					changed = true
			KART: race(p,stick,dt)
			SLED: slide(p,stick,dt)
		place_actor(p,dt)
	if host:
		until_push -= dt
		var fast: bool = control.has(BOWL) or control.has(STARS) or control.has(ARCADE) or control.has(KART)
		if until_push<=0. or changed:
			send()
			changed = false
			until_push = .132 if fast else .478
	for p in 2:
		if active(p): visual.animate(self,p)

func water(p: int,stick: Vector2,dt: float):
	var a: Dictionary = duties[p]
	var swimming: bool = control[p]==SWIM
	var tandem: bool = not swimming and control[0]==control[1]
	if tandem:
		stick = (stick+game.motion[1]).limit_length(1.4)
		a.v = (a.v+duties[1].v).limit_length(7.3)
		duties[1].v = Vector2.ZERO
	var base_speed := 2.85 if swimming else 3.38 if control[p]==SWAN else 2.38
	a.v = a.v.lerp(stick*base_speed,1.-exp(-1.21*dt))
	a.pos += a.v*dt
	if swimming:
		a.pos = a.pos.clamp(Vector2(19.,585.),Vector2(73.,619.))
		a.pos.y = maxf(a.pos.y,601.2-.345*a.pos.x)
	else:
		a.pos = a.pos.clamp(Vector2(55.8,447.8),Vector2(68.2,511.6))
	if a.v.length_squared()>.089:
		a.angle = lerp_angle(a.angle,a.v.angle(),1.-exp(-5.91*dt))
	var dest: Vector2 = (SURF if swimming else BUOYS)[a.score%BUOYS.size()]
	if a.pos.distance_to(dest)<2.52:
		a.score += 1
		changed = true
		if a.score%BUOYS.size()==0: game.life.broadcast("물빛 부표를 모두 돌았어요!")
	if tandem:
		for key in ["angle","score","pos"]: duties[1][key] = a[key]

func race(p: int,stick: Vector2,dt: float):
	var a: Dictionary = duties[p]
	if a.stage==2: return
	a.speed = move_toward(a.speed,-stick.y*16.,dt*(9. if stick.y<-.1 else 12.))
	a.speed = clampf(a.speed,-5.,16.)
	a.angle += stick.x*dt*minf(2.02,absf(a.speed)*.3)*signf(a.speed)
	var drive := Vector2.LEFT.rotated(a.angle)
	a.pos += drive*a.speed*dt
	if control[1-p]==KART:
		var gap: Vector2 = a.pos-duties[1-p].pos
		if gap.length_squared()<2.25:
			if gap.is_zero_approx(): gap = Vector2.DOWN*(p*2-1)
			a.pos += gap.normalized()*(1.52-gap.length())
			a.speed *= .88
	var theta: float = (a.pos/RADIUS).angle()
	var line := Vector2.RIGHT.rotated(theta)*RADIUS
	var away: Vector2 = a.pos-line
	if away.length()>4.85:
		a.pos = line+away.limit_length(4.81)
		a.speed *= .77
	var gate := Vector2.DOWN.rotated((a.score+1)*PI*.25)*RADIUS
	if a.pos.distance_to(gate)<6.28:
		a.score += 1
		changed = true
		if a.score==16:
			a.stage = 2
			a.next = a.t
			game.life.broadcast(game.CREW[p]+" 완주  ·  %.2f초"%a.t)

static func hill(z: float) -> float:
	return .12+maxf(z+23.,0.)*.137

func slide(p: int,stick: Vector2,dt: float):
	var a: Dictionary = duties[p]
	if a.stage!=1: return
	a.speed = move_toward(a.speed,11.2,dt*(3.18-.73*absf(stick.x)))
	a.angle = lerpf(a.angle,stick.x*6.91,1.-exp(-5.6*dt))
	a.pos += Vector2(a.angle,-a.speed)*dt
	a.pos.x = clampf(a.pos.x,-7.66,7.66)
	if a.score<GATES.size() and a.pos.y<=GATES[a.score][1]:
		var gap: float = absf(a.pos.x-GATES[a.score][0])
		if gap<2.64: a.step += 1
		else: a.speed *= .41
		a.score += 1
		changed = true
	if a.pos.y< -27.:
		a.stage = 2
		a.speed = 0.
		game.life.broadcast(game.CREW[p]+"  ·  깃발 %d쌍 통과!"%a.step)

func place_actor(p: int,_dt: float):
	var i: int = control[p]
	var a: Dictionary = duties[p]
	var u = game.current(p)
	var b: CharacterBody3D = u.players[p]
	var side := float(p*2-1)
	var local := Vector3(0,.08,0)
	var yaw := PI
	match i:
		WHEEL:
			local = Vector3(sin(a.angle)*7.46+side*.63,8.84-cos(a.angle)*7.46,.08)
			yaw = 0.
		CAROUSEL:
			var angle: float = a.angle+p*PI*.25
			local = Vector3(sin(angle)*4.,1.07+sin(a.t*3.+p*PI*.25)*.275,cos(angle)*4.)
			yaw = angle+PI*.5
		ARCADE: local = Vector3(side*1.86,.115,1.5)
		BOWL: local = Vector3(side*2.55,.139,9.94)
		PICNIC,CAMP,PITCH,CAMPER,COOK:
			local = Vector3(side*1.48,.157 if i!=COOK else .06,.57)
			yaw = -side*1.86
		SPARKS: local = Vector3(side*.77,.09,2.31)
		STARS: local = Vector3(side*1.05,.09,1.25)
		KAYAK,SWAN:
			var axis := Vector2.RIGHT.rotated(a.angle)
			var at: Vector2 = a.pos+side*(axis*.694 if i==KAYAK else axis.orthogonal()*.626)
			local = point(at-sites[i],.211+sin(a.t*3.)*.032)
			yaw = PI*.5-a.angle
		FISH:
			local = Vector3(3.42,.242,side*.84)
			yaw = PI*.5
		DEEP: local = Vector3(side*.79,.27,19.44); yaw = 0.
		SWIM: local = point(a.pos-sites[i],-1.07+.06*sin(a.t*4.4)); yaw = PI*.5-a.angle
		CASTLE: local = Vector3(1.78*side,.151,1.19); yaw = -2.23*side
		KART: local = point(a.pos,.283); yaw = -PI*.5-a.angle
		SLED: local = point(a.pos,hill(a.pos.y)+.162); yaw = PI-a.angle*.063
		PHOTO:
			local = Vector3(side*.662,.133,0)
			yaw = -side*.092
	b.position = point(sites[i])+local-u.road_origin()
	b.rotation.y = yaw
	b.velocity = Vector3.ZERO
	b.collision_layer = 0
	u.impulses[p] = Vector3.ZERO

func pack() -> Dictionary:
	var rows := []
	for p in 2:
		var row := [control[p],stamp[p],trigger[p]]
		if active(p):
			var a: Dictionary = duties[p]
			row.append_array([a.stage,a.score,a.step,a.flashes])
			for n in [a.t,a.next,a.last,a.speed,a.angle,a.pos.x,a.pos.y]:
				row.append(roundi(n*1000.))
		rows.append(row)
	return {"r":rows,"b":[bowling.pack(0),bowling.pack(1)]}

func read(value: Dictionary):
	if not value.get("r") is Array or value.r.size()!=2: return
	if not value.get("b") is Array or value.b.size()!=2: return
	for p in 2:
		var row = value.r[p]
		if not row is Array or row.size()<3 or not number(row[0],-1,NAMES.size()-1): return
		if not ints(row,3 if row[0]<0 else 14,-10000000,2000000000): return
		if not number(row[1],0,2000000000) or not number(row[2],0,2000000000): return
		if row[0]>=0:
			if not number(row[3],0,2) or not number(row[4],0,1000000000) or not number(row[5],0,11): return
			if row[0] in [PICNIC,PITCH,CAMPER,CAMP,COOK] and row[5]>=PLATES.size(): return
			if row[0]==STARS and row[4]>SKY.size(): return
		if not value.b[p] is Array or not value.b[p].is_empty() and not ints(value.b[p],66,-31000,31000): return
	for p in 2:
		var row: Array = to_ints(value.r[p])
		if row[0]!=control[p] or row[1]!=stamp[p]:
			bowling.release(p)
			visual.remove_rider(p)
			private_photos[p].clear()
		control[p] = row[0]
		stamp[p] = row[1]
		trigger[p] = row[2]
		if not active(p):
			duties[p] = {}
			continue
		var a := new_game()
		a.stage = row[3]
		a.score = row[4]
		a.step = row[5]
		a.flashes = row[6]
		a.t = row[7]*.001
		a.next = row[8]*.001
		a.last = row[9]*.001
		a.speed = row[10]*.001
		a.angle = row[11]*.001
		a.pos = Vector2(row[12],row[13])*.001
		duties[p] = a
		if control[p]==BOWL: bowling.apply(self,p,value.b[p])
	game.life.update_ui = 0.

func cue(p: int) -> String:
	if not active(p):
		var k := target(p)
		return "좌클릭   "+NAMES[k] if k>=0 else ""
	var i: int = control[p]
	var a: Dictionary = duties[p]
	var base: String = NAMES[i]
	var left: String = game.binds.label("left")+" · "+game.binds.label("right")+"  "
	var q: String = game.binds.label("strap")+" "
	var use := "좌클릭  "
	match i:
		WHEEL: base += "   "+use+("천천히" if a.step else "빠르게")
		CAROUSEL: base += "  × %d   "%a.score+use+"가운데에서 박자 맞추기"
		ARCADE: base += "  %d점   "%a.score+left+"이동    "+use+"치기"
		BOWL:
			match a.stage:
				0: base += "    "+left+"조준   "+use+"굴리기   힘 %d%%"%roundi(50.+sin(a.t*2.)*50.)
				1: base += "   또르르…"
				2: base += "   %d / 10   "%a.score+use+"다시"
		PICNIC,CAMP,COOK,CAMPER,PITCH:
			var desc := "준비" if a.stage==0 else "한 번 더" if a.stage==2 else "지금!" if a.t>=a.next else "익는 중…"
			base = PLATES[a.step]+"    "+q+"메뉴    "+use+desc
		STARS: base += "   %d / 7    "%a.score+game.binds.movement_names()+"   "+use+"잇기"
		SPARKS: base += "   "+q+"색 고르기   "+use+"터뜨리기"
		KAYAK,SWAN,SWIM:
			var to: Vector2 = (SURF if i==SWIM else BUOYS)[a.score%BUOYS.size()]-a.pos
			base += "  부표 %d   %.0f m   "%[a.score+1,to.length()]+use+("젓기" if i==KAYAK else "힘차게")
		FISH,DEEP:
			base += "  %d마리    "%a.score+("좌클릭 던지기" if not a.stage else "찌가 퐁당!  좌클릭 당기기" if a.t>=a.next else "기다리는 중…")
		CASTLE: base += "   %d / 8    "%a.score+use+("쌓기" if a.score<8 else "다시 만들기")
		KART:
			base += "   %d / 16    %d km/h    "%[a.score,roundi(absf(a.speed)*3.6)]+(("%.2f초   "%a.next) if a.stage==2 else "좌클릭 제동   ")+q+"처음으로"
		SLED:
			base += "  %d / 5   "%a.step+("좌클릭 출발" if not a.stage else left+"조향" if a.stage==1 else q+"다시")
		PHOTO: base += "  %d / 4   "%private_photos[p].size()+q+"포즈    "+use+"한 컷 저장"
	return base+"     "+game.binds.label("ride")+" 나가기"

func camera(p: int,angle: float,tilt: float,arm: float) -> Vector3:
	if not active(p): return Vector3(angle,tilt,arm)
	var a: Dictionary = duties[p]
	match control[p]:
		KART: return Vector3(PI*.5-a.angle,.366,7.71)
		SLED: return Vector3(0.,.342,6.7)
		PHOTO: return Vector3(0.,.065,3.3)
		STARS: return Vector3(0.,.069,6.62)
		ARCADE: return Vector3(0.,.247,4.91)
		BOWL: return Vector3(0.,.379,6.1)
		SPARKS: return Vector3(.04,-.169,12.67)
		DEEP: return Vector3(PI-.63,.42,5.71)
		FISH: return Vector3(-1.07,.47,5.19)
		WHEEL: return Vector3(angle,clampf(tilt,-.44,.76),maxf(arm,8.2))
	return Vector3(angle,tilt,arm)

func aim(p: int,normal: Vector3) -> Vector3:
	var i: int = control[p]
	if i in [PHOTO,STARS,SPARKS,ARCADE]:
		var at: Vector3 = area.to_global(point(sites[i]))
		if i==SPARKS: return at+Vector3(0,6.8,-2.39)
		if i==STARS: return at+Vector3(0,2.64,-1.64)
		if i==ARCADE: return at+Vector3((p*2-1)*1.86,1.413,.114)
		return at+Vector3(0,1.216,0)
	return normal

func arm(p: int,s: int,idle: Vector3) -> Vector3:
	var a: Dictionary = duties[p]
	match control[p]:
		SWIM:
			var stroke: float = a.t*3.9+s*1.57
			return Vector3(.39*s,.791+cos(stroke)*.47,.5*sin(stroke))
		KART,SWAN: return Vector3(s*.27,.7,.49)
		KAYAK: return Vector3(s*.48,.74+s*.24*sin(a.t*4.),.29+s*.235*cos(a.t*4.))
		FISH,DEEP: return Vector3(.177*s,.78,.49)
		PHOTO:
			match a.step%4:
				0: return Vector3(s*.367,.54,.34)
				1: return Vector3(s*.58,1.3,.27)
				2: return Vector3(s*.214,1.57,.19)
				3: return Vector3(s*.29,1.07,.53)
		CASTLE,COOK,PICNIC,PITCH,CAMPER,CAMP:
			if a.t-a.last<.95: return Vector3(.24*s,.61+sin((a.t-a.last)*PI)*.316,.52)
	return idle
