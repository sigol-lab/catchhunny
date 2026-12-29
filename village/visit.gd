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
var serial := 0
var fleet := []
var waiting_for := -1
var moving := []
var pressing := []
var kicks := []
var incoming := false
var preview: StreetView
var drawing := -1
var centre := Vector3.ZERO
var homeward := false
var resting_town
var returning_home := false
var clock_before_home := 0.
var arriving := false
var actors := []
var incoming_cars := []
var waiting_for_pose := false
var seats := []
var outside := PackedFloat32Array()
var outside_round := -1
var saved_time := 0.0
var beacon: Label3D
var flow := false
var stage_time := 0.0
var message_time := 0.0

func close_preview():
	if is_instance_valid(preview):
		if preview.field_job() and is_instance_valid(preview.site):
			preview.site.free()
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
	if id<0 or (drawing==id and not preview.streaming):
		return
	# Load ahead, usually while picking up tools. Avoid spending memory on
	# a detailed job scene when both players are on the other side of town.
	var left := minf(town.distance(town.here(0),town.gate()),town.distance(town.here(1),town.gate()))
	if drawing==id:
		preview.advance(g,left<54.)
		return
	if left>221: return
	drawing = id
	preview = StreetView.new()
	g.add_child(preview)
	preview.fill(g,id,left>75.)

func forget_town():
	if is_instance_valid(resting_town): resting_town.free()
	resting_town = null
	returning_home = false

func clear(g):
	forget_town()
	close_preview()
	if is_instance_valid(beacon):
		beacon.free()
	beacon = null
	serial = 0
	g.truck.collision_mask = 1
	waiting_for = -1
	fleet.clear()
	moving.clear()
	pressing.clear()
	kicks.clear()
	incoming_cars.clear()
	waiting_for_pose = false
	seats.clear()
	actors.clear()
	if g.parked_town:
		g.parked_town.restore_vehicles()
		if not g.hub:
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
	moving = g.motion.duplicate()
	pressing = g.acting.duplicate()
	kicks = g.impulses.duplicate()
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
		g.impulses[pn] = kicks[pn]
		g.seat[pn] = false
		p.collision_layer = 8
	g.driver = -1
	g.speed = 0.0
	g.pulling = [false,false]
	g.acting = pressing.duplicate()
	g.motion = moving.duplicate()

func street_frame(g) -> PackedFloat32Array:
	var frame := PackedFloat32Array()
	g.parked_town.pack(frame)
	# Town has no job stage. Keep its own clock in this field so cooldowns
	# and animations continue while job time is paused or restored.
	frame[0] = saved_time
	return frame

func transmit(g):
	if not g.street_plot or not g.parked_town or g.my!=0:
		return
	outside_round = g.round_id
	outside = street_frame(g)
	if g.online and not g.hub:
		g.link.send("W",JSON.stringify({"type":"street","round":outside_round,"state":outside.to_byte_array().hex_encode(),"seq":serial}).to_utf8_buffer())

func live_packet(g) -> PackedByteArray:
	var packet := PackedByteArray()
	serial = (serial+1)&0xffffffff
	packet.resize(8)
	packet.encode_u32(0,g.round_id)
	packet.encode_u32(4,serial)
	packet.append_array(street_frame(g).to_byte_array())
	return packet

func receive_packet(g,packet: PackedByteArray):
	if packet.size()!=8+g.Field.WIRE_SIZE*4:
		return
	accept(g,packet.decode_u32(0),packet.decode_u32(4),packet.slice(8).to_float32_array())

func receive(g,data: Dictionary):
	var n = data.get("round")
	var state = data.get("state")
	var seq = data.get("seq",0.0)
	if not n is float or not is_finite(n) or n!=int(n) or not seq is float or not is_finite(seq) or seq<0 or seq>4294967295 or seq!=int(seq):
		return
	if not state is String or state.length()!=8*g.Field.WIRE_SIZE or not state.is_valid_hex_number():
		return
	accept(g,int(n),int(seq),state.hex_decode().to_float32_array())

func accept(g,n: int,seq: int,frame: PackedFloat32Array):
	# Reliable join data and lossy traffic can overtake one another. Both
	# refer to a single contract generation, never roll back a newer street.
	if n<g.round_id or n>999999 or n<outside_round or (n==outside_round and (seq==serial or ((seq-serial)&0xffffffff)>=0x80000000)):
		return
	for v in frame:
		if not is_finite(v) or absf(v)>1000000:
			return
	var first := outside_round!=n
	outside = frame
	outside_round = n
	serial = seq
	if g.parked_town and g.street_plot and g.round_id==n:
		restore_outside(g,first)
		couple(g,false)

func restore_outside(g,snap:=true):
	var town = g.parked_town
	if not town or outside_round!=g.round_id or outside.is_empty():
		return
	var frame := PackedFloat32Array()
	frame.resize(g.Field.FIRST)
	frame.append_array(outside)
	saved_time = maxf(0,outside[0])
	town.snap = snap
	town.unpack(frame)
	town.follow_cargo()

func before(g,next: int):
	if next==g.Job.HOME and g.get("life"): g.life.checkpoint()
	homeward = g.street_plot and g.parked_town!=null and next==Atlas.VILLAGE
	arriving = R.LOTS.has(next) and ((g.my==0 and g.job==Atlas.VILLAGE and g.site and g.site.job_id()==next and g.site.ready_for_work) or (g.my==1 and incoming))
	incoming = false
	# Only promote the exact preview on an ordinary street crossing.
	# A reconnect or old, longer order always uses its original layout.
	if arriving and drawing==next and is_instance_valid(preview) and preview.light_order==g.light_order and not g.legacy_batch and g.job==Atlas.VILLAGE and g.site.ticket<g.site.RESUME:
		preview.advance(g,true)
		if preview.field_job():
			g.prepared_field = preview.take_field()
		else:
			preview.take_house(g)
	close_preview()
	if homeward:
		remember(g,centre)
		if not g.hub:
			g.parked_town.art.belt.preserve(g,incoming_cars)
		collect(g)
		g.street_plot = false
		return
	if not arriving:
		if g.street_plot or g.parked_town:
			clear(g)
		if g.job==Atlas.VILLAGE and next==g.Job.HOME and g.site and g.site.rest_at_home():
			clock_before_home = g.elapsed
			resting_town = g.site
			g.site = null
		elif resting_town and next!=g.Job.HOME:
			if g.job==g.Job.HOME and next==Atlas.VILLAGE and resting_town.same_property():
				g.parked_town = resting_town
				resting_town = null
				returning_home = true
			else:
				forget_town()
		return
	if g.job!=Atlas.VILLAGE:
		g.configure_work(Atlas.VILLAGE,true)
		arriving = true
	saved_time = g.elapsed
	centre = R.origin(next)
	remember(g,-centre)
	g.parked_town = g.site
	g.site = null
	g.truck.show()
	g.truck.collision_layer = 2
	g.truck.collision_mask = 1
	var town = g.parked_town
	town.rebase(centre)
	if g.my==1:
		restore_outside(g)
	g.street_plot = true
	town.art.belt.activate(next,true)
	town.compass.hide()

func after(g):
	if returning_home:
		returning_home = false
		g.elapsed = clock_before_home
		g.site.return_from_home()
		return
	if homeward:
		var town = g.site
		town.restore_vehicles()
		town.rebase(Vector3.ZERO)
		town.art.belt.activate(-1)
		town.new_ticket(-1)
		g.elapsed = saved_time
		place_crew(g)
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
	var town = g.parked_town
	var south: float = R.LOTS[g.job][2]
	# All exits lead into the same village. Only the physical fences of
	# the property constrain movement, never the other player's position.
	g.bounds = Rect2(-R.LIMIT-town.flat(centre),2*R.LIMIT)
	town.art.belt.posts[g.job].hide()
	town.update_placards()
	beacon = town.sign_at(g,Vector3(0,3.181,south+14.148),"마을길  ·  자유 출입",town.SEA,0.0073)
	beacon.visibility_range_begin = 5.2
	beacon.visibility_range_end = 28
	place_crew(g)
	g.truck.collision_mask = 1|2|g.RoadUser.SOFT|preload("res://jobs/link_contacts.gd").TOOL_LAYER
	prepare_fleet(g)
	# A saved job's machine poses arrive just after configure_work. Bind
	# the current drivers only after the previous crew has been cleared.
	var resuming: bool = g.my==0 and town.ticket>=town.RESUME
	if not resuming:
		couple(g,g.my==0)
	town.reseat()
	arriving = false
	flow = false
	stage_time = 0.0
	if g.my==0 and not resuming:
		transmit(g)

static func hidden_bay(k: int) -> Vector3:
	return Vector3(2420+20*k,0,2400)

func prepare_fleet(g):
	# Reserve a distinct work rig for each driving role. Customer cars,
	# boats and fixed plant remain available without waiting for a courier.
	var used := []
	for model in R.vehicles(g.job):
		var dest
		if g.moving_job() or g.job==g.Job.MOVE:
			dest = g.truck
		elif g.field_job():
			for r in g.site.rigs:
				if r.kind==model and r not in used:
					dest = r
					break
		used.append(dest)
		if not dest:
			fleet.append([])
			continue
		var parts := []
		var nodes: Array = [dest] if dest==g.truck else g.site.vehicle_parts[dest.machine_id]
		for node in nodes:
			parts.append([node,node.visible,node.collision_layer if node is CollisionObject3D else 0])
			node.hide()
			if node is CollisionObject3D:
				node.collision_layer = 0
		fleet.append([dest,parts])
		if dest!=g.truck:
			dest.available = false
		dest.position = hidden_bay(fleet.size()-1)
		if dest!=g.truck:
			dest.target_pose = dest.transform
			if dest.trail:
				dest.trail.position = dest.trailer_center()
			dest.update_gear()
		dest.force_update_transform()

# T identifies the street chassis and F carries its working pose. Neither
# can activate a hidden body alone. Keep the old vehicle and its collisions
# until both reports for this visit have arrived, in either order.
func pose_ready(g,k: int,body) -> bool:
	if arriving: return false # configure_work is still decoding this F
	var bay := hidden_bay(k)
	var pose: Transform3D
	if body==g.truck:
		if g.target.size()<3: return false
		pose = g.target[2]
	else:
		pose = body.target_pose
	if pose.origin.is_equal_approx(bay): return false
	# This is a discontinuous switch from the reserve bay. The next
	# rendered frame must not average that bay into the real car's pose.
	if body==g.truck:
		g.view.tracks[2].clear()
		g.view.wheel_pose = pose
	else:
		body.playback.clear()
	body.transform = pose
	g.Space.place_vehicle(body)
	body.reset_physics_interpolation()
	return true

func couple(g,move_in: bool):
	var town = g.parked_town
	if not town or town.job_id()!=g.job:
		return
	# The previous town snapshot may only describe a pending delivery.
	# Do not hide a vehicle on the guest until the host's actual assignment
	# for the current property arrives.
	if g.my==1 and outside_round!=g.round_id:
		return
	waiting_for_pose = false
	if not town.art.belt.closures[g.job].disabled:
		town.art.belt.activate(g.job,true)
	for k in fleet.size():
		# Crossing the actual gate in an empty work vehicle is sufficient.
		# A loaded vehicle keeps its cargo and remains in town mode.
		if move_in and fleet[k] and town.transfers[k]<0:
			for pn in 2:
				var ride = town.vehicle(pn)
				if not ride or ride.pilot!=pn or ride.kind!=town.models()[k] or not town.free_chassis(ride):
					continue
				var delta: Vector3 = ride.position-town.gate()
				if absf(delta.x)>8.74 or delta.z>0 or delta.z< -7.0:
					continue
				if town.owner_id.has(ride.machine_id) or town.transfers.has(ride.machine_id) or town.pending_kit(ride.machine_id):
					continue
				town.transfers[k] = ride.machine_id
				break
		var src: int = town.transfers[k]
		if not fleet[k] or src<0 or town.working.has(src):
			continue
		var dest = fleet[k][0]
		var staged: bool = src==town.STAGED
		if staged and dest.visible:
			continue
		if not staged and (src>=town.rigs.size() or town.rigs[src].kind!=town.models()[k]):
			continue
		if move_in and not staged:
			# Equipment may have been handed over before this plot opened.
			# Recheck even an existing reservation against the current load.
			var source = town.rigs[src]
			if not source.available or not town.free_chassis(source) or town.other_load(src):
				town.transfers[k] = -1
				continue
		if g.my==1 and not move_in and not pose_ready(g,k,dest):
			waiting_for_pose = true
			continue
		# Visibility changes synchronously activate the moving tool guard.
		# It must already be available when the first child becomes visible.
		if dest!=g.truck:
			dest.available = true
		for part in fleet[k][1]:
			part[0].visible = part[1]
			if part[0] is CollisionObject3D:
				part[0].collision_layer = part[2]
		if staged:
			if dest!=g.truck:
				g.site.link_crew()
			continue
		var car = town.rigs[src]
		incoming_cars.append([src,dest])
		town.mute_vehicle(src)
		town.working[src] = dest
		if not g.hub and src in [town.Fleet.FIRST,town.Fleet.FIRST+1]:
			town.paint_bays()
		if move_in:
			handoff(g,car,dest)
		# Transfer an occupied cab too. A partner unloading a case must
		# never eject the driver or leave two live copies of the same car.
		if dest==g.truck:
			if move_in:
				g.driver = car.pilot
				g.speed = car.speed
				for pn in 2:
					if car.mounted(pn):
						g.seat[pn] = true
						g.players[pn].collision_layer = 0
		elif move_in:
			dest.pilot = car.pilot
			dest.rider = car.rider
			dest.speed = car.speed
		car.pilot = -1
		car.rider = -1
		car.speed = 0
		town.link_crew()
		if dest!=g.truck:
			if move_in:
				g.site.reseat()
			else:
				# F may already have arrived while this chassis was hidden.
				g.site.link_crew()

# Loading a save or moving the entire secondary contract also changes the
# global position of vehicles whose local transforms have not changed.
func sync_fleet(g):
	for car in g.street().rigs:
		g.Space.place_vehicle(car)
	if g.street_plot:
		if g.truck.visible:
			g.Space.place_vehicle(g.truck)
		if g.field_job():
			for car in g.site.rigs:
				g.Space.place_vehicle(car)

func handoff(g,car,dest):
	dest.transform = car.transform
	if dest==g.truck:
		g.controls_cab.restore_word(car.controls_cab.word(),car.controls_cab.reserve())
		g.controls_cab.Fuel.copy(car.controls_cab,g.controls_cab)
		g.cab_damage = car.broken
		g.last_truck_z = dest.position.z
	else:
		copy_cab(car,dest)
		copy_free_gear(car,dest)
		dest.target_pose = dest.transform
		dest.starting = dest.transform
		if dest.kind==dest.TRACTOR:
			dest.attached = g.job in [28,29]
			dest.trailer_yaw = dest.rotation.y
			dest.trail.position = dest.trailer_center()
			dest.trail.rotation.y = dest.trailer_yaw
			dest.trail.visible = dest.attached
		dest.update_gear()
		dest.contacts.sync_guard()
	g.Space.place_vehicle(dest)

func resumed_cars(g):
	var town = g.parked_town
	for k in fleet.size():
		if not fleet[k]:
			continue
		var work = fleet[k][0]
		var loaded: bool = g.packed_count()>0 if work==g.truck else work.dynamics.engaged() or work.snare>=0 or work.operating or work.pinned or work.blade_down or g.site.owner_id.has(work.machine_id) or (work.tool and work.tool.raised())
		# A working machine left inside a property may be supporting
		# freight or a platform. Never move it to a new arrival bay.
		var placed: bool = work!=g.truck and not off_property(g,work.position)
		if loaded or placed:
			town.transfers[k] = town.STAGED
			# A loaded truck parked out on the road can still be here.
			# Use that chassis instead of putting another on top of it.
			for car in town.rigs:
				if car.available and car.kind==town.models()[k] and town.free_chassis(car) and not town.other_load(car.machine_id) and car.position.distance_to(work.position)<0.35 and not town.transfers.has(car.machine_id):
					town.transfers[k] = car.machine_id
					break
		elif town.transfers[k]<0:
			work.position = hidden_bay(k)
			if work!=g.truck:
				work.target_pose = work.transform
				if work.trail:
					work.trail.position = work.trailer_center()
				work.update_gear()
			work.force_update_transform()
	couple(g,true)

# These mechanisms have identical joint conventions in the street and
# on the job. A change of controls must not lift a low fork or fold a boom.
func copy_free_gear(a,b):
	if a.kind!=b.kind or a.dynamics.engaged() or a.snare>=0 or a.pinned: return
	b.wheel_input = a.wheel_input
	b.lateral = a.lateral
	b.dynamics.kick = a.dynamics.kick
	b.body_roll = a.body_roll
	b.brake = a.brake
	if a.kind in [a.FORK,a.DIGGER,a.CRANE]:
		b.height = a.height
		b.reach = a.reach
		b.tilt = a.tilt
		b.yaw_arm = a.yaw_arm
		b.magnetic = a.magnetic
		b.selector = a.selector
		if a.kind==a.CRANE:
			b.sway = a.sway
			b.pendulum = a.pendulum

func copy_cab(a,b):
	b.controls_cab.restore_word(a.controls_cab.word(),a.controls_cab.reserve())
	b.controls_cab.Fuel.copy(a.controls_cab,b.controls_cab)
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
		var rider: int = (1-pilot if pilot>=0 and g.in_cab(1-pilot) else -1) if main else work.rider
		var speed: float = g.speed if main else work.speed
		if main:
			ride.controls_cab.restore_word(g.controls_cab.word(),g.controls_cab.reserve())
			ride.controls_cab.Fuel.copy(g.controls_cab,ride.controls_cab)
			ride.broken = g.cab_damage
		else:
			copy_cab(work,ride)
		if off_property(g,work.position):
			if not main: copy_free_gear(work,ride)
			ride.transform = work.transform
			ride.target_pose = ride.transform
			ride.update_gear()
			ride.contacts.sync_guard()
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
		var rolling := off_property(g,work.position)
		var pose: Transform3D = work.transform if rolling else ride.transform
		var yaw := pose.basis.get_euler().y
		var boxes := passing if rolling else parked
		boxes.append([Vector2(pose.origin.x,pose.origin.z),Vector2(ride.spec[0],ride.spec[1])*0.5,yaw])
		if ride.kind==ride.TRACTOR and ride.attached:
			var trail: Vector3 = pose.origin+pose.basis.z*3.89 if rolling else ride.trail.position
			boxes.append([Vector2(trail.x,trail.z),Vector2(1.26,1.223),yaw if rolling else ride.trailer_yaw])
	# A supply runner may have driven an unrelated car into the old bay.
	for ride in g.parked_town.rigs:
		if not ride.available:
			continue
		passing.append([g.parked_town.flat(ride.position),Vector2(ride.spec[0],ride.spec[1])*0.5,ride.rotation.y])
		if ride.trail and ride.attached:
			passing.append([g.parked_town.flat(ride.trail.position),Vector2(1.26,1.223),ride.trailer_yaw])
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

func off_property(g,p: Vector3,margin:=0.0) -> bool:
	var lot: Array = R.LOTS[g.job]
	return absf(p.x)>lot[0]+margin or p.z< -lot[1]-margin or p.z>lot[2]+margin

func exit_hint(g) -> String:
	if not returning_space(g):
		return "주차 칸을 비워야 작업 차량을 돌려놓을 수 있어요"
	if waiting_for>=0:
		return "작업 완료 · 정산 중"
	return "의뢰를 닫으려면 작업물을 내려놓고 각자 현장 밖으로 나와 주세요"

func gate_ready(g) -> bool:
	# Closing the shared contract is separate from entering or leaving it.
	# A courier anywhere on the road is already outside.
	if not g.street_plot or waiting_for>=0:
		return false
	var town = g.parked_town
	for pn in 2:
		if not off_property(g,g.players[pn].position,0.28) or g.playtime.passenger(pn):
			return false
		if town.hand[pn]>=town.FIRST_KIT:
			return false
		if g.seat[pn] and not town.vehicle(pn):
			if not town.working.values().has(g.mounted_body(pn)):
				return false
		elif not g.seat[pn] and g.holding_work(pn):
			return false
	return returning_space(g)

func mark_exit(g):
	if not beacon:
		return
	flow = true
	beacon.text = "마을길  ·  의뢰 닫기 Esc" if not g.finished else "마을길  ·  작업 완료"

func update(g,dt: float):
	if not g.street_plot:
		if g.job==Atlas.VILLAGE:
			show_street(g)
		return
	if g.finished or flow:
		mark_exit(g)
	g.parked_town.animate(dt)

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
	couple(g,true)
	if waiting_for>=0 and not g.guest_view: # RC2 pending receipt
		var who := waiting_for
		waiting_for = -1
		g.pay_work(who)
	var leaving: bool = g.finished
	for pn in 2:
		if not off_property(g,g.players[pn].position,14.93):
			leaving = false
	stage_time = stage_time+dt if leaving and gate_ready(g) else 0.0
	if stage_time>=0.135 and message_time<=0:
		g.shifts.agree(g,Atlas.VILLAGE)
		message_time = 1.04

func resume_at_gate(g):
	# A previous crew's hands and seats cannot still be taken. Keep the
	# present crew on their own walk or drive, wherever they actually are.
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
	resumed_cars(g)
	g.parked_town.reseat()
	transmit(g)
