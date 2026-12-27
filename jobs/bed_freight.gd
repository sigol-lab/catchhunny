extends RefCounted
## Each loose item uses two sliding axes in the bed's own frame. On leaving
## a ramp it becomes the very same free RigidBody3D with its world velocity.
const V = preload("res://jobs/vehicle_art.gd")
const Space = preload("res://jobs/space.gd")
const FALLING := 1<<19
const ACTIVE := 1<<11
const RETURNING := 15<<12
const RAIL := .11
var motion := {}       # item -> Vector4(offset x,z, velocity x,z)
var securing := {}     # the ratchet moves the load back to its marked slot
var departing := {}    # preserve a rolling load over a departure checkpoint
var last_drive := {}   # vehicle id -> world velocity before this tick

static func carrier(r) -> bool:
	return r.kind in [V.MINI,V.CART,V.PICKUP,V.VAN] and r.plate

static func ordinary(s,j: int) -> bool:
	# Side panniers for dispatch equipment occupy slots 6 and 7.
	return s.state[j]==s.CARGO and s.slot[j]>=0 and s.slot[j]<6 and s.tool_load(j)

func count(r) -> int:
	if not carrier(r) or not r.site.state.has(r.site.CARGO): return 0
	var total := 0
	var s = r.site
	for j in s.goods.size():
		if s.owner_id[j]==r.machine_id and ordinary(s,j): total += 1
	return total

func free_count(r) -> int:
	var total := 0
	for j in motion:
		if r.site.owner_id[j]==r.machine_id and not securing.has(j): total += 1
	return total

func tightening(r) -> bool:
	for j in securing:
		if r.site.owner_id[j]==r.machine_id: return true
	return false

func coasting(r) -> bool:
	if not carrier(r) or r.dynamics.mode!=r.dynamics.ROAD: return false
	for j in motion:
		if r.site.owner_id[j]==r.machine_id and not securing.has(j):
			last_drive[r.machine_id] = velocity(r)
			return true
	for j in departing:
		if departing[j]==r.machine_id and r.site.goods[j].position.distance_squared_to(r.position)<49.:
			return true
	return false

func busy(r) -> bool:
	if tightening(r): return true
	for j in r.site.settling:
		if r.site.owner_id[j]==r.machine_id: return true
	return false

func clear(j: int):
	departing.erase(j)
	motion.erase(j)
	securing.erase(j)
	if motion.is_empty(): last_drive.clear()

func adjust(r,tight: bool,pn: int):
	var s = r.site
	for j in s.goods.size():
		if s.owner_id[j]!=r.machine_id or not ordinary(s,j): continue
		if tight:
			if motion.has(j): securing[j] = true
		else:
			motion[j] = Vector4.ZERO
			securing.erase(j)
		s.lines[j].visible = tight
	last_drive.erase(r.machine_id)
	s.latch(pn)

static func velocity(r) -> Vector3:
	var d = r.dynamics
	if d.mode!=d.ROAD: return d.loose_velocity
	return -r.basis.z*r.speed+r.basis.x*r.lateral+d.kick

static func bed_size(r) -> Vector2:
	match r.kind:
		V.VAN: return Vector2(1.29,1.79)
		V.MINI: return Vector2(.98,.546)
		V.CART: return Vector2(.91,.44)
		_: return Vector2(.935,.784) if r.pickup else Vector2(1.05,1.42)

static func gate_open(r) -> bool:
	return r.kind!=V.MINI and r.open and (r.kind==V.VAN or r.tail.rotation.x>1.31)

func tail_clear(r) -> bool:
	if not r.open or r.kind==V.MINI or motion.is_empty(): return true
	var s = r.site
	var edge := bed_size(r).y
	for j in motion:
		if s.owner_id[j]!=r.machine_id: continue
		var center := Space.local(s,r.plate,s.goods[j].position)
		if center.z+s.dims[j].z*.5>edge+.008: return false
	return true

# A capacity is an upper bound, not permission to overlap neighboring
# parcels. Compare the actual fitted rectangles, even during auto-loading.
static func fits(s,r,j: int,idx: int) -> bool:
	var to_bed := Space.pose(s,r.plate).affine_inverse()
	var here: Vector3 = to_bed*s.slot_pose(r,idx,j).origin
	for other in s.goods.size():
		if other==j or s.owner_id[other]!=r.machine_id or not ordinary(s,other): continue
		var there: Vector3 = to_bed*s.slot_pose(r,s.slot[other],other).origin
		var clearance: Vector3 = (here-there).abs()-(s.dims[j]+s.dims[other])*.5
		if clearance.x<-.001 and clearance.z<-.001: return false
	return true

# Beyond the rear rail a real obstacle may be in the way. Cast out from
# the deck rather than teleporting a rigid body to the far side of a wall.
static func back_limit(s,r,j: int,deck: Transform3D,local: Vector2,start: float) -> float:
	if local.y<=start+.0001: return start
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = s.goods[j].get_child(0).shape
	query.collision_mask = 1|2|32|8
	query.exclude = [r.get_rid(),s.goods[j].get_rid()]
	var anchor: Vector3 = deck.affine_inverse()*s.slot_pose(r,s.slot[j],j).origin
	query.transform = deck.translated_local(Vector3(local.x,anchor.y,start)).translated(s.global_position)
	query.motion = deck.basis.z*(local.y-start)
	query.margin = .009
	var hit: PackedFloat32Array = r.get_world_3d().direct_space_state.cast_motion(query)
	return lerpf(start,local.y,hit[0]) if hit.size() else start

func pose(j: int,anchor: Transform3D) -> Transform3D:
	var a: Vector4 = motion[j]
	var t := anchor.translated_local(Vector3(a.x,0,a.y))
	t.basis *= Basis.from_euler(Vector3(clampf(a.w*.03,-.1,.1),0.,clampf(-a.z*.04,-.09,.09)))
	return t

# The moment on the suspension is sampled from these actual positions by
# Field.payloads(). Do not add a second copy of the mass here.
func step(s,dt: float):
	if dt<=0. or s.game.guest_view: return
	if not departing.is_empty():
		for j in departing.keys():
			if s.state[j]!=s.LOOSE or s.hand.has(j) or s.goods[j].sleeping:
				departing.erase(j)
	if motion.is_empty(): return
	var groups := {}
	for j in motion.keys():
		var k: int = s.owner_id[j]
		if k<0 or k>=s.rigs.size() or not ordinary(s,j):
			clear(j)
			continue
		if securing.has(j):
			var a: Vector4 = motion[j]
			var xz := Vector2(a.x,a.y).move_toward(Vector2.ZERO,dt*2.45)
			if xz.length_squared()<.000001: clear(j)
			else: motion[j] = Vector4(xz.x,xz.y,0.,0.)
			continue
		if not groups.has(k): groups[k] = []
		groups[k].append(j)
	for k in groups: advance(s,s.rigs[k],groups[k],dt)

func advance(s,r,list: Array,dt: float):
	var deck := Space.pose(s,r.plate).orthonormalized()
	# Open cargo boxes have no roof. As the bed tips past the side,
	# release at the physical location and inherit the roll about the axle.
	# The van and compact cabin keep their roof and side restraints.
	if r.kind in [V.PICKUP,V.CART] and r.dynamics.mode in [r.dynamics.AIR,r.dynamics.OVERTURNED] and deck.basis.y.y<.17:
		var omega: Vector3 = r.basis.z*r.dynamics.spin
		for j in list:
			var body: RigidBody3D = s.goods[j]
			var v: Vector4 = motion[j]
			body.transform = pose(j,s.slot_pose(r,s.slot[j],j))
			var release := velocity(r)+omega.cross(body.position-r.position)+deck.basis*Vector3(v.z,0.,v.w)
			drop(s,r,j,release,omega)
		return
	var inverse := deck.affine_inverse()
	var half := bed_size(r)
	var world := velocity(r)
	var prior: Vector3 = last_drive.get(r.machine_id,world)
	last_drive[r.machine_id] = world
	var accel: Vector3 = (inverse.basis*((world-prior)/dt)).limit_length(55.)
	var gravity: Vector3 = inverse.basis*(Vector3.DOWN*9.81)
	var floating: bool = r.dynamics.mode in [r.dynamics.FLIGHT,r.dynamics.AIR]
	if floating: gravity = Vector3.ZERO
	var slide := Vector2(gravity.x-accel.x,gravity.z-accel.z)
	var friction: float = clampf(-gravity.y*.24,0.,3.)*r.tuning.floor_grip
	var tail := gate_open(r)
	var bases := {}
	var sizes := {}
	var locals := {}
	for j in list:
		var a: Vector4 = motion[j]
		var delta: Vector3 = inverse*s.slot_pose(r,s.slot[j],j).origin
		var base := Vector2(delta.x,delta.z)
		var radius := Vector2(s.dims[j].x,s.dims[j].z)*.5
		var shift := Vector2(a.x,a.y)
		var drift := Vector2(a.z,a.w)
		if not floating:
			drift = (drift+slide*dt).move_toward(Vector2.ZERO,friction*dt).limit_length(3.5)
		shift += drift*dt
		var xy := base+shift
		motion[j] = Vector4(shift.x,shift.y,drift.x,drift.y)
		bases[j] = base
		sizes[j] = radius
		locals[j] = xy
	# Stop iterating when the rails and every pair are separated.
	var passes := 1 if list.size()==1 else 4 if list.size()<=3 else 7
	for sweep in passes:
		var contact := false
		for x in list.size():
			var j: int = list[x]
			for y in range(x+1,list.size()):
				var other: int = list[y]
				if separate(s,j,other,locals,sizes): contact = true
		for j in list:
			var local: Vector2 = locals[j]
			var radius: Vector2 = sizes[j]
			var limit := (half-radius).max(Vector2.ZERO)
			var a: Vector4 = motion[j]
			if absf(local.x)>limit.x:
				a.z = -signf(local.x)*absf(a.z)*RAIL
				local.x = clampf(local.x,-limit.x,limit.x)
			var max_z := limit.y
			if tail and local.y>limit.y: max_z = back_limit(s,r,j,deck,local,limit.y)
			if local.y< -limit.y or local.y>max_z:
				a.w = -signf(local.y)*absf(a.w)*RAIL
				local.y = clampf(local.y,-limit.y,max_z)
			locals[j] = local
			motion[j] = a
		if not contact and sweep>0: break
	for j in list:
		var a: Vector4 = motion[j]
		var shift: Vector2 = locals[j]-bases[j]
		a.x = shift.x
		a.y = shift.y
		motion[j] = a
		var edge: float = half.y + (.72 if r.pickup else .09)
		if tail and locals[j].y>=edge+sizes[j].y*(.45 if r.pickup else 1.01):
			# Drop past the actual gate, not through the closed chassis.
			var body: RigidBody3D = s.goods[j]
			body.transform = pose(j,s.slot_pose(r,s.slot[j],j))
			var v: Vector3 = world+deck.basis*Vector3(a.z,0.,maxf(.65,a.w))
			drop(s,r,j,v,deck.basis*Vector3(minf(3.,.75+absf(a.w)),a.z*.24,-a.z*.7))

func drop(s,r,j: int,linear: Vector3,spin: Vector3):
	s.loose(j,linear.limit_length(16.))
	departing[j] = r.machine_id
	s.goods[j].angular_velocity = spin
	s.latch()

func separate(s,j: int,other: int,locals: Dictionary,sizes: Dictionary) -> bool:
	var between: Vector2 = locals[other]-locals[j]
	var overlap: Vector2 = sizes[j]+sizes[other]-between.abs()
	if overlap.x<=.0001 or overlap.y<=.0001: return false
	var axis := 0 if overlap.x<overlap.y else 1
	var n := 1. if between[axis]>=0. else -1.
	var a: Vector4 = motion[j]
	var b: Vector4 = motion[other]
	var fraction: float = s.goods[other].mass/(s.goods[other].mass+s.goods[j].mass)
	var impulse := maxf(0.,(a[2+axis]-b[2+axis])*n)*1.08
	a[2+axis] -= n*impulse*fraction
	b[2+axis] += n*impulse*(1.-fraction)
	var u: Vector2 = locals[j]
	var v: Vector2 = locals[other]
	u[axis] -= n*overlap[axis]*fraction
	v[axis] += n*overlap[axis]*(1.-fraction)
	locals[j] = u
	locals[other] = v
	motion[j] = a
	motion[other] = b
	return true

# Only loose or re-tightening loads use this encoding. No extra words.
# Anchored cargo already gets its orientation from the plate. Save 8 mm
# offsets in place of the angles and 4+4 bits of speed above slot/owner.
func pack(j: int,f: PackedFloat32Array):
	var a: Vector4 = motion[j]
	var pos := clampi(roundi(a.x*125.),-512,511)+512
	pos |= (clampi(roundi(a.y*125.),-512,511)+512)<<10
	var bits := int(f[-2])|ACTIVE
	if securing.has(j):
		bits |= RETURNING
	else:
		bits |= (clampi(roundi(a.z*2.),-7,7)+7)<<12
		bits |= (clampi(roundi(a.w*2.),-7,7)+7)<<16
	f[-3] = pos*.5
	f[-2] = float(bits)

# This marker is meaningful only for ownerless LOOSE bodies. Keeping
# their linear momentum uses the vacant owner and slot bits. All values
# stay below the 1,000,000 sanity bound used by the shared frame.
func pack_drop(j: int,body: RigidBody3D,f: PackedFloat32Array):
	var v := body.linear_velocity
	var x := clampi(roundi(v.x*2.),-31,31)+31
	var z := clampi(roundi(v.z*2.),-31,31)+31
	var y := clampi(roundi(v.y),-7,6)+7
	# Float32 retains four fractional bits here, five in the rotation word.
	# Keep source separate from the owner (a free box has no owner).
	f[-2] = float(FALLING|(x<<3)|(z<<9)|(y<<15))+clampi(departing[j]+1,0,15)/16.
	var spin := Vector2(body.angular_velocity.x,body.angular_velocity.z)
	if spin.length_squared()>.16:
		var n := posmod(roundi(spin.angle()*10./TAU),10)
		f[-3] += (n+1+10*clampi(roundi(spin.length())-1,0,2))/32.

func restore_drop(s,j: int,code: float,rot: float):
	clear(j)
	var status := int(code)
	departing[j] = roundi((code-status)*16.)-1
	if s.game.guest_view: return
	var v := Vector3((((status>>3)&63)-31)*.5,float(((status>>15)&15)-7),(((status>>9)&63)-31)*.5)
	s.goods[j].linear_velocity = v.limit_length(16.)
	var spin := roundi((rot-int(rot))*32.)
	var axis := Vector2.from_angle((spin-1)*TAU/10.)
	s.goods[j].angular_velocity = Vector3(axis.x,0.,axis.y)*ceilf(spin/10.)

func restore(s,j: int,status: int,raw: float):
	departing.erase(j)
	if (status&ACTIVE)==0 or not ordinary(s,j) or not carrier(s.rigs[s.owner_id[j]]) or raw<0. or raw>524288.:
		clear(j)
		return
	var pos := roundi(raw*2.)
	var x := ((pos&1023)-512)/125.
	var z := ((pos>>10)-512)/125.
	if (status&RETURNING)==RETURNING:
		securing[j] = true
		motion[j] = Vector4(x,z,0.,0.)
	else:
		securing.erase(j)
		motion[j] = Vector4(x,z,(((status>>12)&15)-7)*.5,(((status>>16)&15)-7)*.5)
		s.lines[j].hide()
