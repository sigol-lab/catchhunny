extends RefCounted
## Only the server solves the cable. Both cars remain road bodies with their
## own tyres, suspension, seats and wall sweeps. No transform parenting.
const V = preload("res://jobs/vehicle_art.gd")
const Space = preload("res://jobs/space.gd")
const SAFE := 24000.
const MAX_KG := 7600.
const MIN_LEN := 1.68
const MAX_LEN := 11.5
const TOW_SHIFT := 13
const REAR_BIT := 1<<17
const TOW_MASK := (15<<TOW_SHIFT)|REAR_BIT

static func available(r) -> bool:
	return r.kind==V.TOW and r.site.code in ["yard","village"] and r.available and not r.attached and r.snare<0

static func eye(car,rear: bool) -> Vector3:
	return car.transform*Vector3(0.,.49,(1. if rear else -1.)*(.5*car.spec[1]+.15))

static func lead(r) -> Vector3:
	return r.transform*Vector3(0.,.67,2.05)

static func other(r):
	return r.site.rigs[r.dynamics.tow_id] if r.dynamics.valid(r,r.dynamics.tow_id) else null

static func truck(r):
	return r.site.rigs[r.dynamics.tow_owner] if r.dynamics.valid(r,r.dynamics.tow_owner) else null

static func supported(car) -> bool:
	return car.kind not in [V.MOWER,V.SKATE,V.TROLLEY,V.BOAT] and car.available and car.visible and not car.pinned and not car.controls_cab.raised and not car.attached and car.dynamics.mode==car.dynamics.ROAD and car.dynamics.load_id<0 and car.snare<0 and not car.blade_down and car.pusher<0 and not car.operating and not (car.tool and car.tool.raised())

static func through(r,car,a: Vector3,b: Vector3) -> bool:
	var q := Space.ray(r.site,a,b,1|2)
	q.exclude = [r.get_rid(),car.get_rid()]
	return r.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

static func candidate(r,limit:=MAX_KG) -> Array:
	if not available(r) or not r.operating or r.dynamics.engaged() or r.pinned: return []
	var a := lead(r)
	var best := 1.12
	var pair := []
	for car in r.site.rigs:
		if car==r or not supported(car) or car.dynamics.engaged() or absf(car.speed)>1.6 or car.dynamics.kick.length()>1.6 or car.dynamics.mass(car)>limit: continue
		if car.position.distance_squared_to(r.position)>19.*19.: continue
		for rear in [false,true]:
			var end := eye(car,rear)
			var gap: float = end.distance_to(r.tow_pos)
			if gap>=best or (end-a).dot(r.basis.z)<1.19: continue
			# A far bumper cannot be acquired through the car's cabin.
			if (a-end).dot(end-car.position)<-.1 or not through(r,car,a,end): continue
			pair = [car,rear]
			best = gap
	return pair

# A fixed fork or boom may extend well in front of the bumper. Measure
# the physical contact boxes once at attachment (tools are then interlocked).
# Winding through that contact would make two stopped vehicles push each other.
static func stop_length(car,rear: bool) -> float:
	var opening := 0.
	var end: Vector3 = eye(car,rear)+car.site.global_position
	var axis: Vector3 = car.global_basis.z*(1. if rear else -1.)
	for part in car.contacts.links:
		if not part[0].visible or part[0]==car.contacts.docked: continue
		var box: Transform3D = car.contacts.pose(part)
		var projected: float = absf(box.basis.x.dot(axis))*part[2].size.x+absf(box.basis.y.dot(axis))*part[2].size.y+absf(box.basis.z.dot(axis))*part[2].size.z
		opening = maxf(opening,(box.origin-end).dot(axis)+projected*.5)
	return minf(MAX_LEN,MIN_LEN+opening)

static func hook(r) -> bool:
	var pair := candidate(r)
	if pair.is_empty(): return false
	var car = pair[0]
	var d = r.dynamics
	d.tow_id = car.machine_id
	d.tow_rear = pair[1]
	d.stop_length = stop_length(car,d.tow_rear)
	d.strain = 0.
	d.overload = 0.
	car.dynamics.tow_owner = r.machine_id
	r.tow_pos = eye(car,d.tow_rear)
	# The winch can take up slack, but the first click cannot yank the car.
	r.reach = clampf(lead(r).distance_to(r.tow_pos),MIN_LEN,MAX_LEN)
	r.update_gear()
	r.contacts.sync_guard()
	r.site.latch()
	return true

static func release(body):
	var r = body if body.dynamics.tow_id>=0 else truck(body)
	if not r:
		body.dynamics.tow_owner = -1
		body.dynamics.tow_turn = 0.
		return
	var car = other(r)
	if car and car.dynamics.tow_owner==r.machine_id:
		car.dynamics.tow_owner = -1
		car.dynamics.tow_turn = 0.
	var d = r.dynamics
	d.tow_id = -1
	d.tow_rear = false
	d.stop_length = 0.
	d.strain = 0.
	d.overload = 0.
	r.tilt = 0.
	r.reach = .64
	r.update_gear()
	r.contacts.sync_guard()
	r.site.latch()

static func encode(r) -> int:
	if r.dynamics.tow_id<0: return 0
	return ((r.dynamics.tow_id+1)<<TOW_SHIFT)|(REAR_BIT if r.dynamics.tow_rear else 0)

static func restore(r):
	var d = r.dynamics
	var car = other(r)
	if not car or not available(r) or not supported(car) or car.dynamics.engaged() or r.target_pose.origin.distance_squared_to(car.target_pose.origin)>21.*21. or d.load_id>=0 or d.mode!=d.ROAD or car.dynamics.mass(car)>MAX_KG or r.reach<MIN_LEN-.01 or r.reach>MAX_LEN+.01:
		d.tow_id = -1
		d.tow_rear = false
		d.strain = 0.
		d.overload = 0.
		r.update_gear()
		return
	car.dynamics.tow_owner = r.machine_id
	if not r.site.game.guest_view: d.stop_length = stop_length(car,d.tow_rear)
	r.update_gear()

static func velocity(r) -> Vector3:
	return -r.basis.z*r.speed + r.basis.x*r.lateral + r.dynamics.kick

static func resistance(r) -> bool:
	return r.brake or r.controls_cab.locked()

static func impulse(r,force: Vector3,dt: float):
	var dv: Vector3 = force*dt/maxf(350.,r.dynamics.mass(r))
	if resistance(r) or r.operating: dv *= .09
	# Longitudinal rolling and sideways tyre slip have different friction.
	var rolling: float = -dv.dot(r.basis.z)
	r.speed = clampf(r.speed+rolling,-18.,18.)
	r.dynamics.kick = (r.dynamics.kick+dv+r.basis.z*rolling).limit_length(10.)

static func solve(r,dt: float):
	var d = r.dynamics
	var car = other(r)
	if not car or car.dynamics.tow_owner!=r.machine_id or not available(r) or not supported(car) or car.dynamics.mass(car)>MAX_KG:
		release(r)
		return
	var a := lead(r)
	var b := eye(car,d.tow_rear)
	var span := a.distance_to(b)
	if span>MAX_LEN+2.4 or not through(r,car,a,b):
		release(r)
		return
	var axis := a.direction_to(b)
	var stretch: float = span-r.reach
	var rate := (velocity(car)-velocity(r)).dot(axis)
	# A slack line cannot push. Limit the impulse and shear the coupling if
	# a blocked wheel, wall, or opposed throttles persistently overload it.
	var force := maxf(0.,stretch*17500.+rate*4050.) if stretch>.001 else 0.
	d.strain = clampf(force/SAFE,0.,1.)
	d.overload = clampf(d.overload+dt*(1. if force>SAFE else -2.),0.,1.)
	if d.overload>.46 or stretch>2.65:
		release(r)
		return
	var pull := Vector3(axis.x,0,axis.z)*minf(SAFE,force)
	if force>0.:
		impulse(car,-pull,dt)
		impulse(r,pull,dt)
		var torque: float = (b-car.position).cross(-pull).y
		var leverage: float = maxf(1.,car.spec[1]*car.spec[1]*.23)
		if not resistance(car):
			car.dynamics.tow_turn = clampf(car.dynamics.tow_turn+torque*dt/(car.dynamics.mass(car)*leverage),-1.12,1.12)
	car.dynamics.tow_turn *= exp(-dt*3.6)
	r.tow_pos = b
	r.update_gear()
