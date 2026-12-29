extends "res://valley/star.gd"
## A six-piece passive assembly. A pin joint is represented by its angle and
## a moving local collider, never by a second world-space simulation on peers.
const K := 51
const LONG := 1
const WHEELS := 2
const HINGE := 4
const BRAKE := 8
const EYE := 16
const PAD := 32
const PRESETS := [26,13,59]
const TITLES := ["달각달각 끌차","접이식 경사판","구름 받침"]
const PARTS := ["긴 판","회전 바퀴","경첩","발 브레이크","연결 고리","고무 완충재"]
const SITES := [Vector2(-105,-35),Vector2(-84,-18),Vector2(-84,-55),Vector2(-65,-36),Vector2(-97,24),Vector2(-143,24),Vector2(-97,-150)]
const BLANK := {"v":0,"plans":[[],[],[]],"live":-1,"rail":0,"lock":0,"wing":0}
var site := -1
var bench := Vector2.INF
var wheels := []
var wing: Node3D
var wing_shape: CollisionShape3D
var brake: Node3D
var rack := []
var vehicle
var timer := 0.
var prev_at := Vector3.ZERO
var selection := -1
var bits := 0
var editing := -1
var near_decor: Node3D

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=BLANK.size() or not d.has_all(BLANK.keys()): return false
	if not number(d.v,1,2147483647) or not number(d.live,-1,2) or not number(d.rail,0,1) or not number(d.lock,0,1) or not number(d.wing,0,1): return false
	if not d.plans is Array or d.plans.size()!=3: return false
	for a in d.plans:
		if not a is Array or (not a.is_empty() and (a.size()!=2 or not safe_name(a[0],12) or not number(a[1],0,63))): return false
	if d.live<0: return d.lock+d.wing==0
	var row: Array = d.plans[int(d.live)]
	return not row.is_empty() and (not d.lock or int(row[1])&BRAKE) and (not d.wing or int(row[1])&HINGE)

func sheet() -> Dictionary:
	var d := record()
	return d if d else BLANK

func active() -> int: return int(sheet().live)
func opened() -> bool: return bool(sheet().wing)
func plan() -> int: return int(sheet().plans[active()][1]) if active()>=0 else 0
func cart() -> RigidBody3D: return game.life.haul.body(K)
func has_rail(r) -> bool: return r.pickup!=null and r==vehicle and is_instance_valid(vehicle) and not rack.is_empty()
func lip() -> Vector3: return world(bench+Vector2(2.05,1.25),.335)

func begin():
	super.begin()
	selection = -1
	editing = -1
	timer = 0.

func mount(s):
	super.mount(s)
	site = choose_plot(SITES,Vector2(4.2,3.55))
	bench = SITES[site] if site>=0 else Vector2.INF
	wheels.clear()
	near_decor = null
	selection = -1
	if site<0: return
	var stand := Shape.fixed(area,world(bench))
	Shape.part(game,stand,Vector3(0,.47,0),Vector3(2.45,.9,.88),"467668",.072)
	Shape.part(game,stand,Vector3(0,.98,0),Vector3(2.68,.15,.95),"bc814f",.038)
	for side in [-1,1]:
		Shape.part(game,stand,Vector3(side*1.26,1.36,-.35),Vector3(.12,2.72,.12),"493b34")
	Shape.plaque(s,stand,Vector3(0,2.17,-.29),"두 손 발명소",2.59,.54,"26615d")
	game.box(stand,Vector3(0,2.64,0),Vector3(3.09,.16,1.56),"cc6347",.06)
	for x in [-1,1]:
		game.box(stand,Vector3(2.05+.84*x,.024,1.25),Vector3(.079,.033,2.46),"ffc562",.008)
	sync_cart()

func decorate():
	if site<0: return
	var wanted := closest(bench,58. if is_instance_valid(near_decor) else 50.)
	if wanted==is_instance_valid(near_decor): return
	if not wanted:
		remove(near_decor)
		near_decor = null
		return
	near_decor = game.group(area,world(bench))
	for i in 8:
		var a = game.box(near_decor,Vector3(-1.32+i*.38,2.742,0),Vector3(.165,.05,1.55),"fff1ca",.017)
		a.rotation.x = -.021
	for s in [-1.,1.]:
		for j in 3:
			game.box(near_decor,Vector3(.61*s,.21+.24*j,.455),Vector3(1.07,.185,.062),"61947e",.022)
			game.box(near_decor,Vector3(.61*s,.21+.24*j,.5),Vector3(.32,.053,.068),"ffbf56",.019)
	for i in 3:
		game.cylinder(near_decor,Vector3(.86,1.1+i*.092,0),.21,.087,"414044")
	game.box(near_decor,Vector3(-.7,1.19,.11),Vector3(.71,.26,.49),"b8483a",.057)
	game.box(near_decor,Vector3(-.7,1.37,.11),Vector3(.26,.11,.057),"323e3e",.022)

func stop():
	clear_rail()
	wheels.clear()
	selection = -1
	super.stop()

static func weight(m: int) -> float:
	return 15.+(8. if m&LONG else 0.)+(6. if m&WHEELS else 0.)+(9. if m&HINGE else 0.)+(3. if m&BRAKE else 0.)+(2. if m&EYE else 0.)+(4. if m&PAD else 0.)

func definition(slot: int,m: int) -> Array:
	if slot!=K or m<0 or m>63: return []
	return ["두 손 발명품",Vector3(1.13,.39 if m&WHEELS else .159,1.96 if m&LONG else 1.38),weight(m),1]

func dress(n: Node3D,m: int,_style: int):
	var b: RigidBody3D = n.get_parent()
	var span: Vector3 = definition(K,m)[1]
	var y := span.y*.5
	var z := span.z*.5
	wheels.clear()
	wing = null
	wing_shape = null
	brake = null
	prev_at = b.position
	var panel = game.box(n,Vector3(0,y-.089,0),Vector3(1.13,.14,span.z),"c78d54",.044)
	Shape.patina(game,panel,"c78d54",3)
	for i in 5:
		game.box(n,Vector3(-.446+i*.223,y-.01,0),Vector3(.211,.028,span.z-.05),"dfaa70",.01)
	for side in [-1,1]:
		game.box(n,Vector3(side*.551,y-.08,0),Vector3(.052,.135,span.z),"437877",.009)
		for end in [-1,1]:
			var at := Vector3(.437*side,-y+.119,(z-.158)*end)
			if m&WHEELS:
				var swivel = game.group(n,at)
				game.cylinder(swivel,Vector3(0,.101,0),.065,.114,"67757a")
				var hub = game.group(swivel,Vector3(0,0,-.025))
				game.cylinder(hub,Vector3.ZERO,.119,.081,"303638").rotation.z = PI*.5
				game.cylinder(hub,Vector3.ZERO,.066,.101,"b2c1b8").rotation.z = PI*.5
				game.cylinder(hub,Vector3(0,.033,0),.018,.109,"efaa55").rotation.z = PI*.5
				wheels.append([swivel,hub])
			if m&PAD:
				game.box(n,Vector3(.388*side,y+.027,(z-.185)*end),Vector3(.309,.073,.325),"355055",.025)
	if m&EYE:
		b.set_meta("tow_eye",Vector3(0,y-.059,-z-.172))
		for side in [-1,1]:
			game.box(n,Vector3(.107*side,y-.059,-z-.079),Vector3(.039,.049,.2),"53727a",.014)
		game.box(n,Vector3(0,y-.059,-z-.173),Vector3(.246,.049,.053),"ffb445",.018)
		Shape.shape(b,Vector3(0,y-.059,-z-.104),Vector3(.246,.049,.205))
	if m&BRAKE:
		brake = game.group(n,Vector3(-.55,y-.074,z-.152))
		game.box(brake,Vector3(-.112,0,0),Vector3(.225,.071,.187),"da5334",.024)
		Shape.shape(b,Vector3(-.65,y-.074,z-.152),Vector3(.184,.063,.154))
	if m&HINGE:
		wing = game.group(n,Vector3(0,y-.032,z))
		game.cylinder(wing,Vector3.ZERO,.049,1.13,"5b7778").rotation.z = PI*.5
		game.box(wing,Vector3(0,0,.725),Vector3(1.085,.063,1.45),"79a09a",.022)
		for j in 6:
			game.box(wing,Vector3(0,.032,.128+j*.228),Vector3(1.02,.017,.069),"e9be63",.006)
		wing_shape = Shape.shape(b,Vector3.ZERO,Vector3(1.085,.065,1.45))
	set_hardware(m,b)

func set_hardware(m: int,b: RigidBody3D):
	var lock0 := bool(sheet().lock)
	if is_instance_valid(brake): brake.rotation.z = .43 if lock0 else -.34
	if is_instance_valid(wing_shape) and is_instance_valid(wing):
		wing.rotation.x = (asin((float(definition(K,m)[1].y)-.059)/1.45) if opened() else -PI+.105)
		wing_shape.position = wing.transform*Vector3(0,0,.725)
		wing_shape.rotation = wing.rotation
		wing_shape.disabled = not opened()
	b.physics_material_override.friction = 1.18 if lock0 else .044 if m&WHEELS else .66
	b.physics_material_override.bounce = .0 if m&PAD else .049
	b.linear_damp = 8.6 if lock0 else .122 if m&WHEELS else .88
	b.angular_damp = 4.4 if m&PAD else 1.58

func follow(k: int):
	var h = game.life.haul
	if not cart():
		if authority(): h.latch(k,-1)
		return
	if k==K or not h.body(k): return
	if h.units[K].rig>=0: h.follow(K)
	var t: Transform3D = cart().global_transform
	var sz: Vector3 = h.units[k].size
	if sz.x>1.5: t.basis = t.basis*Basis(Vector3.UP,PI*.5)
	var dy := (.072 if plan()&PAD else .01)
	h.body(k).global_transform = t.translated_local(Vector3.UP*((sz.y+h.units[K].size.y)*.5+dy))

func can_stack(k: int,r: float) -> bool:
	if k==K or not cart() or opened() or cart().linear_velocity.length_squared()>2. or cart().basis.y.y<.8: return false
	var h = game.life.haul
	if h.aboard(61) or h.held(K) or h.units[K].rig>=0: return false
	var sz: Vector3 = h.units[k].size
	if minf(sz.x,sz.z)>1.59 or maxf(sz.x,sz.z)>2.39 or h.body(k).mass>280.: return false
	var offset: Vector3 = cart().to_local(h.body(k).global_position)-Vector3.UP*(sz.y+h.units[K].size.y)*.5
	return offset.length()<minf(r,1.09) and offset.y>-.33

func sync_cart():
	if not roads() or not authority() or site<0: return
	var h = game.life.haul
	if cart() and (active()<0 or h.units[K].model!=plan()):
		for k in h.units.keys():
			if h.units[k].rig==61: h.latch(k,-1)
		h.erase(K)
	if active()>=0 and not cart():
		h.make(K,plan(),0,lip())
	if cart():
		cart().set_meta("label",sheet().plans[active()][0])
		set_hardware(plan(),cart())
	h.changed()

func clear_rail():
	for n in rack: remove(n)
	rack.clear()
	vehicle = null

func rail_sync():
	if not roads(): return
	var truck
	if sheet().rail:
		for r in game.street().rigs:
			if r.pickup and r.visible and r.available:
				truck = r
				break
	if is_instance_valid(vehicle) and vehicle==truck: return
	if not rack.is_empty(): clear_rail()
	if not is_instance_valid(truck): return
	vehicle = truck
	var pivot: Vector3 = truck.to_local(truck.plate.global_position)
	var y: float = truck.to_local(truck.site.to_global(truck.pickup.slot_at(truck,0,Vector3.ONE).origin)).y-.46
	for side in [-1,1]:
		var at := Vector3(.703*side,y,pivot.z)
		var n = game.group(truck,at)
		game.box(n,Vector3.ZERO,Vector3(.106,.108,2.39),"4e6d70",.024)
		for e in [-1,1]:
			game.box(n,Vector3(0,.048,e*1.125),Vector3(.19,.16,.14),"e69732",.028)
		rack.append(n)
		rack.append(Shape.shape(truck,at,Vector3(.116,.118,2.39)))

func payload(s):
	if not is_instance_valid(vehicle) or vehicle.site!=s or not is_instance_valid(vehicle.plate): return
	vehicle.dynamics.add_mass(vehicle,37.,s.to_local(vehicle.plate.global_position))

func refresh_hardware():
	if roads() and cart():
		set_hardware(game.life.haul.units[K].model,cart())
		if active()>=0: cart().set_meta("label",sheet().plans[active()][0])

func advance(dt: float):
	if not roads() or site<0: return
	if observed!=rev():
		observed = rev()
		if authority(): sync_cart()
		else: refresh_hardware()
		rail_sync()
	wake -= dt
	if wake<=0.:
		wake = .47
		decorate()
		if sheet().rail: rail_sync()
	var b := cart()
	if not b: return
	var h = game.life.haul
	var m: int = h.units[K].model
	if authority():
		var total := weight(m)
		for k in h.units:
			if h.units[k].rig==61 and h.body(k): total += h.body(k).mass
		if absf(b.mass-total)>.01: b.mass = total
	if wheels.is_empty() or b.sleeping: return
	var delta := b.basis.inverse()*(b.position-prev_at)
	prev_at = b.position
	if delta.length_squared()<.00000004 or not closest(flat(b.position),44.): return
	for a in wheels:
		a[0].rotation.y = lerp_angle(a[0].rotation.y,atan2(delta.x,delta.z),minf(1.,dt*17.))
		a[1].rotation.x += minf(delta.length()/.119,.61)

func valid_open() -> bool:
	var b := cart()
	if not b or b.basis.y.y<.92: return false
	var box := BoxShape3D.new()
	box.size = Vector3(1.16,1.58,1.54)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	# The load is pushed by players via their own motion mask. Include
	# their layer here too, before creating a ramp inside their legs.
	q.collision_mask = b.collision_mask|8
	q.exclude = [b.get_rid()]
	q.transform = b.global_transform.translated_local(Vector3(0,.8,b.get_meta("depth",game.life.haul.units[K].size.z)*.5+.74))
	return b.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func bench_open(p: int) -> bool: return site>=0 and resident(p,bench,2.92)
func nearby(p: int) -> bool: return cart()!=null and resident(p,flat(cart().position),2.5) and absf(where(p).y-cart().position.y)<2.
func idle() -> bool:
	return cart()!=null and not shipped(K) and not game.life.haul.aboard(61) and cart().linear_velocity.length_squared()<.58 and cart().angular_velocity.length_squared()<.34

func local_action(p: int,key: String) -> String:
	if not roads(): return ""
	if key=="ride" and nearby(p):
		if plan()&HINGE and (not plan()&BRAKE or cart().to_local(game.current(p).players[p].global_position).z>.32): return "wing/"+str(rev())
		if plan()&BRAKE: return "lock/"+str(rev())
	if key=="grab" and bench_open(p):
		local_dialog(p,show_tab)
		return "browse/"+str(rev())
	return ""

func act(p: int,a: PackedStringArray):
	if not authority() or not roads() or site<0 or a.size()<2 or a[1]!=str(rev()): return
	var d := sheet().duplicate(true)
	var h = game.life.haul
	match a[0]:
		"browse": return
		"draw":
			if a.size()!=5 or not bench_open(p) or not whole(a[2],0,2) or not whole(a[3],0,63) or int(a[2])==active(): return
			var label := decoded(a[4],12)
			if not label: return
			d.plans[int(a[2])] = [label,int(a[3])]
		"build":
			if a.size()!=3 or not whole(a[2],0,2) or not bench_open(p) or active()>=0 or d.plans[int(a[2])].is_empty(): return
			for k in h.units:
				if h.body(k) and h.body(k).position.distance_squared_to(lip())<3.: return say(p,"황동 선을 비워 주세요.")
			for j in 2:
				if near(j,flat(lip()),1.27): return say(p,"동료와 함께 황동 선 밖으로 비켜 주세요.")
			d.live = int(a[2])
		"store":
			if not idle() or not (nearby(p) or bench_open(p)): return
			d.live = -1
			d.lock = 0
			d.wing = 0
		"wing","lock":
			if not nearby(p) or shipped(K): return
			if a[0]=="wing":
				if not plan()&HINGE or not idle(): return
				if not d.wing and not valid_open(): return say(p,"경사판 뒤를 비우고 옆에서 펼쳐 주세요.")
			elif not plan()&BRAKE: return
			d[a[0]] = 1-int(d[a[0]])
		"rail":
			if not bench_open(p): return
			for r in game.street().rigs:
				if r.pickup and r.visible and r.available:
					if absf(r.speed)>.14 or h.aboard(r.machine_id) or r.site.cargo_count(r) or not near(p,flat(r.global_position-game.street().scenery.global_position),9.):
						return say(p,"빈 픽업을 발명소 곁에 세워 주세요.")
					d.rail = 1-int(d.rail)
					break
			if d.rail==sheet().rail: return
		_: return
	if save(p,d):
		sync_cart()
		rail_sync()
		observed = rev()
		if a[0] in ["wing","lock"] and cart(): cart().sleeping = false
		if a[0]=="draw": say(p,"두 사람의 설계도에 이름을 새겼어요.")

func cue(p: int) -> String:
	if not roads(): return ""
	if nearby(p):
		var op := local_action(p,"ride")
		if op.begins_with("wing"): return "F  경사판 "+("접기" if opened() else "펼치기")
		if op: return "F  브레이크 "+("풀기" if sheet().lock else "잠그기")
	if bench_open(p): return "두 손 발명소    ·    좌클릭"
	return ""

func select_plan(i: int):
	selection = i
	editing = rev()
	bits = PRESETS[i] if sheet().plans[i].is_empty() else int(sheet().plans[i][1])
	show_tab()

func modify(i: int):
	bits ^= 1<<i
	game.life.journal.refresh()

func name_plan():
	var row: Array = sheet().plans[selection]
	game.life.journal.begin_text("둘만의 발명품","12자까지 쓸 수 있어요. 이 칸의 이전 도면을 교체해요.",row[0] if row else TITLES[selection],12,save_plan)

func save_plan(label: String) -> String:
	if not safe_name(label,12): return "이름을 확인해 주세요."
	if editing!=rev() or selection<0: return "도면이 바뀌었어요. 다시 골라 주세요."
	request("draw/%d/%d/%d/"%[editing,selection,bits]+encoding(label))
	selection = -1
	return ""

func finish_edit():
	selection = -1
	show_tab()

func cards(ui):
	if hint_off(ui): return
	ui.describe(title,"판 하나에서 시작해요. 여섯 부품을 골라 이름을 붙이면 둘만의 발명품이 돼요.","한 번에 한 대  ·  경사판은 뒤쪽 옆에서 F, 브레이크는 앞에서 F")
	if not roads() or site<0:
		ui.card("공방","두 손 발명소","마을에 빈 작업 자리가 있어야 해요.","닫기",ui.close)
		return
	var at := bench_open(game.my)
	var d := sheet()
	if not at or editing!=rev(): selection = -1
	if selection>=0:
		ui.describe("설계도 %d  ·  %d kg"%[selection+1,int(weight(bits))],"비어 있는 칸은 추천 도면으로 시작해요. 짧은 판도 기본으로 제공해요.","부품을 고른 뒤 이름을 적어 보관하세요.")
		ui.card("제작","이름 새겨 보관","판과 부속품 %d kg   ·   도면 한 칸을 사용해요."%int(weight(bits)),"이름 짓기",name_plan)
		for j in 6:
			var installed := bool(bits&(1<<j))
			ui.card("장착" if installed else "빈칸",PARTS[j],["길이 1.38m ↔ 1.96m","경사에서 잘 굴러가요.","걸어 올라갈 수 있는 발판","바퀴에 마찰을 줘요.","줄을 걸 수 있고 잡을 거리가 늘어요.","충격과 흔들림을 줄여요."][j],"빼기" if installed else "붙이기",modify.bind(j))
		ui.card("취소","도면을 그대로 두기","","돌아가기",finish_edit)
		return
	if active()>=0 and cart():
		route_card(ui,"실물",d.plans[active()][0],"사용 중인 제작품의 현재 위치",flat(cart().position))
		if nearby(game.my) or at: ui.card("정리","공방에 넣어두기","잡거나 묶은 짐을 먼저 풀어 주세요.","보관",perform.bind("store/"+str(rev())))
	if not at: route_card(ui,"위치","두 손 발명소","고물상 근처 공방에서 제작하거나 픽업을 개조해요.",bench)
	for j in 3:
		var row: Array = d.plans[j]
		var desc: String = TITLES[j]+" 추천 도면" if not row else row[0]
		if not row.is_empty() and active()<0 and at:
			ui.card("출고",desc,"%d kg   ·   황동 선 위에 한 대 조립해요."%int(weight(int(row[1]))),"꺼내기",perform.bind("build/%d/%d"%[rev(),j]))
		if j!=active():
			ui.card("도면",desc,"설계도 %d   ·   "%(j+1)+("새 작품" if not row else "부품이나 이름 변경"),"설계" if at else "",select_plan.bind(j))
	if at: ui.card("개조","픽업 걸쇠와 레일","빈 픽업을 가까이 주차하면 장착할 수 있어요.   +37 kg","분리" if d.rail else "붙이기",perform.bind("rail/"+str(rev())))
