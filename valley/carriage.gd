extends "res://valley/star.gd"
const Art = preload("res://valley/saloon.gd")
const Floor = preload("res://valley/rolling_floor.gd")
const Feed = preload("res://valley/deck_feed.gd")
const Planner = preload("res://valley/floor_plan.gd")
const BLANK := {"v":0,"kind":1,"name":"바람 한 칸","rows":[],"at":0,"bag":-1}
const K := 55
const BAG := ["여행 가방",Vector3(.854,.576,.448),14.,0]
var deck
var cabin
var feed = Feed.new()
var seats := [-1,-1]
var window := [false,false]
var tickets := [0,0]
var retained := {}
var rebuild := false
var sequence := 0
var received := -1
var interval := .0
var previous := []
var baggage := -1
var last_stop := -1
var spirit: Node3D
var live_art := ""
var viewer := -1
var editing := 0
var recent := [-1.,-1.]

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=BLANK.size() or not d.has_all(BLANK.keys()): return false
	if not number(d.v,1,2147483647) or not number(d.kind,0,2) or not number(d.at,0,1) or not number(d.bag,-1,2) or not safe_name(d.name,10): return false
	return rows_ok(d.rows,16,Art.LIMIT) and Art.allowed(d.rows)

func sheet() -> Dictionary:
	var d := record()
	return d if d else BLANK

func service() -> bool:
	return available() and roads() and game.life.rail.workable() and game.life.rail.ready()

func active() -> bool: return service() and is_instance_valid(deck) and cabin!=null and deck.is_inside_tree()
func sitting(p: int) -> bool: return seats[p]>=0 and active()
func driving(p: int) -> bool: return seats[p]==2 and active()
func pilot() -> int: return seats.find(2)
func bag() -> RigidBody3D: return game.life.haul.body(K)
func definition(slot: int,k: int) -> Array: return BAG if slot==K and k==0 else []

func dress(n: Node3D,_k: int,_look: int):
	game.box(n,Vector3.ZERO,BAG[1],"ab6146",.093)
	for d in [-1.,1.]:
		game.box(n,Vector3(.291*d,0,0),Vector3(.062,.589,.462),"553e36",.021)
		game.box(n,Vector3(.291*d,.061,.229),Vector3(.092,.112,.033),Art.R.BRASS,.014)
		game.box(n,Vector3(.096*d,.306,0),Vector3(.034,.078,.065),Art.R.NIGHT)
	game.box(n,Vector3(.0,.353,.0),Vector3(.214,.038,.067),Art.R.BRASS)

func begin():
	super.begin()
	feed.clear()
	seats = [-1,-1]
	window = [false,false]
	tickets = [0,0]
	recent = [-1.,-1.]
	received = -1
	sequence = 0
	interval = 0.
	previous.clear()
	retained.clear()
	net_state.clear()
	reset_art()

func reset_art():
	deck = null
	cabin = null
	spirit = null
	live_art = ""
	baggage = -1
	last_stop = -1
	rebuild = true
	observed = -1

func mount(s):
	super.mount(s)
	reset_art()
	if authority():
		feed.clear()
		seats.fill(-1)
		window.fill(false)
		recent.fill(-1.)
	if service(): attach()

func stop():
	reset_art()
	feed.clear()
	seats.fill(-1)
	super.stop()

func resume():
	super.resume()
	if not service(): return
	if authority():
		feed.clear()
		seats.fill(-1)
		window.fill(false)
	if not active(): attach()
	else:
		if authority(): game.life.rail.reset(int(sheet().at))
		deck.jump(pose())
		sync()
		apply_net(true)

func pose() -> Transform3D:
	var r = game.life.rail
	return r.path.coach(r.meters)

func attach():
	var r = game.life.rail
	if authority() and not r.running:
		r.reset(int(sheet().at))
		r.publish()
	deck = Floor.new()
	if not authority(): deck.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	deck.install(area,pose(),Art.SIZE)
	deck.name = "CarriageFloor"
	cabin = Art.new()
	cabin.install(game,deck)
	sync()
	apply_net(true)

func sync():
	var d := sheet()
	observed = rev()
	last_stop = int(d.at)
	if rebuild:
		cabin.plan(game,deck,d.rows)
		rebuild = false
	elif retained.get("rows",[])!=d.rows:
		cabin.plan(game,deck,d.rows)
	retained = d.duplicate(true)
	refresh()
	if not authority(): return
	var h = game.life.haul
	baggage = int(d.bag)
	if baggage>=0 and not bag():
		var b = h.make(K,0,0,bag_start())
		if b and baggage==2 and not h.aboard(63): h.latch(K,63)
		h.publish()
	if baggage<0 and bag() and not h.pinned(K): h.erase(K)

func refresh():
	var r = game.life.rail
	if near(game.my,r.loc(),146. if is_instance_valid(cabin.shell) else 128.):
		var c := str(sheet().kind)+str(sheet().name)
		if c!=live_art or not is_instance_valid(cabin.shell):
			cabin.exterior(game,deck,int(sheet().kind),sheet().name)
			live_art = c
			spirit = null
		if not is_instance_valid(spirit):
			spirit = visitor(cabin.shell,Vector3(-1.074,.036,4.751),"기관사 다솜","cat",2,false)
			spirit.rotation.y = .0
	elif is_instance_valid(cabin.shell):
		remove(cabin.shell)
		cabin.shell = null
		spirit = null

func local_pos(p: int) -> Vector3:
	return deck.to_local(game.current(p).players[p].global_position)

func aboard(p: int) -> bool:
	if not active(): return false
	var u = game.current(p)
	return u.on_road(p) and not u.seat[p] and (sitting(p) or deck.contains(u.players[p].global_position,.02,2.61))

func on_train(p: int) -> bool: return aboard(p) and not game.life.rail.trial
func stopped() -> bool: return active() and not game.life.rail.running

func empty() -> bool:
	if not active(): return true
	if pilot()>=0 or seats!=[-1,-1] or game.life.haul.aboard(63): return false
	if not feed.frame(game,deck).is_empty(): return false
	return true

func near_car(p: int) -> bool:
	if not active() or not game.current(p).on_road(p) or game.current(p).seat[p]: return false
	if aboard(p): return true
	var r = game.life.rail
	return not r.running and (r.ticket_office(p)==r.dock or r.beside_bell(p)==r.dock or deck.to_local(game.current(p).players[p].global_position).abs().length()<4.02)

func can_edit(p: int) -> bool:
	return stopped() and near_car(p) and not sitting(p) and vacant(p)

func bag_start() -> Vector3:
	var r = game.life.rail
	var i := int(sheet().bag)
	if i==2: return deck.transform*(Art.STOW+Vector3.UP*.62)
	return r.path.place(maxi(0,i),Vector3(-3.751,1.291,-5.22))

func strap(k: int) -> bool:
	if not active(): return false
	var h = game.life.haul
	if not h.body(k) or h.aboard(63) or h.units[k].rig>=0 or k in [52,53]: return false
	var b: RigidBody3D = h.body(k)
	var size: Vector3 = h.units[k].size
	var bulk: bool = sheet().kind==2
	if b.mass>(168. if bulk else 87.) or size.x>2.55 or minf(size.x,size.z)>1.26 or size.y>2.2: return false
	var at: Vector3 = deck.to_local(b.global_position)
	return at.y>-.041 and at.y<2.826 and absf(at.x)<1.998 and absf(at.z)<5.42 and at.distance_squared_to(Art.STOW)<(29. if bulk else 14.)

func tie_pos(_k: int) -> Vector3:
	return Art.STOW

func follow(k: int,display:=false):
	if not active(): return
	var row: Dictionary = game.life.haul.units[k]
	var floor_pose: Transform3D = deck.presented_pose() if display else deck.global_transform
	var tr: Transform3D = floor_pose.translated_local(Art.STOW+Vector3.UP*(row.size.y*.5+.277))
	if row.size.x>row.size.z and row.size.x>1.22: tr.basis = tr.basis.rotated(tr.basis.y,PI*.5)
	row.b.global_transform = tr

func reconcile_bag():
	if not authority() or not bag() or baggage<0: return
	var h = game.life.haul
	var now := 2 if h.units[K].rig==63 else int(game.life.rail.dock) if baggage==2 else baggage
	if now==baggage: return
	var d := sheet().duplicate(true)
	d.bag = now
	if save(0,d): baggage = now

func place(p: int,v: Vector3,yaw: float,snap:=false,display:=false):
	var u = game.current(p)
	var a: CharacterBody3D = u.players[p]
	var tr: Transform3D = deck.presented_pose() if display else deck.global_transform
	a.global_position = tr*v
	a.rotation.y = tr.basis.get_euler().y+yaw
	a.velocity = Vector3.ZERO
	u.impulses[p] = Vector3.ZERO
	u.footing[p].reset()
	if snap: a.reset_physics_interpolation()

func fix_seat(p: int,snap:=false,display:=false):
	var index: int = seats[p]
	if index<0: return
	place(p,Art.SEAT[index],.0 if index==2 else -PI*.5,snap,display)

func unseat(p: int,quit:=false):
	if seats[p]<0: return
	var index: int = seats[p]
	seats[p] = -1
	window[p] = false
	tickets[p] += 1
	if index==2:
		var r = game.life.rail
		r.throttle = 1.
		r.brake = false
		if r.running and authority():
			r.publish()
			game.life.broadcast("기관사 다솜이 이어서 운전해요.")
	if not quit:
		place(p,Vector3(.013,.094,3.429 if index==2 else Art.SEAT[index].z),0.)
		# Lower the feet onto the actual deck before releasing the seat.
		# Dropping the last 9 cm under gravity alone let the carriage travel
		# 0.7 m while the rider was still in the air at cruise speed.
		var u = game.current(p)
		var rider: CharacterBody3D = u.players[p]
		var landing := rider.move_and_collide(Vector3.DOWN*.189,false,.001,false,4)
		if landing:
			for k in landing.get_collision_count():
				if landing.get_collider(k)==deck and u.footing[p].contact(rider,landing,k): break
		rider.reset_physics_interpolation()
		recent[p] = game.life.pulse
	interval = 0.

func peer_left(p: int):
	if not active(): return
	unseat(p,true)
	recent[p] = -1.
	if authority(): publish()

func govern():
	if not active() or not authority(): return
	var r = game.life.rail
	var driver := pilot()
	if driver<0:
		r.throttle = 1.
		r.brake = false
		return
	if not game.current(driver).on_road(driver) or game.current(driver).seat[driver] or not near(driver,r.loc(),10.7):
		unseat(driver,true)
		return
	var pad: Vector2 = game.current(driver).motion[driver]
	if pad.y>.24:
		r.throttle = .0
		r.brake = true
	elif pad.y<-.24:
		r.throttle = 1.
		r.brake = false

func gate_safe() -> bool:
	if not active(): return false
	for p in 2:
		if not game.current(p).on_road(p): continue
		var pos := local_pos(p)
		if pos.y>-.69 and pos.y<2.8 and absf(pos.z)<1.714 and absf(pos.x+2.025)<.529: return false
	var h = game.life.haul
	for k in h.units:
		var b: RigidBody3D = h.body(k)
		if not b: continue
		var pos: Vector3 = deck.to_local(b.global_position)
		if pos.y<-.17 or pos.y>2.87 or absf(pos.z)>7.5 or absf(pos.x)>3.72: continue
		if absf(pos.x+2.02)<.153+h.units[k].size.length()*.47 and absf(pos.z)<1.4+h.units[k].size.length()*.41: return false
		if deck.contains(b.global_position,.03,3.) and game.life.rigging.tied(0,200+k): return false
	return true

func launch(p: int) -> bool:
	if not stopped() or not near_car(p): return false
	if not gate_safe():
		say(p,"출입문에 걸친 사람이나 짐, 바깥으로 이어진 줄을 확인해 주세요.")
		return false
	var r = game.life.rail
	if not game.life.journey.embark(p): return false
	if not r.depart(false): return false
	r.brake = false
	r.throttle = 1.
	interval = 0.
	game.life.broadcast(r.station_name(1-r.dock)+" 방면   ·   출발해요.")
	game.sound.spatial("buckle",-14.,deck.global_position)
	return true

func arrived():
	if not active() or not authority(): return
	var r = game.life.rail
	var d := sheet().duplicate(true)
	d.at = r.dock
	if bag() and game.life.haul.units[K].rig==63: d.bag = 2
	if not r.trial:
		game.life.journey.finish()
	elif d.at!=last_stop and save(0,d):
		last_stop = d.at
		baggage = d.bag
	interval = .0
	publish()

func recover(p: int):
	if not authority() or not active() or not game.life.rail.running or game.life.rail.trial: return
	var r = game.life.rail
	if not aboard(p) and r.ticket_office(p)<0: return
	var count := []
	for i in 2:
		if aboard(i): count.append([i,local_pos(i)])
	var h = game.life.haul
	var cases := {}
	for k in h.units:
		var b: RigidBody3D = h.body(k)
		if b and h.units[k].rig<0 and deck.contains(b.global_position,.42,3.92):
			if game.life.rigging.tied(0,200+k): return
			cases[k] = deck.global_transform.affine_inverse()*b.global_transform
	if not gate_safe(): return say(p,"먼저 문 앞을 비워 주세요.")
	if not game.life.journey.cancel(p): return
	r.halt()
	deck.jump(pose())
	for row in count:
		var i := int(row[0])
		if sitting(i): fix_seat(i,true)
		else: place(i,Vector3(0,.146,clampf(row[1].z,-5.34,3.44)),0.,true)
	for k in cases:
		var b = h.body(k)
		if not b: continue # Trip-only mail and plates were removed on cancellation.
		b.global_transform = deck.global_transform*cases[k]
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.reset_physics_interpolation()
	h.follow_decks()
	h.publish()
	publish()

func checkpoint_now():
	if not active() or not authority(): return
	reconcile_bag()

func mover(dt: float):
	var r = game.life.rail
	var h = game.life.haul
	for p in 2:
		if sitting(p):
			if not game.current(p).on_road(p) or game.current(p).seat[p] or (where(p)-deck.position).length_squared()>196.:
				unseat(p,true)
			else: fix_seat(p)
			continue
		if not r.running or r.trial or not game.current(p).on_road(p) or game.current(p).seat[p]:
			recent[p] = -1.
			continue
		var v := local_pos(p)
		if deck.contains(game.current(p).players[p].global_position,-.11,2.82):
			recent[p] = game.life.pulse
		elif recent[p]>.0 and game.life.pulse-recent[p]<.52 and v.length_squared()<108.:
			# A missed floor contact during a hard brake cannot eject a
			# walker through the scenery or detach another player.
			place(p,Vector3(.0,.18,clampf(v.z,-5.62,3.15)),.0,true)
			recent[p] = -1.
	for k in h.units:
		var b: RigidBody3D = h.body(k)
		if not b: continue
		if h.units[k].rig==63:
			follow(k)
		elif not h.pinned(k) and not b.freeze and deck.contains(b.global_position,.074,2.45):
			deck.slide_cargo(b,dt,.871)
	reconcile_bag()

func pack() -> Dictionary:
	if not active(): return {}
	return {"n":sequence,"v":rev(),"s":[seats[0],seats[1],tickets[0],tickets[1],int(window[0]),int(window[1]),roundi(cabin.cup_at.x*1000),roundi(cabin.cup_at.y*1000),int(cabin.wet0),roundi(cabin.roll.x*1000),roundi(cabin.roll.y*1000)],"items":cabin.offsets(),"board":feed.frame(game,deck)}

func read(d: Dictionary):
	if authority() or not number(d.get("n"),received+1,2147483647) or not number(d.get("v"),0,2147483647): return
	if not row_ok(d.get("s"),[[-1,2],[-1,2],[0,2147483647],[0,2147483647],[0,1],[0,1],[-300,300],[-350,350],[0,1],[-590,590],[-590,590]]): return
	if d.s[0]==d.s[1] and d.s[0]>=0: return
	if not rows_ok(d.get("items"),16,[[0,15],[-187,187],[-585,585]],0) or not Feed.valid(d.get("board")): return
	received = int(d.n)
	for p in 2:
		seats[p] = int(d.s[p])
		tickets[p] = int(d.s[p+2])
		window[p] = bool(d.s[p+4])
	feed.read(d.board)
	net_state = d
	apply_net(false)
	after_render()

var net_state := {}
func apply_net(snap: bool):
	if authority() or not active() or net_state.is_empty(): return
	var d := net_state
	cabin.cup_at = Vector2(d.s[6],d.s[7])*.001
	cabin.wet0 = bool(d.s[8])
	cabin.target_roll = Vector2(d.s[9],d.s[10])*.001
	if snap: cabin.roll = cabin.target_roll
	if d.v!=rev(): return
	for a in d["items"]:
		if a[0]>=cabin.edits: continue
		var s: Dictionary = cabin.motion.bodies[int(a[0])]
		s.to = Vector2(a[1],a[2])*.01
		if snap: s.at = s.to

func publish():
	sequence += 1
	send()

func after_render(display:=false):
	if authority() or not active(): return
	feed.render(game,deck,63,display)
	for p in 2:
		if sitting(p): fix_seat(p,false,display)

func window_pose(p: int,cam) -> bool:
	if not sitting(p): return false
	if game.life.journey.prints.camera(self,p,cam): return true
	if not window[p]: return false
	var at: Vector3 = Art.SEAT[seats[p]]
	var dir := Vector3.BACK if driving(p) else Vector3.LEFT
	var tr: Transform3D = deck.presented_pose()
	var eye: Vector3 = tr*(at+Vector3.UP*1.537+dir*(.574 if driving(p) else .619))
	var axis: Vector3 = tr.basis*dir
	cam.global_position = eye
	cam.look_at(eye+axis*21.-Vector3.UP*2.482,tr.basis.y)
	cam.focus = eye+axis*4.5
	cam.fresh = true
	return true

func advance(dt: float):
	if not service(): return
	if not active(): attach()
	var r = game.life.rail
	if observed!=rev():
		sync()
		apply_net(true)
	wake -= dt
	if wake<=0. or viewer!=game.my:
		viewer = game.my
		wake = .231 if r.running else .448
		refresh()
	if not is_instance_valid(cabin.shell) and not r.running and seats==[-1,-1] and not bag() and not game.life.haul.aboard(63) and not feed.targets and not aboard(1-game.my): return
	deck.shift(pose(),dt)
	if authority():
		mover(dt)
	else:
		feed.smooth(dt)
		after_render()
	cabin.physics(dt,deck,authority(),r.running)
	if is_instance_valid(spirit): spirit.visible = pilot()<0
	var cutting: bool = aboard(game.my) and not game.life.journey.prints.matching(self,game.my)
	cabin.animate(r,dt,cutting,deck.to_local(game.cam.global_position))
	if authority():
		interval -= dt
		if interval<=0.:
			interval = .092 if r.running else .163
			var d := pack()
			var check := [d.v,d.s,d["items"],d.board]
			if previous!=check:
				previous = check
				publish()

func nearest_seat(p: int) -> int:
	if not aboard(p) or sitting(p) or game.life.haul.busy(p): return -1
	var a := local_pos(p)
	var best := -1
	var range0 := 2.268
	for j in 3:
		if j in seats or j==2 and game.life.rail.speed>.032: continue
		var gap := a.distance_to(Art.SEAT[j])
		if gap<range0:
			range0 = gap
			best = j
	return best

func wipe(p: int) -> bool:
	return stopped() and aboard(p) and local_pos(p).distance_squared_to(Art.MUG)<5.49 and (cabin.wet0 or cabin.cup_at.length_squared()>.001)

func local_action(p: int,key: String) -> String:
	if not active(): return ""
	var r = game.life.rail
	if sitting(p):
		if key in ["ride","escape","recover"]: return "free/%d"%tickets[p]
		if key=="strap": return "view/%d"%tickets[p]
		if key=="grab" and not r.running: return "ring/%d"%r.stamp
		if key=="grab" and driving(p): return "brake/%d"%tickets[p]
		return ""
	if key=="ride":
		var i := nearest_seat(p)
		if i>=0: return "sit/%d/%d"%[tickets[p],i]
	if key=="grab":
		if wipe(p): return "wipe/%d"%r.stamp
		if can_edit(p) and aboard(p) and absf(local_pos(p).z)<1.312:
			local_dialog(p,show_tab)
			return "book"
	return ""

func act(p: int,a: PackedStringArray):
	if not authority() or not active() or a.size()<2: return
	var r = game.life.rail
	if a[0] in ["ring","abort","wipe","fetch"]:
		if a[1]!=str(r.stamp): return
		match a[0]:
			"ring": launch(p)
			"abort": recover(p)
			"wipe":
				if wipe(p):
					cabin.clean()
					publish()
			"fetch":
				if r.running or r.ticket_office(p)<0 or r.ticket_office(p)==r.dock or not empty(): return
				if not r.depart(true): return
		return
	if a[0] in ["sit","free","brake","view"]:
		if a[1]!=str(tickets[p]): return
		match a[0]:
			"sit":
				if a.size()!=3 or not whole(a[2],0,2) or not vacant(p) or int(a[2])!=nearest_seat(p): return
				seats[p] = int(a[2])
				tickets[p] += 1
				fix_seat(p,true)
			"free":
				if not sitting(p): return
				unseat(p)
			"view":
				if not sitting(p): return
				window[p] = not window[p]
				tickets[p] += 1
			"brake":
				if not r.running or not driving(p): return
				r.brake = not r.brake
				r.throttle = 0. if r.brake else 1.
				tickets[p] += 1
				r.publish()
		interval = 0.
		publish()
		return
	if a[1]!=str(rev()) or not can_edit(p): return
	var d := sheet().duplicate(true)
	match a[0]:
		"mode":
			if a.size()!=3 or not whole(a[2],0,2) or d.kind==int(a[2]) or game.life.haul.aboard(63): return
			d.kind = int(a[2])
		"name":
			if a.size()!=3 or not decoded(a[2],10): return
			d.name = decoded(a[2],10)
		"plan":
			if a.size() not in [3,8] or not whole(a[2],-1,15): return
			for value in a.slice(3):
				if not whole(value,-585,585): return
			var row := []
			for i in range(3,a.size()): row.append(int(a[i]))
			if not edit(d,int(a[2]),row): return
			if row and occupied(row): return say(p,"그 자리에 사람이 있거나 짐이 놓여 있어요.")
		"case":
			if d.bag<0: d.bag = r.dock
			elif bag() and not shipped(K) and flat(bag().position).distance_to(r.loc())<8.: d.bag = -1
			else: return
		_: return
	if save(p,d): sync()

func occupied(row: Array) -> bool:
	var v := Vector2(row[1],row[2])*.01
	var half := Art.radius(row)*.01
	for p in 2:
		if not aboard(p): continue
		var d := (flat(local_pos(p))-v).abs()-half
		if d.x<.397 and d.y<.397: return true
	var h = game.life.haul
	for k in h.units:
		var b = h.body(k)
		if not b or not deck.contains(b.global_position,.0,2.1): continue
		var d := (flat(deck.to_local(b.global_position))-v).abs()-half
		if d.x<h.units[k].size.x*.5 and d.y<h.units[k].size.z*.5: return true
	return false

func plan_data(_i: int) -> Array:
	if not can_edit(game.my): return []
	return [sheet().name+"   ·   "+Art.MODES[int(sheet().kind)],Art.CATALOG,Art.SPAN,sheet().rows]

func allow_loose(_i: int) -> bool: return true
func plan_overlay(ui): Art.shade(ui)
func edit(d: Dictionary,j: int,row: Array) -> bool:
	if j< -1 or j>=d.rows.size(): return false
	if not row:
		if j<0: return false
		d.rows.remove_at(j)
	elif not row_ok(row,Art.LIMIT): return false
	elif j<0: d.rows.append(row)
	else: d.rows[j] = row
	return d.rows.size()<=16 and Art.allowed(d.rows)

func legal_plan(_i: int,j: int,row: Array) -> bool:
	return can_edit(game.my) and edit(sheet().duplicate(true),j,row)

func write_plan(_i: int,v: int,j: int,row: Array):
	request("plan/%d/%d"%[v,j]+("/"+"/".join(PackedStringArray(row)) if row else ""))

func show_plan():
	if can_edit(game.my): Planner.new().start(game.life.journal,self,0)

func name_edit():
	editing = rev()
	game.life.journal.begin_text("객차에 달 간판","10자까지 적어 주세요.",sheet().name,10,save_label)
func save_label(v: String) -> String:
	if not safe_name(v,10): return "간판에 쓸 이름을 확인해 주세요."
	request("name/%d/"%editing+encoding(v))
	return ""

func cue(p: int) -> String:
	if not active(): return ""
	if sitting(p):
		var text := "F  일어나기   ·   Q  시점"
		if stopped(): return text+"   ·   좌클릭  출발 종"
		if driving(p): return text+"   ·   W/S  가속·정지    좌클릭  제동"
		return text
	if wipe(p): return "좌클릭   ·   찻잔 정리"
	var j := nearest_seat(p)
	if j==2: return "F  기관실 운전대"
	if j>=0: return "F  창가에 앉기"
	if stopped() and aboard(p): return "N  객차 꾸미기"
	return ""

func cards(ui):
	if hint_off(ui): return
	if not active():
		ui.describe(title,"바람골 철도를 복구하면 객차를 한 칸 빌릴 수 있어요.","창가 자리 두 곳과 짐받이는 기본으로 딸려와요.")
		ui.card("수첩","바람골 복구반","승강장과 분기기, 건널목 상태를 살펴봐요.","복구반",game.life.rail.show_tab)
		return
	var r = game.life.rail
	var p: int = game.my
	var d := sheet()
	ui.describe(d.name,Art.MODES[int(d.kind)]+"   ·   "+("기관사 다솜이 운전해요." if pilot()<0 else ["따치","뭉치"][pilot()]+"의 운전 차례예요."),"출입문을 비워 두세요. 내릴 때는 정차한 뒤, 창가 자리는 F로 앉거나 일어날 수 있어요.")
	route_card(ui,"객차",r.station_name(r.dock if not r.running else 1-r.dock),("달리는 중   ·   %d m 남음"%roundi(absf(r.home_m(1-r.dock)-r.meters))) if r.running else "승강장 쪽 문이 열려 있어요.",r.loc())
	if r.running:
		if not r.trial and (aboard(p) or r.ticket_office(p)>=0):
			ui.card("복귀","직전 역으로 돌아가기","기차 안의 사람과 짐이 함께 돌아가요. 보상은 없어요.","돌아가기",perform.bind("abort/%d"%r.stamp))
		return
	if not near_car(p):
		if r.ticket_office(p)>=0: ui.card("호출","빈 객차를 이쪽으로","객차가 비어 있으면 이 역까지 시운전해요.","불러오기",perform.bind("fetch/"+str(r.stamp)))
		return
	ui.card("승차","출발 종","기관사를 맡거나 창가에서 나란히 쉬어요.","출발",perform.bind("ring/"+str(r.stamp)))
	ui.card("여행","별빛 완행열차","기념 승차권, 노선 선택과 역 이름","여행 수첩",game.life.journey.show_tab)
	if not can_edit(p): return
	ui.card("간판","객차 이름","운행 중에도 객차 양쪽에서 볼 수 있어요.","이름 짓기",name_edit)
	ui.card("설계","가구 배치   %d / 16"%d.rows.size(),"그늘진 칸은 통로와 기본 설비예요. 고정하면 미끄러지지 않아요.","배치",show_plan)
	for i in 3:
		ui.card("용도",Art.MODES[i],["간식을 건네기 좋은 따뜻한 객차","탁 트인 창과 푸른 지붕","짐받이 168 kg, 넓은 고정 범위"][i],"변경" if d.kind!=i else "사용 중",perform.bind("mode/%d/%d"%[rev(),i],false) if d.kind!=i else Callable())
	if d.bag<0: ui.card("여행","가방 한 점","승강장에 꺼내 두 사람이 나눠 실을 수 있어요.","꺼내기",perform.bind("case/"+str(rev())))
	elif bag():
		route_card(ui,"가방","우리의 여행 가방","짐받이 근처에서 Q로 고정해요.",flat(bag().position))
		if not shipped(K): ui.card("수납","여행 가방 정리","손을 놓고 열차 곁에서 정리할 수 있어요.","넣기",perform.bind("case/"+str(rev())))
