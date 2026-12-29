extends RefCounted
## On a moving roof or work platform, carry the contact point, not merely
## the linear velocity of the chassis. The platform can extend or rotate.
const Carrier = preload("res://jobs/vehicle_art.gd")
const TOOLS = preload("res://jobs/link_contacts.gd").TOOL_LAYER
const DECK := 1 << 22 # walkable sections graded separately by vehicle suspensions
const SUPPORT := 2|TOOLS
var base: PhysicsBody3D
var surface: CollisionShape3D
var local := Vector3.ZERO
var last := Vector3.INF
var momentum := Vector3.ZERO
var support_probe: KinematicCollision3D
var display_tag := 0
var display_position := Vector3.ZERO

func reset():
	display_tag = 0
	base = null
	surface = null
	last = Vector3.INF
	momentum = Vector3.ZERO

func on(body: PhysicsBody3D) -> bool:
	return is_instance_valid(base) and base==body and is_instance_valid(surface) and not surface.disabled

# Player and vehicle interpolators have different histories. Evaluate
# the contact in the rendered chassis space once the vehicle has moved.
func display(area,i: int):
	var index := (display_tag&31)-1
	if index<0 or index>=area.rigs.size(): return
	var g = area.game
	if g.target.is_empty() or g.seat[i] or g.hit[i]>.0 or bool(display_tag&32)!=(area==g.parked_town): return
	var rig = area.rigs[index]
	if not rig.available: return
	var relative: Vector3 = rig.target_pose.affine_inverse()*g.target[i].origin
	if relative.length_squared()>324.: return
	var desired: Vector3 = rig.transform*relative
	var actor: CharacterBody3D = g.players[i]
	if i==1:
		var drag: Vector3 = g.view.offset
		drag.y = 0.
		desired += drag.limit_length(.14)
	actor.position = desired

func carry(p: CharacterBody3D,dt: float):
	if not is_instance_valid(surface) or not is_instance_valid(base) or not base.is_inside_tree() or surface.disabled or (base.collision_layer&SUPPORT)==0 or p.global_position.distance_squared_to(last)>.09:
		reset()
		return
	var delta := surface.to_global(local)-last
	if delta.length_squared()>1.96 or dt<=0:
		reset()
		return
	momentum = (delta/dt).limit_length(22.)
	if delta.length_squared()<.00000001: return
	p.add_collision_exception_with(base)
	var bump := p.move_and_collide(delta)
	p.remove_collision_exception_with(base)
	if bump and bump.get_remainder().length()>.12:
		reset()

func support_vehicle():
	if not is_instance_valid(base) or not on(base) or not base.is_inside_tree() or (base.collision_layer&SUPPORT)==0: return null
	var r = base.get_parent() if base.collision_layer&TOOLS else base
	return r if r is Carrier and r.available else null

func contact(p: CharacterBody3D,result: KinematicCollision3D,idx:=0) -> bool:
	if result.get_normal(idx).y<.69: return false
	var b := result.get_collider(idx) as PhysicsBody3D
	if not b or b.collision_layer&SUPPORT==0: return false
	var id := b.shape_find_owner(result.get_collider_shape_index(idx))
	var part := b.shape_owner_get_owner(id) as CollisionShape3D
	if not part: return false
	base = b
	surface = part
	last = p.global_position
	local = surface.to_local(last)
	return true

func track(p: CharacterBody3D):
	if p.is_on_floor():
		for k in p.get_slide_collision_count():
			if contact(p,p.get_slide_collision(k)): return
		# The engine may only report the rail after sliding into a corner.
		# Verify the floor is still here before the next hydraulic step.
		if is_instance_valid(base) and last.distance_squared_to(p.global_position)<.36:
			if not support_probe: support_probe = KinematicCollision3D.new()
			if p.test_move(p.global_transform,Vector3.DOWN*.026,support_probe,.0005,false,4):
				for k in support_probe.get_collision_count():
					if contact(p,support_probe,k): return
	# Use the velocity of the point of departure for the first free step.
	if is_instance_valid(base) and not p.is_on_floor():
		p.velocity += momentum
	reset()

func jump(g,i: int,normal: float) -> float:
	var p: CharacterBody3D = g.players[i]
	var dir := Vector3(g.motion[i].x,0,g.motion[i].y)
	if dir.length_squared()<.11 or g.carried[i] or g.pulling[i] or (g.has_method("holding_work") and g.holding_work(i)):
		return normal
	# A short step towards a nearby vehicle lets the doll scramble up.
	# Cast into the actual roof, never boost a jump in front of a solid wall.
	var space := p.get_world_3d().direct_space_state
	var start := p.global_position
	var across := start+dir.normalized()*.92
	var query := PhysicsRayQueryParameters3D.create(start+Vector3.UP*.61,across+Vector3.UP*.61,1)
	if not space.intersect_ray(query).is_empty(): return normal
	query.from = across+Vector3.UP*3.1
	query.to = across+Vector3.UP*.32
	query.collision_mask = SUPPORT|1
	var hit := space.intersect_ray(query)
	if hit.is_empty() or hit.collider.collision_layer&SUPPORT==0 or hit.normal.y<.73: return normal
	var step: float = hit.position.y-start.y
	# The end of the step can be inside the basket two frames after
	# approaching the rail. Include the rim actually crossed, using
	# intervals shorter than the thinnest tool collider.
	if hit.collider.collision_layer&TOOLS:
		var toward := dir.normalized()
		var target: PhysicsBody3D = hit.collider
		for n in 8:
			var sample := start+toward*(.84-.08*n)
			query.from = sample+Vector3.UP*3.1
			query.to = sample+Vector3.UP*maxf(.32,step)
			if query.to.y>=query.from.y: break
			var upper := space.intersect_ray(query)
			if not upper.is_empty() and upper.collider==target and upper.normal.y>=.73:
				step = maxf(step,upper.position.y-start.y)
	return maxf(normal,sqrt(26.*(step+.26))) if step<2.84 else normal
