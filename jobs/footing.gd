extends RefCounted
## On a moving roof or work platform, carry the contact point, not merely
## the linear velocity of the chassis. The platform can extend or rotate.
const TOOLS = preload("res://jobs/link_contacts.gd").TOOL_LAYER
const SUPPORT := 2|TOOLS
var base: PhysicsBody3D
var surface: CollisionShape3D
var local := Vector3.ZERO
var last := Vector3.INF
var momentum := Vector3.ZERO

func reset():
	base = null
	surface = null
	last = Vector3.INF
	momentum = Vector3.ZERO

func on(body: PhysicsBody3D) -> bool:
	return is_instance_valid(base) and base==body and is_instance_valid(surface) and not surface.disabled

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

func track(p: CharacterBody3D):
	if p.is_on_floor():
		for k in p.get_slide_collision_count():
			var collision := p.get_slide_collision(k)
			if collision.get_normal().y<.69: continue
			var b := collision.get_collider() as PhysicsBody3D
			if not b or b.collision_layer&SUPPORT==0: continue
			var id := b.shape_find_owner(collision.get_collider_shape_index())
			var part := b.shape_owner_get_owner(id) as CollisionShape3D
			if not part: continue
			base = b
			surface = part
			last = p.global_position
			local = surface.to_local(last)
			return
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
	return maxf(normal,sqrt(26.*(step+.26))) if step<2.84 else normal
