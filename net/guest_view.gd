extends RefCounted
## Replay the guest's last unacknowledged controls for the local camera and
## character only. The host still resolves contacts, grabs, cargo and payments.
const MAX_STEPS := 60
const MAX_LEAD := 3.6
const Track = preload("res://net/motion_track.gd")
var road := preload("res://net/road_driver.gd").new()
var tracks := [Track.new(),Track.new(),Track.new(),Track.new()]
var sequence := 0
var ack_seen := 0
var history := []
var pending_walk := Vector2.ZERO
var offset := Vector3.ZERO
var walk_base := Vector3.INF
var wheel_pose := Transform3D.IDENTITY
var driving := false
var cargo := {}
var touch := KinematicCollision3D.new()

func new_session() -> void:
	sequence = 0
	ack_seen = 0
	restart()

func restart(continued:=false) -> void:
	walk_base = Vector3.INF
	road.reset()
	for track in tracks:
		track.clear()
	cargo.clear()
	if not continued: reset()

# A walk through a physical gate changes the coordinate origin even for
# the partner still outdoors. Keep their last displayed point in map space
# and check it against the newly active scenery before replaying more input.
func bridge_walk(g,last_point: Vector3):
	var delta: Vector3 = last_point-g.target[1].origin
	delta.y = 0.
	offset = preview_walk(g,delta)
	g.players[1].position = g.target[1].origin+offset

func longer_approach(g) -> bool:
	if g.seat[1]: return false
	if g.job==g.Job.MOVE or g.job==g.Job.VILLAGE or (g.street_plot and g.on_road(1)): return true
	if g.job in [g.Job.SCRAP,g.Job.RESTORE,g.Job.REMODEL]: return true
	# A free walk across a yard can have as many unconfirmed steps as
	# crossing the road. Leave hands, shared platforms and grabs host-led.
	return g.field_job() and g.site and g.site.hand[1]<0 and not g.footing[1].display_tag and not g.site.fixed_view(1)

func reset() -> void:
	walk_base = Vector3.INF
	history.clear()
	pending_walk = Vector2.ZERO
	offset = Vector3.ZERO
	driving = false

func remove_oldest() -> void:
	var step: Array = history.pop_front()
	pending_walk -= step[1]*step[2]*step[3]
	if history.is_empty(): pending_walk = Vector2.ZERO

func confirm(ack: int) -> void:
	if ack > sequence:
		return
	if ack<ack_seen: return
	ack_seen = ack
	road.confirm(ack)
	while not history.is_empty() and history[0][0]<=ack:
		remove_oldest()

func motion_frame(g, dt: float) -> PackedByteArray:
	sequence += 1
	if sequence>0xffffffff:
		road.reset()
		reset()
		sequence = 1
		ack_seen = 0
	var stick: Vector2 = g.motion[1].limit_length()
	var packet := PackedFloat32Array([stick.x,stick.y,int(g.acting[1])+2*int(g.sprinting[1])]).to_byte_array()
	packet.resize(20)
	packet.encode_u32(16,ack_seen)
	packet.encode_u32(12,sequence)
	road.step(g,sequence,stick,dt)
	var steer: bool = not g.field_job() and g.seat[1] and g.driver==1 and (not g.parked or g.finished)
	if driving!=steer:
		reset()
	driving = steer
	if g.target.is_empty() or g.playtime.on_date(g,1) or g.playtime.passenger(1) or (g.field_job() and g.site.fixed_view(1)) or (g.seat[1] and not steer) or g.hit[1]>0.1 or g.pulling.has(true) or (g.job==g.Job.HOME and g.home.seated[1]>=0):
		reset()
		return packet
	var stride: float = 0. if driving else g.stride(1)
	history.append([sequence,stick,dt,stride,g.sprinting[1]])
	pending_walk += stick*dt*stride
	# On the street and the small sofa lot, an entire unacknowledged
	# approach can still be in transit. Replaying only the last 16 ticks
	# makes the displayed worker walk past a handle at high round trips.
	var long_walk: bool = g.moving_job() or longer_approach(g)
	while history.size()>(MAX_STEPS if long_walk else 16):
		remove_oldest()
	if driving:
		wheel_pose = preview_drive(g)
		return packet
	var delta := Vector3(pending_walk.x,0,pending_walk.y)
	offset = preview_walk(g,delta.limit_length(MAX_LEAD if long_walk else 1.05))
	return packet

func preview_walk(g, delta: Vector3) -> Vector3:
	if delta.is_zero_approx():
		return Vector3.ZERO
	var player: CharacterBody3D = g.players[1]
	var base: Transform3D = g.target[1]
	base.origin.y += 0.04
	var pose := base
	# Sweeping the capsule also stops prediction at glass, rolling partitions
	# and the truck. Keep the tangential component while rounding a corner.
	player.collision_mask = (11 if g.carried[1] else 15) | (0 if g.carrying_heavy(1) else 32) | g.RoadUser.SOFT | g.ToolContacts.TOOL_LAYER
	# A chord over a crest cuts through the road. Sweep along the real
	# grade on each side of a joint instead. The normal collision mask
	# applies to every piece including a wall/vehicle just past the crest.
	var portion := 0.
	if g.field_job() and g.site and not g.site.grade_profile.is_empty() and absf(delta.z)>.001 and maxf(absf(base.origin.x),absf(base.origin.x+delta.x))<=g.site.grade_width:
		var grade: PackedVector2Array = g.site.grade_profile
		for i in grade.size():
			var joint := grade[i if delta.z>0. else -i-1]
			var at := (joint.x-base.origin.z)/delta.z
			if at<=portion or at>=1.: continue
			pose = sweep_walk(g,player,pose,delta*(at-portion))
			portion = at
	pose = sweep_walk(g,player,pose,delta*(1.-portion))
	var limits: Rect2 = g.bounds.grow(-0.42)
	pose.origin.x = clampf(pose.origin.x,limits.position.x,limits.end.x)
	pose.origin.z = clampf(pose.origin.z,limits.position.y,limits.end.y)
	return (pose.origin-base.origin).limit_length(MAX_LEAD)

func sweep_walk(g,player: CharacterBody3D,pose: Transform3D,delta: Vector3) -> Transform3D:
	delta.y = g.floor_at(pose.origin+delta)-g.floor_at(pose.origin)
	for n in 2:
		if not player.test_move(g.global_transform*pose,delta,touch,0.002):
			pose.origin += delta
			break
		pose.origin += touch.get_travel()
		delta = touch.get_remainder().slide(touch.get_normal())
		delta.y = 0
		if delta.is_zero_approx():
			break
	return pose

# Keep both tied and loose cargo in the frame of the rendered bed. Relative
# slip and ejections still come entirely from the latest host snapshot.
func capture_truck(g) -> void:
	cargo.clear()
	if not driving:
		wheel_pose = g.target[2]
	if not g.moving_job():
		return
	var host: Transform3D = g.target[2]
	var local := host.affine_inverse()
	for i in g.bay.size():
		if g.bay[i]>=0:
			cargo[i] = local*g.loads[i].transform

func preview_drive(g) -> Transform3D:
	var pose: Transform3D = g.target[2]
	var speed: float = g.speed
	var inertia: float = g.truck_inertia()
	var truck: CharacterBody3D = g.truck
	for entry in history:
		var control: Vector2 = entry[1]
		var dt: float = entry[2]
		speed = g.drive_speed(speed,control,dt,inertia,entry[4])
		if is_zero_approx(speed):
			continue
		var turn: float = g.drive_turn(speed,control,dt)
		if not is_zero_approx(turn):
			var next := pose
			next.basis = next.basis.rotated(Vector3.UP,turn)
			if not truck.test_move(g.global_transform*next,Vector3.ZERO,null,0.001,true):
				pose = next
		var travel := -pose.basis.z*speed*dt
		if truck.test_move(g.global_transform*pose,travel,touch):
			pose.origin += touch.get_travel()
			break
		pose.origin += travel
		pose = g.road_pose(pose,1.705)
	return pose

func render(g, dt: float) -> void:
	if g.target.is_empty():
		return
	var nodes := [g.players[0],g.players[1],g.truck,g.sofa]
	for i in 4:
		# An occupied seat and its moving platform share one local clock.
		if i<2 and g.job==g.Job.HOME and g.home.seated[i]>0 and g.home.attach_rider(i):
			tracks[i].clear()
			continue
		var pose: Transform3D = g.target[i]
		if i==1:
			pose.origin += offset
		elif i==2 and driving:
			pose = wheel_pose
		# A burst of missing snapshots must not become a one-frame sprint
		# when the host resumes sending. Only smooth the guest's own walk.
		var smooth: bool = i==1 and not g.moving_job() and longer_approach(g) and g.hit[1]<=0. and not g.pulling.has(true)
		# The walk preview can disappear on a slope and return with the
		# next snapshot. Even a small host step plus that preview may cross
		# the 4 m teleport threshold. Check continuity on the unmodified
		# host position, so a real reset still takes effect immediately.
		var continued := false
		if i==1:
			var base: Vector3 = g.target[i].origin
			continued = smooth and walk_base.is_finite() and walk_base.distance_squared_to(base)<=4.
			walk_base = base if smooth else Vector3.INF
		tracks[i].advance(nodes[i],pose,dt,(i==1 and not g.seat[1]) or (i==2 and driving),13. if smooth else 0.,continued)
	if g.moving_job():
		for i in 2:
			if g.in_cab(i):
				g.players[i].position = g.truck.transform*Vector3(-.59 if g.driver==i else .59,1.1,g.seat_z())
				tracks[i].clear()
	for i in cargo:
		g.loads[i].transform = g.truck.transform*cargo[i]
	if g.job==g.Job.MOVE and g.belted:
		g.sofa.transform = g.truck.transform*g.target[2].affine_inverse()*g.target[3]
