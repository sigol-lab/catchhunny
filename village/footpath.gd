extends RefCounted
## Only the walk between a doorstep and the road graph. Index the actual
## building and decoration collision boxes, never the visual flower meshes.
## All geometry uses permanent town coordinates, before the active lot shift.
const TILE := 16.
const CELL := .64
const MARGIN := .7
const CORE := Rect2(-209,-204,418,402)
var cells := {}
var built := false

func reset():
	built = false
	cells.clear()

func include_body(body: StaticBody3D,offset:=Vector2.ZERO):
	for c in body.get_children():
		if not c is CollisionShape3D or c.disabled or not c.shape is BoxShape3D: continue
		var size: Vector3 = c.shape.size
		var h: Vector3 = .5*(c.basis.x.abs()*size.x+c.basis.y.abs()*size.y+c.basis.z.abs()*size.z)
		if c.position.y+h.y<.085 or c.position.y-h.y>1.56: continue
		var center := Vector2(c.position.x,c.position.z)+offset
		var half := Vector2(h.x,h.z)
		var box := Rect2(center-half,2.*half)
		if not box.intersects(CORE): continue
		var lo := Vector2i((box.position/TILE).floor())
		var hi := Vector2i((box.end/TILE).floor())
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var key := Vector2i(x,z)
				if not cells.has(key): cells[key] = []
				cells[key].append(box)

func nearby(area: Rect2) -> Array:
	var lo := Vector2i((area.position/TILE).floor())
	var hi := Vector2i((area.end/TILE).floor())
	var blocks := []
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			for box in cells.get(Vector2i(x,z),[]):
				if area.intersects(box) and not blocks.has(box): blocks.append(box)
	return blocks

static func clear(a: Vector2,b: Vector2,blocks: Array,radius: float) -> bool:
	# Segment against a rectangle, using the axes and the segment normal.
	var v := (b-a)*.5
	var mid := a+v
	var span := v.abs()
	for box: Rect2 in blocks:
		var d := mid-box.get_center()
		var h := box.size*.5+Vector2.ONE*radius
		if absf(d.x)>span.x+h.x or absf(d.y)>span.y+h.y: continue
		if absf(d.cross(v))<=span.x*h.y+span.y*h.x: return false
	return true

# At shop doors a player may stand in a gap narrower than the safe routing
# margin. Only bridge that gap along a segment clear for the actual capsule.
static func edge_cell(grid: AStarGrid2D,cell: Vector2i,p: Vector2,blocks: Array) -> Vector2i:
	if not grid.is_point_solid(cell): return cell
	var nearest := INF
	var result := cell
	for r in range(1,7):
		for x in range(-r,r+1):
			for z in range(-r,r+1):
				if maxi(absi(x),absi(z))!=r: continue
				var q := cell+Vector2i(x,z)
				if grid.is_point_solid(q): continue
				var center := grid.get_point_position(q)
				var dist := center.distance_squared_to(p)
				if dist<nearest and clear(p,center,blocks,.31):
					result = q
					nearest = dist
		if result!=cell: break
	return result

# Parked rigs are not part of the static index. Read their current footprint
# only on a new walking route. Never divert a player away from their own goal.
static func parked(s,area: Rect2,goal: Vector2) -> Array:
	var obstacles := []
	var within := area.grow(7.)
	for r in s.rigs:
		if not r.available or not r.visible or absf(r.speed)>.4: continue
		var center: Vector2 = s.map_point(r.position)
		if not within.has_point(center): continue
		var size: Vector3 = r.basis.x.abs()*r.spec[0]+r.basis.z.abs()*r.spec[1]
		var width := Vector2(size.x,size.z)
		var rect := Rect2(center-width*.5,width)
		if rect.intersects(area) and not rect.grow(.34).has_point(goal): obstacles.append(rect)
	return obstacles

func approach(s,path: PackedVector2Array) -> PackedVector2Array:
	if path.size()<2: return path
	var a := path[0]
	var b := path[1]
	if not CORE.has_point(a) or a.distance_squared_to(b)>76.*76.: return path
	if not built:
		include_body(s.ground)
		for node in s.art.belt.depot.get_children():
			if node is StaticBody3D: include_body(node,s.art.belt.depot_at)
		for node in s.avenue.blocks.values(): include_body(node)
		built = true
	var around := Rect2(a,b-a).abs()
	var scan := around.grow(12.)
	var vehicles := parked(s,scan,path[-1])
	if clear(a,b,nearby(around.grow(.72)),.57) and clear(a,b,vehicles,.57): return path
	var blocks := nearby(scan)+vehicles
	var grid := AStarGrid2D.new()
	var finish := Vector2i(((b-a)/CELL).round())
	grid.region = Rect2i(Vector2i.ZERO,finish).abs().grow(17)
	grid.cell_size = Vector2.ONE*CELL
	grid.offset = a
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for box: Rect2 in blocks:
		var rect := box.grow(MARGIN)
		var lo := Vector2i(((rect.position-a)/CELL).ceil())
		var hi := Vector2i(((rect.end-a)/CELL).floor())
		var index := Rect2i(lo,hi-lo+Vector2i.ONE).intersection(grid.region)
		if index.has_area(): grid.fill_solid_region(index,true)
	var start := edge_cell(grid,Vector2i.ZERO,a,blocks)
	finish = edge_cell(grid,finish,b,blocks)
	if grid.is_point_solid(start) or grid.is_point_solid(finish): return path
	var via := grid.get_point_path(start,finish)
	if via.is_empty(): return path
	if start!=Vector2i.ZERO: via.insert(0,a)
	if via[-1].distance_to(b)>.48: via.append(b)
	else: via[-1] = b
	var smooth := PackedVector2Array([a])
	var previous := 0
	while previous<via.size()-1:
		var next := via.size()-1
		while next>previous+1 and not clear(via[previous],via[next],blocks,.62):
			next -= 1
		smooth.append(via[next])
		previous = next
	for i in range(2,path.size()): smooth.append(path[i])
	return smooth
