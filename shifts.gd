extends RefCounted
# One in-progress visit per main contract. Only the host writes the farm.
# A shift uses the same primitive numeric representation as a guest snapshot.
const JOBS := preload("res://jobs/manifest.gd").SITES
const RESUME := 100
const VERSION := 1
const TRAVEL_VERSION := 1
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
	if g.hub:
		g = g.hub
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

func outbound(g) -> bool:
	return g.job==g.Job.VILLAGE and g.site!=null and g.site.ticket>=0

func tidy(next: Dictionary):
	# An idle village is kept only to locate the partner's car while the
	# other work site is active. It cannot resurrect a cancelled contract.
	var a = next.get("outbound")
	var b = next.get("side",{}).get("outbound") if next.get("side") is Dictionary else null
	var has_a: bool = next.has("visit") or (a is Dictionary and not a.get("idle",false))
	var has_b: bool = next.get("side") is Dictionary and (next.side.has("visit") or (b is Dictionary and not b.get("idle",false)))
	if not has_a and not has_b:
		next.erase("outbound")
		next.erase("side")
	if not next.has("side"):
		next.erase("crew")

func remove_outbound(g) -> bool:
	if not (g.book.data.get("side",{}) if g.hub else g.book.data).has("outbound"):
		return true
	var next: Dictionary = g.book.data.duplicate(true)
	if g.hub:
		next.erase("side")
	else:
		next.erase("outbound")
	tidy(next)
	problem = not g.book.save(next)
	return not problem

func restore_visit(g,row: Dictionary) -> bool:
	# The job and the live street must be from the same commit. Do not
	# restore cash, purchases or layout from a simulation snapshot.
	var work = row.get("work")
	var town = row.get("town")
	if row.get("format")!=TRAVEL_VERSION or not work is String or not town is String:
		return false
	if work.length()<440 or work.length()>2160 or work.length()%8 or town.length()!=g.Field.WIRE_SIZE*8:
		return false
	if not work.is_valid_hex_number() or not town.is_valid_hex_number() or (work+town).sha256_text()!=row.get("check"):
		return false
	var packet: PackedByteArray = work.hex_decode()
	var fields: PackedFloat32Array = town.hex_decode().to_float32_array()
	for value in fields:
		if not is_finite(value) or absf(value)>1000000:
			return false
	var s = g.site
	var id := int(packet.decode_float(46*4))
	var ticket := int(fields[s.manifest_offset-s.FIRST])
	if not s.Roads.LOTS.has(id) or row.get("job")!=id or ticket not in [id,RESUME+id]:
		return false
	if packet.decode_float(34*4)!=0 or not (int(packet.decode_float(44*4))&g.Visit.STREET_BIT):
		return false
	var start: int = s.TRADE_OFFSET-s.FIRST
	var model := int(fields[start])
	var garage: Array = g.book.data.get("garage",s.Fleet.INITIAL)
	if not g.hub and (row.get("layout")!=g.village.layout.rev or garage!=[int(fields[start+3])+65536*int(fields[start+4]),model&31,(model>>5)&31]):
		return false
	s.new_ticket(ticket)
	s.ready_for_work = true
	packet.encode_float(47*4,g.round_id)
	g.target.clear()
	g.receive_state(packet)
	if g.job!=id or not g.street_plot or g.target.is_empty():
		if g.job!=g.Job.VILLAGE:
			g.configure_work(g.Job.VILLAGE,true)
		g.site.new_ticket(-1)
		return false
	g.visit.outside_round = g.round_id
	g.visit.outside = fields
	g.visit.restore_outside(g)
	g.visit.couple(g,false)
	activate(g)
	var who = row.get("collector")
	if who is float or who is int:
		g.collector = clampi(int(who),-1,1)
	s.resume()
	for pn in 2:
		if s.seated[pn]>=0:
			s.stand(pn)
	s.follow_cargo()
	if not g.online:
		g.physics_pause(true)
		g.sofa.freeze = true
	return true

func restore_outbound(g) -> bool:
	if g.my!=0 or g.job!=g.Job.VILLAGE or not g.site:
		return false
	var data: Dictionary = g.book.data
	var ok := restore_slot(g,data)
	if ok:
		g.visit.sync_fleet(g)
	if not data.get("side") is Dictionary:
		return ok
	var b = g.roster.ensure(g)
	if not b or not restore_slot(b,data.side):
		g.roster.clear(g)
		return ok
	if g.street().ticket>=0 and g.street().job_id()==b.street().job_id():
		g.roster.clear(g)
		return ok
	g.roster.align(g)
	b.visit.sync_fleet(b)
	var roles = data.get("crew",0)
	var mask := (int(roles)&3) if roles is float or roles is int else 0
	for p in 2:
		var use: bool = b.seat[p] or b.holding_work(p) or (not g.seat[p] and not g.holding_work(p) and bool(mask&(1<<p)))
		g.roster.side[p] = use
		if not ok or use:
			g.roster.copy_body(b,g,p)
		else:
			g.roster.copy_body(g,b,p)
		g.roster.pins[p] = b.street().job_id() if use else g.street().job_id()
	g.roster.show_crew(g)
	return true

func restore_slot(g,data: Dictionary) -> bool:
	if data.get("visit") is Dictionary and restore_visit(g,data.visit):
		return true
	var row = data.get("outbound")
	if not row is Dictionary or row.get("format")!=TRAVEL_VERSION:
		return false
	var raw = row.get("frame")
	var s = g.site
	if not raw is String or raw.length()!=8*(s.FIRST+s.WIRE_SIZE) or not raw.is_valid_hex_number() or raw.sha256_text()!=row.get("check"):
		return false
	var f: PackedFloat32Array = raw.hex_decode().to_float32_array()
	for v in f:
		if not is_finite(v) or absf(v)>1000000:
			return false
	var ticket := int(f[s.manifest_offset])
	var idle: bool = ticket== -1 and row.get("idle",false)==true and g.book.data.get("side") is Dictionary
	if not idle and (ticket<0 or ticket>=RESUME+s.Roads.M.TITLE.size() or not s.Roads.LOTS.has(ticket%RESUME) or (ticket>=RESUME and read_frame(g.book,ticket%RESUME).is_empty())):
		return false
	if f[46]!=g.Job.VILLAGE or f[34]!=0 or int(f[44])&g.Visit.STREET_BIT:
		return false
	for i in range(0,28,7):
		if not is_equal_approx(Quaternion(f[i+3],f[i+4],f[i+5],f[i+6]).length_squared(),1.0):
			return false
	if not g.hub:
		var fleet: Array = g.book.data.get("garage",s.Fleet.INITIAL)
		var start: int = s.TRADE_OFFSET
		var model := int(f[start])
		if row.get("layout")!=g.village.layout.rev or fleet!=[int(f[start+3])+65536*int(f[start+4]),model&31,(model>>5)&31]:
			s.new_ticket(ticket)
			return true
	f[47] = g.round_id
	s.snap = true
	g.target.clear()
	g.receive_state(f.to_byte_array())
	if g.target.is_empty() or s.ticket!=ticket:
		return false
	activate(g)
	for i in 2:
		if s.seated[i]>=0:
			s.stand(i)
	s.follow_cargo()
	if not g.online:
		g.physics_pause(true)
	return true

func advance(g,dt: float) -> void:
	if not g.started or g.my!=0 or ((g.finished or (g.job not in JOBS and not outbound(g) and not g.street_plot)) and not g.roster.busy(g)):
		return
	clock += dt
	if clock>=PERIOD:
		save_current(g)

func store_visit(g,next: Dictionary,raw: String,revision: int):
	var town: String = g.visit.street_frame(g).to_byte_array().hex_encode()
	next.visit = {"format":TRAVEL_VERSION,"job":g.job,"collector":g.collector,"work":raw,"town":town,"check":(raw+town).sha256_text(),"layout":revision}

func capture(g,dest: Dictionary,next: Dictionary,closing: bool,paired: bool) -> void:
	dest.erase("outbound")
	dest.erase("visit")
	if g.finished:
		return
	var trip := outbound(g)
	var live: bool = g.street_plot and g.parked_town!=null
	var idle: bool = paired and not trip and g.job==g.Job.VILLAGE
	if not trip and not live and not idle and (g.job not in JOBS or g.elapsed<0.02):
		return
	var raw: String = g.encode_state().hex_encode()
	if trip or idle:
		dest.outbound = {"format":TRAVEL_VERSION,"frame":raw,"check":raw.sha256_text(),"layout":g.village.layout.rev,"idle":idle}
	if live and not closing:
		store_visit(g,dest,raw,g.village.layout.rev)
	if not trip and g.job in JOBS:
		if not next.get("shifts") is Dictionary:
			next.shifts = {}
		next.shifts[str(g.job)] = {"format":VERSION,"frame":raw,"check":raw.sha256_text()}

func save_current(g,closing:=false) -> bool:
	clock = 0
	if not g.started or g.my!=0:
		return true
	var main = g.hub if g.hub else g
	var b = main.roster.second
	var paired: bool = b!=null and main.roster.busy(main)
	if not paired and (g.finished or (not outbound(g) and not g.street_plot and (g.job not in JOBS or g.elapsed<0.02))):
		return true
	var next: Dictionary = g.book.data.duplicate(true)
	capture(main,next,next,closing and main==g,paired)
	if paired:
		next.side = {}
		capture(b,next.side,next,closing and g==b,true)
		next.crew = int(main.roster.side[0])+2*int(main.roster.side[1])
		if next.side.is_empty():
			next.erase("side")
	else:
		next.erase("side")
		next.erase("crew")
	tidy(next)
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
	var departure := outbound(g)
	if id!=g.job and not departure and not save_current(g,true):
		g.votes = [-1,-1]
		return
	# Keep the old shift until the crew actually enters on a fresh ticket.
	var replace: bool = not resume and id in JOBS and g.book.data.get("shifts") is Dictionary and g.book.data.shifts.has(str(id))
	if departure or replace:
		var next: Dictionary = g.book.data.duplicate(true)
		if g.hub:
			next.erase("side")
		else:
			next.erase("outbound")
		if replace:
			next.shifts.erase(str(id))
		tidy(next)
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
		if g.street_plot:
			g.visit.resume_at_gate(g)
	else:
		g.configure_work(id,false)
	if g.street_plot or g.roster.busy(g):
		save_current(g)
	refresh(g)

func activate(g) -> void:
	# Clear all input. Loads in transit and airborne vehicles carry their
	# momentum through the checkpoint without replaying the last throttle.
	g.guest_view = false
	if g.my==0 and g.street():
		g.controls_cab.Fuel.restore_unit(g)
	g.target.clear()
	g.votes = [-1,-1]
	g.speed = 0.0
	g.horn = 0.0
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	g.sprinting = [false,false]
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
	if g.job==g.Job.MOVE:
		if g.belted:
			g.saved_pose = g.truck.transform.affine_inverse()*g.sofa.transform
		g.collector = maxi(g.driver,0)
		g.sofa.freeze = g.belted
		g.sofa.force_update_transform()
	elif g.job==g.Job.CLEAN:
		for j in g.items.size():
			g.items[j].collision_layer = 0 if g.disposed[j] or g.held.has(j) else 16
			g.items[j].freeze = g.disposed[j] or g.held.has(j)
			g.items[j].force_update_transform()
	elif g.moving_job():
		g.last_truck_z = g.truck.position.z
		g.work_done = g.bay.count(g.DONE)
		g.truck_rock = 0
		for p in 2:
			var i: int = g.grabbing[p]
			if i>=0:
				g.players[p].add_collision_exception_with(g.loads[i])
				g.held_exceptions[p] = i
			if g.spare_grip[p]>=0:
				g.players[p].add_collision_exception_with(g.loads[g.spare_grip[p]])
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
