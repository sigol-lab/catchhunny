extends "res://valley/chapter.gd"
const Art = preload("res://valley/caravan.gd")
const Motion = preload("res://valley/cabin_motion.gd")
const Plan = preload("res://valley/floor_plan.gd")
const Fleet = preload("res://village/fleet.gd")
const LOT := [Vector2(-432,-384),Vector2(-126,186),Vector2(330,-222)]
const VALUE := [1390,1160,1580]
const COLORS := ["시공 전","자작나무","호두나무","청록 타일"]
const PART := [[0,3],[-229900,229900],[-151900,151900],[-3150,3150],[0,3],[0,3],[0,15]]
const CHAIR := [[0,7],[-135,135],[-192,192],[0,3],[0,1]]
const FIRST := 12
var rider_space := Motion.new()
var cart
var pod: Node3D
var high: CollisionShape3D
var bits := {}
var meshes := []
var fittings: Node3D
var outside := 0
var view := -1
var intake := {}
var marks := {}
var seal := -1
var interval := 0.
var sent := []
var sleep_at := [-1.,-1.]
var camped := 0.
var check_in := 5.
var syncing := 0.
var lots_ready := -1
var held_bay := -1
var spectator := 0

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=7 or not number(d.get("v"),1,2147483647): return false
	if not number(d.get("owned"),0,7) or not number(d.get("active"),-1,2) or not number(d.get("bay"),-1,1): return false
	if not number(d.get("stay"),-1,3649999) or (d.active==-1)!=(d.bay==-1): return false
	if not rows_ok(d.get("cars"),3,PART) or d.cars.size()!=3 or not d.get("rooms") is Array or d.rooms.size()!=3: return false
	for i in 3:
		var row: Array = d.cars[i]
		if bool(int(d.owned)&(1<<i))!=(row[0]>0): return false
		if not rows_ok(d.rooms[i],14,CHAIR) or not Motion.allowed(d.rooms[i]): return false
		if row[0]<3 and (row[5]!=3 or row[4]!=0 or row[6]!=0): return false
		if (d.active==i or not d.rooms[i].is_empty()) and not ready(row): return false
	return true

static func ready(row: Array) -> bool:
	return row[0]==3 and row[5]==0 and row[4]!=0

static func initial() -> Dictionary:
	var rows := []
	for a in LOT: rows.append([0,roundi(a.x*100),roundi(a.y*100),0,0,3,0])
	return {"v":0,"owned":0,"active":-1,"bay":-1,"cars":rows,"rooms":[[],[],[]],"stay":-1}

func book() -> Dictionary:
	var d := record()
	return initial() if d.is_empty() else d

func definition(slot: int,model: int) -> Array:
	if model<0 or model>2 or slot!=FIRST+model: return []
	return [Art.NAMES[model],Vector3(2.11,2.166,3.84),[446,316,528][model],1]

func dress(n: Node3D,k: int,status: int):
	Art.wreck(game,n,k,status)

func begin():
	view = -1
	choice = -1
	intake.clear()
	sent.clear()
	held_bay = -1
	interval = 0.
	syncing = 0.
	sleep_at.fill(-1.)
	camped = 0.
	outside = 0
	check_in = 5.
	lots_ready = -1
	rider_space = Motion.new()

func mount(s):
	detach()
	super.mount(s)
	marks.clear()
	interval = 0.
	seal = -1

func resume():
	interval = 0.
	if not authority() and not intake.is_empty(): read(intake)

func stop():
	detach()
	marks.clear()
	begin()
	super.stop()

func peer_left(p: int):
	sleep_at[p] = -1.
	camped = 0.
	if not authority(): return
	if installed(): send()

func installed() -> bool:
	return is_instance_valid(cart) and not cart.is_queued_for_deletion() and is_instance_valid(pod) and not pod.is_queued_for_deletion() and cart.home_space==self

func detach():
	if is_instance_valid(cart) and cart.home_space==self:
		cart.home_space = null
		if is_instance_valid(cart.plate): cart.plate.show()
		if is_instance_valid(cart.tail): cart.tail.show()
	if is_instance_valid(high):
		high.disabled = true
		remove(high)
	remove(pod)
	cart = null
	high = null
	pod = null
	meshes.clear()
	bits.clear()
	fittings = null
	seal = -1
	view = -1
	held_bay = -1

func real_van(bay: int):
	if bay<0 or not roads(): return null
	var s = game.street()
	if s.rigs.size()<=Fleet.FIRST+bay: return null
	var r = s.rigs[Fleet.FIRST+bay]
	return r if r.kind==Rig.VAN and r.fleet_model and r.available else null

func attach(d: Dictionary):
	var r = real_van(d.bay)
	if not r or d.active<0:
		if is_instance_valid(cart): detach()
		return
	if r==cart and seal==d.v and installed(): return
	var i: int = d.active
	var preserve = cart==r and held_bay==i
	var old_belt := rider_space.belt
	detach()
	view = i
	cart = r
	held_bay = i
	cart.home_space = self
	cart.plate.hide()
	cart.tail.hide()
	pod = game.group(cart.shell,Art.ORIGIN)
	pod.name = "HunnyCamper"
	high = Shape.shape(cart,Art.ORIGIN+Vector3.UP*1.593,Vector3(2.875,1.987,3.958))
	bits = Art.outer(game,pod,i,d.cars[i][4],d.cars[i][5])
	if not preserve:
		outside = 0
		rider_space = Motion.new()
	rider_space.setup(d.rooms[i])
	if preserve: rider_space.belt = old_belt
	for row: Array in d.rooms[i]:
		var handle = game.group(pod,Vector3(row[1]*.01,0,row[2]*.01))
		handle.rotation.y = row[3]*PI*.5
		Art.furniture(game,handle,row[0])
		meshes.append(handle)
	seal = d.v
	install_options()
	game.detail_ranges(pod)
	if not authority() and not intake.is_empty(): apply(true)

func install_options():
	if not installed(): return
	remove(fittings)
	fittings = game.group(pod)
	var flags: int = record().cars[view][6]
	outside &= flags&7
	Art.accessories(game,fittings,flags,outside)
	game.detail_ranges(fittings)

func passenger(r) -> Transform3D:
	return rider_space.chair(r)

func payloads(s):
	if not installed() or cart.site!=s: return
	cart.dynamics.add_mass(cart,[159.,86.,231.][view],cart.transform*Art.ORIGIN)
	for d: Dictionary in rider_space.bodies:
		if d.k>=0:
			cart.dynamics.add_mass(cart,d.kg,cart.transform*(Art.ORIGIN+Vector3(d.at.x,.39,d.at.y)))

func it_is_mine(p: int) -> bool:
	return installed() and roads() and cart.site==game.street() and cart.mounted(p)

func close_to(r,p: int) -> bool:
	if not r or not roads(): return false
	return r.mounted(p) or (vacant(p) and near(p,flat(r.position+r.site.datum),5.52))

func shell_pos(k: int) -> Vector2:
	var b = game.life.haul.body(k+FIRST)
	if b: return flat(b.position)
	var row: Array = book().cars[k]
	return Vector2(row[1],row[2])*.01

func order_lots():
	var idx = game.village.index
	if not idx or lots_ready==idx.get_instance_id(): return
	lots_ready = idx.get_instance_id()
	for v in idx.fixed:
		if v[2]=="캠핑카를 복원하는 자리예요": return
	for at in LOT: idx.reserve(at,Vector2(6.2,7.25),"캠핑카를 복원하는 자리예요")

func survey():
	var h = game.life.haul
	var s = game.street()
	order_lots()
	var d := book()
	for i in 3:
		var stage: int = d.cars[i][0]
		var k := FIRST+i
		var b = h.body(k)
		if closest(LOT[i],62.) and stage<3:
			if not marks.has(i):
				var spot = game.group(area,point(LOT[i]))
				marks[i] = spot
				Shape.pad(s,spot,Vector3.ZERO,5.8,6.7,"9f9272","f3d590")
				Shape.plaque(s,spot,Vector3(0,1.3,-3.),"복원소 · "+Art.NAMES[i],3.93,.612,"476667")
				for side in [-1.,1.]:
					game.box(spot,Vector3(1.569*side,.61,-3.),Vector3(.117,1.31,.113),"674c37")
				game.detail_ranges(spot)
		elif marks.has(i) and (stage==3 or not closest(LOT[i],101.)):
			remove(marks[i])
			marks.erase(i)
		if not authority(): continue
		if stage==3:
			if b: h.erase(k)
			continue
		var where0 := shell_pos(i)
		if b:
			if h.pinned(k) or game.life.rigging.tied(0,k+200): continue
			if not closest(where0,125.) and b.linear_velocity.length()<.14:
				if checkpoint(): h.erase(k)
		elif closest(where0,49.):
			b = h.make(k,i,stage,point(where0,1.114),Vector3(0,d.cars[i][3]*.001,0))
			if b:
				b.physics_material_override.friction = .195
				b.freeze = stage==0

func checkpoint() -> bool:
	if not authority() or not roads(): return false
	var prior := book()
	var d := prior.duplicate(true)
	for i in 3:
		var b = game.life.haul.body(i+FIRST)
		if not b or d.cars[i][0] not in [1,2]: continue
		if not b.position.is_finite() or absf(b.position.x)>2278. or absf(b.position.z)>1499.: continue
		d.cars[i][1] = roundi(b.position.x*100.)
		d.cars[i][2] = roundi(b.position.z*100.)
		d.cars[i][3] = roundi(b.rotation.y*1000.)
	if installed() and view==d.active:
		d.rooms[view] = rider_space.snapshot(d.rooms[view])
	if d==prior: return true
	if not save(0,d): return false
	if installed(): seal = rev()
	return true

func checkpoint_now():
	if not roads(): return
	checkpoint()
	sleep_at.fill(-1.)
	camped = 0.

func pack() -> Dictionary:
	if not installed(): return {}
	return {"v":rev(),"flags":outside,"run":rider_space.network(),"rest":int(sleep_at[0]>=0)+2*int(sleep_at[1]>=0)}

func read(a: Dictionary):
	if not number(a.get("v"),1,2147483647) or not number(a.get("flags"),0,7) or not number(a.get("rest"),0,3): return
	if not a.get("run") is Array or a.run.size()<7 or a.run.size()>35: return
	if not ints(a.run,a.run.size(),-3200,3200): return
	if not row_ok(a.run.slice(0,5),[[-1,1],[0,1],[0,1],[-3150,3150],[0,100]]): return
	for i in range(5,a.run.size(),2):
		if i+1>=a.run.size() or absf(a.run[i])>1351 or absf(a.run[i+1])>1921: return
	var snap = intake.is_empty() or intake.v!=a.v
	intake = a
	apply(snap)

func apply(snap: bool):
	if not installed() or seal!=intake.v: return
	if outside!=intake.flags:
		outside = int(intake.flags)
		install_options()
	rider_space.receive(intake.run,snap)
	for p in 2: sleep_at[p] = 1. if int(intake.rest)&(1<<p) else -1.

func after_drive(dt: float):
	if not installed() or not roads() or cart.site!=game.street(): return
	if authority():
		rider_space.run(cart,dt)
		if absf(cart.speed)>.17 or cart.pinned or cart.dynamics.engaged():
			if outside:
				outside = 0
				install_options()
				rider_space.changed = true
			for p in 2:
				if sleep_at[p]>=0:
					sleep_at[p] = -1.
					rider_space.changed = true
			camped = 0.
		elif sleep_at!=[-1.,-1.]: rest_tick(dt)
		syncing -= dt
		if syncing<=0 and rider_space.changed:
			syncing = .078
			var row := pack()
			if row.run+[row.flags,row.rest]!=sent:
				sent = row.run+[row.flags,row.rest]
				send(row)
			rider_space.changed = false
	else:
		rider_space.smooth(dt)
	for j in meshes.size():
		var a: Vector2 = rider_space.bodies[j].at
		var pos := Vector3(a.x,0,a.y)
		if pos!=meshes[j].position: meshes[j].position = pos
	var inspect = not outside and (cart.rider==spectator or (cart.open and absf(cart.speed)<.21 and close_to(cart,spectator)))
	bits.roof.visible = not inspect
	bits.cover.visible = not inspect
	bits.rear.visible = not inspect and not cart.open
	fittings.visible = not inspect or bool(outside)

func advance(dt: float):
	if not roads(): return
	# The local assist simulates a tick with my=0 for authority. Remember
	# the actual observer before that swap. Guests skip the authority tick.
	spectator = game.my
	if not authority() and installed(): after_drive(dt)
	if (rev()>0 and int(record().active)>=0 and (seal!=rev() or not installed() or cart!=real_van(record().bay))) or (installed() and record().get("active",-1)<0): attach(book())
	interval -= dt
	if interval<=0:
		interval = .36
		survey()
	check_in -= dt
	if check_in<=0:
		check_in = 19.
		if not installed() or absf(cart.speed)<.19: checkpoint()

func rest_tick(dt: float):
	var joined := true
	for p in 2:
		if sleep_at[p]<0:
			joined = false
			continue
		if not close_to(cart,p) or game.life.pulse-sleep_at[p]>40.:
			sleep_at[p] = -1.
			send()
			joined = false
			continue
	if not joined or not game.calendar.night():
		camped = 0.
		return
	camped += dt
	if camped<3.8: return
	var d := book().duplicate(true)
	var hour = game.calendar
	d.stay = floori(hour.seconds/hour.PERIOD)
	if not save(0,d): return
	seal = rev()
	hour.advance(hour.PERIOD-hour.offset()+.032)
	hour.flush(game)
	hour.transmit(game)
	sleep_at.fill(-1.)
	camped = 0.
	game.life.broadcast("캠핑카에서 맞은 아침  ·  "+hour.date_text())
	send()

func overnight(p: int):
	if not installed() or not close_to(cart,p) or absf(cart.speed)>.09 or cart.pinned: return
	if not game.calendar.night():
		say(p,"해가 지면 잠자리를 펼칠 수 있어요.")
		return
	var beds := bool(outside&4)
	for row in book().rooms[view]:
		if row[0]==0: beds = true
	if not beds:
		say(p,"침대를 놓거나 루프탑 텐트를 펼쳐 주세요.")
		return
	if game.solo:
		var wants = sleep_at[p]<0 and close_to(cart,1-p)
		if not wants and sleep_at[p]<0:
			say(p,"함께 숙박할 동료도 차 근처에 있어야 해요.")
			return
		sleep_at.fill(game.life.pulse if wants else -1.)
	else:
		sleep_at[p] = game.life.pulse if sleep_at[p]<0 else -1.
	if sleep_at[p]>=0:
		game.life.broadcast("하룻밤 쉬어 갈까요?  ·  둘 다 눌러야 아침이 돼요.")
	send()

func edit_plan(k: int):
	Plan.new().start(game.life.journal,self,k)

func plan_data(k: int) -> Array:
	var d := book()
	if not ready(d.cars[k]) or not can_edit(game.my,k): return []
	var rows: Array = d.rooms[k]
	if installed() and view==k: rows = rider_space.snapshot(rows)
	return [Art.NAMES[k]+"   ·   실내 배치",Art.PIECES,Art.LIMIT,rows]

func allow_loose(_k: int) -> bool:
	return true

func edited(d: Dictionary,k: int,index: int,row: Array) -> bool:
	var rows: Array = d.rooms[k]
	if installed() and view==k: rows = rider_space.snapshot(rows)
	if not ready(d.cars[k]) or index>=rows.size() or index< -1: return false
	if row.is_empty():
		if index<0: return false
		rows.remove_at(index)
	else:
		if not row_ok(row,CHAIR): return false
		if index==-1:
			if rows.size()>=14: return false
			rows.append(row)
		else: rows[index] = row
	d.rooms[k] = rows
	return Motion.allowed(rows)

func legal_plan(k: int,index: int,row: Array) -> bool:
	return edited(book().duplicate(true),k,index,row)

func write_plan(k: int,v: int,index: int,row: Array):
	request("plan/%d/%d/%d"%[v,k,index]+("/"+"/".join(PackedStringArray(row)) if not row.is_empty() else ""))

func can_edit(p: int,k: int) -> bool:
	if not roads(): return false
	if installed() and k==view: return close_to(cart,p) and absf(cart.speed)<.13 and not cart.pinned and not cart.dynamics.engaged()
	return vacant(p) and (near(p,shell_pos(k),6.) or near(p,Fleet.DESK,18.) or near(p,LOT[k],6.))

func salvage(p: int,k: int,verb: String,d: Dictionary):
	if not vacant(p): return
	var h = game.life.haul
	var key := k+FIRST
	var b = h.body(key)
	var row: Array = d.cars[k]
	if not b or h.pinned(key) or not near(p,flat(b.position),4.95) or game.life.rigging.tied(0,key+200): return
	var a: Vector3 = b.to_local(game.current(p).players[p].global_position)
	match verb:
		"buy":
			if row[0]!=0 or not near(p,LOT[k],5.45): return
			row[0] = 1
			d.owned |= 1<<k
			var with_van: int = -1 if game.street().purchases&4 else Rig.VAN
			if not save(p,d,"buy",k,"캠핑카 · "+Art.NAMES[k],-VALUE[k],with_van): return
			b.freeze = false
			b.sleeping = false
			say(p,"차체를 인수했어요. 앞쪽 엔진과 뒤쪽 전기부터 손봐요.")
		"service":
			if row[0] not in [1,2] or b.linear_velocity.length()>1.5: return
			if (row[0]==1 and a.z>-.64) or (row[0]==2 and a.z<.64):
				say(p,"앞 범퍼 쪽에서 엔진을 고쳐요." if row[0]==1 else "뒷문 쪽에서 전기 배선을 고쳐요.")
				return
			row[0] += 1
			row[1] = roundi(b.position.x*100.)
			row[2] = roundi(b.position.z*100.)
			row[3] = roundi(b.rotation.y*1000.)
			if not save(p,d): return
			if row[0]==3:
				h.erase(key)
				say(p,"주행 계통 복원 완료. 수첩으로 칸막이와 바닥을 바꿔요.")
				return
		_: return
	h.dress(key,row[0])
	h.publish()

func switch_body(p: int,k: int,bay: int,d: Dictionary):
	if not ready(d.cars[k]): return
	var r = real_van(bay)
	if not r or not close_to(r,p) or absf(r.speed)>.125 or r.rider>=0 or r.pilot>=0 or r.pinned or r.dynamics.engaged() or r.operating or r.controls_cab.raised: return
	if (r.axles and r.axles.trailer>=0) or r.site.underfoot(0)==r or r.site.underfoot(1)==r: return
	if game.life.haul.aboard(r.machine_id) or r.site.owner_id.has(r.machine_id) or r.site.drivers.has(r.machine_id) or game.life.rigging.tied(0,100+r.machine_id):
		say(p,"고정한 짐과 줄을 모두 풀어 주세요.")
		return
	if d.active==k and d.bay==bay and installed():
		d.active = -1
		d.bay = -1
		d.rooms[k] = rider_space.snapshot(d.rooms[k])
	elif d.active==-1:
		d.active = k
		d.bay = bay
	else: return
	if not save(p,d): return
	outside = 0
	sleep_at.fill(-1.)
	attach(d)
	send()

func act(p: int,a: PackedStringArray):
	if a.size()<3 or not roads() or not whole(a[1],0,2147483647) or not whole(a[2],0,2): return
	if int(a[1])!=rev():
		say(p,"캠핑카에 바뀐 점이 있어요. 새 도면을 확인해 주세요.")
		return
	var k := int(a[2])
	var d := book().duplicate(true)
	if a[0] in ["buy","service"] and a.size()==3:
		salvage(p,k,a[0],d)
		return
	if a[0]=="mount" and a.size()==4 and whole(a[3],0,1):
		switch_body(p,k,int(a[3]),d)
		return
	if a[0]=="strap" and a.size()==3 and d.active==k and it_is_mine(p) and cart.rider==p:
		rider_space.toggle()
		send()
		return
	if not can_edit(p,k): return
	var row: Array = d.cars[k]
	if row[0]!=3: return
	if installed() and k==view: d.rooms[k] = rider_space.snapshot(d.rooms[k])
	match a[0]:
		"wall":
			if a.size()!=4 or not whole(a[3],0,1) or row[4]!=0: return
			row[5] &= ~(1<<int(a[3]))
		"floor":
			if a.size()!=4 or not whole(a[3],1,3) or row[5]!=0: return
			row[4] = int(a[3])
		"plan":
			if not whole(a[3] if a.size()>3 else "",-1,13) or a.size() not in [4,9]: return
			var item := []
			for n in range(4,a.size()):
				if not whole(a[n],CHAIR[n-4][0],CHAIR[n-4][1]): return
				item.append(int(a[n]))
			if not edited(d,k,int(a[3]),item): return
		"option":
			if not ready(row) or a.size()!=4 or not whole(a[3],0,3): return
			row[6] ^= 1<<int(a[3])
		"open":
			if not installed() or k!=view or a.size()!=4 or not whole(a[3],0,2) or not row[6]&(1<<int(a[3])): return
			outside ^= 1<<int(a[3])
			install_options()
			send()
			return
		"rest":
			if a.size()==3 and k==view: overnight(p)
			return
		_: return
	if d==book() or not save(p,d): return
	attach(d)
	send()

func cue(p: int) -> String:
	if it_is_mine(p) and cart.rider==p: return "고정 키  ·  안전띠 "+("풀기" if rider_space.belt else "매기")
	if not vacant(p): return ""
	for k in 3:
		var b = game.life.haul.body(k+FIRST)
		if b and near(p,flat(b.position),4.52):
			return Art.NAMES[k]+"  ·  {수첩}  캠핑카" if not book().owned&(1<<k) else ("앞쪽 엔진" if book().cars[k][0]==1 else "뒷문 배선")+"  ·  {수첩}"
	return ""

func local_action(p: int,key: String) -> String:
	if key=="strap" and it_is_mine(p) and cart.rider==p: return "strap/%d/%d"%[rev(),view]
	return ""

func select_car(k: int):
	held_bay = view
	choice = k
	game.life.journal.offset = 0
	game.life.journal.refresh()

var choice := -1

func cards(ui):
	if hint_off(ui): return
	var d := book()
	var p: int = game.my
	ui.describe(title,"폐차에서 시작한 두 사람의 작은 집  ·  인수 비용에 공용 이삿짐 트럭 차대가 포함돼요.","주행 중엔 고정하지 않은 가구가 밀려요. 잠자리는 밤에 펼쳐 보세요.")
	if choice==-1:
		if installed():
			ui.card("여행",Art.NAMES[view]+"  ·  "+str(d.bay+1)+"번 차고","실내 배치와 야영 장비, 잠자리를 관리해요.","우리 차",select_car.bind(view))
		for k in 3:
			var a: Array = d.cars[k]
			var detail := "인수비 %d코인  ·  복원소에서 확인"%VALUE[k] if a[0]==0 else "주행 계통 수리 중" if a[0]<3 else "실내 시공  ·  %d개 가구"%d.rooms[k].size()
			ui.card(["버스","밴","트럭"][k],Art.NAMES[k],detail,"살펴보기",select_car.bind(k))
		return
	var i := choice
	var token := "/%d/%d"%[d.v,i]
	var row: Array = d.cars[i]
	var at := shell_pos(i)
	var on_site := vacant(p) and near(p,at,4.95)
	var can := can_edit(p,i)
	var current := installed() and view==i
	ui.describe(Art.NAMES[i],"혼자서도 복원하고 동료와 함께 실내를 꾸밀 수 있어요.","차체 분리는 모두 내리고 짐을 비운 다음에 가능해요.")
	if current:
		if cart.rider==p: ui.card("차내","안전띠  ·  "+("착용" if rider_space.belt else "풀림"),"소파에 앉아 바깥 경치를 구경해요.","풀기" if rider_space.belt else "착용",request.bind("strap"+token))
		ui.card("야영","하룻밤 묵기","침대나 펼친 텐트가 필요해요. 둘 다 동의하면 아침이 됩니다.","일어나기" if sleep_at[p]>=0 else "잠들기",request.bind("rest"+token) if can else Callable())
		if not close_to(cart,p):
			ui.card("차량","주차한 자리로","캠핑카 옆에서 설계를 바꿀 수 있어요.","길 찾기",ui.route.bind(flat(cart.position+cart.site.datum),Art.NAMES[i]))
	elif row[0]<3:
		if not on_site:
			ui.card("현장","차체가 있는 곳으로","현장 수리와 직접 인양이 모두 가능해요.","길 찾기",ui.route.bind(at,Art.NAMES[i]))
		if row[0]==0:
			ui.card("인수","공용  %d코인"%VALUE[i],"녹슨 차체와 주행용 차대를 인수해요.","인수하기",request.bind("buy"+token) if on_site else Callable())
		else:
			ui.card("수리","앞 범퍼  ·  엔진" if row[0]==1 else "뒷문  ·  배선","정비할 곳 가까이 서세요. 손에 짐이나 줄이 없어야 해요.","수리하기",request.bind("service"+token) if on_site else Callable())
	if row[0]==3:
		if not current and not can: ui.card("차고","딜러 앞으로","복원한 곳이나 딜러 곁에서 설계해요.","길 찾기",ui.route.bind(Fleet.DESK,"토크"))
		for j in 2:
			if row[5]&(1<<j): ui.card("철거",["좌측 칸막이","우측 칸막이"][j],"칸막이를 모두 걷어 내면 바닥을 깔 수 있어요.","철거하기",request.bind("wall"+token+"/"+str(j)) if can else Callable())
		if ready(row):
			ui.card("실내",COLORS[row[4]]+"  ·  가구 %d / 14"%d.rooms[i].size(),"도면을 클릭해 배치하거나 고정해요.","도면 열기",edit_plan.bind(i) if can else Callable())
			if current:
				for j in 3:
					if row[6]&(1<<j):
						ui.card("야외",Art.OPTIONS[j],"차가 움직이면 자동으로 접혀요.","접기" if outside&(1<<j) else "펼치기",request.bind("open"+token+"/"+str(j)) if can else Callable())
			if current or d.active<0:
				var any := false
				for bay in 2:
					var r = real_van(bay)
					if not r or (current and bay!=d.bay): continue
					any = true
					ui.card("차대","이삿짐 트럭  ·  %d번 칸"%(bay+1),"차 옆에 서서 생활 공간을 올리거나 내려요.","분리하기" if current else "장착하기",request.bind("mount"+token+"/"+str(bay)) if close_to(r,p) else ui.route.bind(flat(r.position+r.site.datum),"이삿짐 트럭"))
				if not any: ui.card("출차","딜러에게 이삿짐 트럭 출차","인수한 공용 차대를 차고에 꺼내세요.","딜러 찾기",ui.route.bind(Fleet.DESK,"토크"))
			for j in 4:
				ui.card("설치",Art.OPTIONS[j],"설치한 야영 장비는 정차할 때 펼칠 수 있어요." if j<3 else "차 뒤쪽에 여행용 자전거를 걸어요.","떼기" if row[6]&(1<<j) else "설치",request.bind("option"+token+"/"+str(j)) if can else Callable())
		if not row[5]:
			for j in range(1,4):
				if row[4]!=j: ui.card("바닥",COLORS[j],"가구를 옮기지 않고 바닥 마감을 교체해요.","시공하기",request.bind("floor"+token+"/"+str(j)) if can else Callable())
	ui.card("목록","다른 캠핑카 보기","모든 차체와 실내 배치는 두 사람이 공유해요.","목록으로",select_car.bind(-1))
