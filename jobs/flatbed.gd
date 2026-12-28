extends RefCounted
## Sliding tow tray. The carrier keeps its roadside controls until the car
## actually reaches the ramp. From there each axle follows the moving deck.
## Four fields unused on a coupled TOW already travel with every rig frame:
## reach = metres along the tray, height = deployed fraction, yaw_arm =
## payout velocity, magnetic = pawl released. No extra vehicle packets.
const V = preload("res://jobs/vehicle_art.gd")
const Space = preload("res://jobs/space.gd")
const Winch = preload("res://jobs/winch.gd")
const CAPACITY := 2250.
const HINGE := 2.03
const LIP := 3.27
const END := 3.71
const CRADLE := .02
const LIMIT := 1.72

static func fits(car) -> bool:
	return car.spec[0]<=2.30 and car.spec[1]<=3.96 and car.dynamics.mass(car)<=CAPACITY

static func aligned(tug,car) -> bool:
	var mid: Vector3 = tug.transform.affine_inverse()*car.position
	var nose: float = mid.z-car.spec[1]*.5
	return absf(mid.x)<.26 and absf(car.basis.z.dot(tug.basis.z))>.98 and nose>3.2 and nose<4.96

static func winding(tug) -> bool:
	return tug.pilot>=0 and (tug.site.game.acting[tug.pilot] or tug.controls.y<-.15) and tug.controls_cab.running()

# When the driver is remote the stop input comes back about one full
# feedback cycle after the length it refers to. Close to the tray, allow
# about 72 cm per cycle. Long pulls, manual payout, a locked load and a
# local lever keep their normal speed. Held input can still load the deck.
static func reel_speed(tug,requested: float) -> float:
	if tug.pilot!=1 or tug.reach>=LIMIT+2.78 or requested<=0.: return requested
	var cycle: float = tug.site.game.input_delay
	if cycle<=.28: return requested
	var cap := .72/(cycle+.06)
	if requested<=cap: return requested
	var other = Winch.other(tug)
	if not other or not fits(other) or Winch.resistance(other): return requested
	return lerpf(cap,requested,smoothstep(LIMIT+1.52,LIMIT+2.78,tug.reach))

static func catch_axles(tug) -> bool:
	if not tug.operating or tug.reach>LIMIT or not winding(tug) or tug.dynamics.blocked: return false
	var car = Winch.other(tug)
	if not car or not fits(car) or Winch.resistance(car) or not aligned(tug,car) or absf(car.speed)>3. or absf(tug.speed)>.42: return false
	var deck := Space.pose(tug.site,tug.plate)
	var z: float = (car.position-deck.origin).dot(tug.basis.z)
	# Coordinates along the angled ramp differ from horizontal separation.
	# Project both axles back onto the approach line. The road solver has
	# already advanced this car for this tick. Engage at near-zero speed.
	var aligned_pose := place(tug,car,z,0.,0.)
	z += (car.position-aligned_pose.origin).dot(tug.basis.z)
	Winch.release(tug)
	tug.attached = true
	tug.reach = z
	tug.height = 1.
	tug.magnetic = false
	tug.yaw_arm = 0.
	car.dynamics.bind_to(car,tug,car.dynamics.BED)
	tug.update_gear()
	tug.contacts.sync_guard()
	return true

static func restore_allowed(tug,car) -> bool:
	return tug.kind==V.TOW and tug.attached and tug.snare<0 and tug.site.code in ["yard","village"] and fits(car) and tug.reach>=0. and tug.reach<=6. and tug.height>=0. and tug.height<=1.

static func clear(tug):
	tug.attached = false
	tug.reach = .64
	tug.height = 0.
	tug.yaw_arm = 0.
	tug.magnetic = false
	tug.update_gear()
	tug.contacts.sync_guard()

static func recover(tug):
	if absf(tug.speed)>.42 or tug.dynamics.kick.length()>.5: return
	# Mechanical release works without fuel. Never drop the car into the cab.
	tug.operating = true
	tug.open = true
	tug.magnetic = true
	tug.site.latch()

static func command(tug,key: String):
	if absf(tug.speed)>.42 or tug.dynamics.kick.length()>.5: return
	if key=="strap" and not tug.controls_cab.running(): return
	if key=="strap":
		if tug.operating and tug.reach>CRADLE: return
		tug.operating = not tug.operating
		tug.open = tug.operating
		tug.magnetic = false
		tug.yaw_arm = 0.
		tug.speed = 0.
	elif key=="punch" and tug.operating:
		tug.magnetic = not tug.magnetic
	elif key=="grab":
		tug.magnetic = false
	else:
		return
	tug.site.latch()

static func steer(tug,dt: float):
	tug.height = move_toward(tug.height,1. if tug.operating else 0.,dt*1.22)
	tug.steer(dt,Vector2.ZERO if tug.operating or tug.height>0. else tug.controls)

# Transfer each axle gradually as it crosses the lip. The inclined tray
# rests partly on its own ramp until the hydraulic cylinder retracts.
static func share(tug,car) -> float:
	var axle: float = car.spec[1]*.32
	return 1.-.5*(smoothstep(LIP,END,tug.reach-axle)+smoothstep(LIP,END,tug.reach+axle))

static func wheel(tug,top: Transform3D,bridge: Transform3D,x: float,z: float) -> Vector3:
	if z<=HINGE:
		var on_top := top*Vector3(x,.112,z)
		on_top.y = maxf(on_top.y,tug.site.game.floor_at(on_top))
		return on_top
	var foot := bridge*Vector3(x,.085,z-HINGE)
	var level: float = tug.site.game.floor_at(foot)
	foot.y = lerpf(maxf(foot.y,level),level,smoothstep(LIP,END,z))
	return foot

static func place(tug,car,distance: float,x: float,angle: float) -> Transform3D:
	var top := Space.pose(tug.site,tug.plate).orthonormalized()
	if distance==0.:
		return top*Transform3D(Basis(Vector3.UP,angle),Vector3(x,.112,0))
	var bridge := Space.pose(tug.site,tug.tail).orthonormalized()
	var axle: float = car.spec[1]*.32
	var front := wheel(tug,top,bridge,x,distance-axle)
	var back := wheel(tug,top,bridge,x,distance+axle)
	var forward := front.direction_to(back)
	var up := forward.cross(top.basis.x).normalized()
	var axles := Basis(up.cross(forward),up,forward)
	return Transform3D(axles*Basis(Vector3.UP,angle),(front+back)*.5)

# Query the complete swept box and its final orientation. Roll back the
# simulation pose, not just the visible deck, on partial progress.
static func obstructed(car,target: Transform3D) -> bool:
	var delta: Vector3 = target.origin-car.position
	if delta.length_squared()>.00000001:
		# With a sub-millimetre step the engine can cancel the entire
		# movement at the safe margin without returning a collision.
		# Accept only travel actually shared by the load and carrier.
		var margin := minf(.001,delta.length()*.25)
		var bump: KinematicCollision3D = car.move_and_collide(delta,false,margin)
		if bump and bump.get_remainder().length()>.00003: return true
		if car.position.distance_squared_to(target.origin)>.00000001: return true
	return not car.basis.is_equal_approx(target.basis) and car.test_move(Transform3D(target.basis,car.global_position),Vector3.ZERO,null,.001,true)

static func advance(car,tug,dt: float):
	var d = car.dynamics
	if not tug.attached:
		d.fall(car,d.loose_velocity)
		return
	var rate: float = tug.yaw_arm
	if tug.operating and tug.height>=.999:
		var pull := winding(tug)
		if pull: tug.magnetic = false
		if tug.magnetic:
			# Brake released. Gravity and rolling resistance determine the payout.
			var grade: float = -tug.plate.global_basis.z.y
			rate = clampf(rate+dt*(9.81*grade-.23),0.,3.65)
		else:
			var reverse: bool = tug.pilot>=0 and tug.controls.y>.15 and tug.controls_cab.running()
			var goal := -1.79 if pull else 1.52 if reverse else 0.
			rate = move_toward(rate,goal,dt*(4.4 if goal!=0. else 8.))
	else:
		rate = 0.
	var limit: float = END+car.spec[1]*.5
	var next := clampf(tug.reach+rate*dt,0.,limit)
	if next<=CRADLE and rate<0.:
		next = 0.
		rate = 0.
	# Do not keep sweeping a secured, stationary car after the suspension settles.
	if rate==0. and next==0. and tug.tray_origin==tug.transform and tug.height==tug.tray_deploy and d.socket.origin.x==0.:
		var top := Space.pose(tug.site,tug.plate)
		if car.position.distance_squared_to(top*Vector3(0,.112,0))<.00000001 and absf(car.basis.z.dot(top.basis.z))>.999999:
			d.loose_velocity = Vector3.ZERO
			tug.yaw_arm = 0.
			tug.reach = 0.
			return
	var x := move_toward(d.socket.origin.x,0.,.27*dt)
	var yaw: float = d.socket.basis.get_euler().y
	yaw = rotate_toward(yaw,0. if absf(yaw)<PI*.5 else PI,dt*.31)
	var target := place(tug,car,next,x,yaw)
	var before: Transform3D = car.transform
	var hit := obstructed(car,target)
	if hit and tug.height==0. and tug.tray_deploy==0. and tug.transform!=tug.tray_origin:
		# The spring can try to raise a roof even when the wheel motion
		# would back out. Hold the cab suspension and retry that motion.
		car.transform = before
		tug.shell.transform = tug.tray_shell
		target = tug.transform*tug.tray_origin.affine_inverse()*before
		hit = obstructed(car,target)
	if hit:
		# Stop at an overhang or a wall behind the truck. Either direction
		# can be retried after clearing the obstruction.
		car.transform = before
		tug.transform = tug.tray_origin
		tug.height = tug.tray_deploy
		tug.shell.transform = tug.tray_shell
		tug.speed = 0.
		tug.dynamics.kick = Vector3.ZERO
		tug.dynamics.blocked = true
		tug.yaw_arm = 0.
		tug.magnetic = false
		d.loose_velocity = Vector3.ZERO
		tug.update_gear()
		tug.contacts.sync_guard()
		return
	d.loose_velocity = ((target.origin-before.origin)/dt).limit_length(16.)
	d.socket.origin.x = x
	d.socket.basis = Basis(Vector3.UP,yaw)
	car.basis = target.basis
	tug.reach = next
	tug.yaw_arm = rate
	if next>=limit:
		d.unlink(car)
		d.loose_velocity = tug.basis.z*maxf(.8,rate)
		d.settle(car,d.ground_pose(car,car.position,car.rotation.y))
		d.lockout = .45
		tug.site.latch()
	else:
		tug.update_gear()
