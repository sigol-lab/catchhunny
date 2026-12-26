extends RefCounted
## A local detour for solo practice. Ordinary walking follows the leader's
## footprints. Only rebuild the small grid if a foot has stopped moving.
## Everything returned here is a steering target, never a new player pose.
var spacing := .24
var margin := .46
const EDGE := 6.
const RANGE := 14.
const MAX_CELLS := 196
const PATIENCE := 14
const CARDINAL := [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP]
var points: Array[Vector3] = []
var cursor := 0
var anchor := Vector3.INF
var wait := 0
var cooldown := 0
var last_check := 0
var last_a := Vector3.INF
var last_b := Vector3.INF
var open := false
var searches := 0
var unreachable := false
var planned_for := Vector3.INF
var clear_trail := false
var grid := AStarGrid2D.new()
var blocked := BoxShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()

func clear():
	points.clear()
	cursor = 0
	anchor = Vector3.INF
	wait = 0
	cooldown = 0
	last_check = 0
	unreachable = false
	clear_trail = false
	planned_for = Vector3.INF

func active() -> bool:
	return cursor<points.size()

func flat(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func cell(p: Vector3) -> Vector2i:
	return Vector2i((flat(p)/spacing).round())

func at(id: Vector2i) -> Vector3:
	return Vector3(id.x*spacing,0,id.y*spacing)

func layers(actor: CharacterBody3D) -> int:
	# Both buddy bodies use layer 8. Walls, boxes, machinery and traffic
	# remain real obstructions. A walking player is always on layer 8.
	return actor.collision_mask & ~8

func within_reach(g,p: int,a: Vector3,b: Vector3) -> bool:
	if a.distance_squared_to(b)>1.65*1.65: return false
	last_check -= 1
	if last_check>0 and last_a.distance_squared_to(a)<.014 and last_b.distance_squared_to(b)<.014:
		return open
	last_a = a
	last_b = b
	last_check = 14
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	open = true
	for y in [.31,.94]:
		var offset: Vector3 = Vector3.UP*y
		var ray := PhysicsRayQueryParameters3D.create(g.to_global(a+offset),g.to_global(b+offset),layers(g.players[p]))
		if not space.intersect_ray(ray).is_empty():
			open = false
			break
	return open

func half(shape: Shape3D) -> Vector3:
	if shape is BoxShape3D: return shape.size*.5
	if shape is CapsuleShape3D or shape is CylinderShape3D: return Vector3(shape.radius,shape.height*.5,shape.radius)
	if shape is SphereShape3D: return Vector3.ONE*shape.radius
	# Terrain is supplied by floor_at. Do not turn the whole map into a wall.
	if shape is ConvexPolygonShape3D:
		var ext := Vector3.ZERO
		for v in shape.points: ext = ext.max(v.abs())
		return ext
	return Vector3.ZERO

func occupy(g,local: Transform3D,s: Vector3):
	var pos := local.origin
	var basis := local.basis
	var size := basis.x.abs()*s.x+basis.y.abs()*s.y+basis.z.abs()*s.z
	var floor_y: float = g.floor_at(pos)
	if pos.y+size.y<floor_y+.105 or pos.y-size.y>floor_y+1.54: return
	var ext := flat(size)+Vector2.ONE*margin
	var low := Vector2i(((flat(pos)-ext)/spacing).ceil())
	var high := Vector2i(((flat(pos)+ext)/spacing).floor())
	var region := Rect2i(low,high-low+Vector2i.ONE).intersection(grid.region)
	if not region.has_area(): return
	# Preserve the space beside a diagonally parked vehicle or angled gate.
	if absf(basis.y.y)>.999 and absf(basis.x.z)>.015 and absf(basis.x.x)>.015:
		var inverse := local.affine_inverse()
		for z in range(region.position.y,region.end.y):
			for x in range(region.position.x,region.end.x):
				var id := Vector2i(x,z)
				var delta := (inverse*at(id)).abs()
				if delta.x<=s.x+margin and delta.z<=s.z+margin:
					grid.set_point_solid(id)
	else:
		grid.fill_solid_region(region,true)

func nearby(home: Vector2i) -> Vector2i:
	if grid.is_in_boundsv(home) and not grid.is_point_solid(home): return home
	var best := home
	var cost := 1e9
	for n in range(1,5):
		for axis in CARDINAL:
			for k in range(-n,n+1):
				var next: Vector2i = home+axis*n+Vector2i(axis.y,axis.x)*k
				if not grid.is_in_boundsv(next) or grid.is_point_solid(next): continue
				var d := next.distance_squared_to(home)
				if d<cost:
					cost = d
					best = next
		if best!=home: break
	return best

func plan(g,p: int,start: Vector3,dest: Vector3):
	searches += 1
	planned_for = dest
	spacing = .24
	margin = .46
	search(g,p,start,dest)
	if not active() and flat(dest-start).length_squared()<10.*10.:
		# Narrow doorways may fit the real 34 cm radius even if both
		# jambs touched the same coarse cell. Retry locally with a
		# smaller safety margin, keeping the collision body unchanged.
		spacing = .12
		margin = .36
		search(g,p,start,dest)

	if not active() and flat(dest-start).length_squared()>=10.*10.:
		# A wall can be longer than the local scan. Look as far as the
		# next corridor on a failed search, keeping the cell budget fixed.
		spacing = .24
		margin = .392
		search(g,p,start,dest,26.,17.)

func search(g,p: int,start: Vector3,dest: Vector3,reach:=RANGE,edge:=EDGE):
	var target := start.move_toward(dest,reach)
	var a := cell(start)
	var b := cell(target)
	# A long partition may have its only opening far to one side.
	# Spend the available cells per axis, keeping a hard limit on both.
	var extent := (a-b).abs()+Vector2i.ONE
	var room := Vector2i.ONE*MAX_CELLS-extent
	if room.x<0 or room.y<0: return
	var pad := (Vector2i.ONE*ceili(edge/spacing)).min(Vector2i(room.x>>1,room.y>>1))
	var first := a.min(b)-pad
	var last := a.max(b)+pad
	var limits: Rect2 = g.bounds.grow(-.36)
	first = first.max(Vector2i((limits.position/spacing).ceil()))
	last = last.min(Vector2i((limits.end/spacing).floor()))
	var rect := Rect2i(first,last-first+Vector2i.ONE)
	if not rect.has_area() or rect.size.x>MAX_CELLS or rect.size.y>MAX_CELLS: return
	grid.region = rect
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	if grid.is_dirty(): grid.update()
	else: grid.fill_solid_region(rect,false)
	var centre := (at(first)+at(last))*.5
	centre.y = (start.y+target.y)*.5+.82
	blocked.size = (at(last)-at(first)).abs()+Vector3(1.3,2.3+absf(start.y-target.y),1.3)
	query.shape = blocked
	query.collision_mask = layers(g.players[p])
	query.transform = g.global_transform*Transform3D(Basis.IDENTITY,centre)
	var from_world: Transform3D = g.global_transform.affine_inverse()
	for hit in g.get_world_3d().direct_space_state.intersect_shape(query,320):
		var body := hit.collider as CollisionObject3D
		if not body: continue
		var part := body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as CollisionShape3D
		if not part or not part.shape or part.has_meta("walkable"): continue
		var size := half(part.shape)
		if not size.is_zero_approx(): occupy(g,from_world*part.global_transform,size)
	a = nearby(a)
	b = nearby(b)
	if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b) or grid.is_point_solid(a) or grid.is_point_solid(b): return
	var route := grid.get_id_path(a,b)
	for i in range(1,route.size()):
		if i+1<route.size() and route[i]-route[i-1]==route[i+1]-route[i]: continue
		points.append(at(route[i]))

func next(g,p: int,pos: Vector3,wish: Vector3,dest: Vector3) -> Vector3:
	clear_trail = false
	if (active() or unreachable) and planned_for.distance_squared_to(dest)>3.5*3.5:
		clear()
		clear_trail = true
		return dest
	cooldown = maxi(0,cooldown-1)
	while active() and flat(points[cursor]-pos).length_squared()<spacing*spacing*.25:
		cursor += 1
	if not anchor.is_finite() or flat(pos-anchor).length_squared()>.0324:
		anchor = pos
		wait = 0
		unreachable = false
	else:
		wait += 1
	if wait>=PATIENCE and cooldown==0:
		points.clear()
		cursor = 0
		wait = 0
		cooldown = 24
		plan(g,p,pos,dest)
		clear_trail = active()
		unreachable = not active()
		if unreachable: cooldown = 60
	if active(): return points[cursor]
	return wish
