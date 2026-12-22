extends RefCounted
## The village stays in the same 3D world throughout a visit. At the
## forecourt the simulation origin changes to the lot's datum. Bringing
## the street, cameras, characters and delivered machinery by the same
## vector lets long-standing saves keep all their old local coordinates.
const R = preload("res://village/addresses.gd")
const Atlas = R.M
const Layout = preload("res://village/layout.gd")
const StreetView = preload("res://village/street_view.gd")
const STREET_BIT := 1<<16
const APART := 19.0
var incoming := false
var preview: StreetView
var drawing := -1
var centre := Vector3.ZERO
var homeward := false
var arriving := false
var actors := []
var incoming_cars := []
var seats := []
var outside := PackedFloat32Array()
var outside_round := -1
var saved_time := 0.0
var beacon: Label3D
var guard: StaticBody3D
var flow := false
var stage_time := 0.0
var message_time := 0.0

func close_preview():
	if is_instance_valid(preview):
		preview.free()
	preview = null
	drawing = -1

func show_street(g):
	if g.job!=Atlas.VILLAGE or not g.site:
		close_preview()
		return
	var town = g.site
	var id: int = town.job_id()
	town.art.belt.distant()
	if drawing!=id:
		close_preview()
	if id<0 or drawing==id:
		return
	# Load ahead, usually while picking up tools. Avoid spending memory on
	# a detailed job scene when both players are on the other side of town.
	if minf(town.distance(town.here(0),town.gate()),town.distance(town.here(1),town.gate()))>221:
		return
	drawing = id
	preview = StreetView.new()
	g.add_child(preview)
	preview.fill(g,id)
	town.art.belt.fronts[id].hide()

func clear(g):
	close_preview()
	if is_instance_valid(beacon):
		beacon.free()
	if is_instance_valid(guard):
		guard.free()
	beacon = null
	guard = null
	incoming_cars.clear()
	seats.clear()
	actors.clear()
	if g.parked_town:
		g.parked_town.restore_vehicles()
		g.parked_town.avenue.daylight(0,true)
		g.parked_town.free()
		g.parked_town = null
	incoming = false
	arriving = false
	homeward = false
	g.street_plot = false
	centre = Vector3.ZERO
	outside.clear()
	outside_round = -1
	flow = false
	stage_time = 0
	message_time = 0

func remember(g,delta: Vector3):
	actors.clear()
	for p in g.players:
		actors.append(p.transform.translated(delta))
	var camera = g.get("cam")
	if camera:
		camera.position += delta
		camera.focus += delta

func place_crew(g):
	for pn in 2:
		var p: CharacterBody3D = g.players[pn]
		p.transform = actors[pn]
		p.velocity = Vector3.ZERO
		p.force_update_transform()
		g.last_pose[pn] = Vector3.INF
		g.impulses[pn] = Vector3.ZERO
		g.seat[pn] = false
		p.collision_layer = 8
	g.driver = -1
	g.speed = 0.0
	g.pulling = [false,false]
	g.acting = [false,false]

func pack_outside(g):
	outside_round = g.round_id
	outside = PackedFloat32Array()
	g.site.pack(outside)
	transmit(g)

func transmit(g):
	if outside_round>=0 and g.my==0 and g.online:
		g.link.send("W",JSON.stringify({"type":"street","round":outside_round,"state":outside.to_byte_array().hex_encode()}).to_utf8_buffer())

func receive(g,data: Dictionary):
	var n = data.get("round")
	var state = data.get("state")
	if not n is float or not is_finite(n) or n!=int(n) or n<g.round_id or n>999999:
		return
	if not state is String or state.length()!=8*g.Field.WIRE_SIZE or not state.is_valid_hex_number():
		return
	var frame: PackedFloat32Array = state.hex_decode().to_float32_array()
	for v in frame:
		if not is_finite(v) or absf(v)>1000000:
			return
	outside = frame
	outside_round = int(n)
	if g.parked_town and g.street_plot and g.round_id==outside_round:
		restore_outside(g)
		couple(g,false)

func restore_outside(g):
	var town = g.parked_town
	if not town or outside_round!=g.round_id or outside.is_empty():
		return
	var frame := PackedFloat32Array()
	frame.resize(g.Field.FIRST)
	frame.append_array(outside)
	town.restore_vehicles()
	town.position = Vector3.ZERO
	town.snap = true
	town.unpack(frame)
	town.follow_cargo()
	town.position = -centre
	town.pause(true)

func before(g,next: int):
	close_preview()
	homeward = g.street_plot and g.parked_town!=null and next==Atlas.VILLAGE
	arriving = R.LOTS.has(next) and ((g.my==0 and g.job==Atlas.VILLAGE and g.site and g.site.job_id()==next and g.site.ready_for_work) or (g.my==1 and incoming))
	incoming = false
	if homeward:
		remember(g,centre)
		g.parked_town.art.belt.preserve(g,incoming_cars)
		collect(g)
		g.street_plot = false
		return
	if not arriving:
		if g.street_plot or g.parked_town:
			clear(g)
		return
	if g.job!=Atlas.VILLAGE:
		# A new guest can join an already occupied site. A reliable, tiny
		# snapshot rebuilds the parked fleet separately from the live work.
		g.configure_work(Atlas.VILLAGE,true)
		arriving = true
	saved_time = g.elapsed
	centre = R.origin(next)
	remember(g,-centre)
	if g.my==0:
		pack_outside(g)
	g.parked_town = g.site
	g.site = null
	# Retaining the town skips Field.leave, including its cab reset.
	g.truck.show()
	g.truck.collision_layer = 2
	g.truck.collision_mask = 1
	var town = g.parked_town
	town.pause(true)
	town.position = -centre
	if g.my==1:
		restore_outside(g)
	g.street_plot = true
	town.art.belt.activate(next,true)
	town.compass.hide()
	town.intake.hide()
	for j in town.goods.size():
		town.goods[j].force_update_transform()

func after(g):
	if homeward:
		var town = g.site
		town.position = Vector3.ZERO
		town.restore_vehicles()
		town.art.belt.activate(-1)
		town.new_ticket(-1)
		g.elapsed = saved_time
		place_crew(g)
		town.pause(g.my==1)
		for n in town.rigs:
			n.force_update_transform()
		for b in town.goods:
			b.force_update_transform()
		if g.my==0:
			for item in seats:
				var car = town.rigs[item[0]]
				car.pilot = item[1]
				car.rider = item[2]
				car.speed = item[3]
			town.reseat()
		clear(g)
		return
	if not arriving:
		return
	# The field rectangle includes its own turning apron. Fence the two
	# sides of the exit, leaving the entire road-facing end open.
	var town = g.parked_town
	var south: float = R.LOTS[g.job][2]
	g.bounds = g.bounds.merge(Rect2(-10,south,20,APART+1.7))
	guard = StaticBody3D.new()
	g.add_child(guard)
	for s in [-1,1]:
		g.solid(guard,Vector3(s*10.02,1.78,south+11),Vector3(0.26,4.25,22))
	# The crew changes back to street driving before reaching this rail.
	g.solid(guard,Vector3(0,1.5,south+21.9),Vector3(20,3.3,0.26))
	town.art.belt.posts[g.job].hide()
	beacon = town.sign_at(g,Vector3(0,3.181,south+14.148),"마을길  ·  함께 나가기",town.SEA,0.0073)
	beacon.visibility_range_end = 28
	place_crew(g)
	couple(g,g.my==0)
	arriving = false
	flow = false
	stage_time = 0.0

func couple(g,move_in: bool):
	var town = g.parked_town
	if not town:
		return
	town.art.belt.activate(g.job,true)
	town.intake.hide()
	town.compass.hide()
	town.art.belt.posts[g.job].hide()
	incoming_cars.clear()
	if town.job_id()!=g.job:
		return
	var used := []
	for k in town.models().size():
		var src: int = town.drivers[k]
		if src<0 or src>=town.rigs.size():
			continue
		var car = town.rigs[src]
		var dest
		if g.moving_job() or g.job==g.Job.MOVE:
			dest = g.truck
		elif g.field_job():
			for r in g.site.rigs:
				if r.kind==car.kind and r not in used:
					dest = r
					break
		if not dest:
			continue
		used.append(dest)
		incoming_cars.append([src,dest])
		town.mute_vehicle(src)
		if move_in and town.ticket<100:
			handoff(g,car,dest)

func handoff(g,car,dest):
	dest.transform = car.transform.translated(-centre)
	if dest==g.truck:
		g.controls_cab.unpack(car.controls_cab.bits(),car.controls_cab.reserve())
		g.cab_damage = car.broken
		g.last_truck_z = dest.position.z
	else:
		copy_cab(car,dest)
		dest.target_pose = dest.transform
		dest.starting = dest.transform
		if dest.kind==dest.TRACTOR:
			dest.attached = g.job in [28,29]
			dest.trailer_yaw = dest.rotation.y
			dest.trail.position = dest.trailer_center()
			dest.trail.rotation.y = dest.trailer_yaw
			dest.trail.visible = dest.attached
		dest.update_gear()
	dest.force_update_transform()

func resumed_cars(g):
	# Reuse the arrival vehicle on an empty job. Keep an existing loaded or
	# deployed machine with its load. The street copy is hidden in both cases.
	for pair in incoming_cars:
		var work = pair[1]
		if work==g.truck:
			if g.packed_count()>0:
				continue
		elif work.snare>=0 or work.operating or work.pinned or work.blade_down or g.site.owner_id.has(work.machine_id) or (work.tool and work.tool.raised()):
			continue
		elif not apron(g,work.position):
			# Stationary machinery can be supporting the current work, e.g.
			# a livestock trailer or a crane. Keep it on the property.
			continue
		handoff(g,g.parked_town.rigs[pair[0]],work)

func copy_cab(a,b):
	b.controls_cab.unpack(a.controls_cab.bits(),a.controls_cab.reserve())
	b.broken = a.broken
	b.light = a.light
	if b.kind in [b.FIRE,b.MIXER]:
		b.sway.x = a.sway.x

func collect(g):
	var town = g.parked_town
	town.art.belt.posts[g.job].show()
	seats.clear()
	if g.my!=0:
		return
	for pair in incoming_cars:
		var index: int = pair[0]
		var work = pair[1]
		var ride = town.rigs[index]
		var main: bool = work==g.truck
		var pilot: int = g.driver if main else work.pilot
		var rider: int = (1-pilot if pilot>=0 and g.seat[1-pilot] else -1) if main else work.rider
		var speed: float = g.speed if main else work.speed
		if main:
			ride.controls_cab.unpack(g.controls_cab.bits(),g.controls_cab.reserve())
			ride.broken = g.cab_damage
		else:
			copy_cab(work,ride)
		if apron(g,work.position):
			ride.transform = work.transform.translated(centre)
			ride.target_pose = ride.transform
			if ride.kind==ride.TRACTOR:
				ride.trailer_yaw = ride.rotation.y
				ride.trail.position = ride.trailer_center()
				ride.trail.rotation.y = ride.trailer_yaw
		if pilot>=0:
			seats.append([index,pilot,rider,speed])

func apron(g,p: Vector3) -> bool:
	return absf(p.x)<9.87 and p.z>R.LOTS[g.job][2]+0.28

# A machine left on a saved job is represented by its original parked
# vehicle on the street. Never rebuild that vehicle under a waiting player,
# or through another machine that has since used the same bay.
func returning_space(g) -> bool:
	var parked := []
	var passing := []
	for pair in incoming_cars:
		var ride = g.parked_town.rigs[pair[0]]
		var work = pair[1]
		var rolling := apron(g,work.position)
		var pose: Transform3D = work.transform if rolling else ride.transform.translated(-centre)
		var yaw := pose.basis.get_euler().y
		var boxes := passing if rolling else parked
		boxes.append([Vector2(pose.origin.x,pose.origin.z),Vector2(ride.spec[0],ride.spec[1])*0.5,yaw])
		if ride.kind==ride.TRACTOR and ride.attached:
			var trail: Vector3 = pose.origin+pose.basis.z*3.89 if rolling else ride.trail.position-centre
			boxes.append([Vector2(trail.x,trail.z),Vector2(1.26,1.223),yaw if rolling else ride.trailer_yaw])
	for box in parked:
		for pn in 2:
			if g.seat[pn]:
				continue
			var p: Vector3 = g.players[pn].position
			if Layout.intersects(box[0],box[1],box[2],Vector2(p.x,p.z),Vector2.ONE*0.37,0):
				return false
		for other in passing:
			if Layout.intersects(box[0],box[1],box[2],other[0],other[1],other[2]):
				return false
	return true

func exit_hint(g) -> String:
	if not returning_space(g):
		return "차가 돌아올 주차 칸을 비우고 가운데 길로 나와 주세요"
	return "두 사람 모두 짐을 내려놓고 현장 입구로 나와 주세요"

func gate_ready(g) -> bool:
	if not g.street_plot:
		return false
	for pn in 2:
		if not apron(g,g.players[pn].position) or g.playtime.passenger(pn):
			return false
		if g.seat[pn]:
			var aboard := false
			for pair in incoming_cars:
				var v = pair[1]
				if (v==g.truck or v.mounted(pn)) and apron(g,v.position):
					aboard = true
			if not aboard:
				return false
		elif not g.playtime.free_hands(g,pn):
			return false
	return returning_space(g)

func mark_exit(g):
	if not beacon:
		return
	flow = true
	beacon.no_depth_test = true
	beacon.visibility_range_end = 0
	beacon.pixel_size = clampf(0.00068*beacon.position.distance_to(g.players[g.my].position),0.0073,0.19)
	beacon.text = "마을길  ·  둘이 출구로"

func update(g,dt: float):
	if not g.street_plot:
		if g.job==Atlas.VILLAGE:
			show_street(g)
		return
	if g.finished or flow:
		mark_exit(g)
	g.parked_town.avenue.spin_now(dt)

func advance(g,dt: float):
	message_time = maxf(0.0,message_time-dt)
	if g.job==Atlas.VILLAGE:
		if g.site.ready_for_work and g.site.ticket>=0 and message_time<=0:
			var wanted: int = g.site.ticket
			g.shifts.agree(g,wanted)
			message_time = 1.121
		return
	if not g.street_plot:
		return
	var leaving := true
	for pn in 2:
		if g.players[pn].position.z<R.LOTS[g.job][2]+14.93:
			leaving = false
	stage_time = stage_time+dt if leaving and gate_ready(g) else 0.0
	if stage_time>=0.135 and message_time<=0:
		g.shifts.agree(g,Atlas.VILLAGE)
		message_time = 1.04

func resume_at_gate(g):
	resumed_cars(g)
	# The team came back in person. Stored work pieces, damage and machine
	# loads stay where they were, but hands and seats cannot still be taken.
	for pn in 2:
		if g.site:
			g.site.unhold(pn)
		elif g.moving_job():
			g.unhold(pn)
		elif g.job==g.Job.BIG_CLEAN:
			g.release_scrap(pn,false)
	if g.field_job():
		for r in g.site.rigs:
			r.pilot = -1
			r.rider = -1
			r.pusher = -1
			r.helper = -1
			r.speed = 0.0
		if g.site.code=="window":
			g.site.aboard = [false,false]
		g.site.reseat()
	place_crew(g)
