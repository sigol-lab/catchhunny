extends CharacterBody3D
## Drawbar lengths are measured from the wheel midpoint. Street datum
## changes are inherited from scenery. Position is absolute, in metres.
const S = preload("res://valley/shape.gd")
const Yard := Vector2(-108.,132.)
const LINK := 60
const HITCH := 3.19
const OFF := Vector3(0,.51,-HITCH)
var socket := -1
var kind := -1
var epoch := 0
var tail: Node3D
var gate: CollisionShape3D
var unlocked := false
var wheels := []
var lamps := []
var coupled
var last_load := .0
var velocity0 := Vector3.ZERO
var target := Transform3D.IDENTITY
var target_yaw := 0.
var angle_ready := false
var previous := Vector3.INF
var gate_timer := 0.
var backed := .0
var lockout := .0
var stopped := .0

func build(s,parent: Node3D,save: Array):
	name = "FlatbedTrailer"
	parent.add_child(self)
	motion_mode = MOTION_MODE_FLOATING
	collision_mask = 1|2
	collision_layer = 2
	var g = s.game
	if is_instance_valid(g.heightfield): add_collision_exception_with(g.heightfield)
	var frame = g.group(self)
	S.part(g,self,Vector3(0,.602,0),Vector3(2.28,.19,3.754),"344553",.054)
	S.part(g,self,Vector3(0,.465,-2.38),Vector3(.149,.12,1.459),"526570",.036)
	for n in 13:
		var y := float(n-6)*.279
		g.box(frame,Vector3(0,.71,y),Vector3(2.151,.089,.271),["a1734c","b8895b","bf8556"][n%3],.021)
		for x in [-.88,.88]:
			g.cylinder(frame,Vector3(x,.756,y),.018,.017,"685948")
	for side in [-1.,1.]:
		S.beam(g,frame,Vector3(side*.904,.469,-1.67),OFF,.121,"596267")
		S.part(g,self,Vector3(side*1.088,.896,0),Vector3(.104,.448,3.705),"48746e",.026)
		g.box(frame,Vector3(side*1.11,1.117,0),Vector3(.14,.048,3.726),"e3c58c",.022)
		for i in 6:
			var z := i*.71-1.78
			g.box(frame,Vector3(side*1.145,.887,z),Vector3(.076,.48,.088),"596b73",.015)
			g.box(frame,Vector3(side*1.188,.938,z),Vector3(.027,.085,.067),"efa854",.01)
		g.box(frame,Vector3(side*1.18,.858,.282),Vector3(.42,.086,1.783),"495b68",.041)
		for q in [-1.,1.]:
			var axle = g.group(self,Vector3(1.171*side,.352,.286+q*.392))
			wheels.append(axle)
			for j in 3:
				var wheel = g.cylinder(axle,Vector3(.088*j*side,0,0),[.361,.251,.125][j],[.272,.167,.067][j],["262e34","768993","dbb56e"][j])
				wheel.rotation.z = PI*.5
			for t in 7:
				var pin = g.cylinder(axle,Vector3(.182*side,.169*sin(t*TAU/7),.169*cos(t*TAU/7)),.027,.094,"3b434e")
				pin.rotation.z = PI*.5
		g.box(frame,Vector3(side*.881,.553,1.92),Vector3(.364,.191,.121),"2e3d46",.055)
		lamps.append(g.box(frame,Vector3(side*.881,.553,1.981),Vector3(.274,.128,.082),"bb4238",.032))
		g.cylinder(frame,Vector3(side*.73,.492,-1.845),.046,.107,"d8ae6e")
	S.part(g,self,Vector3(0,.947,-1.816),Vector3(2.173,.456,.071),"54746d")
	g.ball(frame,OFF,Vector3(.23,.156,.239),"c6b691")
	tail = g.group(self,Vector3(0,.712,1.864))
	g.box(tail,Vector3(0,.226,0),Vector3(2.115,.448,.113),"48746e",.036)
	g.box(tail,Vector3(0,.452,0),Vector3(2.134,.069,.127),"e3c58c",.026)
	for j in 8:
		g.box(tail,Vector3((j-3.5)*.256,.195,.071),Vector3(.18,.116,.028),"efd162" if j%2 else "c85241",.018)
	gate = S.shape(self,Vector3(0,.938,1.864),Vector3(2.119,.45,.113))
	g.batch_props(frame)
	g.detail_ranges(self)
	load_at(s,save)
	visible = true

func pose(s,at: Vector2,yaw: float) -> Transform3D:
	var t := Transform3D(Basis(Vector3.UP,yaw),Vector3(at.x,0,at.y)-s.datum)
	t = s.game.road_pose(t,1.24)
	t.origin += s.datum
	return t

func load_at(s,a: Array):
	var at := Yard if a.is_empty() else Vector2(a[0],a[1])*.01
	var yaw = 0. if a.is_empty() else a[2]*.001
	transform = pose(s,at,yaw)
	target = transform
	target_yaw = yaw
	previous = position
	reset_physics_interpolation()

func parked() -> Array:
	return [roundi(position.x*100.),roundi(position.z*100.),roundi(rotation.y*1000.)]

func pack() -> Array:
	return [epoch,socket,kind,int(unlocked)]+parked()

func set_gate(opened: bool):
	unlocked = opened
	gate.set_deferred("disabled",opened)
	gate_timer = .77

func remote(s,a: Array):
	if int(a[0])<epoch: return
	epoch = int(a[0])
	socket = int(a[1])
	kind = int(a[2])
	if unlocked!=(int(a[3])!=0): set_gate(int(a[3])!=0)
	var at := Vector2(a[4],a[5])*.01
	target_yaw = a[6]*.001
	target = pose(s,at,target_yaw)
	# A server keyframe can be a dozen metres behind the driver's
	# forecast. Never apply a world-space snap to a connected trailer.
	if not angle_ready or (socket<0 and target.origin.distance_squared_to(position)>64.):
		transform = target
		reset_physics_interpolation()
	angle_ready = true

func cargo(ext: Vector3) -> Transform3D:
	return global_transform.translated_local(Vector3(0,.765+ext.y*.5,.046))

func position_of(r) -> Vector3:
	return r.to_global(Vector3(0,.51,r.spec[1]*.5+.31))

func available(r,allow_jack:=false) -> bool:
	if not r or not is_instance_valid(r) or not r.visible or not r.available or not r.collision_layer or not r.axles: return false
	if r.kind in [r.TROLLEY,r.SKATE,r.BOAT,r.MOWER,r.DIGGER,r.DOZER,r.ROLLER]: return false
	if r.attached or r.dynamics.engaged() or r.pinned or r.operating or r.snare>=0 or (r.controls_cab.raised and not allow_jack): return false
	return true

func candidate(s,reach:=1.97) -> int:
	var id := -1
	var ball := to_global(OFF)
	for r in s.rigs:
		if not available(r) or absf(r.speed)>.23: continue
		var len0 := ball.distance_to(position_of(r))
		if len0<=reach and r.global_basis.z.dot(global_basis.z)>.52:
			reach = len0
			id = r.machine_id
	return id

func holder(s):
	if socket>=0 and socket<s.rigs.size():
		var r = s.rigs[socket]
		if is_instance_valid(r) and r.kind==kind and r.available: return r
	return null

func pair(r):
	if coupled==r and is_instance_valid(r):
		if r.axles: r.axles.trailer = LINK
		return
	if is_instance_valid(coupled):
		if coupled.axles: coupled.axles.trailer = -1
		remove_collision_exception_with(coupled)
		coupled.remove_collision_exception_with(self)
	coupled = r
	if r:
		add_collision_exception_with(r)
		r.add_collision_exception_with(self)
		if r.axles: r.axles.trailer = LINK

func connect_to(r):
	pair(r)
	socket = r.machine_id if r else -1
	kind = r.kind if r else -1
	epoch += 1
	backed = 0.
	stopped = 0.
	lockout = .38
	set_gate(false)

func drive(s,dt: float,host: bool):
	var r = holder(s)
	if r!=coupled or (r and r.axles and r.axles.trailer<0): pair(r)
	lockout = maxf(0.,lockout-dt)
	if socket>=0 and host and (not r or not available(r,true)):
		connect_to(null)
		return
	if host and r:
		var anchor = s.scenery.to_local(position_of(r))
		var tow = position-anchor
		if tow.length()>7.8:
			connect_to(null)
			return
		var yaw := atan2(tow.x,tow.z)
		var delta := wrapf(yaw-r.rotation.y,-PI,PI)
		var steer = r.rotation.y+clampf(delta,-1.14,1.14)
		var mid = anchor+Vector3.BACK.rotated(Vector3.UP,steer)*HITCH
		var desired := pose(s,Vector2(mid.x,mid.z),steer)
		# Sweep the footprint before turning. Handle reversing into walls
		# without dragging the tractor through the drawbar.
		var prior := transform
		var move := desired.origin-position
		if move.length_squared()>.00000002 or not is_equal_approx(rotation.y,steer):
			basis = desired.basis
			var collision := move_and_collide(move,false,.002,true)
			if collision and collision.get_collider()!=r or absf(delta)>1.22 and r.speed<-.4:
				transform = prior
				backed += dt
				if r.speed<0.: r.speed = minf(.27,-r.speed*.08)
				else: r.speed = -minf(.31,r.speed*.08)
				r.dynamics.kick = r.dynamics.kick.move_toward(Vector3.ZERO,dt*25.)
				if move.length()>.74 or backed>.65:
					connect_to(null)
					s.game.life.broadcast("견인봉에 힘이 몰려 고리가 풀렸어요.")
			else:
				transform = desired
				backed = 0.
	elif not host:
		var goal := target
		if r:
			# Reconstruct the coupler in this frame, not in the last server's
			# frame. The streamed yaw only corrects accumulated corner error.
			var at = s.scenery.to_local(position_of(r))
			var yaw := lerp_angle(rotation.y,target_yaw,1.-exp(-9.4*dt))
			var diff = position-at
			if diff.length_squared()>.4 and diff.length_squared()<49.:
				yaw = lerp_angle(atan2(diff.x,diff.z),yaw,.19)
			var t = at+Vector3.BACK.rotated(Vector3.UP,yaw)*HITCH
			goal = pose(s,Vector2(t.x,t.z),yaw)
			transform = goal
		elif position.distance_squared_to(target.origin)>.00001 or not basis.is_equal_approx(target.basis):
			transform = transform.interpolate_with(goal,1.-exp(-12.*dt))
	var dp := position-previous
	if dp.length_squared()>1e-8 and dp.length_squared()<9.:
		var spin := dp.dot(basis.z)/.36
		for n in wheels: n.rotate_x(spin)
		velocity0 = dp/maxf(dt,.001)
	else: velocity0 = Vector3.ZERO
	previous = position
	if gate_timer>0.:
		tail.rotation.x = move_toward(tail.rotation.x,2.16 if unlocked else 0.,dt*4.1)
		gate_timer -= dt
	var red: bool = r and (r.brake or r.surge< -4.8 or r.controls_cab.lights and s.game.calendar.phase==1)
	if red!=get_meta("lit",false):
		set_meta("lit",red)
		for light in lamps:
			light.material_override = s.game.lens("ff4837",2.8) if red else s.game.paint("ad382f")

func detach():
	pair(null)
