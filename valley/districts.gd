extends "res://valley/chapter.gd"
## Lower layer of the town chapter. Shells stay solid while loaded scenery
## and animated hands can be culled separately. A guest uses the same
## world-space row and the ordinary shared freight channel as the host.
const C = preload("res://valley/commons_plan.gd")
const Art = preload("res://valley/commons_art.gd")
const L = preload("res://village/layout.gd")
const J = preload("res://jobs/manifest.gd")
const V = preload("res://jobs/vehicle_art.gd")
var choices := [-1,-1,-1]
var blocks := [{},{},{}]
var current := -1
var last_observer := -1
var initial := C.blank()
var cache := -1
var version := -1
var repaint := .0
var live_task := -1
var timers := [.0,.0,.0]
var stamp := 0.
var last_service := [-1.,-1.,-1.,-1.,-1.,-1.]
var cull_clock := .0

static func valid(doc) -> bool:
	return C.check(doc)

func book() -> Dictionary:
	var d := record()
	return d if not d.is_empty() else initial

func day() -> int:
	return game.life.diary.day()

func row(k: int) -> Array:
	return book().shops[k]

func picked(n: int) -> bool:
	return choices[n]>=0 and choices[n]<C.INVALID

func pose(n: int) -> Transform3D:
	return C.frame(n,choices[n]) if picked(n) else Transform3D(Basis.IDENTITY,Vector3(1e5,0.,1e5))

func door(k: int) -> Transform3D:
	return pose(C.district(k)).translated_local(C.venue(k))

func go(k: int,spot:=Vector3(0.,.0,6.573)) -> Vector2:
	return flat(door(k)*spot)

func square(n: int,spot:=C.CENTER) -> Vector2:
	return flat(pose(n)*spot)

func open(n: int) -> bool:
	return C.unlocked(book(),n)

func close_to(p: int,at: Vector3,range0: float) -> bool:
	if not roads() or not vacant(p): return false
	var v := where(p)
	return absf(at.y-v.y)<2.63 and flat(v).distance_squared_to(flat(at))<range0*range0

func nearby(k: int,p: int,position0: Vector3,radius: float) -> bool:
	return open(C.district(k)) and close_to(p,door(k)*position0,radius)

func district_at(p: int,around:=22.) -> int:
	if not roads(): return -1
	for n in 3:
		if picked(n) and near(p,square(n,Vector3.ZERO),around): return n
	return -1

func safe_site(n: int,pick: int) -> bool:
	var mid: Vector2 = C.AREAS[n][pick]
	# New plots are tested against permanent streets, user-built lots
	# and roadwork lanes. Never move a previously installed prop.
	for tile in game.village.layout.rows:
		if not tile[L.OUT]: continue
		if L.intersects(mid,C.HALF,0.,L.point(tile),L.extent(tile),L.yaw(tile)): return false
	for box in game.village.index.fixed:
		if L.intersects(mid,C.HALF,0.,box[0],box[1],.0): return false
	for j in 3:
		if j!=n and picked(j) and L.intersects(mid,C.HALF,.0,C.AREAS[j][choices[j]],C.HALF,.0): return false
	return not game.life.routes.reserved(mid,C.HALF,.0) and not game.life.star_reserved(mid,C.HALF,.0)

func reserved(v: Vector2,size: Vector2,ang: float) -> bool:
	if not game or not available() or not game.life.bound: return false
	for n in 3:
		if not picked(n): continue
		if L.intersects(v,size,ang,C.AREAS[n][choices[n]],C.HALF,.0): return true
	return false

func begin():
	reset_land()

func reset_land():
	blocks = [{},{},{}]
	choices.fill(-1)
	cache = -1
	version = -1
	current = -1
	live_task = -1
	stamp = .0
	cull_clock = .0
	repaint = .0
	last_service.fill(-1.)
	timers.fill(.0)

func mount(s):
	super.mount(s)
	reset_land()

func stop():
	super.stop()
	reset_land()

func resume():
	# A parked venue is reused only on the identical layout and street
	# index. Keep its surveyed plots. ready() still invalidates on a new
	# index, newly pinned location or changed restoration record.
	version = -1
	repaint = .0

func site_selection():
	var d := book()
	for n in 3:
		# Only the restoration command pins a location into the save.
		var j: int = d.plots[n]
		if j<0:
			j = C.INVALID
			for i in C.AREAS[n].size():
				if safe_site(n,i):
					j = i
					break
		if j==choices[n] and (not blocks[n].is_empty() or j==C.INVALID): continue
		if not blocks[n].is_empty():
			remove(blocks[n].root)
			blocks[n].clear()
		choices[n] = j
		if not picked(n): continue
		var root = game.group(area)
		root.name = "Commons_"+str(n)
		root.transform = pose(n)
		var hull := Art.new().hull(root,n)
		blocks[n] = {"root":root,"hull":hull,"open":open(n),"decor":null,"rooms":[{},{}],
			"part":null,"sign":null,"revel":{},"flags":[],"unloaded":false}
		hull.lock.collision_layer = 0 if open(n) else 1
	cache = game.village.index.get_instance_id()

func ready():
	var idx = game.village.index
	if not idx: return
	var d := book()
	var moved: bool = cache!=idx.get_instance_id()
	if version!=rev():
		for n in 3:
			if d.plots[n]>=0 and choices[n]!=d.plots[n]: moved = true
	if moved: site_selection()
	if version==rev(): return
	version = rev()
	repaint = .0
	for n in 3:
		var b: Dictionary = blocks[n]
		if b.is_empty(): continue
		var active := open(n)
		b.hull.lock.collision_layer = 0 if active else 1
		if b.open!=active:
			b.open = active
			remove(b.decor)
			b.decor = null
	if authority(): reconcile()

func render_block(n: int,v: Vector2,spent: bool) -> bool:
	var b: Dictionary = blocks[n]
	if b.is_empty(): return spent
	var at := square(n,Vector3.ZERO)
	var dist := v.distance_squared_to(at)
	if dist>C.DISTANT*C.DISTANT:
		if not b.unloaded:
			remove(b.decor)
			b.decor = null
			for room in b.rooms:
				if not room.is_empty(): remove(room.root)
			b.rooms = [{},{}]
			b.unloaded = true
		return spent
	b.unloaded = false
	if not is_instance_valid(b.decor):
		if spent: return true
		# Assemble away from the active 3D world. Only the resulting
		# batches enter the renderer, never the individual pavers.
		b.decor = Node3D.new()
		b.sign = Art.new().street(game,b.decor,n,b.open)
		b.decor.visible = dist<189.*189.
		b.root.add_child(b.decor)
		return true
	b.decor.visible = dist<189.*189.
	if is_instance_valid(b.sign): b.sign.visible = not b.open or v.distance_squared_to(square(n,C.CENTER))>10.927*10.927
	for j in 2:
		var k := n*2+j
		var local := row(k)
		var status := [local[C.FLAGS],local[C.COLOR0],local[C.LICENSE],local[C.ANSWERS],local[C.FAVOUR]]
		var room: Dictionary = b.rooms[j]
		var r := v.distance_squared_to(go(k,Vector3.ZERO))
		if room.is_empty() or status!=room.status:
			if spent: continue
			if not room.is_empty(): remove(room.root)
			var node := Node3D.new()
			node.position = C.venue(k)
			room = Art.new().create(game,node,k,local)
			node.visible = r<192.*192.
			b.root.add_child(node)
			room.root = node
			room.status = status
			b.rooms[j] = room
			spent = true
		room.root.visible = r<192.*192.
		var inside: Vector3 = door(k).affine_inverse()*Vector3(v.x,.0,v.y)
		room.roof.visible = absf(inside.x)>7.613 or inside.z< -7.44 or inside.z>6.493
	return spent

func stream(p: int):
	var v := here(p)
	if not v.is_finite(): v = Vector2(1e5,1e5)
	current = district_at(p,70.)
	var spent := false
	for j in 3:
		var n := (maxi(0,current)+j)%3
		spent = render_block(n,v,spent)
	repaint = .047 if spent else .217

func stop_at(k: int,t: float) -> float:
	return fposmod(t+4.11*k,39.)

func arrives(k: int) -> bool:
	if row(k)[C.LICENSE]==0 or row(k)[C.SELL_DAY]>=day(): return false
	var moment := stop_at(k,game.calendar.seconds)
	return moment>6.25 and moment<31.1

func animate_room(k: int,room: Dictionary,dist: float):
	if not is_instance_valid(room.owner) or not room.root.visible or dist>62.: return
	var t: float = game.calendar.seconds
	var actor = room.owner
	var phase := fposmod(t+1.89*k,21.)
	var across := smoothstep(.0,2.36,phase)-smoothstep(6.8,9.24,phase)
	actor.position = Vector3(1.173-2.671*across,.11,-3.039-.389*sin(across*PI))
	actor.rotation.y = (PI*.5 if phase>5. else -PI*.5)*sin(across*PI)
	actor.walk = sin(across*PI)
	actor.pose(game.life.pulse+.87*k,dist,t*7.78)
	room.special.visible = phase<6.
	var customer = room.customer
	if not is_instance_valid(customer): return
	var since: float = t-last_service[k]
	var just_sold = last_service[k]>=.0 and since>=0. and since<6.313
	var pass0 := stop_at(k,t)
	var buying: bool = row(k)[C.SELL_DAY]!=day()
	var exiting = just_sold or pass0>31.1
	customer.visible = (buying and pass0<37.6) or just_sold
	if not customer.visible: return
	var amount := minf(smoothstep(.0,6.25,pass0),1.-smoothstep(31.1,37.6,pass0))
	if just_sold: amount = 1.-smoothstep(.0,6.312,since)
	customer.position = Vector3(-.131-.263*sin(amount*PI),.139,lerpf(11.628,.077,amount))
	customer.walk = 1. if amount<.998 else .0
	customer.rotation.y = .0 if exiting else PI
	customer.pose(game.life.pulse*.843,dist,t*8.77)
	room.bag.visible = just_sold

func animate_nearby():
	if current<0 or not picked(current): return
	var info: Dictionary = blocks[current]
	if info.is_empty(): return
	var v := here(game.my)
	for j in 2:
		var k := current*2+j
		if not info.rooms[j].is_empty():
			animate_room(k,info.rooms[j],v.distance_to(go(k,Vector3.ZERO)))

func definition(slot: int,model: int) -> Array:
	if model<0 or model>=C.CRATES.size() or (slot-C.FIRST)!=mini(model,2): return []
	return C.CRATES[model].duplicate()

func dress(n: Node3D,k: int,look: int):
	Art.new().supplies(game,n,k,look)

func reconcile():
	var d := book()
	var k: int = d.work[0]
	var h = game.life.haul
	if live_task<0 and k<0: return
	if live_task!=d.work[1]:
		live_task = d.work[1]
		for i in 3: h.erase(C.FIRST+i)
		timers.fill(.0)
	for j in 3:
		var slot := C.FIRST+j
		if k<0 or int(d.shops[k][C.FLAGS])&(8<<j):
			if h.body(slot): h.erase(slot)
			continue
		if h.body(slot): continue
		var model := C.box_model(j,k)
		var p: Array = d.loads[j]
		var at := C.position(p)
		var start := C.original(k,choices[C.district(k)],j)
		if not game.life.bounded(flat(at)): at = start
		h.make(slot,model,k,at,Vector3(0.,p[3]*.001,.0))
		if h.body(slot): h.units[slot].origin = start
	if h.waiting: h.publish()

func secured(slot: int) -> bool:
	return game.life.haul.pinned(slot) or game.life.rigging.tied(0,game.life.haul.LOAD+slot)

func site_check(dt: float):
	var k: int = book().work[0]
	if k<0: return
	var at := door(k)*C.INLET
	var h = game.life.haul
	var mask := 0
	for j in 3:
		var slot := C.FIRST+j
		var b: RigidBody3D = h.body(slot)
		if not b or secured(slot):
			timers[j] = 0.
			continue
		var v := b.position-at
		var half: Vector3 = h.units[slot].size*.5
		var bottom := v.y-absf(b.basis.x.y)*half.x-absf(b.basis.y.y)*half.y-absf(b.basis.z.y)*half.z
		if absf(v.x)>2.212 or absf(v.z)>1.647 or bottom<-.16 or bottom>.371 or b.linear_velocity.length_squared()>.34 or b.angular_velocity.length_squared()>.46:
			timers[j] = .0
			continue
		timers[j] += dt
		if timers[j]>.753: mask |= 8<<j
	if mask:
		var doc := book().duplicate(true)
		doc.shops[k][C.FLAGS] |= mask
		if save(0,doc):
			reconcile()
			game.life.broadcast(C.STORES[k]+"  ·  자재 "+str(C.bits(doc.shops[k][C.FLAGS]>>3))+" / 3")

func snapshot_loads(doc: Dictionary) -> bool:
	if doc.work[0]<0: return false
	var dirty := false
	for j in 3:
		var b = game.life.haul.body(C.FIRST+j)
		if not b or not b.position.is_finite() or not game.life.bounded(flat(b.position)): continue
		var v := C.position(doc.loads[j])
		if b.position.distance_squared_to(v)<.054 and absf(wrapf(b.rotation.y-doc.loads[j][3]*.001,-PI,PI))<.116: continue
		var a := C.pose(b.position,b.rotation.y)
		if not row_ok(a,C.COORDS): continue
		doc.loads[j] = a
		dirty = true
	return dirty

func drive(dt: float):
	ready()
	repaint -= dt
	cull_clock += dt
	if repaint<=0. or last_observer!=game.my:
		last_observer = game.my
		stream(game.my)
	if current>=0 and (cull_clock>.031 or closest(square(current),14.)):
		animate_nearby()
		cull_clock = .0
	if authority() and book().work[0]>=0: site_check(dt)
