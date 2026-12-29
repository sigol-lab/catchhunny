extends "res://town.gd"

const ToolContacts = preload("res://jobs/link_contacts.gd")
const RoadUser = preload("res://village/road_body.gd")
const Wallet = preload("res://wallet.gd")
const START := Vector3(0,0,-3)
const SIDES := [-1,1]
var book := Wallet.new()
var equipment := 0
var players: Array[CharacterBody3D] = []
var dolls := []
var truck := CharacterBody3D.new()
const MountainRoad = preload("res://village/backroads.gd")
var heightfield: StaticBody3D
var sofa := RigidBody3D.new()
var tires := []
var straps := []
var handles := []
var hats := []
var carried := [0,0]
var seat := [false,false]
var driver := -1
var motion := [Vector2.ZERO,Vector2.ZERO]
var sprinting := [false,false]
var hit := [0.0,0.0]
var punch := [0.0,0.0]
var pulling := [false,false]
var playtime := preload("res://jobs/playful.gd").new()
const Footing = preload("res://jobs/footing.gd")
var footing := [Footing.new(),Footing.new()]
var impulses := [Vector3.ZERO,Vector3.ZERO]
var bounds := Rect2(-8,-30,16,40)
var speed := 0.0
var horn := 0.0
var belted := false
var finished := false
var parked := false
var collector := -1
const RUG := Vector3(0,0,-14.5)
var unloading_mat: Node3D
var unload_wings := []
var hold_time := 0.0
var dock_time := 0.0
var rest_time := 0.0
var saved_pose := Transform3D.IDENTITY
var truck_parts := []
var sofa_cover: MeshInstance3D
var save_error := false
var lean := [Vector2.ZERO,Vector2.ZERO]
var lean_rate := [Vector2.ZERO,Vector2.ZERO]
var land := [0.0,0.0]
var air := [false,false]
var clock_time := 0.0
var last_pose := [Vector3.INF,Vector3.INF]
var stride_gain := [0.0,0.0]
var step_phase := [0.0,1.24]
var glance := [0.0,0.0]
var cab_damage := 0
var cab_turn := 0.0
var last_speed := 0.0
var last_cab := 0
var service_pitch := Vector2.ZERO
var service_rate := Vector2.ZERO
var axle_rest := []

func create_game(host: bool) -> void:
	prepare_yard()
	create_crew(host)

func prepare_yard() -> void:
	# A preview can be cancelled between the landscape and character
	# steps. Give both preallocated bodies an owner before yielding.
	landscape()
	truck.collision_layer = 0
	sofa.freeze = true
	sofa.collision_layer = 0
	add_child(truck)
	add_child(sofa)

func create_crew(host: bool,draw_players:=true) -> void:
	unloading_mat = group(self,RUG)
	box(unloading_mat,Vector3(0,0.035,0),Vector3(4.5,0.05,2.85),"b35244",0.025)
	box(unloading_mat,Vector3(0,0.06,0),Vector3(4.31,0.04,2.68),MILK,0.02)
	box(unloading_mat,Vector3(0,0.08,0),Vector3(4.19,0.03,2.57),"e78252",0.01)
	for side in SIDES:
		for j in 12:
			box(unloading_mat,Vector3(2.28*side,0.07,0.206*j-1.14),Vector3(0.23,0.06,0.09),MILK)
		var wing := group(unloading_mat,Vector3(1.62*side,0.36,0))
		for k in SIDES:
			box(wing,Vector3(k*0.105,0,0),Vector3(0.37,0.115,0.13),MILK,0.05).rotation.z = k*0.69
		unload_wings.append(wing)
	unloading_mat.hide()
	truck.collision_layer = 2
	truck.collision_mask = 1
	truck.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	solid(truck,Vector3(0,0.51,0),Vector3(2.84,0.86,5.22))
	solid(truck,Vector3(0,1.6,-1.48),Vector3(2.8,1.33,2.14))
	tires = truck_model(truck)
	for tire in tires: axle_rest.append(tire.position)
	for part in truck.get_children():
		if part is MeshInstance3D and part.material_override == paint(TEAL):
			truck_parts.append(part)
	sofa.mass = 42
	sofa.freeze = not host
	sofa.collision_layer = 4
	sofa.collision_mask = 3
	sofa.angular_damp = 4.5
	sofa.continuous_cd = true
	solid(sofa,Vector3.ZERO,Vector3(2.38,1.06,1.08))
	sofa_cover = preload("res://furniture.gd").model(self,sofa,0)
	for s in SIDES:
		solid(truck,Vector3(1.37*s,1.08,1.05),Vector3(0.1,0.3,3))
		var strap := group(sofa,Vector3(s*0.49,0,0))
		straps.append(strap)
		box(strap,Vector3(0,0.65,0.01),Vector3(0.11,0.04,1.22),DARK)
		for z in [-0.58,0.61]:
			box(strap,Vector3(0,0.05,z),Vector3(0.11,1.2,0.04),DARK)
		handles.append(ball(sofa,Vector3(1.2*s,0.2,0),Vector3.ONE*0.21,"fff099"))
		var p := CharacterBody3D.new()
		add_child(p)
		p.collision_layer = 8
		p.platform_floor_layers &= ~Footing.SUPPORT
		p.collision_mask = 15 | RoadUser.SOFT | ToolContacts.TOOL_LAYER | Footing.DECK
		var hitbox := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.height = 1.52
		shape.radius = 0.34
		hitbox.shape = shape
		hitbox.position.y = 0.78
		p.add_child(hitbox)
		players.append(p)
		if not draw_players: continue
		var doll := doll(p,players.size()-1)
		dolls.append(doll)
		hats.append(doll.cap)
	reset_yard()
	decorate()

func decorate() -> void:
	if starter_model:
		starter_model.repaint(paint("f78c61" if 0 in book.data.owned else TEAL))
	for m in truck_parts:
		m.material_override = paint("f78c61" if 0 in book.data.owned else TEAL)
	if sofa_cover:
		sofa_cover.material_override = field_art.dyed("%58cbae") if 1 in book.data.owned else null
	for i in hats.size():
		var look: Array = dolls[i].look
		hats[i].visible = 2 in book.data.owned and (look.is_empty() or look[2]==0)

func reset_yard() -> void:
	controls_cab.reset()
	cab_damage = 0
	last_cab = 0
	cab_turn = 0
	last_speed = 0
	service_pitch = Vector2.ZERO
	service_rate = Vector2.ZERO
	for pane in panes:
		pane.show()
	for part in glass_fx:
		part[0].queue_free()
	glass_fx.clear()
	truck.transform = Transform3D(Basis.IDENTITY,START)
	driver = -1
	horn = 0
	belted = false
	finished = false
	parked = false
	collector = -1
	hold_time = 0
	speed = 0
	rest_time = 0
	dock_time = 0
	sofa.freeze = not multiplayer.is_server()
	sofa.transform = Transform3D(Basis.IDENTITY,Vector3(0,0.56,3))
	sofa.linear_velocity = Vector3.ZERO
	sofa.angular_velocity = Vector3.ZERO
	sofa.sleeping = false
	for i in 2:
		players[i].position = Vector3(1.95*SIDES[i],0.03,3)
		players[i].rotation.y = 0
		players[i].velocity = Vector3.ZERO
		last_pose[i] = Vector3.INF
		step_phase[i] = 1.24*i
		lean[i] = Vector2.ZERO
		lean_rate[i] = Vector2.ZERO
		glance[i] = 0.0
		land[i] = 0.0
		air[i] = false
		stride_gain[i] = 0.0
		players[i].collision_layer = 8
		seat[i] = false
		carried[i] = 0
		pulling[i] = false
		footing[i].reset()
		impulses[i] = Vector3.ZERO
		hit[i] = 0
		punch[i] = 0

func free_sofa_handle(i: int) -> int:
	if belted or finished: return 0
	var best := 1.65
	var side := 0
	for s in SIDES:
		if s==carried[1-i]: continue
		var dist := (players[i].position+Vector3.UP*1.07).distance_to(handle_at(s))
		if dist<best:
			side = s
			best = dist
	return side

func handle_at(s: int) -> Vector3:
	return Space.point(self,sofa,Vector3(1.16*s,0,0))

func near_truck(i: int) -> bool:
	# A restoration uses a separate chassis mesh over this body. Only
	# an unissued or inactive vehicle has no physical layer.
	if truck.collision_layer==0:
		return false
	var pos := Space.local(self,truck,players[i].position)
	return absf(pos.x) < 3.8 and absf(pos.z) < 4.4

func clear_pose(body: CollisionObject3D, pose: Transform3D) -> bool:
	var space := get_world_3d().direct_space_state
	for child in body.get_children():
		if child is CollisionShape3D:
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = child.shape
			query.transform = global_transform*pose*child.transform
			query.collision_mask = 1|2|4|8|32|RoadUser.SOFT
			query.exclude = [body.get_rid()]
			if not space.intersect_shape(query,1).is_empty():
				return false
	return true

func exit_spot(i: int) -> Vector3:
	var p := players[i]
	var space := get_world_3d().direct_space_state
	for z in [1.05,-1.28,2.42,0.0,-2.38,3.32,-3.32]:
		for side in [SIDES[i],-SIDES[i]]:
			var exit := Space.point(self,truck,Vector3(2.08*side if absf(z)<3 else 0.71*side,0.02,z))
			exit = step_out(exit)
			if not bounds.grow(-0.42).has_point(Vector2(exit.x,exit.z)):
				continue
			if not clear_pose(p,Transform3D(p.basis,exit)):
				continue
			var ray := Space.ray(self,truck.position+Vector3.UP,exit+Vector3.UP,1)
			if space.intersect_ray(ray).is_empty():
				return exit
	return Vector3.INF

func cab_breakable() -> bool:
	return true

func in_reach(a: Vector3,b: Vector3) -> bool:
	var sight := Space.ray(self,a+Vector3.UP*1.18,b+Vector3.UP*1.18,1|2)
	return get_world_3d().direct_space_state.intersect_ray(sight).is_empty()

func in_cab(i: int) -> bool:
	return seat[i]

func act(i: int, key: String) -> void:
	basic_action(i,key)

func basic_action(i: int,key: String) -> void:
	var j := 1-i
	var p := players[i]
	if key == "reset":
		reset_yard()
		return
	if hit[i] > 0.22:
		return
	if key == "ride" and not carried[i]:
		if seat[i] and absf(speed) < 0.45:
			var exit := exit_spot(i)
			if not exit.is_finite():
				return
			seat[i] = false
			p.collision_layer = 8
			p.position = exit
			if driver == i:
				driver = j if in_cab(j) else -1
				speed = 0
		elif not seat[i] and (not parked or finished) and near_truck(i) and absf(speed)<0.45:
			var line := Space.ray(self,p.position+Vector3.UP,truck.position+Vector3.UP,1)
			if not get_world_3d().direct_space_state.intersect_ray(line).is_empty():
				return
			seat[i] = true
			p.collision_layer = 0
			pulling = [false,false]
			if driver < 0:
				driver = i
		return
	if seat[i]:
		if key=="punch" and cab_breakable() and punch[i]<=0 and not (controls_cab.down & (1<<(0 if driver==i else 1))):
			cab_damage = controls_cab.pane(cab_damage,1<<(0 if driver==i else 1))
			punch[i] = 0.6
		if key=="jump" and horn<=0.0:
			horn = 0.56
		return
	var delta := players[j].position - p.position
	if key == "grab":
		if carried[i]:
			carried[i] = 0
			return
		carried[i] = free_sofa_handle(i)
		if carried[i]!=0: pulling[i] = false
	elif key == "punch" and punch[i] <= 0 and not carried[i]:
		punch[i] = 0.55
		if cab_breakable():
			var off := Space.local(self,truck,p.position)
			if absf(off.z+1.18)<0.95 and absf(off.x)<2.69 and not (controls_cab.down & (1<<(0 if off.x<0 else 1))):
				cab_damage = controls_cab.pane(cab_damage,1<<(0 if off.x<0 else 1))
			elif absf(off.x)<1.34 and off.z< -2.6 and off.z> -3.48:
				cab_damage = controls_cab.pane(cab_damage,4)
		if not seat[j] and hit[j]<=0.0 and not playtime.protects(j) and delta.length()<2.1 and in_reach(p.position,players[j].position):
			carried[j] = 0
			pulling = [false,false]
			hit[j] = 1.86
			impulses[j] = delta.normalized()*6 + Vector3.UP*3.3
	elif key == "pull" and not carried[i]:
		if pulling[j]:
			pulling[j] = false
		elif not seat[j] and hit[j]<=0.0 and not playtime.protects(j) and delta.length()<2.2 and in_reach(p.position,players[j].position):
			pulling[i] = not pulling[i]
			carried[j] = 0
	elif key == "jump" and (p.is_on_floor() or p.position.y < floor_at(p.position)+0.08):
		impulses[i].y = footing[i].jump(self,i,4.8)
		pulling[j] = false

func road_origin() -> Vector3:
	return Vector3.INF

func road_pose(next: Transform3D,wheelbase:=1.6) -> Transform3D:
	var offset := road_origin()
	if not offset.is_finite():
		return next
	var p := Vector2(next.origin.x+offset.x,next.origin.z+offset.z)
	if MountainRoad.inner(p):
		return next
	var z := next.basis.z
	var pose := MountainRoad.ground_pose(p,atan2(z.x,z.z),wheelbase)
	pose.origin -= offset
	return pose

func step_out(candidate: Vector3) -> Vector3:
	var origin := road_origin()
	if origin.is_finite() and not MountainRoad.inner(Vector2(candidate.x+origin.x,candidate.z+origin.z)):
		candidate.y = floor_at(candidate)+0.124
	return candidate

func floor_at(_at: Vector3) -> float:
	return 0.0

func adjust_step(_i: int, step: Vector3) -> Vector3:
	return step

func walk_speed(i: int) -> float:
	return 2.45 if carried[i] or pulling[i] else 4.7

func stride(i: int) -> float:
	var pace := walk_speed(i)
	# Only boost unrestricted walking. Keep load, work, grip and push speeds.
	if sprinting[i] and pace>=4.6 and not (seat[i] or pulling.has(true) or carried[i] or carrying_heavy(i)):
		return pace*1.43
	return pace

func seat_z() -> float:
	return -1.16

func walk(i: int, dt: float) -> void:
	var p := players[i]
	var j := 1-i
	hit[i] = maxf(0,hit[i]-dt)
	punch[i] = maxf(0,punch[i]-dt)
	if seat[i]:
		p.position = Space.point(self,truck,Vector3(-0.59 if driver==i else 0.59,1.1,seat_z()))
		return
	footing[i].carry(p,dt)
	var dir := Vector3(motion[i].x,0,motion[i].y)
	var pace := stride(i)
	var desired := dir*pace
	if hit[i] > 0.25:
		desired = Vector3.ZERO
	if pulling[j]:
		var gap := players[j].position-p.position
		if gap.length()>3.3 or not in_reach(p.position,players[j].position):
			pulling[j] = false
		else:
			desired = desired*0.2 + gap.normalized()*maxf(0,gap.length()-1)*6
	if carried[i]:
		var gap := handle_at(carried[i])-p.position
		gap.y = 0
		if gap.length() > 1.85:
			carried[i] = 0
		elif gap.length() > 0.94:
			desired += gap.normalized()*(gap.length()-0.94)*8
		elif gap.length()<0.64:
			desired -= gap.normalized()*(0.64-gap.length())*9
		dir = gap
	if pulling[i] or (punch[i]>0.35 and hit[j]>0.3):
		dir = players[j].position-p.position
	if dir.length()>0.01:
		p.rotation.y = lerp_angle(p.rotation.y,atan2(dir.x,dir.z),minf(1,dt*15))
	impulses[i].y -= 13*dt
	var effort: Vector3 = adjust_step(i,desired)
	# Airborne feet cannot reverse horizontal momentum instantly.
	if not p.is_on_floor() and p.position.y>floor_at(p.position)+0.12 and hit[i]<=0 and not pulling[j] and not carried[i]:
		var glide := Vector3(p.velocity.x-impulses[i].x,0,p.velocity.z-impulses[i].z)
		effort = glide.move_toward(effort,dt*13.0)
	p.velocity = effort + impulses[i]
	p.collision_mask = (11 if carried[i] else 15) | 32 | RoadUser.SOFT | ToolContacts.TOOL_LAYER | Footing.DECK
	var approach := p.velocity
	p.move_and_slide()
	if p.get_slide_collision_count()==p.max_slides:
		recover_flat_slide(p,dt)
	elif not p.is_on_floor() and p.get_slide_collision_count()==0 and (approach.x!=0. or approach.z!=0.):
		recover_bumper(p)
	footing[i].track(p)
	var recoil: Vector3 = impulses[i]
	for contact in p.get_slide_collision_count():
		var touch := p.get_slide_collision(contact)
		var normal := touch.get_normal()
		var other := touch.get_collider() as RoadUser
		if other:
			other.push(-normal,-approach.dot(normal),false)
		if absf(normal.y)<0.2 and recoil.dot(normal)<0:
			recoil = recoil.slide(normal)
	var drag: float = pow(0.88,60.0*dt)
	impulses[i] = Vector3(recoil.x*drag,p.velocity.y,recoil.z*drag)
	if p.is_on_floor():
		impulses[i].y = 0
	p.position.x = clampf(p.position.x,bounds.position.x+0.42,bounds.end.x-0.42)
	p.position.z = clampf(p.position.z,bounds.position.y+0.42,bounds.end.y-0.42)

# The capsule can miss a grazing corner in the air, when there isn't
# even a floor slide. Let the solver separate any true car overlap now,
# rather than kicking the player backwards one physics tick later.
var tip_probe := KinematicCollision3D.new()
func recover_bumper(p: CharacterBody3D):
	if not p.test_move(p.global_transform,Vector3.ZERO,tip_probe,.0001,true): return
	var bumper := tip_probe.get_collider() as RoadUser
	if bumper and bumper.kind==RoadUser.CAR and absf(tip_probe.get_normal().y)<.2:
		p.move_and_collide(Vector3.ZERO,false,.001,true)

# At a grazing bumper contact the floor can consume every slide with
# zero travel and an upward normal. Retry the unused horizontal step
# once, still swept against the entire mask with a smaller margin.
func recover_flat_slide(p: CharacterBody3D,dt: float):
	if not p.is_on_floor() or p.get_position_delta().length_squared()>.00000001: return
	var along := Vector3(p.velocity.x,0.,p.velocity.z)*dt
	if along.length_squared()<.000001 or along.length_squared()>.0225: return
	for i in p.get_slide_collision_count():
		var hit0 := p.get_slide_collision(i)
		if hit0.get_normal().y<.9999 or hit0.get_travel().length_squared()>.00000001: return
	# A short cast grazing a box corner may miss the side. Reject the
	# component aimed into any obstacle at the proposed end point first.
	var contact := KinematicCollision3D.new()
	if p.test_move(p.global_transform.translated(along),Vector3.ZERO,contact,.0001,true,6):
		for j in contact.get_collision_count():
			var axis := contact.get_normal(j)
			axis.y = 0.
			if axis.length_squared()>.01 and along.dot(axis)<0.:
				along = along.slide(axis.normalized())
	if along.length_squared()>.000001:
		p.move_and_collide(along,false,.0001,true)

func lift(dt: float) -> void:
	if belted:
		sofa.transform = truck.transform*saved_pose
		return
	var pair: bool = carried[0] != 0 and carried[1] != 0
	sofa.axis_lock_angular_x = pair
	sofa.axis_lock_angular_z = pair
	if pair:
		sofa.rotation = Vector3(0,sofa.rotation.y,0)
	for i in 2:
		if not carried[i]:
			continue
		var anchor := handle_at(carried[i])
		var arm := anchor-sofa.position
		var target: Vector3 = players[i].position - sofa.basis.x*carried[i]*0.77 + Vector3.UP*1.73
		var vel := sofa.linear_velocity + sofa.angular_velocity.cross(arm)
		var force := (target-anchor)*740 - vel*146
		force.y = clampf(force.y+206,-180,292)
		sofa.apply_force(force.limit_length(490),arm)
	if parked:
		return
	if pair or carried[0] or carried[1]:
		rest_time = 0
		return
	var at := Space.local(self,truck,sofa.position)
	if absf(at.x)<0.29 and absf(at.z-1.05)<1.03 and absf(at.y-1.47)<0.19 and sofa.linear_velocity.length()<0.73 and absf(sofa.basis.x.dot(truck.basis.x))>0.95:
		rest_time += dt
		if rest_time>0.28:
			belted = true
			sofa.freeze = true
			saved_pose = truck.transform.affine_inverse()*sofa.transform
	else:
		rest_time = 0

func job_uses_tires() -> bool:
	return false

func fitted(k: int) -> bool:
	return (equipment & (1<<(k-28)))!=0

func stumble(p: int) -> void:
	carried[p] = 0
	pulling = [false,false]
	hit[p] = 0.62

func bumper() -> void:
	if absf(speed)<1.35:
		return
	var heading := -signf(speed)
	for i in 2:
		if seat[i] or hit[i]>0 or players[i].collision_layer==0:
			continue
		var off := Space.local(self,truck,players[i].position)
		if off.y>1.18 or absf(off.x)>1.74 or off.z*heading<2.40 or off.z*heading>2.98:
			continue
		var side := signf(off.x) if absf(off.x)>0.05 else float(SIDES[i])
		stumble(i)
		var launch := Vector3(side*(3.6+absf(speed)*0.49),3.2,heading*(3.1+absf(speed)))
		impulses[i] = truck.basis*launch
		speed *= 0.47

func payload_kg() -> float:
	return 42.0 if belted else 0.0

func truck_inertia() -> float:
	return 1.0+payload_kg()/535.0 if job_uses_tires() else 1.0

func drive_speed(previous: float, control: Vector2, dt: float, inertia: float, fast := false) -> float:
	var braking := 14.75 if fitted(29) and job_uses_tires() else 12.0
	var y := controls_cab.throttle(control.y)
	if controls_cab.locked():
		braking = 19.0
	elif controls_cab.gear==controls_cab.NEUTRAL:
		braking = 1.66
	var boost := fast and y<0.0
	if controls_cab.flat: braking *= .79
	var force := braking if absf(y)<0.05 else 5.0
	if boost or (previous>8 and controls_cab.gear!=controls_cab.NEUTRAL):
		force *= 1.7
	return move_toward(previous,-y*(16 if boost else 8),dt*force/inertia)

func drive_turn(velocity: float, control: Vector2, dt: float) -> float:
	var cap := minf(1.45,19./maxf(absf(velocity),1.))*(.74 if controls_cab.flat else 1.)
	return -control.x*clampf(velocity*0.45,-cap,cap)*dt

func steer_truck(dt: float) -> void:
	horn = maxf(0,horn-dt)
	var control: Vector2 = motion[driver] if driver>=0 and (not parked or finished) else Vector2.ZERO
	speed = drive_speed(speed,control,dt,truck_inertia(),driver>=0 and sprinting[driver])
	controls_cab.advance(speed,dt)
	var angle := drive_turn(speed,control,dt)
	truck.rotate_y(angle)
	if truck.test_move(truck.global_transform,Vector3.ZERO,null,0.001,true):
		truck.rotate_y(-angle)
	var collision := truck.move_and_collide(-truck.basis.z*speed*dt)
	truck.transform = road_pose(truck.transform,1.705)
	if collision:
		var other := collision.get_collider() as RoadUser
		if other and other.driven_into(collision,-truck.basis.z*speed,truck.global_position):
			speed = move_toward(speed*.66,0.,.07)
			return
		var impact := other.closing_speed(collision,-truck.basis.z*speed) if other else absf(speed)
		if impact>=5.7 and cab_breakable():
			controls_cab.impact(impact*signf(speed),collision.get_position())
			cab_damage = controls_cab.pane(cab_damage,4 if speed>0 else 8)
		speed = other.follow_speed(-truck.basis.z*speed)*signf(speed) if other else 0.
	else:
		bumper()

func drive(dt: float) -> void:
	steer_truck(dt)
	if belted and not parked and driver>=0 and absf(truck.position.x)<2.1 and absf(truck.position.z+21)<1.95 and absf(speed)<0.3:
		dock_time += dt
		if dock_time > 0.5:
			parked = true
			collector = driver
			speed = 0
			dock_time = 0
	else:
		dock_time = 0
	if not finished:
		if parked and not in_cab(0) and not in_cab(1) and belted:
			belted = false
			sofa.freeze = false
			sofa.linear_velocity = Vector3.ZERO
			sofa.angular_velocity = Vector3.ZERO
			sofa.sleeping = false
		var dist := sofa.position-RUG
		if not belted and not carried[0] and not carried[1] and absf(dist.x)<1.24 and absf(dist.z)<1.03 and absf(dist.y)<0.76 and sofa.linear_velocity.length()<0.4 and sofa.basis.y.y>0.7:
			hold_time += dt
			if hold_time>0.55:
				pay_work(maxi(0,collector))
				hold_time = -3
				if finished:
					sofa.freeze = true
		else:
			hold_time = 0

func pay_work(i: int) -> void:
	finished = book.record(i,-1)
	save_error = not finished
	if finished:
		sync_book()

func sync_book() -> void:
	decorate()

func tick(dt: float) -> void:
	drive(dt)
	for i in 2:
		walk(i,dt)
	lift(dt)

func grip_balance(_p: int) -> Vector2:
	return Vector2.ZERO

func carrying_heavy(i: int) -> bool:
	return carried[i]!=0

func turn_to_load(i: int) -> float:
	if not carried[i]:
		return 0
	var v := Space.local(self,players[i],handle_at(carried[i]))
	return atan2(v.x,v.z)

func overhead_grip(_i: int) -> bool:
	return false

func hand_task(_i: int,_k: int) -> Vector3:
	return Vector3.INF

func wave_out(_p: int) -> bool:
	return false

func seated_pose(i: int, d: Dictionary) -> void:
	var side := -1 if driver==i else 1
	var wave := wave_out(i)
	var pos := Vector3(side*(1.28 if wave else 0.59),0.86+sin(clock_time*17)*absf(speed)*0.002,seat_z())
	var rot := Vector3(-0.13 if not wave else 0.0,side*1.31 if wave else PI,-0.17*cab_turn)
	d.root.global_transform = truck.global_transform*Transform3D(Basis.from_euler(rot).scaled(Vector3.ONE*0.717),pos)
	d.head.rotation = Vector3(0.06*sin(clock_time*7),sin(clock_time*2)*0.16+cab_turn*0.26,0)
	for k in 2:
		var arm: Node3D = d.hands[k]
		arm.rotation = Vector3(-1.19 if driver==i else -0.5,0,0)
		arm.scale = Vector3.ONE*1.18
		arm.get_child(1).scale.y = 0.26
		if wave and k==(0 if side<0 else 1):
			arm.rotation = Vector3(-0.28,0,PI+0.76*sin(clock_time*12))
			arm.scale.y = 2.15
		d.boots[k].position = Vector3(SIDES[k]*0.21,0.34,0.34)

func vehicle_visuals(dt: float) -> void:
	controls_cab.animate(dt,driver>=0,true,horn)
	for i in panes.size():
		var broken := bool(cab_damage & (1<<i))
		var pane: Node3D = panes[i]
		pane.visible = not broken
		if broken and not (last_cab & (1<<i)):
			for k in 12:
				var at := Space.point(self,pane,Vector3((k%4-1.5)*0.26,(k/4-1)*0.19,0))
				var shard := preload("res://jobs/impact_fx.gd").splinter(self,at,k+i)
				glass_fx.append([shard,Vector3(sin(k*2.22)*3,cos(k*1.7)+1.33,sin(k*1.29)*3),0.92])
	last_cab = cab_damage
	for k in range(glass_fx.size()-1,-1,-1):
		var chip: Array = glass_fx[k]
		chip[2] -= dt
		chip[1].y -= dt*12.5
		chip[0].position += chip[1]*dt
		chip[0].rotation += Vector3(7,12,4)*dt
		var ground := floor_at(chip[0].position)+.043
		if chip[0].position.y<ground:
			chip[0].position.y = ground
			chip[1].y = absf(chip[1].y)*0.29
		chip[0].scale = Vector3.ONE*clampf(chip[2]*3.4,0.01,1)
		if chip[2]<=0:
			chip[0].queue_free()
			glass_fx.remove_at(k)
	cab_turn = lerpf(cab_turn,motion[driver].x if driver>=0 else 0.0,1-exp(-9*dt))
	helm.rotation = Vector3(0.24,0,cab_turn*0.82)
	controls_cab.lamps(self,lamps,stop_lights,driver>=0 and controls_cab.lights,speed< -0.05,last_speed>speed+0.01 or controls_cab.brake)
	for k in tires.size():
		tires[k].scale.y = 0.68 if controls_cab.flat and k==0 else 1.0
	if starter_model and truck.visible and dt>.0001:
		var payload := minf(1.,payload_kg()/346.)
		var press := Vector2(clampf((speed-last_speed)/dt*.00312,-.051,.051)+payload*.018,payload*.11)
		var h := minf(.071,dt)
		var n := maxi(1,ceili(h*120.))
		for k in n:
			service_rate += ((press-service_pitch)*207.-service_rate*17.56)*h/n
			service_pitch += service_rate*h/n
		var frame: Node3D = starter_model.model
		frame.rotation.x = service_pitch.x
		frame.position.y = -service_pitch.y
		var local := frame.transform.affine_inverse()
		for k in tires.size():
			if tires[k].get_parent()==frame: tires[k].position = local*axle_rest[k]
	last_speed = speed

func animate(dt: float) -> void:
	clock_time += dt
	vehicle_visuals(dt)
	for i in 2:
		unload_wings[i].visible = not finished
		unload_wings[i].position.y = 0.57+sin(Time.get_ticks_msec()*0.005)*0.15
	for t in tires:
		t.rotate_x(-speed*dt*2.1)
	for i in 2:
		var d: Dictionary = dolls[i]
		d.root.visible = true
		d.root.position = Vector3.ZERO
		d.root.rotation = Vector3.ZERO
		straps[i].visible = belted
		handles[i].visible = not belted and not finished and SIDES[i] not in carried
		var step := minf(0.035,dt)
		# Move the feet by ground travelled. Pulling a sofa or getting wedged
		# between walls slows the steps even when WASD is still held.
		var pos := players[i].position
		var delta: Vector3 = pos-last_pose[i]
		last_pose[i] = pos
		delta.y = 0
		var distance := delta.length()
		if seat[i] or distance>0.55:
			distance = 0
		var rate := distance/maxf(dt,0.001)
		var desired := clampf(rate*0.32,0.0,1.0) if motion[i].length()>0.05 else 0.0
		stride_gain[i] = lerpf(stride_gain[i],desired,1-exp(-15*dt))
		step_phase[i] = fposmod(step_phase[i]+distance*3.3+stride_gain[i]*dt*2.0,TAU)
		var cycle: float = step_phase[i]
		var stride: float = stride_gain[i]
		var other := Space.local(self,players[i],players[1-i].position)
		other.y = 0
		var reach := other.normalized()
		var local_move: Vector3 = players[i].basis.inverse()*Vector3(motion[i].x,0,motion[i].y)
		var balance := Vector2(local_move.z*0.15,-local_move.x*0.12+sin(cycle)*stride*0.107)
		if carrying_heavy(i):
			balance.x = -0.22+local_move.z*0.06
			balance += grip_balance(i)
		if pulling[i]:
			balance.x -= 0.28
		elif pulling[1-i]:
			balance += Vector2(reach.z,-reach.x)*minf(0.66,other.length()*0.23)
		if hit[i]>0.1:
			balance.y += sin(hit[i]*8.0)*0.12
		lean_rate[i] += ((balance-lean[i])*119.0-lean_rate[i]*10.0)*step
		lean[i] += lean_rate[i]*step
		var up: bool = players[i].position.y>floor_at(players[i].position)+0.1 and not seat[i]
		if air[i] and not up:
			land[i] = 0.34
		air[i] = up
		land[i] = maxf(0,land[i]-step)
		var squash: float = 0.18*sin(land[i]*18.4)*land[i]*2.94
		d.root.position.y = absf(sin(cycle))*stride*0.074 + absf(lean[i].y)*0.074
		d.root.rotation.y = turn_to_load(i)
		d.root.rotation.z = lean[i].y
		d.root.rotation.x = lean[i].x
		d.root.scale = Vector3(1-squash*0.45,1+squash,1-squash*0.45)
		var look := 0.0
		if players[1-i].visible and reach.z>0.2 and other.length()<4.8 and not seat[i]:
			look = clampf(atan2(reach.x,reach.z),-0.56,0.56)*(1.0-0.59*stride)
		glance[i] = lerpf(glance[i],look,1-exp(-6*dt))
		d.head.rotation.y = glance[i]
		d.head.rotation.z = clampf(-lean_rate[i].y*0.048,-0.37,0.37)
		d.head.rotation.x = -lean[i].x*0.63
		d.head.position.y = 1.23+0.014*sin(clock_time*2.76+i*0.68)
		d.head.scale.y = 1.24 if pulling[1-i] else 1.0
		for k in 2:
			var blink := fposmod(clock_time+i*1.64,3.95)
			d.eyes[k].scale.y = 0.019 if hit[i]>0.3 or blink>3.84 else 0.113
			d.ears[k].rotation.z = -SIDES[k]*(0.13+0.1*stride*sin(cycle+1.3))-d.head.rotation.z
			d.ears[k].rotation.x = 1.5*squash+clampf(lean_rate[i].x*0.064,-0.3,0.3)+0.11*stride*sin(cycle-0.42)
			d.boots[k].position.z = -cos(cycle)*stride*SIDES[k]*0.27
			d.boots[k].position.y = 0.17+maxf(0,sin(cycle)*SIDES[k])*stride*0.14
			var hand: Node3D = d.hands[k]
			hand.scale = Vector3.ONE
			var point := hand.global_position-global_position
			var task := hand_task(i,k)
			if carried[i]:
				point = handle_at(carried[i])+sofa.basis.z*SIDES[k]*float(carried[i])*0.29
			elif task!=Vector3.INF:
				point = task
			elif pulling[i]:
				point = players[1-i].position+Vector3.UP*1.59+players[i].basis.x*SIDES[k]*0.23
			elif punch[i]>0.31 and k == 0:
				point += players[i].basis.z*1.25 + Vector3.UP*0.24
			else:
				point += Vector3.DOWN*0.35 + players[i].basis.z*sin(cycle)*stride*SIDES[k]*0.13
			var curved: bool = not seat[i] and (carried[i]!=0 or (task!=Vector3.INF and (carrying_heavy(i) or overhead_grip(i))) or pulling[i])
			var rig: Node3D = d.sleeves[k]
			rig.visible = curved
			hand.visible = not curved
			if curved:
				curve_sleeve(rig,hand.position,rig.to_local(point+global_position),SIDES[k],sin(cycle)*stride)
				continue
			var diff := hand.global_position.direction_to(point+global_position)
			hand.global_basis = Basis(Quaternion(Vector3.DOWN,diff)) if diff.length()>0.01 else Basis.IDENTITY
			hand.scale.y = clampf(hand.global_position.distance_to(point+global_position)/0.32,1,5.5)
			hand.get_child(1).scale.y = 0.26/hand.scale.y
		if seat[i]:
			seated_pose(i,d)
