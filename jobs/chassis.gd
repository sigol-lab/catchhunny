extends RefCounted
## Authoritative state of one wheeled chassis. Positions are in the field's
## frame. A carrier owns at most one chassis; there are no attachment chains.
const V = preload("res://jobs/vehicle_art.gd")
const Space = preload("res://jobs/space.gd")
const Roll = preload("res://jobs/roll_frame.gd")
const Flight = preload("res://jobs/road_flight.gd")
const WORKER_KG := 70.
const KG := [910.,1570.,2350.,2920.,6950.,9400.,3510.,485.,2830.,45.,36.,280.,960.,
	6320.,2130.,5360.,6240.,8720.,7400.,2910.,3760.,8680.,6220.,4430.,6840.]
enum { ROAD, FORKS, HOOK, BED, AIR, OVERTURNED, FLIGHT }
const FORK_LIMIT := 3500.
const HOOK_LIMIT := 7400.
const WALL_FLAG := 4096
var mode := ROAD
var owner_id := -1
var load_id := -1
var socket := Transform3D.IDENTITY
var first_flight := false
var loose_velocity := Vector3.ZERO
var slide := Vector3.ZERO
var spin := 0.
var resting_on_tool := .0
var lean := 0.
var pitch := 0.
var heading := 0.
var kick := Vector3.ZERO
var lockout := 0.
var load_kg := 0.
var standing := 0
var moment := Vector3.ZERO
var compression := 0.
var sag_rate := 0.
var list := 0.
var trim := 0.
var road_pull := Vector3.ZERO
var grade_pose := Transform3D.IDENTITY
var cached_ground := false
var pending_bind := false
var blocked := false
# A winch is a tensile force between two road bodies. Do not confuse
# it with a rigid load or disable driving the car at the other end.
var tow_id := -1
var tow_owner := -1
var tow_rear := false
var tow_turn := 0.
var stop_length := 0.
var strain := 0.
var overload := 0.

func mass(r) -> float:
	return KG[r.kind]+load_kg+r.tuning.equipment+float(int(r.pilot>=0)+int(r.rider>=0))*WORKER_KG

func roof(r) -> float:
	if r.kind in [V.SKATE,V.TROLLEY,V.MOWER]: return 1.06
	if r.kind==V.FORK: return 2.62
	if r.kind in [V.DIGGER,V.TRACTOR,V.DOZER,V.LOADER]: return 2.96
	if r.kind==V.PICKUP: return 2.12
	return maxf(1.66,r.spec[6]+1.64)

func engaged() -> bool:
	return mode!=ROAD or load_id>=0 or tow_id>=0 or tow_owner>=0

func supported() -> bool:
	return mode in [FORKS,HOOK,BED]

func valid(r,id: int) -> bool:
	return id>=0 and id<r.site.rigs.size() and id!=r.machine_id and is_instance_valid(r.site.rigs[id]) and r.site.rigs[id].available

func support(r):
	return r.site.rigs[owner_id] if valid(r,owner_id) else null

func load_body(r):
	return r.site.rigs[load_id] if valid(r,load_id) else null

func can_lift(r,other,limit: float) -> bool:
	return other!=r and other.site==r.site and other.available and other.visible and other.kind!=V.BOAT and not engaged() and r.snare<0 and not r.pinned and not other.pinned and not other.controls_cab.raised and other.snare<0 and not other.operating and not other.attached and other.pusher<0 and absf(other.speed)<1.75 and not other.dynamics.engaged() and other.dynamics.lockout<=0. and other.dynamics.mass(other)<=limit and not (other.tool and other.tool.raised())

func anchor(carrier,kind: int) -> Transform3D:
	return Space.pose(carrier.site,carrier.bucket if kind==HOOK else carrier.plate).orthonormalized()

func exceptions(r,carrier,on: bool):
	for pair in [[r,carrier],[r,carrier.contacts.guard],[carrier,r.contacts.guard]]:
		if is_instance_valid(pair[1]):
			if on: pair[0].add_collision_exception_with(pair[1])
			else: pair[0].remove_collision_exception_with(pair[1])

func bind_to(r,carrier,kind: int):
	mode = kind
	owner_id = carrier.machine_id
	carrier.dynamics.load_id = r.machine_id
	socket = anchor(carrier,kind).affine_inverse()*r.transform
	slide = Vector3.ZERO
	kick = Vector3.ZERO
	spin = 0.
	loose_velocity = Vector3.ZERO
	r.speed = 0.
	r.lateral = 0.
	r.wheel_input = 0.
	exceptions(r,carrier,true)
	if kind==HOOK:
		socket.origin.y = -roof(r)-.07
	elif kind==FORKS:
		# The visible fork surface is 5 cm above the carriage pivot.
		socket.origin.y = .061
	elif kind==BED:
		socket.origin.y = .16
		socket.basis = Basis(Vector3.UP,socket.basis.get_euler().y)
	r.site.latch()

func unlink(r):
	var carrier = support(r)
	if carrier and carrier.dynamics.load_id==r.machine_id:
		carrier.dynamics.load_id = -1
		exceptions(r,carrier,false)
		if carrier.kind==V.TOW and carrier.attached: carrier.Flatbed.clear(carrier)
	owner_id = -1
	pending_bind = false

func fall(r,velocity: Vector3,angular:=0.):
	unlink(r)
	mode = AIR
	resting_on_tool = .0
	lockout = .42
	spin = clampf(angular,-6.,6.)
	heading = r.rotation.y
	lean = r.rotation.z
	pitch = r.rotation.x
	loose_velocity = velocity.limit_length(22.)
	r.speed = 0.
	r.lateral = 0.
	r.wheel_input = 0.
	kick = Vector3.ZERO

func release(r):
	var load = load_body(r)
	if load and load.dynamics.owner_id==r.machine_id:
		load.dynamics.fall(load,load.dynamics.loose_velocity)
	load_id = -1

func ground_pose(r,pos: Vector3,yaw: float) -> Transform3D:
	pos.y = 0.
	return r.road_pose(Transform3D(Basis(Vector3.UP,yaw),pos))

func settle(r,ground: Transform3D):
	mode = ROAD
	r.pinned = false
	r.transform = ground
	kick = Vector3(loose_velocity.x,0,loose_velocity.z).limit_length(7.)
	loose_velocity = Vector3.ZERO
	r.bounce = .084
	spin = 0.
	lean = 0.
	pitch = 0.
	r.update_gear()
	r.contacts.sync_guard()

func restore_on_ground(r):
	unlink(r)
	release(r)
	mode = ROAD
	kick = Vector3.ZERO
	loose_velocity = Vector3.ZERO
	spin = 0.
	lean = 0.
	pitch = 0.
	lockout = .35
	cached_ground = false

# Keep the normal 14-word rig and 8-word public-car layouts. Only off-road
# poses repurpose speed and steering. The negative crew marker cannot occur
# in legacy snapshots. 24-bit integers remain exact after division by 32.
func encode(r,f: PackedFloat32Array,crew: int,words:=14):
	if mode==ROAD: return
	if mode==AIR:
		Roll.pack(r,f,f.size()-words,crew)
		return
	if mode==FLIGHT:
		Flight.pack(r,f,f.size()-words,crew)
		return
	var angles: Vector3 = r.rotation
	var roll_bits := roundi(angles.z*4096./TAU)&4095
	var pitch_bits := roundi(angles.x*4096./TAU)&4095
	var k := f.size()-words
	f[k+3] = float(roll_bits|(pitch_bits<<12))/32.
	f[k+4] = r.position.y
	f[k+6] = -float(crew+((owner_id+1)<<12)+(mode<<16)+1)

func decode(r,f: PackedFloat32Array,k: int) -> Transform3D:
	var marker := -int(f[k+6])-1
	var tag := marker>>16 if marker>=0 else ROAD
	if tag==Roll.TAG and Roll.supported(f,k): return Roll.unpack(r,f,k,marker)
	if tag==AIR:
		# Earlier checkpoints hold only the orientation for detached cars.
		spin = 0.
		loose_velocity = Vector3.ZERO
	if tag==FLIGHT and f[k+2]>=0. and f[k+2]<524288. and f[k+3]>=0. and f[k+3]<524288. and absf(f[k+4])<512.:
		return Flight.unpack(r,f,k,marker)
	var ground := Transform3D(Basis(Vector3.UP,f[k+2]),Vector3(f[k],0,f[k+1]))
	if tag<1 or tag>OVERTURNED or absf(f[k+4])>512 or f[k+3]<0 or f[k+3]>=524288:
		mode = ROAD
		owner_id = -1
		pending_bind = false
		return r.road_pose(ground)
	mode = tag
	owner_id = ((marker>>12)&15)-1 if supported() else -1
	var bits := roundi(f[k+3]*32.)
	heading = f[k+2]
	lean = wrapf((bits&4095)*TAU/4096.,-PI,PI)
	pitch = wrapf((bits>>12)*TAU/4096.,-PI,PI)
	ground.origin.y = f[k+4]
	ground.basis = Basis.from_euler(Vector3(pitch,heading,lean))
	pending_bind = supported()
	return ground

# Contacts and loading --------------------------------------------------------
func fork_under(r,car) -> bool:
	var where := anchor(r,FORKS)
	var center: Vector3 = where.affine_inverse()*car.position
	if absf(center.x)>.57 or center.z>-.68 or center.z< -1.55 or absf(center.y+.16)>.14: return false
	# Require both tines to actually reach under the wheelbase.
	var inv: Transform3D = car.transform.affine_inverse()*where
	for side in [-.44,.44]:
		var tip: Vector3 = inv*Vector3(side,.06,center.z)
		if absf(tip.x)>car.spec[0]*.47 or absf(tip.z)>car.spec[1]*.43: return false
	return true

func fork_target(r,limit:=FORK_LIMIT):
	if r.height>.33 or engaged() or r.snare>=0: return null
	for car in r.site.rigs:
		if car.position.distance_squared_to(r.position)<15 and can_lift(r,car,limit) and fork_under(r,car):
			return car
	return null

func try_forks(r):
	if r.height<.145: return
	var car = fork_target(r)
	if car: car.dynamics.bind_to(car,r,FORKS)

func hook_target(r,limit:=HOOK_LIMIT):
	var hook := anchor(r,HOOK)
	var best := 1.4 if r.magnetic else 1.13
	var picked
	for car in r.site.rigs:
		if not can_lift(r,car,limit): continue
		var gap: Vector3 = hook.origin-car.position
		gap.y -= car.dynamics.roof(car)
		if gap.y<-.55 or gap.length()>=best: continue
		best = gap.length()
		picked = car
	return picked

func try_hook(r) -> bool:
	var picked = hook_target(r)
	if not picked: return false
	picked.dynamics.bind_to(picked,r,HOOK)
	r.height = maxf(r.height,picked.position.y-r.position.y+picked.dynamics.roof(picked)+.07)
	r.update_gear()
	return true

func on_bed(r,pos: Vector3) -> bool:
	if loose_velocity.y>0. or r.spec[0]>2.39 or r.spec[1]>4.09: return false
	for tipper in r.site.rigs:
		if tipper.kind!=V.TIPPER or tipper==r or not tipper.available or tipper.dynamics.engaged() or tipper.height>.31 or r.site.cargo_count(tipper)>0: continue
		var where := anchor(tipper,BED)
		var local: Vector3 = where.affine_inverse()*pos
		if absf(local.x)>.54 or absf(local.z+1.8)>.75 or local.y>.19 or local.y<-.24: continue
		if absf(where.basis.z.dot(r.basis.z))<.88 and r.spec[1]>2.37: continue
		bind_to(r,tipper,BED)
		socket.origin.x = clampf(local.x,-.12,.12)
		socket.origin.z = clampf(local.z,-1.99,-1.63)
		r.transform = where*socket
		return true
	return false

func prime(r):
	# The world-space load already includes suspension displacement. Rebuild
	# the carrier before measuring its socket or each resume will sink it.
	if load_kg<=0.: return
	var center := moment/maxf(load_kg,1.)
	var ratio := spring_ratio(r,center,true)
	compression = ratio*.21
	sag_rate = 0.
	list = clampf(-center.x*ratio*.18,-.19,.19)
	trim = clampf(center.z*ratio*.079,-.13,.13)
	r.body_roll = weight_shift(r,0.)*.061
	r.shell.position.y = -compression
	r.shell.rotation.z = list-r.body_roll*.59
	r.brake_pitch = 0.
	r.pitch_rate = 0.
	r.shell.rotation.x = trim
	r.sync_roof()
	r.update_gear()
	r.contacts.sync_guard()

func restore_binding(r):
	pending_bind = false
	var carrier = support(r)
	if carrier and carrier.dynamics.mode==ROAD and carrier.dynamics.load_id in [-1,r.machine_id] and ((mode==HOOK and carrier.kind==V.CRANE) or (mode==FORKS and carrier.kind==V.FORK) or (mode==BED and (carrier.kind==V.TIPPER or (carrier.kind==V.TOW and carrier.Flatbed.restore_allowed(carrier,r))))):
		carrier.dynamics.prime(carrier)
		var frame := anchor(carrier,mode)
		if frame.origin.distance_squared_to(r.position)<36:
			carrier.dynamics.load_id = r.machine_id
			socket = frame.affine_inverse()*r.transform
			slide = Vector3.ZERO
			if mode==BED:
				socket.origin.y = .16
				socket.basis = Basis(Vector3.UP,socket.basis.get_euler().y)
			if mode==FORKS:
				socket.origin.y = .061
			if mode==HOOK:
				socket.origin.y = -roof(r)-.07
				socket.basis = Basis(Vector3.UP,socket.basis.get_euler().y)
			exceptions(r,carrier,true)
			return
	fall(r,Vector3.ZERO)

func ride_load(r,dt: float):
	var carrier = support(r)
	if not carrier or carrier.dynamics.load_id!=r.machine_id or carrier.dynamics.mode!=ROAD:
		fall(r,loose_velocity)
		return
	if mode==BED and carrier.kind==V.TOW:
		carrier.Flatbed.advance(r,carrier,dt)
		return
	var where := anchor(carrier,mode)
	var ground := ground_pose(r,r.position,r.rotation.y)
	if mode==FORKS:
		# Both unrestrained forks and raised, top-heavy loads can slip.
		var lateral_force: float = carrier.turn_rate()*carrier.speed
		slide.x = move_toward(slide.x,signf(lateral_force)*maxf(0.,absf(lateral_force)-3.4),dt*6.)
		slide.z = move_toward(slide.z,minf(0.,carrier.surge+7.)*.3,dt*4.)
		socket.origin += slide*dt
		if absf(socket.origin.x)>.89 or socket.origin.z< -1.7:
			fall(r,loose_velocity,signf(-slide.x)*1.12)
			return
		var clearance: float = (where*socket).origin.y-ground.origin.y
		# At the bottom stop the chassis can unload before the tyre
		# reaches the ground. Never detach a load hanging over a drop.
		if (carrier.height<=.117 and clearance<.19) or (where.origin.y-ground.origin.y<.139 and clearance<=.052):
			unlink(r)
			settle(r,ground)
			return
	elif mode==BED:
		var gravity: float = 9.81*sin(carrier.height)
		var friction: float = 2.05*cos(carrier.height)
		slide.z = maxf(0.,slide.z+(gravity-friction)*dt)
		socket.origin.z += slide.z*dt
		if not carrier.open and socket.origin.z<=-r.spec[1]*.5+.01:
			socket.origin.z = minf(socket.origin.z,-r.spec[1]*.5)
			slide.z = 0.
	var next := where*socket
	if mode==BED and socket.origin.z>-.18:
		# The rear wheels touch first. The front axle remains supported at
		# the lip until it has physically cleared the truck and its gate.
		var half: float = r.spec[1]*.5
		var travel: float = socket.origin.z
		var angle: float = clampf(atan2(maxf(0.,where.origin.y-ground.origin.y+.16),half+travel),0.,carrier.height)
		var out := Basis(Vector3.UP,carrier.rotation.y)
		var slope := out*Basis(Vector3.RIGHT,angle)
		next.basis = slope*socket.basis
		next.origin = where.origin+slope*socket.origin
		next.origin.y = maxf(next.origin.y,ground.origin.y+sin(angle)*half)
		if travel>half+.56:
			fall(r,out.z*maxf(2.,slide.z)-carrier.basis.z*carrier.speed)
			return
	if mode==HOOK:
		var half_height := roof(r)+.07
		var angle := Vector3(carrier.sway.y*.125,0,-carrier.sway.x*.125).limit_length(.25)
		next.basis = Basis.from_euler(angle)*socket.basis
		socket.origin = socket.origin.move_toward(Vector3.DOWN*half_height,dt*2.4)
		next.origin = where.origin+socket.origin
		var clearance: float = ground.origin.y+.5*r.spec[0]*absf(next.basis.x.y)+.5*r.spec[1]*absf(next.basis.z.y)
		if next.origin.y<clearance:
			next.origin.y = clearance
			carrier.height = next.origin.y-carrier.position.y+half_height
			carrier.update_gear()
	var delta: Vector3 = next.origin-r.position
	loose_velocity = (delta/dt).limit_length(16.)
	var bump: KinematicCollision3D
	if delta.length_squared()>.00000001:
		bump = r.move_and_collide(delta)
	if bump and bump.get_remainder().length()>.003 and not (mode==HOOK and bump.get_collider() is V and bump.get_collider().kind==V.TIPPER):
		# Never pull a car through a wall. Let it drop from the point of contact.
		if bump.get_normal().y<.65 or delta.length()>.32:
			fall(r,Vector3.ZERO)
			return
		if mode==HOOK:
			carrier.height = r.position.y-carrier.position.y+roof(r)+.07
			carrier.update_gear()
	else:
		r.basis = next.basis
	if mode==FORKS and r.position.y<ground.origin.y+.038:
		unlink(r)
		settle(r,ground)

# The pickup roof, tailgate and open doors can be higher than the
# lifting socket. Project each real box onto the road normal during a
# rollover so a cab cannot hover while trying to turn through the road.
func support_height(r,axes: Basis,normal: Vector3,estimate: float) -> float:
	var down := axes.transposed()*(-normal)
	var depth := 0.
	for child in r.get_children():
		if child is CollisionShape3D and not child.disabled and child.shape is BoxShape3D:
			var shape: BoxShape3D = child.shape
			var axis: Vector3 = child.basis.transposed()*down
			var extent: float = child.position.dot(down)+shape.size.dot(axis.abs())*.5
			if extent>depth: depth = extent
		elif child is CollisionShape3D and not child.disabled and child.shape is CylinderShape3D:
			var tyre: CylinderShape3D = child.shape
			var axial := absf(down.dot(child.basis.y))
			var radius := sqrt(maxf(0.,1.-axial*axial))*tyre.radius
			depth = maxf(depth,child.position.dot(down)+radius+tyre.height*axial*.5)
	return maxf(estimate,depth/maxf(.25,normal.y))

# A slipping, tilted vehicle can roll over a shallow steel lip. Repeated
# inelastic slides between the tyre and boom used to consume all forward
# motion and leave a car suspended in AIR. Spend only the kinetic energy
# of motion along the wheels. Sweep both legs, never snap through a guard.
func ride_over_link(r,bump: KinematicCollision3D,dt: float) -> bool:
	if absf(lean)<.14 or absf(lean)>1.35 or absf(spin)>.08: return false
	var guard = bump.get_collider()
	if not (guard is StaticBody3D and guard.get_parent() is V and guard.get_parent().contacts.guard==guard): return false
	var axis := Vector3.BACK.rotated(Vector3.UP,heading)
	var speed := axis.dot(loose_velocity)
	# Require enough energy to clear a 57 cm sill. A powered
	# moving arm supplies its own impulse in LinkContacts.resolve.
	if speed*speed<19.62*.57 or bump.get_normal().y<.34: return false
	var carrier = guard.get_parent()
	if not idle_tool(carrier): return false
	var rest := bump.get_remainder()
	var origin: Transform3D = r.global_transform
	var step := minf(.104,minf(dt*absf(speed)*1.5,speed*speed/19.62))
	if r.test_move(origin.translated(Vector3.UP*step),rest): return false
	var low := .0
	for k in 6:
		var mid := (step+low)*.5
		if r.test_move(origin.translated(Vector3.UP*mid),rest): low = mid
		else: step = mid
	var lift := Vector3.UP*step
	if r.test_move(origin,lift): return false
	r.move_and_collide(lift)
	r.move_and_collide(rest)
	loose_velocity += axis*signf(speed)*(sqrt(maxf(0.,speed*speed-19.62*step))-absf(speed))
	loose_velocity.y = maxf(loose_velocity.y,.0)
	return true

func idle_tool(carrier) -> bool:
	if absf(carrier.speed)>.15 or carrier.dynamics.mode!=ROAD: return false
	if carrier.pilot>=0 and carrier.site.game.motion[carrier.pilot].length_squared()>.004: return false
	return true

func lodged() -> bool:
	return mode==AIR and resting_on_tool>=1.25

func airborne(r,dt: float):
	loose_velocity.y = maxf(-22.,loose_velocity.y-dt*9.81)
	var previous := lean
	var old_pitch := pitch
	lean += spin*dt
	pitch = move_toward(pitch,0.,dt*.82)
	var delta := loose_velocity*dt
	var ground := ground_pose(r,r.position+delta,heading)
	var reach: float = r.spec[0]*.5
	var top := roof(r)
	var projected: float = absf(sin(lean))*reach+maxf(0.,-cos(lean))*top+absf(sin(pitch))*r.spec[1]*.5
	var rot := Basis.from_euler(Vector3(pitch,heading,lean))
	if absf(lean)>.01 or absf(spin)>.001:
		projected = support_height(r,rot,ground.basis.y,projected)
	var bottom: float = ground.origin.y+projected
	var touching: bool = r.position.y+delta.y<=bottom+.005
	if not touching and loose_velocity.y<=0. and absf(spin)>.0001:
		# The pivot is still touching even when the new support edge is
		# lower than gravity alone could move the hub in one 60 Hz step.
		var old_floor: float = ground.origin.y+absf(sin(previous))*reach+maxf(0.,-cos(previous))*top+absf(sin(old_pitch))*r.spec[1]*.5
		old_floor = ground.origin.y+support_height(r,r.basis,ground.basis.y,old_floor-ground.origin.y)
		touching = absf(r.position.y-old_floor)<.068 and r.position.y-bottom<.19
	if touching:
		delta.y = bottom-r.position.y
	if loose_velocity.y<=0. and absf(lean)<.32 and on_bed(r,r.position+delta): return
	# During a rollover the rolling edge advances along the ground.
	# Resolve the vertical arc even if a tool is still pushing horizontally.
	if touching and absf(spin)>.001:
		delta += ground.basis.x*signf(-spin)*absf(cos(lean)-cos(previous))*reach
	# On the descending arc rotate off the old corner before sweeping
	# downwards. Sweeping the old silhouette would collide with the road
	# underneath and stop a slow roll from returning to the tyres.
	if touching and delta.y<0. and absf(spin)>.0001: r.basis = rot
	var bump: KinematicCollision3D = r.move_and_collide(delta)
	# A raised link may actually be supporting a car. The driver can
	# request recovery only after sustained, nearly stationary contact.
	var stable := false
	if not touching and bump and absf(spin)<.15 and loose_velocity.length_squared()<.192:
		var support = bump.get_collider()
		if support is StaticBody3D and support.get_parent() is V:
			var carrier = support.get_parent()
			stable = carrier.contacts.guard==support and idle_tool(carrier)
	resting_on_tool = minf(2.,resting_on_tool+dt) if stable else .0
	if touching and bump and (absf(bump.get_normal().y)<.42 or absf(bump.get_position().y-r.site.global_position.y-ground.origin.y)<.045):
		r.position.y = bottom
	if bump:
		var n := bump.get_normal()
		if not touching and ride_over_link(r,bump,dt):
			r.basis = rot
			return
		if n.y>.6 and not touching:
			if on_bed(r,r.position): return
			# Keep the component of gravity tangent to an angled roof or
			# raised bucket. Clearing Y every tick would pin the chassis to
			# the implement and send it sideways in the wrong direction.
			loose_velocity = loose_velocity.slide(n)
			var guard = bump.get_collider()
			if guard is StaticBody3D and guard.get_parent() is V and guard.get_parent().contacts.guard==guard:
				# One rim of a raised tool is not a flat floor. Keep the
				# unspent part of the motion, projected along the contact.
				var shape = bump.get_collider_shape()
				if shape is CollisionShape3D and shape.shape is BoxShape3D and absf(spin)<1.2 and absf(lean)>.14:
					# The two normals at an elbow can be opposed. Gravity
					# still rolls an overhanging centre off a narrow link.
					var half: float = shape.shape.size.x*.5
					var com: Vector3 = r.global_position+r.global_basis.y*top*.43
					var arm: float = shape.global_basis.x.dot(com-shape.global_position)
					var overhang := absf(arm)-half
					var along := rot.z.slide(n).normalized()
					var lean_side: float = signf(along.dot(com-bump.get_position()))
					if overhang>.18 and lean_side*along.dot(loose_velocity)<3.6:
						loose_velocity += along*lean_side*minf(1.,overhang/.8)*dt*9.81
				var rest := loose_velocity*dt*clampf(bump.get_remainder().length()/maxf(.00001,delta.length()),0.,1.)
				for i in 3:
					if rest.length_squared()<.0000001: break
					var next: KinematicCollision3D = r.move_and_collide(rest)
					if not next: break
					var normal := next.get_normal()
					rest = next.get_remainder().slide(normal)
					if loose_velocity.dot(normal)<0.: loose_velocity = loose_velocity.slide(normal)
			if n.y>.99 and loose_velocity.length_squared()<.15:
				# A flat obstruction has no downhill direction.
				loose_velocity += Vector3.BACK.rotated(Vector3.UP,heading)*1.5
		else:
			# An oblique impact dissipates energy once. Reapplying that
			# impulse at 60 Hz can pin a tilted truck to a second cab.
			# During sustained contact keep gravity along the sliding edge.
			var drag := .65
			if not touching and n.y>.2 and bump.get_collider() is V and absf(loose_velocity.dot(n))<.4:
				drag = exp(-dt*3.35)
			loose_velocity = loose_velocity.slide(n)*drag
	if not touching and absf(spin)>.001 and r.test_move(Transform3D(rot,r.global_position),Vector3.ZERO,null,.001,true):
		lean = previous
		spin *= -.24
	else:
		r.basis = rot
	if not touching: return
	if absf(lean)<.01 and absf(spin)<.24:
		ground.origin.x = r.position.x
		ground.origin.z = r.position.z
		settle(r,ground)
		return
	# Gravity acts around the outer tyre. It restores small deflections and
	# finishes a rollover once the centre of mass crosses the support edge.
	var turn := signf(lean) if absf(lean)>.001 else signf(spin)
	var edge := atan2(reach,top*.48)
	var rolled := absf(lean)>edge
	var dest := turn*PI if rolled else 0.
	spin += (1. if rolled else -1.)*turn*dt*6.8
	spin = clampf(spin,-6.,6.)
	loose_velocity = Vector3(loose_velocity.x,0,loose_velocity.z).move_toward(Vector3.ZERO,dt*6.)
	if (rolled and absf(lean)>=PI) or (not rolled and previous*lean<0.) or (absf(lean-dest)<.012 and absf(spin)<.55):
		if rolled:
			mode = OVERTURNED
			r.controls_cab.rollover()
			lockout = .36
			lean = turn*PI
			spin = 0.
			r.pinned = true
			loose_velocity = Vector3.ZERO
			ground.origin.x = r.position.x
			ground.origin.z = r.position.z
			var inverted := ground.rotated_local(Vector3.BACK,turn*PI)
			inverted.origin.y += support_height(r,inverted.basis,ground.basis.y,top)
			r.transform = inverted
		else:
			settle(r,ground)

func advance(r,dt: float):
	if pending_bind: restore_binding(r)
	if supported(): ride_load(r,dt)
	elif mode==AIR: airborne(r,dt)
	elif mode==FLIGHT: Flight.advance(r,dt)
	else: return
	r.update_gear()
	r.contacts.sync_guard()

# Ground response -----------------------------------------------------------
func clear_payload():
	standing = 0
	load_kg = 0.
	moment = Vector3.ZERO

func add_mass(r,weight: float,position: Vector3):
	load_kg += weight
	moment += (r.transform.affine_inverse()*position)*weight

func add_standing(r,feet: Vector3,remote: bool):
	var frame: Transform3D = r.target_pose if remote else r.transform
	standing += 1
	load_kg += WORKER_KG
	moment += (frame.affine_inverse()*(feet+Vector3.UP*.78))*WORKER_KG

func spring_load(r) -> float:
	# Deployed stabilisers take most of the static moment off the springs.
	# Use this response in both live motion and restored crane geometry.
	var share := .22 if r.operating and not r.stands.is_empty() else 1.
	if r.kind==V.TOW and r.attached: share = 1.-r.height*.81
	return share*load_kg/(KG[r.kind]*.32+load_kg)

func spring_ratio(r,center: Vector3,reloading:=false) -> float:
	var ratio: float = spring_load(r)/r.tuning.stiffness
	if r.kind==V.FORK and (load_id>=0 or reloading) and center.z<-.68:
		# Until the load clears the ground its wheels take some weight.
		# Limit heave plus pitch at its centre to the available fork travel.
		# The nominal payload (mass, steering and overload checks) is unchanged.
		var drop := .21+.079*center.z*center.z
		ratio = minf(ratio,r.height*.85/drop)
	return ratio

func suspension(r,dt: float):
	if load_kg==0. and absf(sag_rate)+absf(compression)+absf(list)+absf(trim)<.00001: return
	var center := moment/maxf(load_kg,1.)
	var ratio := spring_ratio(r,center)
	var response := 1.-exp(-minf(dt,.1)*10.)
	var steps := maxi(1,ceili(dt*120.))
	var h := minf(dt,.084)/steps
	for j in steps:
		sag_rate += ((ratio*.21-compression)*260.*r.tuning.stiffness-sag_rate*19.5*sqrt(r.tuning.stiffness))*h
		compression = clampf(compression+sag_rate*h,-.021,.255)
	list = lerpf(list,clampf(-center.x*ratio*.18,-.19,.19),response)
	trim = lerpf(trim,clampf(center.z*ratio*.079,-.13,.13),response)

# Effective side acceleration at the tyres relative to the combined centre
# of mass. Heavy off-centre cargo raises the outside load before a turn.
func weight_shift(r,turn_force: float) -> float:
	if load_kg<=0. or r.kind==V.BOAT: return 0.
	var total := mass(r)
	var center_height := maxf(.22,(KG[r.kind]*roof(r)*.36+moment.y)/total+r.tuning.height)
	var track: float = maxf(.32,r.spec[0]*.44)
	return clampf((moment.x/total+center_height*turn_force/9.81)/track,-1.8,1.8)

func grip_break(r,dt: float) -> Vector3:
	if r.site.code=="village" and not (r.brake or r.controls_cab.locked() or r.operating or r.pinned or r.kind==V.BOAT):
		if not cached_ground or grade_pose!=r.transform:
			cached_ground = true
			grade_pose = r.transform
			var normal: Vector3 = r.basis.y
			road_pull = Vector3(normal.x,0,normal.z)
			var grade := road_pull.length()
			if grade>.001:
				road_pull *= 9.81*maxf(0.,grade-.075)/grade
			else:
				road_pull = Vector3.ZERO
		if not road_pull.is_zero_approx():
			var slip := road_pull
			if r.controls_cab.gear!=r.controls_cab.NEUTRAL:
				slip = slip.move_toward(Vector3.ZERO,1.16)
			if r.pilot>=0 and absf(r.controls.y)>.1: slip *= .32
			kick = (kick+slip*dt).limit_length(13.)
			kick = kick.move_toward(Vector3.ZERO,dt*(.025+kick.length()*.19))
			return kick
	if not kick.is_zero_approx():
		kick = kick.move_toward(Vector3.ZERO,dt*(12. if r.brake or r.controls_cab.locked() else 2.8 if tow_owner>=0 else 5.6))
	return kick

func collide(r,other,normal: Vector3,point: Vector3) -> float:
	if other.dynamics.mode!=ROAD or mode!=ROAD: return 0.
	var axis := Vector3(normal.x,0,normal.z).normalized()
	var a: Vector3 = -r.basis.z*r.speed+kick
	var b: Vector3 = -other.basis.z*other.speed+other.dynamics.kick
	var closing: float = (b-a).dot(axis)
	if closing<=.12: return 0.
	var ma := mass(r)
	var mb: float = other.dynamics.mass(other)
	if other.brake or other.controls_cab.locked(): mb *= 1.8
	var impulse: float = (1.12*closing)/(1./ma+1./mb)
	var next := a+axis*(impulse/ma)
	var shove := -axis*(impulse/mb)
	r.speed = -next.dot(r.basis.z)
	kick = (next+r.basis.z*r.speed).limit_length(14.)
	other.dynamics.kick = (other.dynamics.kick+shove).limit_length(16.)
	other.bounce = maxf(other.bounce,minf(.21,closing*.015))
	other.controls_cab.impact(shove.length(),point)
	if shove.length()>6. and other.glass.size()>=4: other.broken = other.controls_cab.pane(other.broken,4)
	if shove.length()>11.:
		other.dynamics.tip(other,shove,point,shove.length()*.33)
	return closing

# Use the road's upward normal and the roof as the pivot. Inverted
# cars have a reversed local X axis, but their front still faces the
# same way. Assign the equivalent sign of PI before unwinding so an
# initial contact never snaps to the opposite side of the arc.
func lever(r,point: Vector3,velocity: Vector3,hydraulic: bool) -> bool:
	if mode!=OVERTURNED or not r.pinned or lockout>0.: return false
	var ground := ground_pose(r,r.position,r.rotation.y)
	var arm: Vector3 = ground.affine_inverse()*r.site.to_local(point)
	var push := ground.basis.transposed()*velocity
	var high := clampf(arm.y,0.,r.position.y-ground.origin.y)
	var width: float = r.spec[0]*.5
	var side := clampf(arm.x,-width,width)
	# An upward force off centre, or a sideways push far from the
	# roof, has greater leverage than contact near the ground.
	var lift := maxf(0.,push.y)*2.65 if hydraulic else 0.
	var torque := side*lift-high*push.x
	# Approximate inertia about the roof contact from the width of the
	# body and the distance to its centre. A short cart responds very
	# differently from a truck even for the same approach velocity.
	var half_height: float = (r.position.y-ground.origin.y)*.5
	var inertia := maxf(.6,half_height*half_height+width*width/3.)
	var impulse := absf(torque)*sqrt(1070./(mass(r)*inertia))
	if impulse<1.25: return false
	var direction := signf(torque)
	var carry := ground.basis.x*push.x*.23+ground.basis.z*push.z*.08
	r.pinned = false
	fall(r,carry.limit_length(3.2),direction*minf(6.,impulse))
	lean = -direction*PI
	r.site.latch()
	return true

func tip(r,force: Vector3,point: Vector3,strength: float) -> bool:
	if engaged() or r.pinned or r.operating or r.attached or r.snare>=0 or r.kind==V.BOAT or (r.tool and r.tool.raised()): return false
	var offset: Vector3 = r.to_local(point)
	var cross_force: float = force.dot(r.global_basis.x)
	var torque: float = offset.x*force.y-clampf(offset.y-.84,-.8,1.6)*cross_force
	if absf(torque)<.5: return false
	var energy := strength*sqrt(1070./mass(r))
	if energy<3.1: return false
	var turn := signf(torque)
	fall(r,(force*.56+Vector3.UP*minf(2.75,energy*.38)).limit_length(12.),turn*minf(5.8,energy))
	r.controls_cab.impact(energy*1.7,point)
	r.site.latch()
	return true
