extends RefCounted
## Kinematic links use world-space oriented boxes. Only the host transfers
## motion. Existing rigid-body and vehicle snapshots carry the result.
const V = preload("res://jobs/vehicle_art.gd")
const Road = preload("res://village/road_body.gd")
const TOOL_LAYER := 1 << 17
var guard: StaticBody3D
# Once clipped, the eye is part of the bumper. A second collision volume
# there would push the car away from the cable on every solver step.
var docked: Node3D
var links := []
var query := PhysicsShapeQueryParameters3D.new()
var touched := {}

func box(node: Node3D,center: Vector3,size: Vector3):
	if not node: return
	var shape := BoxShape3D.new()
	shape.size = size.max(Vector3.ONE*.09)
	links.append([node,center,shape,Transform3D.IDENTITY])

# The cage is open at the top. The old solid envelope left a standing
# passenger almost a metre above the deck and blocked a jump into it.
func basket(node: Node3D,width: float,depth: float):
	box(node,Vector3.ZERO,Vector3(width,.152,depth))
	for side in [-1,1]:
		box(node,Vector3(side*width*.47,.526,0),Vector3(.102,.919,depth))
		box(node,Vector3(0,.526,side*depth*.45),Vector3(width,.919,.104))

func build(r):
	r.collision_mask |= TOOL_LAYER
	query.exclude = [r.get_rid()]
	query.collision_mask = 2|4|8|32|Road.SOFT
	match r.kind:
		V.FORK:
			for side in [-1,1]:
				box(r.plate,Vector3(side*.44,0,-.79),Vector3(.19,.12,1.59))
				box(r.column,Vector3(side*.57,1.15,0),Vector3(.16,2.45,.19))
			box(r.plate,Vector3(0,.33,-.08),Vector3(1.4,.68,.15))
		V.DIGGER:
			box(r.column,Vector3(0,0,-1.65),Vector3(.49,.57,3.3))
			box(r.beam,Vector3(0,0,-1.245),Vector3(.36,.43,2.49))
			box(r.bucket,Vector3(0,-.29,.31),Vector3(1.21,.3,1.29))
			box(r.bucket,Vector3(0,.04,-.19),Vector3(1.17,.63,.28))
		V.CRANE:
			box(r.column,Vector3(0,0,-1.73),Vector3(.53,.61,3.83))
			box(r.beam,Vector3(0,0,2.07),Vector3(.34,.34,4.38))
			box(r.bucket,Vector3.ZERO,Vector3(.5,.68,.47))
			box(r.plate,Vector3(0,-.18,0),Vector3(1,.3,1))
		V.TOW:
			box(r.plate,Vector3.ZERO,Vector3(2.4,.17,4.1))
			box(r.tail,Vector3(0,0,.61),Vector3(2.4,.14,1.22))
			box(r.bucket,Vector3.ZERO,Vector3.ONE*.29)
		V.TRACTOR,V.MOWER:
			box(r.blade,Vector3.ZERO,Vector3(2.93 if r.kind==V.TRACTOR else 1.68,.5,.38))
		V.LADDER:
			for i in 3:
				var section: Node3D = [r.column,r.beam,r.tool.shaft][i]
				var width := 1.05-.167*i
				box(section,Vector3(0,0,1.921),Vector3(width+.169,.112,4.039))
				for side in [-1,1]:
					box(section,Vector3(side*width*.5,.373,1.921),Vector3(.132,.132,4.039))
			basket(r.bucket,1.831,1.396)
		V.SKYLIFT:
			basket(r.bucket,1.995,1.774)
			box(r.plate,Vector3.ZERO,Vector3(2.097,.143,1.876))
			for pair in r.tool.arms:
				box(pair[0],Vector3.ZERO,Vector3(.11,2.32,.11))
		V.LOADER:
			for side in [-1,1]:
				box(r.column,Vector3(side*.94,0,-1.91),Vector3(.21,.27,3.86))
			box(r.bucket,Vector3(0,.02,-.43),Vector3(2.91,.95,1.21))
		V.TIPPER:
			box(r.plate,Vector3(0,0,-2.13),Vector3(2.75,.24,4.32))
			box(r.tail,Vector3(0,-.62,0),Vector3(2.7,1.32,.14))
		V.MIXER:
			box(r.tail,Vector3(0,0,1.11),Vector3(.57,.29,2.22))
			box(r.beam,Vector3.ZERO,Vector3(2.2,2.1,3.7))
		V.FIRE:
			box(r.column,Vector3(0,0,-.71),Vector3(.3,.3,1.52))
		V.SWEEPER:
			for drum in r.tool.drums:
				box(drum,Vector3.ZERO,Vector3(1.02,.48,1.02))
			box(r.tail,Vector3(0,-.77,0),Vector3(2,1.54,.17))
		V.ROLLER: box(r.plate,Vector3.ZERO,Vector3(2.25,1.32,1.32))
		V.DOZER: box(r.bucket,Vector3.ZERO,Vector3(3.24,1.22,.46))
		V.LOGGER:
			box(r.column,Vector3(0,0,1.575),Vector3(.38,.42,3.15))
			box(r.beam,Vector3(0,0,1.45),Vector3(.34,.33,2.9))
			for jaw in r.tool.arms:
				box(jaw[0],Vector3(0,-.46,0),Vector3(.3,.92,.72))
		V.AUGER:
			box(r.beam,Vector3.ZERO,Vector3(.37,3.15,.37))
			box(r.bucket,Vector3(0,-.65,0),Vector3(.55,1.61,.55))
		V.REFUSE:
			box(r.plate,Vector3(0,-.53,.36),Vector3(1.65,1.13,.2))
			box(r.bucket,Vector3.ZERO,Vector3(1.63,.22,1.07))
			box(r.tail,Vector3.ZERO,Vector3(2.34,1.7,.31))
	for leg in r.stands:
		box(leg[0],Vector3(leg[1]*.67,0,0),Vector3(1.44,.32,.32))

	# Passive contact on stopped equipment. Players and vehicles see the guard.
	# Interaction queries keep their original masks.
	if links.is_empty(): return
	guard = StaticBody3D.new()
	guard.collision_layer = TOOL_LAYER
	guard.collision_mask = 0
	r.add_child(guard)
	r.visibility_changed.connect(_visibility.bind(r))
	r.add_collision_exception_with(guard)
	for part in links:
		var volume := CollisionShape3D.new()
		volume.shape = part[2]
		guard.add_child(volume)
		part.append(volume)
	sync_guard()

func _visibility(r):
	if is_instance_valid(guard):
		guard.collision_layer = TOOL_LAYER if r.is_visible_in_tree() and r.available else 0

func sync_guard():
	if not guard: return
	var local := guard.global_transform.affine_inverse()
	for part in links:
		var volume: CollisionShape3D = part[4]
		var disabled: bool = not part[0].visible or part[0]==docked
		if volume.disabled!=disabled: volume.disabled = disabled
		var desired := local*pose(part)
		if not volume.transform.is_equal_approx(desired): volume.transform = desired

func pose(part: Array) -> Transform3D:
	var node: Node3D = part[0]
	return Transform3D(node.global_basis.orthonormalized(),node.to_global(part[1]))

func begin():
	for part in links:
		part[3] = pose(part)

func strike(r,p: int,v: Vector3,normal: Vector3):
	var g = r.site.game
	if g.footing[p].on(guard) or g.seat[p] or r.pusher==p or g.hit[p]>0 or g.playtime.protects(p): return
	var speed := v.length()
	if speed<.5: return
	# Suspension rebounds along a rail when a rider jumps off.
	# Gentle sliding contact only transfers the closing component.
	if speed<1.15 and minf(v.dot(normal),(v-g.players[p].velocity).dot(normal))<.25: return
	var flat := Vector3(v.x,0,v.z)
	if flat.length()<.15: flat = Vector3(normal.x,0,normal.z)
	g.stumble(p)
	g.hit[p] = clampf(.5+speed*.26,.62,1.86)
	g.impulses[p] = flat.normalized()*minf(speed*1.4,8.) + Vector3.UP*clampf(.7*speed+v.y*.35,0.,4.)

func resolve(r,dt: float):
	if links.is_empty() or r.site.game.guest_view or dt<=0: return
	touched.clear()
	var space: PhysicsDirectSpaceState3D = r.get_world_3d().direct_space_state
	for part in links:
		if not part[0].visible or part[0]==docked: continue
		var before: Transform3D = part[3]
		var after := pose(part)
		var delta := after.origin-before.origin
		if delta.length_squared()>2.25 or before.is_equal_approx(after): continue
		query.shape = part[2]
		var half: Vector3 = part[2].size*.5
		var arc: float = before.basis.get_rotation_quaternion().angle_to(after.basis.get_rotation_quaternion())*half.length()
		var steps := clampi(ceili((delta.length()+arc)/.15),1,10)
		for k in steps:
			query.transform = after if k==steps-1 else before.interpolate_with(after,float(k+1)/steps)
			for hit in space.intersect_shape(query,16):
				var body = hit.collider
				if not is_instance_valid(body) or touched.has(body): continue
				var worker: int = r.site.game.players.find(body) if body is CharacterBody3D else -1
				var center: Vector3 = body.global_position
				if body is V:
					if body.dynamics.mode==body.dynamics.OVERTURNED:
						center.y = clampf(query.transform.origin.y,center.y-body.dynamics.roof(body)+.12,center.y-.05)
					else:
						center.y = clampf(query.transform.origin.y,center.y+.22,center.y+1.64)
				if worker>=0:
					center.y = clampf(query.transform.origin.y,center.y+.36,center.y+1.2)
				var pt: Vector3 = (query.transform.affine_inverse()*center).clamp(-half,half)
				var point: Vector3 = query.transform*pt
				var velocity: Vector3 = ((after*pt-before*pt)/dt).limit_length(16.)
				if velocity.length()<.07: continue
				var normal: Vector3 = point.direction_to(center)
				if velocity.dot(normal)<-.1: continue
				if worker>=0:
					# A deck reaching descending feet just before the character
					# step should catch the worker, not deliver a body blow.
					if r.kind in [V.FORK,V.SKYLIFT,V.LADDER] and velocity.y>.1 and body.velocity.y<=0. and normal.y>.91 and absf(point.y-body.global_position.y)<.082:
						continue
					strike(r,worker,velocity,normal)
				elif body is Road:
					body.push(velocity.normalized(),velocity.length(),true)
				elif body is RigidBody3D:
					# Demolition panels already receive linear and angular impulses
					# from fall(). A second hit would launch them past the braces.
					if body.freeze or (r.site.code=="demo" and body in r.site.goods): continue
					var index: int = r.site.goods.find(body)
					if index>=0 and r.site.hand.has(index): continue
					var change: Vector3 = (velocity-body.linear_velocity).limit_length(6.)
					body.apply_impulse(change*minf(body.mass,85.)*.62,point-body.global_position)
				elif body is CharacterBody3D and (body is V or body==r.site.game.truck):
					if body is V:
						if body.dynamics.mode==body.dynamics.AIR:
							# The sweep can catch a car again after a wall has
							# stopped its spin. The moving link must still impart
							# its closing velocity, also on a restored scene.
							var rel: Vector3 = velocity-body.dynamics.loose_velocity
							var push_dir := velocity.normalized()
							var closing := rel.dot(push_dir)
							if closing>0. and absf(body.dynamics.spin)<1.2:
								body.dynamics.loose_velocity = (body.dynamics.loose_velocity+push_dir*closing).limit_length(18.)
								touched[body] = true
							continue
						if body.dynamics.mode==body.dynamics.OVERTURNED:
							var bucket: bool = r.kind in [V.DIGGER,V.LOADER] and part[0]==r.bucket
							var blade: bool = r.kind==V.FORK and part[0]==r.plate
							if (bucket or blade) and body.site==r.site and body.dynamics.lever(body,point,velocity,r.operating):
								touched[body] = true
							continue
						if body.dynamics.mode!=body.dynamics.ROAD or body==r.dynamics.load_body(r): continue
						if r.kind==V.DIGGER and part[0]==r.bucket:
							var leverage: float = maxf(velocity.y*2.65,velocity.length() if point.y>body.global_position.y+1.08 else 0.)
							if body.dynamics.tip(body,velocity,point,leverage):
								touched[body] = true
								continue
					# At a low contact the tool pushes along the road.
					var shove := Vector3(velocity.x,0,velocity.z)
					if shove.length()<.1: continue
					var scale := 1.0
					if body is V:
						scale = clampf(9.0/(body.spec[0]*body.spec[1]),.39,1.18)
						if body.brake or body.pinned: scale *= .34
					var travel: Vector3 = shove.limit_length(10.)*dt*scale
					body.move_and_collide(travel)
					# Depenetration can shift Y at the edge of a roof. Snapshots
					# carry X/Z and reconstruct height from the wheel datum.
					body.position.y = 0.
					if body is V:
						body.transform = body.road_pose(body.transform)
						body.bounce = maxf(body.bounce,minf(.23,travel.length()))
					else:
						body.transform = r.site.game.road_pose(body.transform,1.705)
					r.speed *= .94
				else: continue
				touched[body] = true
	sync_guard()

var clearance: PhysicsShapeQueryParameters3D

# Test the space swept by the player's own upright capsule before moving
# their support. A roof can be too low even when a fork passes under it.
func headroom(r) -> bool:
	var g = r.site.game
	for i in 2:
		var foot = g.footing[i]
		var seated: bool = i==r.rider and r.tool and r.tool.platform and (r.operating or r.tool.raised())
		if not seated and not foot.base: continue
		if not seated and not foot.on(r) and not (guard and foot.on(guard)): continue
		var player: CharacterBody3D = g.players[i]
		var dest: Vector3
		if seated:
			dest = r.seat_frame(i).origin
		else:
			if player.global_position.distance_squared_to(foot.last)>.09: continue
			if foot.base==r:
				dest = foot.surface.to_global(foot.local)
			else:
				var k: int = foot.surface.get_index()
				if k>=links.size() or links[k][4]!=foot.surface: continue
				dest = pose(links[k])*foot.local
		var step := dest-player.global_position
		if step.length_squared()<.00000001 or step.length_squared()>1.96: continue
		var capsule := player.get_child(0) as CollisionShape3D
		if not capsule: continue
		if not clearance:
			clearance = PhysicsShapeQueryParameters3D.new()
			clearance.collision_mask = 1
			clearance.margin = .003
		clearance.shape = capsule.shape
		clearance.transform = capsule.global_transform
		clearance.motion = step
		var limits := player.get_world_3d().direct_space_state.cast_motion(clearance)
		if not limits.is_empty() and limits[0]<.9999: return false
	return true

# Check the actual swept attachment instead of the chassis AABB. Treat each
# shape of a combined village collider separately. A tool resting on a floor
# may still retract or move across it. Small steps catch thin walls.
var obstacle := PhysicsShapeQueryParameters3D.new()
func hits_wall(r) -> bool:
	if r.site.game.guest_view: return false
	if not headroom(r): return true
	if links.is_empty(): return false
	var space: PhysicsDirectSpaceState3D = r.get_world_3d().direct_space_state
	obstacle.collision_mask = 1
	for part in links:
		if not part[0].visible or part[0]==docked: continue
		var before: Transform3D = part[3]
		var after := pose(part)
		var distance := before.origin.distance_to(after.origin)
		if distance>1.48 or before.is_equal_approx(after): continue
		obstacle.shape = part[2]
		var arc: float = before.basis.get_rotation_quaternion().angle_to(after.basis.get_rotation_quaternion())*part[2].size.length()*.5
		var steps := clampi(ceili((distance+arc)/.12),1,12)
		for k in steps:
			obstacle.transform = after if k==steps-1 else before.interpolate_with(after,float(k+1)/steps)
			var hits := space.intersect_shape(obstacle,12)
			if hits.is_empty(): continue
			var sampled := obstacle.transform
			var original: Array
			var checked := false
			for hit in hits:
				# Entering a second, coplanar slab can give a mast a
				# horizontal normal. Only skip explicitly marked floors.
				# A wall can share the exact same StaticBody.
				var body: CollisionObject3D = hit.collider
				if body:
					var shape = body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
					if shape and shape.has_meta(&"base_floor"): continue
				# Most contacts are mast feet grazing the road. Only
				# query the previous pose when an obstacle actually exists.
				if not checked:
					obstacle.transform = before
					original = space.intersect_shape(obstacle,12)
					checked = true
				var known := false
				for entry in original:
					if hit.rid==entry.rid and hit.shape==entry.shape:
						known = true
						break
				if known: continue
				# Sample here, not at the end of a sweep past a thin panel.
				obstacle.transform = sampled
				var points := space.collide_shape(obstacle,12)
				if points.is_empty(): return true
				for i in range(0,points.size(),2):
					var normal := points[i].direction_to(points[i+1])
					# A roof or shelf is a stop even if its normal points up.
					# Only tolerate unmarked road lips near the wheel datum.
					if normal.y<.72 or points[i+1].y>r.global_position.y+.66: return true
	return false
