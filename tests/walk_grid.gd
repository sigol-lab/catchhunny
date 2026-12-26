extends RefCounted

# Build a test-only walking grid from solid geometry. Used by control replays.
var grid := AStarGrid2D.new()
const STEP := 0.20
var static_mask := []
var max_floor := 0.0

func at(p: Vector3) -> Vector2i:
	return Vector2i((Vector2(p.x,p.z)/STEP).round())

func world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x*STEP,0,cell.y*STEP)

func open(cell: Vector2i) -> bool:
	return grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)

func closest(cell: Vector2i) -> Vector2i:
	if open(cell):
		return cell
	for r in range(1,12):
		for k in range(-r,r+1):
			for s in [-1,1]:
				for d in [Vector2i(k,r*s),Vector2i(r*s,k)]:
					if open(cell+d):
						return cell+d
	return cell

func path(start: Vector3, dest: Vector3) -> Array:
	var a := closest(at(start))
	var b := closest(at(dest))
	var route := grid.get_id_path(a,b)
	var result := []
	for i in range(1,route.size()):
		if i+1<route.size() and route[i]-route[i-1]==route[i+1]-route[i]:
			continue
		result.append(world(route[i]))
	return result

func block(body: CollisionObject3D, padding: float) -> void:
	for shape in body.get_children():
		if not shape is CollisionShape3D or shape.has_meta("walkable"):
			continue
		var v: Vector3
		if shape.shape is BoxShape3D and absf(shape.global_basis.x.x)>0.999:
			v = shape.shape.size*0.5
		else:
			var aabb: AABB = shape.global_transform*shape.shape.get_debug_mesh().get_aabb()
			v = aabb.size*0.5
		var pos: Vector3 = shape.global_position
		if pos.y+v.y<0.1 or pos.y-v.y>1.52+max_floor:
			continue
		var ext := v+Vector3(padding,0,padding)
		var low := Vector2i((Vector2(pos.x-ext.x,pos.z-ext.z)/STEP).ceil())
		var high := Vector2i((Vector2(pos.x+ext.x,pos.z+ext.z)/STEP).floor())
		var blocked := Rect2i(low,high-low+Vector2i.ONE).intersection(grid.region)
		if blocked.has_area(): grid.fill_solid_region(blocked,true)

func init(g, margin := 0.39):
	max_floor = 1.56 if g.moving_job() and g.route.hill else 0.0
	# A live street-backed contract still has the entire island as g.bounds.
	# Only allocate A* cells for this worksite.
	var bounds: Rect2 = g.bounds
	if g.street_plot:
		var spec: Array = preload("res://village/addresses.gd").LOTS[g.job]
		bounds = Rect2(-spec[0],-spec[1],2*spec[0],spec[1]+spec[2])
	var start := Vector2i((bounds.position/STEP).ceil())
	grid.region = Rect2i(start,Vector2i(bounds.size/STEP)+Vector2i.ONE)
	grid.cell_size = Vector2.ONE*STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	block(g.site.ground if g.site else g.route.ground,margin)
	block(g.truck,margin)
	if g.job==5:
		block(g.receptacles,margin)
	if g.job==9:
		for body in g.inn.edges+g.inn.panel_bodies:
			if body.collision_layer!=0:
				block(body,margin)
