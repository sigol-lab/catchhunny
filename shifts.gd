extends RefCounted
# One in-progress visit per main contract. Only the host writes the farm.
# A shift uses the same primitive numeric representation as a guest snapshot.
const JOBS := preload("res://jobs/manifest.gd").SITES
const RESUME := 100
const VERSION := 1
const PERIOD := 20.0
const MAX_UNITS := 16384 # coverage grids can exceed a thousand cells
var cards := {}
var clock := 0.0
var problem := false

func read_frame(book, id: int) -> PackedByteArray:
	var empty := PackedByteArray()
	var store = book.data.get("shifts",{})
	if id not in JOBS or not store is Dictionary:
		return empty
	var row = store.get(str(id))
	if not row is Dictionary or row.get("format")!=VERSION:
		return empty
	var raw = row.get("frame")
	if not raw is String or raw.length()<440 or raw.length()>2160 or raw.length()%8 or not raw.is_valid_hex_number():
		return empty
	if raw.sha256_text()!=row.get("check"):
		return empty
	var packet: PackedByteArray = raw.hex_decode()
	if packet.decode_float(46*4)!=id or packet.decode_float(34*4)!=0:
		return empty
	return packet

func refresh(g) -> void:
	cards.clear()
	for id in JOBS:
		var packet := read_frame(g.book,id)
		if packet.is_empty():
			continue
		var completed := packet.decode_float(52*4)
		var elapsed := packet.decode_float(54*4)
		if is_finite(completed) and completed>=0 and completed<=MAX_UNITS and is_finite(elapsed) and elapsed>=0 and elapsed<1000000:
			cards[id] = [int(completed),int(elapsed)]
	if g.started and g.online and g.my==0:
		g.link.send("W",JSON.stringify({"type":"shifts","cards":cards}).to_utf8_buffer())

func receive(data: Dictionary) -> void:
	if not data.get("cards") is Dictionary:
		return
	var incoming := {}
	for id in JOBS:
		var stats = data.cards.get(str(id))
		if stats is Array and stats.size()==2 and stats[0] is float and stats[1] is float:
			if stats[0]>=0 and stats[0]<=MAX_UNITS and stats[1]>=0 and stats[1]<1000000:
				incoming[id] = [int(stats[0]),int(stats[1])]
	cards = incoming

func advance(g,dt: float) -> void:
	if not g.started or g.my!=0 or g.finished or g.job not in JOBS:
		return
	clock += dt
	if clock>=PERIOD:
		save_current(g)

func save_current(g) -> bool:
	clock = 0
	if not g.started or g.my!=0 or g.finished or g.job not in JOBS or g.elapsed<0.02:
		return true
	var raw: String = g.encode_state().hex_encode()
	var next: Dictionary = g.book.data.duplicate(true)
	if not next.get("shifts") is Dictionary:
		next.shifts = {}
	next.shifts[str(g.job)] = {"format":VERSION,"frame":raw,"check":raw.sha256_text()}
	problem = not g.book.save(next)
	return not problem

func agree(g, choice: int) -> void:
	var resume := choice>=RESUME
	var id := choice-RESUME if resume else choice
	var frame := read_frame(g.book,id) if resume else PackedByteArray()
	if resume and (frame.is_empty() or id==g.job):
		g.votes = [-1,-1]
		refresh(g)
		return
	if id!=g.job and not save_current(g):
		g.votes = [-1,-1]
		return
	# Remove a replaced shift only after both players explicitly choose fresh.
	if not resume and id in JOBS and g.book.data.get("shifts") is Dictionary and g.book.data.shifts.has(str(id)):
		var next: Dictionary = g.book.data.duplicate(true)
		next.shifts.erase(str(id))
		problem = not g.book.save(next)
		if problem:
			g.votes = [-1,-1]
			return
	clock = 0
	g.round_id += 1
	if resume:
		frame.encode_float(47*4,g.round_id)
		g.target.clear()
		g.receive_state(frame)
		if g.target.is_empty() or g.job!=id:
			problem = true
			g.votes = [-1,-1]
			return
		activate(g)
	else:
		g.configure_work(id,false)
	refresh(g)

func activate(g) -> void:
	# A restored room starts stationary. Keep grips, straps, seats and the
	# surface of each object, without replaying stale input across sessions.
	g.guest_view = false
	g.target.clear()
	g.votes = [-1,-1]
	g.speed = 0.0
	g.horn = 0.0
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	for pn in 2:
		if g.playtime.passenger(pn):
			g.playtime.finish(g,pn)
	g.playtime.reset()
	g.hit = [0.0,0.0]
	g.punch = [0.0,0.0]
	g.pulling = [false,false]
	g.save_error = false
	for p in 2:
		g.players[p].collision_layer = 0 if g.seat[p] else 8
	if g.site:
		g.site.resume()
		return
	if g.moving_job():
		g.last_truck_z = g.truck.position.z
		g.work_done = g.bay.count(g.DONE)
		g.truck_rock = 0
		for p in 2:
			var i: int = g.grabbing[p]
			if i>=0:
				g.players[p].add_collision_exception_with(g.loads[i])
				g.held_exceptions[p] = i
	elif g.job==g.Job.BIG_CLEAN:
		g.work_done = g.binned+g.swept
		for j in g.SCRAPS:
			g.litter[j].collision_layer = 0 if g.gone[j] or g.held.has(j) else 16
	elif g.job==g.Job.BIG_WASH:
		g.work_done = g.fleet_index*g.spots.size()
		for spot in g.spots:
			g.work_done += int(spot.value>=3.0)
	var items: Array = g.loads if g.moving_job() else g.litter if g.job==g.Job.BIG_CLEAN else []
	for b in items:
		b.force_update_transform()
	g.physics_pause(false)
	for b in items:
		if not b.freeze:
			b.sleeping = false
