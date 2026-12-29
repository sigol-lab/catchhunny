extends RefCounted
## Local playback for the village driver's own wheel. Replay the controls
## that the host hasn't echoed yet. Never advance the real engine, bodies,
## fuel, milestones, collision impulses or damage from this preview.
const LIMIT := 60
const LEAD := 13.5
var car
var history := []
var contact := KinematicCollision3D.new()

func reset():
	if is_instance_valid(car): car.has_forecast = false
	car = null
	history.clear()

func confirm(ack: int):
	while not history.is_empty() and history[0][0]<=ack: history.pop_front()

func step(g,serial: int,axis: Vector2,dt: float):
	var current = g.mounted_body(1) if g.seat[1] and not g.target.is_empty() else null
	if not current or current==g.truck or current.site!=g.street() or not current.can_forecast():
		if car!=null or not history.is_empty(): reset()
		return
	if not is_instance_valid(car) or car!=current or not current.has_forecast:
		reset()
		car = current
	history.append([serial,axis,dt,g.sprinting[1]])
	if history.size()>LIMIT: history.pop_front()
	car.forecast = replay()
	car.has_forecast = true

func replay() -> Transform3D:
	var pose: Transform3D = car.target_pose
	var clear := pose
	var world: Transform3D = car.get_parent().global_transform
	var wheel: float = car.wheel_input
	var speed: float = car.speed
	if is_zero_approx(speed):
		var starting := false
		for entry in history:
			if not is_zero_approx(entry[1].y):
				starting = true
				break
		if not starting: return pose
	var limit: float = car.spec[2]*car.site.traction(car)
	var inertia: float = 1.+car.dynamics.load_kg/490.
	var cab = car.controls_cab
	var clock = car.site.game.hub.calendar if car.site.game.hub else car.site.game.calendar
	var grip: float = clock.grip(car.pilot)
	var scene = car.site.game.hub if car.site.game.hub else car.site.game
	var stalled: bool = scene.life and scene.life.bound and scene.life.routes.engine(car)
	# At rest against a corner, the first 0.8 m of replay might rotate
	# the nose completely clear before the first sweep. Probe the real
	# heading once, before accumulating any turn. Discard only throttle
	# into that face so a subsequent reverse can move immediately.
	var starting_out := absf(speed)<.35
	var blocked := 0.
	for i in history.size():
		var entry: Array = history[i]
		var stick: Vector2 = entry[1]
		var dt: float = entry[2]
		var throttle: float = 0. if stalled else cab.throttle(stick.y)
		var boost: bool = entry[3] and throttle<0.0 and car.can_boost()
		var desired := clampf(-throttle,-.68,1.)*limit*(2. if boost else 1.)
		var accel: float = car.spec[3] if absf(throttle)>=.04 else 8.9
		if boost or absf(speed)>limit: accel *= 1.7
		if absf(speed)>4.: accel *= grip
		if cab.flat and absf(desired)<absf(speed): accel *= .79
		if absf(speed)>12.: accel *= clampf(1.-pose.basis.z.y*signf(speed-desired)*.6,.74,1.2)
		speed = move_toward(speed,desired,dt*accel/inertia)
		wheel = move_toward(wheel,stick.x,dt*4.74)
		if is_zero_approx(speed): continue
		if starting_out:
			var direction := signf(speed)
			if blocked==0.:
				var step := -(world.basis*pose.basis.z)*direction
				if car.test_move(world*pose,step*.04,contact,.001,true) and contact.get_normal().dot(step)< -.1:
					blocked = direction
			if blocked==direction:
				speed = 0.
				continue
			starting_out = false
		var yaw: float = car.steering_rate(wheel,speed)*dt
		pose.basis = pose.basis.rotated(Vector3.UP,yaw)
		pose.origin -= pose.basis.z*speed*dt
		if pose.origin.distance_squared_to(car.target_pose.origin)>LEAD*LEAD: break
		if i+1<history.size() and pose.origin.distance_squared_to(clear.origin)<.64: continue
		pose = car.road_pose(pose)
		# Check the entire chassis, including the corners after turning.
		# A preview must stop at the first solid object, even without packets.
		var sweep := Transform3D(pose.basis,clear.origin)
		if car.test_move(world*sweep,pose.origin-clear.origin,contact,.001,true): break
		clear = pose
	return clear
