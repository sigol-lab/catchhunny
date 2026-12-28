extends "res://village/chapter.gd"
## Small optional jobs happen on the shared street, outside the two slots.
## Suspended or disconnected rooms do not advance their clock.
const NAMES := ["비바람에 쓰러진 나무","진창에 빠진 여행객","길에 쏟아진 택배","산책줄을 놓친 강아지","멈춘 마을버스","떠내려가는 나룻배","살구 언덕 정전","와르르 수박 수레","장터의 거센 바람","순환로 접촉 사고"]
const VERBS := ["통나무를 갓길로","진흙 밖으로 끌기","우편물이 든 상자","강아지에게 손 내밀기","버스 퓨즈","구명줄 걸기","변압기 단자","수박 바구니","천막 줄 고정","사고 차량 옮기기"]
const STORY := [
	"폭우가 지나간 길에 나무가 쓰러졌어요. 길 한쪽을 비워 주세요.",
	"뒷바퀴가 헛돌아요. 마른 땅까지 조금만 더!",
	"세 가게의 상자가 바닥에 떨어졌어요. 우편 수레가 기다려요.",
	"멍멍! 하얀 강아지가 냄새를 따라 집을 찾고 있어요.",
	"점등된 신호와 버스의 전원이 맞지 않아요. 이웃 퓨즈도 바뀝니다.",
	"물이 점점 불어나요. 멀어지기 전에 둑에서 줄을 당겨 주세요.",
	"골목이 어두워졌어요. 옆 단자에도 불이 들어오는군요.",
	"길을 따라 수박이 굴러가요. 수레에 담아 주세요.",
	"천막 줄 셋이 바람에 풀렸어요. 매듭을 모두 묶어 주세요.",
	"차들이 엉켰어요. 주황색 안전지대로 밀어 주세요."]
const PLACES := [Vector2(-40,-9),Vector2(154,17),Vector2(-16,28),Vector2(11,-7),Vector2(103,-44),Vector2(49.5,53),Vector2(-3,-50),Vector2(7,55),Vector2(-51,39),Vector2(-120,-47)]
const OWNERS := [20,6,8,14,2,17,19,15,11,6]
const COUNT := [2,1,5,1,4,1,5,7,3,3]
const PERIOD := 320
const LEAD := 31
var slot := -1
var kind := -1
var clock := 0.
var positions := []
var predict := []
var speed := []
var moving := [-1,-1]
var bits := 0
var objects := []
var scene: Node3D
var landing: Vector2
var built := -2
var indicator: Label3D
var transducer := 0.
var pending := false
var hand := [null,null]
var pinged := -1
var decorated := -1
var linger := 0.
var ext_time := 0.

# Incidents move on the host even when only the guest is nearby. Their
# display cars have no collision layer. Let them enter the local render
# radius before spending a frame decoding a distant GLB. The marker,
# towing points, timer and receipt never depend on this queue.
const Fleet = preload("res://jobs/fleet_model.gd")
const Vehicle = preload("res://jobs/vehicle_art.gd")
var next_vehicle := -1
var vehicle_source := []
var vehicle_frame := -1

func reset_vehicles():
	next_vehicle = -1
	vehicle_source.clear()
	vehicle_frame = -1

func stop():
	reset_vehicles()
	super.stop()

func show_vehicles(immediate: bool):
	var frame := Engine.get_process_frames()
	if not immediate and frame==vehicle_frame: return
	vehicle_frame = frame
	var model := Vehicle.BOAT if kind==5 else Vehicle.PICKUP if kind==1 else Vehicle.MINI
	if model!=Vehicle.PICKUP and not Fleet.cache.has(model):
		if vehicle_source.is_empty():
			vehicle_source = Fleet.read_source(model)
			if not immediate and not vehicle_source.is_empty(): return
		var ready := Fleet.pack_source(model,vehicle_source)
		vehicle_source.clear()
		if ready and not immediate: return
	vehicle_source.clear()
	while next_vehicle>=0:
		var n := next_vehicle
		var car := Vehicle.new()
		objects[n][0].add_child(car)
		car.build(game.street(),model,Vector3.ZERO,PI*.18+float(n)*.13)
		car.collision_layer = 0
		car.collision_mask = 0
		car.mode_light.hide()
		game.detail_ranges(car)
		next_vehicle = n+1 if n+1<objects.size() else -1
		if not immediate: return

func begin():
	reset_vehicles()
	slot = -1
	kind = -1
	built = -2
	moving.fill(-1)
	positions.clear()
	pinged = -1
	bits = 0
	linger = 0.
	pending = false
	ext_time = 0.
	credited = 0

func peer_left(p: int):
	moving[p] = -1
	if credited==p: credited = 1-p

func mount(s):
	reset_vehicles()
	super.mount(s)
	scene = null
	built = -2
	objects.clear()
	hand.fill(null)

func center() -> Vector2:
	return PLACES[kind] if kind>=0 else Vector2.INF

func total() -> int:
	return COUNT[kind] if kind>=0 else 0

func amount() -> int:
	return 90+kind*10

func done() -> bool:
	return kind>=0 and bits==((1<<total())-1)

func current_slot() -> int:
	return floori((game.calendar.seconds-LEAD)/PERIOD)

func place(id: int):
	slot = id
	kind = id%10 if id>=0 else -1
	built = -2
	moving.fill(-1)
	speed.clear()
	positions.clear()
	predict.clear()
	pending = false
	bits = 0
	clock = 0.
	ext_time = 0.
	if kind<0: return
	landing = center()+Vector2(0,5.2)
	if kind==5: landing = center()+Vector2(-2.5,0)
	if kind==3: landing = center()+Vector2(-5.,6.)
	if kind==4: bits = 2
	if kind==6: bits = 10
	for n in total():
		var pt := center()+Vector2((n-(total()-1)*.5)*1.78,sin(n*5.)*1.18)
		match kind:
			0,9: pt = center()+Vector2((n-(total()-1)*.5)*3.84,0)
			4,6: pt.y = center().y
			5: pt = center()+Vector2(7.3,-2.)
			8: pt = center()+[Vector2(-2.4,1.4),Vector2(2.4,1.4),Vector2(0,-2.)][n]
		positions.append(pt)
		speed.append(Vector2.ZERO)
		predict.append(pt)
	if game.life.state().get("last",-1)>=slot: bits = (1<<total())-1

func event_count() -> int:
	var done_count := 0
	for k in total(): done_count += (bits>>k)&1
	return done_count

func advance(dt: float):
	if not is_instance_valid(area) or game.life.edition<13: return
	clock += dt
	if authority():
		var id := current_slot()
		# Never tear an object from somebody's hands on a minute boundary.
		if slot!=id:
			if kind>=0 and not done() and (moving!=[-1,-1] or linger>0.) and ext_time<110.:
				ext_time += dt
			else:
				place(id)
				send()
		linger -= dt
	if built!=slot: rebuild()
	if kind<0: return
	if done():
		if is_instance_valid(scene): scene.hide()
		return
	# Only the local camera needs the display meshes. A guest in another
	# district still drives full-rate host physics and reliable changes.
	var home := center()
	var viewer: int = game.my
	var local_gap := here(viewer).distance_squared_to(home)
	var show_local := local_gap<=94.*94.
	if next_vehicle>=0 and local_gap<148.*148.: show_vehicles(show_local)
	if pinged!=slot and local_gap<=29.*29.:
		pinged = slot
		say(viewer,"근처 소식  ·  "+NAMES[kind]+"   +%d 코인"%amount())
	if authority() and (show_local or moving[0]>=0 or moving[1]>=0 or near(1-viewer,home,94.)):
		step(dt)
		if done():
			reward()
			return
	if not is_instance_valid(scene): return
	if scene.visible!=show_local:
		scene.visible = show_local
		if show_local: predict = positions.duplicate()
	if show_local: draw(dt)
	if pending and authority():
		transducer -= dt
		if transducer<=0.:
			send()
			transducer = .111
			pending = false

func target(n: int) -> Vector2:
	if kind in [0,9]: return landing+Vector2((n-(total()-1)*.5)*3.8,0)
	return landing

func is_fixed(n: int) -> bool:
	return (bits&(1<<n))!=0

func step(dt: float):
	if kind in [4,6,8]: return
	for p in 2:
		if moving[p]>=0 and (not can_walk(p) or not near(p,positions[moving[p]],12.5 if kind==5 else 5.1)):
			moving[p] = -1
			pending = true
	var cars := []
	if kind in [0,1,2,7,9]:
		var street = game.street()
		for rig in street.rigs:
			if not rig.visible or absf(rig.speed)<.4: continue
			var loc: Vector2 = street.flat(rig.position+street.datum)
			if center().distance_squared_to(loc)<280.: cars.append([loc,minf(6.,absf(rig.speed))])
	for n in total():
		if is_fixed(n): continue
		if not moving.has(n) and cars.is_empty() and kind not in [3,5,7] and speed[n].length_squared()<.000001: continue
		var before: Vector2 = positions[n]
		var want := Vector2.ZERO
		var count := 0
		for p in 2:
			if moving[p]==n:
				count += 1
				want += here(p)
		if count:
			var delta: Vector2 = want/count-before
			var cap := [1.5,1.35,5.4,3.88,0.,1.7,0.,6.1,0.,1.5][kind] as float
			if count==2: cap *= 1.78
			want = delta.normalized()*clampf((delta.length()-.66)*4.,0.,cap)
		elif kind==3:
			want = Vector2(-sin(clock*1.9),cos(clock*.92))*.8
		elif kind==5:
			want = (center()+Vector2(8.+cos(clock),4.*sin(clock*.38))-before)*.63
		elif kind==7:
			want = Vector2(cos(clock*.88+n),0)*.48
		# Vehicles can push logs, parcels, wheels and disabled cars too.
		for car in cars:
			var real: Vector2 = car[0]
			if before.distance_squared_to(real)<5.3:
				want += (before-real).normalized()*car[1]
		speed[n] = speed[n].lerp(want,1.-exp(-7.1*dt))
		positions[n] = center()+((before+speed[n]*dt)-center()).limit_length(14.)
		if before.distance_squared_to(positions[n])>.00000004: pending = true
		if positions[n].distance_to(target(n))<1.8 and (kind not in [3,5] or count):
			bits |= 1<<n
			for p in 2:
				if moving[p]==n: moving[p] = -1
			pending = true

func closest(p: int) -> int:
	if kind<0 or done() or not can_walk(p) or not near(p,center(),18.): return -1
	if moving[p]>=0: return moving[p]
	var gap := 11.5 if kind==5 else (2.85 if kind in [1,9] else 1.86)
	var pick := -1
	var here0 := here(p)
	for n in total():
		if is_fixed(n) and kind not in [4,6]: continue
		var dist := here0.distance_to(positions[n])
		if dist<gap:
			pick = n
			gap = dist
	return pick

func cue(p: int) -> String:
	var n := closest(p)
	if n<0: return ""
	var text: String = VERBS[kind] if moving[p]<0 else "줄 놓기"
	return "%s  ·  좌클릭  %s   %d/%d"%[NAMES[kind],text,event_count(),total()]

func local_action(p: int,key: String) -> String:
	if key!="grab": return ""
	var n := closest(p)
	if n<0: return ""
	return "%d/%d/%d/%d"%[slot,n,bits,moving[p]]

func act(p: int,args: PackedStringArray):
	if args.size()!=4 or args[0]!=str(slot) or kind<0 or done(): return
	if args[2]!=str(bits) or args[3]!=str(moving[p]): return
	var n := closest(p)
	if n<0 or args[1]!=str(n): return
	credited = p
	linger = 7.
	if kind in [4,6]:
		bits ^= (7<<(n+1))>>2 & ((1<<total())-1)
	elif kind==8:
		bits |= 1<<n
	else:
		moving[p] = n if moving[p]<0 else -1
	if done():
		reward()
	else: send()

func reward():
	# The town ledger and the claimed time window are written together.
	var data: Dictionary = game.life.state().duplicate()
	if int(data.get("last",-1))>=slot: return
	data.last = slot
	var tally: Array = data.get("aids",[0,0,0,0,0,0,0,0,0,0]).duplicate()
	tally[kind] = int(tally[kind])+1
	data.aids = tally
	var event := {"kind":"help","id":kind,"slot":slot,"by":credited}
	if game.life.commit(credited,data,event,"이웃 돕기 · "+NAMES[kind],amount()):
		moving.fill(-1)
		send()
		game.life.broadcast(D.FOLK[OWNERS[kind]][0]+"의 감사 인사  ·  "+NAMES[kind]+"   +%d 코인"%amount())
	else:
		bits &= ~(1<<(total()-1))
		positions[-1] = center()
		moving.fill(-1)
		send()

const D = preload("res://village/directory.gd")
var credited := 0

func times(id: int) -> int:
	var counts = game.life.state().get("aids",[])
	var tally := 0
	for i in counts.size():
		if OWNERS[i]==id: tally += int(counts[i])
	return tally

func cards(ui):
	ui.describe("잠깐만 도와줄래요?","지나쳐도 괜찮아요. 맡고 있는 두 의뢰는 그대로 진행돼요.","둘이 같은 물체를 잡아당길 수도 있어요.   ·   조작은 좌클릭")
	if kind<0:
		ui.card("곧","첫 소식이 오고 있어요","곧 마을 근처에서 소식이 들려올 거예요.","대기 중")
	elif done():
		ui.card("완료",NAMES[kind],"돕고 나서 "+str(amount())+"코인을 함께 받았어요.","해결")
	else:
		ui.card("현장",NAMES[kind]+"   ·   +%d 코인"%amount(),STORY[kind],"길 찾기",ui.route.bind(center(),NAMES[kind]))
	var tallies: Array = game.life.state().get("aids",[0,0,0,0,0,0,0,0,0,0])
	for j in 10:
		if int(tallies[j])>0:
			ui.card("%d회"%int(tallies[j]),NAMES[j],D.FOLK[OWNERS[j]][0]+"  ·  저번 일, 도와줘서 고마워!","찾아가기",ui.route.bind(D.FOLK[OWNERS[j]][2],"이웃"))

func pack() -> Dictionary:
	var v := []
	for pos in positions: v.append_array([roundi(pos.x*100),roundi(pos.y*100)])
	return {"window":slot,"bits":bits,"held":moving.duplicate(),"points":v}

func read(data: Dictionary):
	if not number(data.get("window"),-1,30000000) or data.window<slot: return
	var k := int(data.window)
	if k<0: return
	var n: int = COUNT[k%10]
	if not number(data.get("bits"),0,(1<<n)-1) or not ints(data.get("held"),2,-1,n-1) or not ints(data.get("points"),n*2,-30000,30000): return
	var clean := []
	for i in n:
		var coord := Vector2(data.points[i*2],data.points[i*2+1])*.01
		if coord.distance_to(PLACES[k%10])>14.1: return
		clean.append(coord)
	if slot!=k: place(k)
	positions = clean
	moving = to_ints(data.held)
	bits = int(data.bits)

func rebuild():
	reset_vehicles()
	built = slot
	if is_instance_valid(scene): scene.queue_free()
	scene = null
	objects.clear()
	hand.fill(null)
	decorated = -1
	if kind<0 or done(): return
	var s = game.street()
	scene = s.group(Vector3.ZERO,area)
	var land = s.group(point(landing),scene)
	for p in 2: hand[p] = s.cord(scene,game.COATS[p],.051)
	if kind in [4,6,8]:
		if kind==4:
			var bus = s.group(point(center()+Vector2(0,-2.)),scene)
			s.box(bus,Vector3(0,1.32,0),Vector3(7.84,2.11,2.41),"f7bc4f",.31)
			s.box(bus,Vector3(0,1.86,0),Vector3(7.95,1.18,2.37),"324755",.25)
			s.box(bus,Vector3(0,2.53,0),Vector3(7.91,.33,2.46),"fcecc6",.14)
			for x in 7: s.box(bus,Vector3(x-3,1.99,1.19),Vector3(.81,.72,.09),"78a3aa",.04)
			for x in [-2.43,2.43]:
				for z in [-1.17,1.17]:
					s.post(bus,Vector3(x,.49,z),.48,.32,s.INK).rotation.x = PI*.5
					s.post(bus,Vector3(x,.49,z*1.165),.28,.06,s.OAT).rotation.x = PI*.5
			for x in range(-3,4):
				for h0 in [1.59,2.41]:
					s.box(bus,Vector3(x,h0,1.22),Vector3(.93,.056,.146),s.IRON)
			for side in [-1,1]:
				var x: float = side*3.98
				s.box(bus,Vector3(x,1.93,0),Vector3(.08,.8,2.04),"58808b",.034)
				s.box(bus,Vector3(x,.57,0),Vector3(.177,.22,2.49),s.IRON)
				for z in [-.86,.86]:
					s.box(bus,Vector3(x,.92,z),Vector3(.165,.27,.423),"fff7c9" if side>0 else "e35e39",.071)
				s.box(bus,Vector3(0,1.31,1.213*side),Vector3(7.56,.12,.032),s.OAT)
				s.box(bus,Vector3(0,.78,1.218*side),Vector3(3.31,.44,.073),"e69436")
				for a in [-.8,0,.8]:
					for m in 5:
						s.box(bus,Vector3(a,.66+.076*m,1.261*side),Vector3(.602,.028,.012),"90512a")
			s.box(bus,Vector3(3.2,1.36,1.268),Vector3(.88,2.1,.134),"596674")
			s.box(bus,Vector3(3.2,1.37,1.34),Vector3(.76,1.96,.054),"edba53")
			for n in 2:
				s.box(bus,Vector3(3.02+.36*n,1.74,1.374),Vector3(.302,1.14,.042),"4a7784")
			game.batch_props(bus)
		if kind==8:
			for k in 8:
				var part = s.box(land,Vector3((k-3.5)*.62,2.48,-5.2),Vector3(.628,.37,3.69),s.OAT if k%2 else s.RED,.125)
				part.rotation.x = .11
			for pos in positions:
				s.post(scene,point(pos,1.04),.08,2.16,s.PLANK)
			game.batch_props(land)
	else:
		for j in (total() if kind in [0,9] else 1):
			var tgt := target(j)
			var w := 1.6 if kind in [0,9] else 1.15
			for side in [-1,1]:
				s.box(scene,point(tgt+Vector2(side*w,0),.122),Vector3(.109,.12,3.2),s.GOLD)
				s.box(scene,point(tgt+Vector2(0,side*1.57),.122),Vector3(w*2,.12,.12),s.GOLD)
		if kind in [2,7]:
			s.box(land,Vector3.UP*.3,Vector3(2.25,.47,1.42),s.PLANK)
			for z in [-.74,.74]:
				s.box(land,Vector3(0,.49,z),Vector3(2.25,.5,.12),s.SEA)
			for x in [-1,1]:
				s.box(land,Vector3(x,.53,0),Vector3(.17,.56,1.49),s.SEA)
		elif kind==3:
			s.box(land,Vector3.UP*.51,Vector3(1.76,1.,1.57),"eaa755")
			s.box(land,Vector3(0,.46,.784),Vector3(.98,1.06,.13),s.INK,.18)
			for side in [-1,1]: s.box(land,Vector3(side*.52,1.25,0),Vector3(1.33,.18,2.08),s.RED).rotation.z = -side*.49
		s.sign_at(land,Vector3.UP*2.34,["갓길","단단한 땅","우편 수레","우리 집","","계류장","","수박 수레","","안전지대"][kind],s.SEA)
	for n in total():
		var obj = s.group(point(positions[n]),scene)
		var bulb
		match kind:
			0:
				s.post(obj,Vector3.UP*.42,.42,3.2,"81532e").rotation.z = PI*.5
				for side in [-1,1]:
					s.post(obj,Vector3(1.608*side,.42,0),.36,.04,"e7b978").rotation.z = PI*.5
					s.post(obj,Vector3(.89*side,.79,0),.14,.69,"915e3b").rotation.z = side*.66
			1,5,9:
				next_vehicle = 0
				if kind==1: s.orb(scene,point(positions[n],.059),Vector3(4.,.16,5.3),"89573a")
			2:
				s.box(obj,Vector3.UP*.36,Vector3(.93,.65,.72),"c79253",.052)
				s.box(obj,Vector3.UP*.37,Vector3(.18,.68,.73),"f1d38f")
				s.box(obj,Vector3(.25,.705,.15),Vector3(.25,.03,.24),s.OAT)
			3:
				bulb = preload("res://village/pet.gd").new()
				obj.add_child(bulb)
				bulb.build(game,0)
				bulb.scale *= 1.31
			4,6,8:
				var h := 1.05 if kind!=8 else 1.7
				if kind==6: s.post(obj,Vector3.UP*1.,.083,2.,s.IRON)
				if kind==4:
					s.box(obj,Vector3(0,.73,-.54),Vector3(.1,.18,1.23),s.IRON)
					s.box(obj,Vector3(0,.42,-.05),Vector3(.115,.55,.118),s.IRON)
					s.box(obj,Vector3(0,.135,.023),Vector3(.845,.17,.41),"333642",.052)
					for z in [-.137,.14]:
						s.box(obj,Vector3(0,.36,z),Vector3(.655,.289,.093),"df7f37")
					s.box(obj,Vector3(0,.34,.192),Vector3(.55,.05,.03),"f8ecc6")
				s.box(obj,Vector3.UP*h,Vector3(.88,.9,.6),s.INK,.09)
				bulb = s.orb(obj,Vector3(0,h,.34),Vector3(.49,.49,.24),s.RED)
			7:
				s.orb(obj,Vector3.UP*.39,Vector3(.84,.8,.8),"34854d")
				for k in 6:
					var stripe = s.orb(obj,Vector3.UP*.39,Vector3(.86,.811,.094),"9cba58")
					stripe.rotation.y = k*PI/6
		objects.append([obj,bulb])
	indicator = s.sign_at(scene,point(center(),3.38),NAMES[kind],"94522d",.009)
	game.detail_ranges(scene)

func draw(dt: float):
	if objects.size()!=total(): return
	var street = game.street()
	var host := authority()
	var weight := 1. if host else 1.-exp(-18.*dt)
	for n in total():
		var obj = objects[n][0]
		var light = objects[n][1]
		var old: Vector2 = predict[n]
		predict[n] = positions[n] if host else old.lerp(positions[n],weight)
		obj.position = point(predict[n])
		if kind in [4,6,8]:
			if bits!=decorated:
				light.material_override = game.lens("66e8b2",1.37) if is_fixed(n) else game.paint("ba463d")
		elif is_fixed(n):
			obj.position = point(target(n))
			if kind in [2,7]: obj.position += Vector3((n%3-1)*.62,.49+(n/3)*.54,0)
			if kind==3: obj.position.z += 1.73
		elif kind==3:
			var travel: Vector2 = predict[n]-old
			if travel.length()>.002: obj.rotation.y = lerp_angle(obj.rotation.y,atan2(travel.x,travel.y),dt*8.)
			light.pose(dt,clock,.9,0.)
		elif kind==5:
			obj.position.y += .06*sin(clock*2.7)
			obj.rotation.z = .09*cos(clock)
		elif kind in [2,7]:
			if moving.has(n): obj.position.y += .71
			elif kind==7: obj.rotation.z = fposmod(obj.rotation.z-(predict[n].x-old.x)*2.5,TAU)
	decorated = bits
	for p in 2:
		var k: int = moving[p]
		if k>=0 and here(p).is_finite():
			street.stretch(hand[p],point(here(p),1.11),objects[k][0].position+Vector3.UP*.61)
		else: hand[p].hide()
