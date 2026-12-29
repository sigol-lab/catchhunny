extends "res://valley/star.gd"
## One unbroken physical chain. No tool ID or vehicle ID is a completion test.
const Art = preload("res://valley/heirloom_art.gd")
const Variants = preload("res://valley/field_changes.gd")
const K := 50
const NAMES := ["돌아온 역 시계","유리공방의 바람개비","찻집의 출렁이는 물탱크"]
const TARGETS := ["바람골 전시실","전시실 왼쪽 공방 뜰","전시실 오른쪽 급수관"]
const LABELS := ["시계공 토리","유리공 조각","찻집 일꾼 다래"]
const FEES := [530,690,590]
const SHOPS := [4,2,5]
const GOODS := [["역 시계",Vector3(2.1,1.96,.52),79,1],["유리 바람개비",Vector3(2.1,2.24,.71),56,5],["물탱크",Vector3(1.56,1.52,1.18),108,1]]
const LOTS := [Vector2(432,-489),Vector2(478,-489),Vector2(340,-150),Vector2(-488,-489),Vector2(340,203)]
const LOCS := [Vector3(0,.362,0),Vector3(-8,.16,.76),Vector3(8,.16,.76)]
const PHRASE := ["시계가 멈췄어요. 전시실에서 다시 똑딱이는 소리를 듣고 싶어요.","날개가 부딪히지 않게 공방 뜰에 세워 줘요.","찻집 급수관으로 물이 나오면 돼요. 70% 이상 남아 있어야 해요."]
const BLANK := {"v":0,"task":-1,"won":0,"runs":0,"pose":[],"age":0,"fault":0,"water":100,"variant":0,"flap":0,"actor":0}
var site := -1
var gallery: Node3D
var visitors := [null,null,null]
var examples := [null,null,null]
var builds := [{},{},{}]
var last_model := -1
var work_time := .0
var safe_time := .0
var fault := false
var water := 100.
var flow := false
var spin := .0
var last_hit := -5.
var held_by := 0
var latest := Vector3.ZERO
var tilt := Vector2.ZERO
var wave := Vector2.ZERO
var sim_timer := .0
var save_timer := .0
var update_timer := .0
var wire_key := []
var variants := Variants.new()

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=BLANK.size() or not d.has_all(BLANK.keys()): return false
	if not number(d.v,1,2147483647) or not number(d.task,-1,2) or not number(d.runs,0,9999999) or not number(d.won,0,7): return false
	if not number(d.variant,0,16383) or int(d.variant)&~Variants.MASK or not number(d.flap,0,1): return false
	if not number(d.water,0,100) or not number(d.fault,0,1) or not number(d.age,0,9999999) or not number(d.actor,0,1): return false
	return pose_valid(d.pose) if d.task>=0 else d.pose==[] and not d.fault and d.water==100

func sheet() -> Dictionary:
	var d := record()
	return BLANK if d.is_empty() else d

func task() -> int:
	return int(sheet().task)

func definition(slot: int,k: int) -> Array:
	return GOODS[k] if slot==K and k in [0,1,2] else []

func dress(n: Node3D,k: int,_look: int):
	Art.build(game,n,k)

func begin():
	super.begin()
	last_model = -1
	variants.reset()
	wire_key.clear()

func stop():
	variants.reset()
	super.stop()

func mount(s):
	super.mount(s)
	site = -1
	gallery = null
	visitors.fill(null)
	examples.fill(null)
	builds = [{},{},{}]
	last_model = -1
	wire_key.clear()
	update_timer = 0.

func source(k: int) -> Vector3:
	var c = game.life.commons
	if c.picked(SHOPS[k]/2):
		return c.door(SHOPS[k])*Vector3(0,0,16.84)
	return world(LOTS[0]+Vector2(k*4.-4.,15.))

func patron(k: int) -> Vector3:
	return source(k)+Vector3(-2.36,0,0)

func destination(k: int) -> Vector3:
	return world(LOTS[site])+LOCS[k] if site>=0 else Vector3.INF

func goal(k: int) -> Vector3:
	return destination(k)+Vector3.UP*(GOODS[k][1].y*.5+.016)

func refresh_places():
	if site<0: site = choose_plot(LOTS,Vector2(11.8,10.7))
	if site<0: return
	var close := closest(LOTS[site],155.)
	var active := task()
	var b = game.life.haul.body(K)
	if b and flat(b.position).distance_squared_to(LOTS[site])<900.: close = true
	if not gallery and close:
		gallery = game.group(area,world(LOTS[site]))
		gallery.name = "ClockHouse"
		Art.hall(game,gallery)
	if gallery: gallery.visible = close
	for k in 3:
		var installed: bool = (int(sheet().won)&(1<<k))!=0
		var here0 := closest(flat(source(k)),106.)
		if not is_instance_valid(visitors[k]) and here0:
			visitors[k] = visitor(area,patron(k),LABELS[k],["bear","otter","cat"][k],k+1)
			var stand = game.group(area,source(k))
			Shape.pad(game.street(),stand,Vector3.ZERO,2.81,1.9,"996241","e6b669")
			Shape.plaque(game.street(),stand,Vector3(0,.44,-1.18),GOODS[k][0],2.5,.55,Art.GREEN,PI if k==1 else .0)
			builds[k].stand = stand
		if is_instance_valid(visitors[k]):
			visitors[k].visible = here0
			builds[k].stand.visible = here0
		var visible: bool = active!=k and (close if installed else here0)
		if not is_instance_valid(examples[k]):
			if not visible: continue
			examples[k] = game.group(area)
			Art.build(game,examples[k],k)
			game.detail_ranges(examples[k])
		examples[k].visible = visible
		examples[k].position = goal(k) if installed else source(k)+Vector3.UP*(GOODS[k][1].y*.5+.055)
		if examples[k].visible: appearance(examples[k],k,false,1.)

func start_order(p: int,k: int):
	if site<0 or task()!=-1 or not resident(p,flat(patron(k)),3.) or game.life.haul.body(K): return
	var d := sheet().duplicate(true)
	var at: Vector3 = source(k)+Vector3.UP*(GOODS[k][1].y*.5+.12)
	d.task = k
	d.actor = p
	d.pose = [roundi(at.x*100),roundi(at.y*100),roundi(at.z*100),0,0,0]
	d.age = 0
	if not save(p,d): return
	sync_body()
	game.life.broadcast(NAMES[k]+"  ·  "+TARGETS[k])
	refresh_places()

func sync_body():
	var k := task()
	var h = game.life.haul
	if last_model!=k:
		last_model = k
		var d := sheet()
		work_time = d.age
		fault = bool(d.fault)
		water = float(d.water)
		held_by = int(d.actor)
		flow = false
		safe_time = .0
		latest = Vector3.ZERO
		tilt = Vector2.ZERO
		wave = Vector2.ZERO
		save_timer = 0.
		last_hit = -5.
		wire_key.clear()
	if not authority(): return
	if h.body(K) and h.units[K].model!=k: h.erase(K)
	if k>=0 and not h.body(K):
		var v: Array = sheet().pose
		var b = h.make(K,k,0,pose_xyz(v),pose_angles(v))
		if b:
			h.units[K].origin = source(k)+Vector3.UP*(GOODS[k][1].y*.5+.11)
			h.publish()

func checkpoint_now():
	if not authority() or not roads() or task()<0: return
	var h = game.life.haul
	var b = h.body(K)
	if not b: return
	var d := sheet().duplicate(true)
	# A saved load never respawns in the middle of a vehicle chassis.
	if not shipped(K) and b.linear_velocity.length_squared()<.6 and pose_valid(pose_of(b)):
		d.pose = pose_of(b)
	d.fault = int(fault)
	d.water = int(water)
	d.age = mini(9999999,ceili(work_time))
	if d!=sheet(): save(held_by,d)

func collision(b,k: int,dt: float):
	var a: Vector3 = b.linear_velocity-latest
	latest = b.linear_velocity
	if b.freeze: return
	if b.get_contact_count()>0 and a.length_squared()>32. and work_time-last_hit>1.2:
		last_hit = work_time
		if not fault: game.life.broadcast(["시곗바늘이 걸렸어요","바람개비 축이 휘었어요","밸브에서 물이 새요"][k])
		fault = true
		flow = false
	if k==2:
		# Damped slosh with the reaction moment applied at the tank centre.
		tilt -= Vector2(a.x,a.z).limit_length(7.)*.43
		tilt += (-wave*23.-tilt*3.)*dt
		wave = (wave+tilt*dt).limit_length(.36)
		if fault: water = maxf(.0,water-dt*2.5)
		elif b.basis.y.y<.3: water = maxf(.0,water-dt*4.)
		var load0 := 38.+.7*water
		if absf(b.mass-load0)>.25: b.mass = load0
		if wave.length_squared()>.00002: b.apply_torque(Vector3(wave.y,0,-wave.x)*b.mass*.83)
	elif k==1 and not b.sleeping and not flow:
		var wind := cos(work_time*.75)*11.+(22. if game.life.rescue.gusts else 5.)
		b.apply_force(b.basis.z*wind,b.basis.y*.84)

func in_place(b,k: int) -> bool:
	if site<0 or not b or shipped(K) or b.basis.y.y<.915: return false
	var diff: Vector3 = b.position-goal(k)
	if absf(diff.y)>.105 or absf(diff.x)>.68 or absf(diff.z)>.58: return false
	return b.linear_velocity.length_squared()<.065 and b.angular_velocity.length_squared()<.09

func blade_room(b) -> bool:
	var space = b.get_world_3d().direct_space_state
	# Sweep the moving tips, including an unexpected prop or a truck arm.
	var centre: Vector3 = b.to_global(Vector3(0,.09,.13))
	for j in 6:
		var a := spin+TAU*j/6.
		var end: Vector3 = centre+b.global_basis*Vector3(-sin(a),cos(a),0)*1.06
		var ray := PhysicsRayQueryParameters3D.create(centre,end,1|2|32,[b.get_rid()])
		if not space.intersect_ray(ray).is_empty(): return false
	return true

func finish(k: int):
	if k!=task(): return
	var d := sheet().duplicate(true)
	d.won = int(d.won)|(1<<k)
	d.runs += 1
	d.task = -1
	d.age = 0
	d.pose = []
	d.fault = 0
	d.water = 100
	var fast := work_time<=480.
	if not changed_event(held_by,d,"swift" if fast else "deliver",k,NAMES[k],FEES[k]+(80 if fast else 0)): return
	sync_body()
	game.life.haul.publish()
	refresh_places()

func appearance(n: Node3D,k: int,broken: bool,amount: float):
	if not is_instance_valid(n) or not n.has_meta("fault"): return
	n.get_meta("fault").visible = broken
	match k:
		0:
			if not broken: Art.hands(n,game.calendar.seconds)
		1:
			if not broken: n.get_meta("rotor").rotation.z = spin
		2:
			var tank: Node3D = n.get_meta("water")
			tank.scale.y = maxf(.003,amount*.97)
			tank.position.y = -.56+tank.scale.y*.5
			tank.rotation = Vector3(wave.y,0,-wave.x)*.38

func pack() -> Dictionary:
	if task()<0: return {}
	return {"id":int(sheet().runs),"k":task(),"q":[int(fault),roundi(water),int(flow),roundi(wave.x*100),roundi(wave.y*100)]}

func read(d: Dictionary):
	if d.get("id")!=sheet().runs or d.get("k")!=task() or not row_ok(d.get("q"),[[0,1],[0,100],[0,1],[-40,40],[-40,40]]): return
	sync_body()
	fault = bool(d.q[0])
	water = d.q[1]
	flow = bool(d.q[2])
	wave = Vector2(d.q[3],d.q[4])*.01

func advance(dt: float):
	if not roads(): return
	update_timer -= dt
	if update_timer<=0. or observed!=rev():
		update_timer = .27
		observed = rev()
		refresh_places()
		sync_body()
		variants.refresh(self)
	variants.step(self,dt)
	spin = fposmod(spin+dt*1.93,TAU)
	var k := task()
	if k<0: return
	var h = game.life.haul
	var b = h.body(K)
	if not b: return
	if gallery==null and site>=0 and flat(b.position).distance_squared_to(LOTS[site])<900.: refresh_places()
	if authority():
		work_time += dt
		if K in h.grip: held_by = h.grip.find(K)
		collision(b,k,dt)
		safe_time = safe_time+dt if not fault and (k!=2 or (water>=70 and flow)) and in_place(b,k) else .0
		if safe_time>.0 and k==1 and not blade_room(b): safe_time = 0.
		if safe_time>1.15:
			finish(k)
			return
		save_timer += dt
		if save_timer>22. and not shipped(K) and b.sleeping:
			save_timer = .0
			checkpoint_now()
		sim_timer -= dt
		if sim_timer<.0 and not game.solo:
			sim_timer = .2
			var packet := pack()
			if wire_key!=packet.q:
				wire_key = packet.q
				send(packet)
	var skin = h.units[K].skin
	if closest(flat(b.position),90.): appearance(skin,k,fault,water*.01)
	if k==2:
		if not b.has_meta("spout"):
			b.set_meta("spout",game.box(b,Vector3(0,-.553,.68),Vector3(.07,.41,.07),"8ce1f7"))
		b.get_meta("spout").visible = (flow or fault) and water>0

func near_item(p: int) -> bool:
	var b = game.life.haul.body(K)
	return b and resident(p,flat(b.position),2.97) and absf(where(p).y-b.position.y)<2.96

func local_action(p: int,key: String) -> String:
	if not roads() or not available(): return ""
	var use: String = variants.action(self,p,key)
	if use: return use
	if key=="grab" and task()<0:
		for i in 3:
			if resident(p,flat(patron(i))): return "order/%d/%d"%[i,rev()]
	if key=="ride" and task()>=0 and near_item(p):
		if fault or task()==2: return "fix/%d/%d"%[int(sheet().runs),int(fault)]
	return ""

func act(p: int,a: PackedStringArray):
	if not authority() or not roads() or not available() or a.size()!=3: return
	match a[0]:
		"change","lid": variants.command(self,p,a)
		"order":
			if whole(a[1],0,2) and a[2]==str(rev()): start_order(p,int(a[1]))
		"return":
			if a[1]!=str(rev()) or a[2]!=str(task()) or task()<0 or shipped(K): return
			var b = game.life.haul.body(K)
			if not b or b.linear_velocity.length_squared()>.9 or b.angular_velocity.length_squared()>.6: return
			var d := sheet().duplicate(true)
			d.task = -1
			d.pose = []
			d.fault = 0
			d.water = 100
			if save(p,d): sync_body()
		"fix":
			if task()<0 or not near_item(p) or a[1]!=str(int(sheet().runs)) or a[2]!=str(int(fault)) or shipped(K): return
			held_by = p
			var b = game.life.haul.body(K)
			if fault:
				fault = false
				say(p,["시계축을 맞췄어요","날개를 바로잡았어요","누수를 막았어요"][task()])
			elif task()==2:
				if water<70.: water = 100.
				elif in_place(b,2): flow = true
				else: say(p,"급수관 받침에 먼저 올려 주세요.")
			send(pack())

func cue(p: int) -> String:
	if not roads(): return ""
	var alt: String = variants.cue(self,p)
	if alt: return alt
	if task()<0:
		for k in 3:
			if resident(p,flat(patron(k))): return LABELS[k]+"    ·    "+NAMES[k]+"    좌클릭"
	elif near_item(p):
		if fault: return "F  "+["시계축 맞추기","휘어진 축 펴기","밸브 수리"][task()]
		if task()==2: return "물 %d%%   ·   F  "%roundi(water)+("보충" if water<70. else "급수관 연결")
	return ""

func cards(ui):
	if hint_off(ui): return
	ui.describe(title,"가게 앞 주민에게 직접 부탁을 받아 보세요. 망가진 짐은 현장에서 고칠 수 있어요.","빠른 인도 보너스 80코인   ·   상시 의뢰 두 건과 함께 진행 가능")
	if not roads():
		ui.card("외출","전시실과 공방","마을에서 의뢰 위치를 볼 수 있어요.","닫기",ui.close)
		return
	var t := task()
	if t>=0:
		var b = game.life.haul.body(K)
		if b: route_card(ui,"현장 물건",NAMES[t],PHRASE[t],flat(b.position))
		route_card(ui,"인도 장소",TARGETS[t],"받침에 세워 정상 작동을 확인해 주세요.",flat(destination(t)))
		ui.card("철회","한 점 의뢰만 돌려놓기","잡거나 고정한 물건은 먼저 내려놓아야 해요.","의뢰 반환",perform.bind("return/%d/%d"%[rev(),t]))
	else:
		for k in 3:
			route_card(ui,"인도",NAMES[k]+("  ✓" if int(sheet().won)&(1<<k) else ""),"%d코인 · "%FEES[k]+PHRASE[k],flat(patron(k)))
