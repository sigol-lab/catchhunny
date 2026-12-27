extends RefCounted
## Both contracts run in one World3D and one host clock. Each lot keeps
## its own local origin, tools, chassis and work state. Exactly one body
## per person is visible and collidable. The other copy is a read-only
## position for crossing gates, the shared map and distance checks.
const Roads = preload("res://village/addresses.gd")
const VILLAGE := Roads.M.VILLAGE
const CLOSE_B := 91
var second
var side := [false,false]
var pins := [-1,-1]
var inside := [-1,-1]
var serial := 100000
var spare := PackedByteArray()
var traffic := PackedByteArray()

func opposite(g):
	return g.hub if g.hub else second

func owner(g,p: int):
	var main = g.hub if g.hub else g
	return second if second and side[p] else main

func controls(g,p: int) -> bool:
	return not second or (g==second)==side[p]

func count(g) -> int:
	var a = g.hub if g.hub else g
	return int(a.street()!=null and a.street().ticket>=0)+int(second!=null and second.street()!=null and second.street().ticket>=0)

func busy(g) -> bool:
	return count(g)>0

func live(g) -> Array:
	var a = g.hub if g.hub else g
	var result := []
	for room in [a,second]:
		if room and room.street() and room.street().ticket>=0:
			result.append(room)
	return result

func find_job(g,id: int):
	for room in live(g):
		if room.street().job_id()==id:
			return room
	return null

func selected(g,p: int):
	var all := live(g)
	for room in all:
		if room.street().job_id()==pins[p]:
			return room
	if all:
		return all[0]
	return g.hub if g.hub else g

func following(g,p: int) -> bool:
	return selected(g,p)==g

func select(g,p: int,id: int):
	var target = find_job(g,id)
	if target:
		pins[p] = id
		if g.my==p:
			for room in live(g):
				room.street().goal = Vector3.INF
				room.street().path.last_start = Vector2.INF
			if target.street_plot and target.street().hand[p]<0 and not target.seat[p]:
				target.street().goal = target.street().check_in()+target.street().datum

func reset(g):
	clear(g)
	serial = 100000

func clear(g):
	if second:
		var b = second
		second = null
		if b.street() and b.street().ticket>=0 and g.street():
			b.street().art.belt.activate(-1)
		serial = b.round_id+1
		b.free()
	side = [false,false]
	pins = [-1,-1]
	inside = [-1,-1]
	spare.clear()
	traffic.clear()
	for p in g.players:
		p.show()

func ensure(g):
	if second:
		return second
	if not g.street():
		return null
	var b = load("res://net/session.gd").new()
	b.hub = g
	b.roster = self
	b.rehearsal = true
	b.my = g.my
	b.online = g.online
	b.started = g.started
	b.meshes = g.meshes
	b.mats = g.mats
	b.book = g.book
	b.outfits = g.outfits
	b.shifts = g.shifts
	b.village = g.village
	b.position = -g.street().datum
	g.add_child(b)
	b.create_game(false)
	b.setup_work(true)
	b.configure_work(VILLAGE,g.my==1)
	b.round_id = serial+1
	b.equipment = g.equipment
	second = b
	align(g)
	for pn in 2:
		copy_body(g,b,pn)
	show_crew(g)
	return b

func align(g):
	if not second:
		return
	var root = g.hub if g.hub else g
	var b = second
	if not root.street() or not b.street():
		return
	b.street().bind_street(root.street())
	var origin: Vector3 = b.street().datum-root.street().datum
	if origin==b.position:
		return
	# A kinematic parent jump must not impart its velocity to a sleeping
	# sofa or throw unsecured loads onto the road on the next step.
	var bodies := []
	for node in b.find_children("*","RigidBody3D",true,false):
		if not node.freeze:
			bodies.append([node,node.transform,node.linear_velocity,node.angular_velocity,node.sleeping])
			node.freeze = true
	b.position = origin
	b.force_update_transform()
	b.visit.sync_fleet(b)
	for row in bodies:
		var obj: RigidBody3D = row[0]
		obj.transform = row[1]
		obj.force_update_transform()
		obj.freeze = false
		obj.linear_velocity = row[2]
		obj.angular_velocity = row[3]
		obj.sleeping = row[4]

func copy_body(src,dst,p: int):
	var actor: CharacterBody3D = src.players[p]
	var ghost: CharacterBody3D = dst.players[p]
	ghost.transform = actor.transform.translated(src.global_position-dst.global_position)
	ghost.velocity = actor.velocity
	ghost.force_update_transform()
	dst.impulses[p] = src.impulses[p]
	dst.hit[p] = src.hit[p]
	dst.punch[p] = src.punch[p]
	dst.playtime.gentle[p] = src.playtime.gentle[p]

func show_crew(g):
	if not second:
		return
	for p in 2:
		var use = owner(g,p)
		var ghost = opposite(use)
		ghost.players[p].hide()
		ghost.players[p].collision_layer = 0
		use.players[p].show()
		use.players[p].collision_layer = 0 if use.seat[p] or use.playtime.passenger(p) or use.playtime.on_date(use,p) or use.street().seated[p]>=0 else 8

func locked(g,p: int) -> bool:
	var s = g.street()
	return g.seat[p] or g.holding_work(p) or s.hand[p]>=0 or s.seated[p]>=0 or s.pushing[p]>=0 or g.playtime.kind[p] or g.pulling.has(true)

func by_plot(g,p: int) -> bool:
	if not g.street_plot:
		return false
	var here: Vector3 = g.players[p].position
	return not g.visit.off_property(g,here,0.31) or (g.street().at_lot(here) or here.distance_to(g.street().check_in())<4.5)

func nearest_car(g,p: int):
	var r = g.street().nearest_rig(p)
	var inside = g.site.nearest_rig(p) if g.street_plot and g.field_job() else null
	if g.street_plot and (g.moving_job() or g.job in [0,4,8]) and g.near_truck(p):
		inside = g.truck
	if not inside:
		return r
	if not r:
		return inside
	var pos: Vector3 = g.players[p].position
	return r if r.position.distance_squared_to(pos)<inside.position.distance_squared_to(pos) else inside

func choose(g,p: int,key: String) -> bool:
	var b = second
	if locked(b,p):
		return true
	if locked(g,p):
		return false
	var s = b.street()
	if key=="ride" or key=="dash":
		var rig = nearest_car(b,p)
		var car = nearest_car(g,p)
		if rig or car:
			return rig!=null and (not car or rig.position.distance_to(b.players[p].position)<car.position.distance_to(g.players[p].position))
	if s.ticket>=0 and s.close_to_counter(p):
		return true
	if key in ["grab","recover",""]:
		var j: int = s.nearest(p)
		if j>=0:
			var a = g.street()
			var k: int = a.nearest(p)
			return k<0 or s.distance(s.here(p),s.goods[j].position)<a.distance(a.here(p),a.goods[k].position)
	if by_plot(b,p):
		return true
	if by_plot(g,p):
		return false
	return false

func switch_to(g,p: int,use_b: bool):
	if side[p]==use_b:
		return
	var from = owner(g,p)
	side[p] = use_b
	var to = owner(g,p)
	copy_body(from,to,p)
	to.last_pose[p] = Vector3.INF
	to.players[p].collision_layer = 8
	from.players[p].collision_layer = 0
	show_crew(g)

func before_step(g):
	if not second:
		return
	var b = second
	b.my = g.my
	b.started = g.started
	b.online = g.online
	b.equipment = g.equipment
	b.motion = g.motion.duplicate()
	b.acting = g.acting.duplicate()
	b.sprinting = g.sprinting.duplicate()
	for p in 2:
		if not side[p]:
			copy_body(g,b,p)
		switch_to(g,p,choose(g,p,""))
		var unit = owner(g,p)
		var here: int = unit.job if unit.street_plot and not unit.on_road(p) else -1
		if here>=0 and here!=inside[p]:
			pins[p] = here
		inside[p] = here
		if side[p]:
			g.acting[p] = false
		else:
			b.acting[p] = false

func after_step(g,dt: float):
	if not second:
		return
	var b = second
	for p in 2:
		if not side[p]:
			copy_body(g,b,p)
	b.step_world(dt)
	for p in 2:
		if side[p]:
			copy_body(b,g,p)
	show_crew(g)

func command(g,p: int,key: String) -> bool:
	if key.begins_with("take/"):
		var text := key.trim_prefix("take/")
		if text.length()<=3 and text.is_valid_int():
			take(g,p,int(text))
		return true
	if key.begins_with("track/"):
		var text := key.trim_prefix("track/")
		if text.length()<=2 and text.is_valid_int():
			select(g,p,int(text))
		return true
	if not second:
		return false
	var dashboard: bool = key.begins_with("dash/")
	if key in ["grab","ride","strap","punch","pull","jump","recover","gentle"] or dashboard or key.begins_with("pose/"):
		if not side[p]:
			copy_body(g,second,p)
		switch_to(g,p,choose(g,p,"dash" if dashboard else key))
		if side[p]:
			second.decide(p,key)
			copy_body(second,g,p)
			return true
	if side[p] and (key.begins_with("garage/") or key.begins_with("town/") or key.begins_with("play/")) and (not second.on_road(p) or locked(second,p)):
		return true
	return false

func take(g,p: int,choice: int):
	if not g.online or g.my!=0 or not g.street() or choice<0 or choice>=100+Roads.M.TITLE.size():
		return
	var id := choice%100
	if not Roads.M.available(id,g.life.edition):
		g.village.offer(p,"새 의뢰를 저장하려면 마을 서버 업데이트가 필요해요.")
		return
	if not Roads.LOTS.has(id) or (choice>=100 and not g.shifts.cards.has(id)):
		return
	if not g.in_village(p) or g.street().nearby_resident(p)!=g.Residents.resident(id) or locked(owner(g,p),p):
		return
	if find_job(g,id):
		select(g,p,id)
		g.village.offer(p,"이미 맡은 의뢰예요  ·  길을 표시했어요",true)
		return
	if count(g)>=2:
		g.village.offer(p,"진행 중인 두 의뢰 중 하나를 마치거나 닫아 주세요")
		return
	var unit = g if g.street().ticket<0 else ensure(g)
	if not unit:
		return
	g.votes = [-1,-1]
	pins[p] = id
	unit.street().assign(choice)
	g.book.begin(id)
	for pn in 2:
		if not find_job(g,pins[pn]):
			pins[pn] = id

func close_job(g):
	if not g.street() or g.street().ticket<0:
		return
	if g.job==VILLAGE:
		var why: String = g.site.cancel_reason()
		if why:
			for pn in 2:
				g.village.offer(pn,why)
		else:
			g.site.end_trip()
	elif not g.visit.gate_ready(g):
		g.visit.mark_exit(g)
		for pn in 2:
			g.village.offer(pn,g.visit.exit_hint(g))
	else:
		g.shifts.agree(g,VILLAGE)

# F and T retain their existing budgets. B carries a second full work
# frame plus two ownership flags and map pins. S is its independent street
# snapshot. The relay discards old datagrams per kind rather than globally.
# The sentinel -1 also occupies a code. Job 63 is the first one that
# would carry into the other player's pin with the old six-bit field.
const PIN_BITS := 7
const PIN_MASK := (1<<PIN_BITS)-1
const MAX_HEADER := 1<<(2+2*PIN_BITS)

static func pin_pack(flags: Array,ids: Array) -> int:
	return int(flags[0])+(int(flags[1])<<1)+((ids[0]+1)<<2)+((ids[1]+1)<<(2+PIN_BITS))

static func pin_read(bits: int,p: int) -> int:
	return ((bits>>(2+p*PIN_BITS))&PIN_MASK)-1

func packet() -> PackedByteArray:
	var frame := PackedByteArray()
	frame.resize(4)
	var header: int = pin_pack(side,pins)
	frame.encode_u32(0,header)
	frame.append_array(second.encode_state())
	return frame

func transmit(g):
	if not second or not g.online or g.my!=0:
		return
	g.link.send("B",packet())
	if second.parked_town:
		g.link.send("S",second.visit.live_packet(second))

func receive(g,kind: String,data: PackedByteArray):
	if kind=="S":
		if data.size()==860:
			traffic = data
	elif data.size()>=224 and data.size()<=1076 and data.size()%4==0:
		spare = data
	flush(g)

func flush(g):
	if not g.street():
		return
	if not spare.is_empty():
		var frame := spare
		spare = PackedByteArray()
		var bits := frame.decode_u32(0)
		var n := frame.decode_float(4+47*4)
		var job := frame.decode_float(4+46*4)
		if bits>=MAX_HEADER or not is_finite(n) or n!=int(n) or n<serial or n>999999 or not is_finite(job) or job!=int(job) or (int(job)!=VILLAGE and not Roads.LOTS.has(int(job))):
			return
		for pn in 2:
			var id := pin_read(bits,pn)
			if id!=-1 and not Roads.LOTS.has(id): return
		var b = ensure(g)
		if not b or n<b.round_id:
			return
		b.online = g.online
		b.motion[1] = g.motion[1]
		b.acting[1] = g.acting[1]
		b.sprinting[1] = g.sprinting[1]
		if not b.receive_state(frame.slice(4)): return
		if b.target.is_empty() or b.job!=int(job) or b.round_id!=int(n):
			return
		var old: int = pins[g.my]
		for p in 2:
			side[p] = bool(bits&(1<<p))
			pins[p] = pin_read(bits,p)
		if old!=pins[g.my]:
			select(g,g.my,pins[g.my])
		show_crew(g)
	if second and not traffic.is_empty():
		second.visit.receive_packet(second,traffic)
		traffic = PackedByteArray()

func pause(on: bool):
	if not second:
		return
	var b = second
	b.online = not on
	b.speed = 0.0
	b.motion = [Vector2.ZERO,Vector2.ZERO]
	b.acting = [false,false]
	b.sprinting = [false,false]
	b.sofa.freeze = on or b.belted or b.finished or b.job!=b.Job.MOVE
	b.physics_pause(on)
	if b.job==b.Job.CLEAN:
		for j in b.items.size():
			b.items[j].freeze = on or b.disposed[j] or j in b.held

func animate(g,dt: float):
	if not second:
		return
	var b = second
	b.my = g.my
	b.online = g.online
	if g.my==1 and not g.solo:
		b.view.render(b,dt)
	b.animate(dt)
	b.move_visuals(g.my)
	show_crew(g)
	for p in 2:
		var src = owner(g,p)
		copy_body(src,opposite(src),p)
