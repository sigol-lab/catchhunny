extends SceneTree
## Sweep a truck-sized rectangular volume through the built scene, including
## all navigable sections of the two axes and the final turn into every bay.
const Session = preload("res://net/session.gd")
const D = preload("res://tests/drive_steps.gd")
const R = D.R
const B = R.Coast.Country
var g := Session.new()
var errors := 0
var lanes := 0
var span := 0.0
var paths := 0
var expected_routes := (48+R.M.NEW_TRADES.size())*2

# In town every access runs along the grid. The coast and the island use
# spline roads. Even a diagonal must stay over a real segment for the
# entire turn; endpoints alone would allow a shortcut across the bay.
func aligned(graph,a: Vector2,b: Vector2) -> bool:
	if is_equal_approx(a.x,b.x) or is_equal_approx(a.y,b.y):
		return not R.Coast.Islet.CHANNEL.grow(-1.5).has_point(Geometry2D.get_closest_point_to_segment(R.Coast.Islet.CHANNEL.get_center(),a,b))
	var samples := maxi(1,ceili(a.distance_to(b)/.77))
	for n in samples+1:
		var q := a.lerp(b,float(n)/samples)
		var lane: Array = graph.anchor(q)
		if lane.is_empty() or q.distance_to(lane[2])>.73: return false
	return true

func _initialize():
	call_deferred("run")

func check(condition: bool,note: String):
	if not condition:
		errors += 1
		if errors<19:
			print("FAIL ",note)

func strip(a: Vector2,b: Vector2,width:=3.64):
	var shape := BoxShape3D.new()
	var q := PhysicsShapeQueryParameters3D.new()
	var p := a.lerp(b,0.5)
	# A segment may climb a hillside. Test the whole swept height range
	# and omit only the road surface that the vehicle itself rides on.
	var mid := B.elevation(p)
	var low := minf(mid,minf(B.elevation(a),B.elevation(b)))
	var high := maxf(mid,maxf(B.elevation(a),B.elevation(b)))
	shape.size = Vector3(width,2.48+high-low,a.distance_to(b))
	q.exclude = [g.heightfield.get_rid()]
	q.shape = shape
	q.collision_mask = 1
	q.transform = Transform3D(Basis(Vector3.UP,atan2(b.x-a.x,b.y-a.y)),Vector3(p.x,1.31+(low+high)*.5,p.y))
	for hit in g.get_world_3d().direct_space_state.intersect_shape(q,12):
		var body = hit.collider
		var i: int = body.shape_find_owner(hit.shape)
		var obstacle = body.shape_owner_get_owner(i)
		check(false,"obstruction %s to %s around %s on %s"%[a,b,obstacle.global_position,body])
	lanes += 1
	span += a.distance_to(b)

# Compare actual generated road and soil triangles, including through paths.
# Coplanar neighbours may share an edge, never a patch of ground.
const Surface = preload("res://village/surfaces.gd")

func city_faces(s,mode: int) -> Array:
	var node: MeshInstance3D = s.land.get_node("Terrain"+str(mode))
	var verts: PackedVector3Array = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var faces := []
	for i in range(0,verts.size(),3):
		if not is_equal_approx(verts[i].y,Surface.GRADE):
			continue
		var tri := PackedVector2Array()
		for j in 3:
			var v := verts[i+j]
			tri.append(Vector2(v.x,v.z))
		faces.append([Rect2(tri[0],Vector2.ZERO).expand(tri[1]).expand(tri[2]),tri])
	return faces

func covered(faces: Array,p: Vector2) -> bool:
	for f in faces:
		if Geometry2D.point_is_inside_triangle(p,f[1][0],f[1][1],f[1][2]):
			return true
	return false

func pavement(s):
	var lanes_mesh := city_faces(s,Surface.LANE)
	var soil := city_faces(s,Surface.SHOULDER)
	check(lanes_mesh.size()>100 and soil.size()>100,"city mesh missing")
	for lane in lanes_mesh:
		for dirt in soil:
			if lane[0].intersects(dirt[0]):
				check(Geometry2D.intersect_polygons(lane[1],dirt[1]).is_empty(),"soil on street "+str(dirt[1]))
	for p in [Vector2(11,-14),Vector2(-22,5.621),Vector2(22,83),Vector2(134,-10),Vector2(134,-104),Vector2(134,88)]:
		check(covered(lanes_mesh,p) and not covered(soil,p),"continuous asphalt at "+str(p))
	for p in [Vector2(11,-20),Vector2(-27,5.621),Vector2(22,79),Vector2(134,-6),Vector2(134,-18)]:
		check(covered(soil,p),"retained path at "+str(p))
	print("City surfaces ",lanes_mesh.size()," asphalt and ",soil.size()," soil triangles")

func examine(s):
	pavement(s)
	for side in [-1,1]:
		for depot in [R.OFFICE,R.ANNEX]:
			var p: Vector2 = depot+Vector2(side*4.891,-1.607)
			strip(p,Vector2(p.x,-12 if depot==R.OFFICE else 168))
	for lane in s.path.links:
		strip(lane[2],lane[3])
	for id in R.LOTS:
		var road := R.road(id)
		var porch := R.gate(id)+Vector2.DOWN*R.BAY
		for side in [-1,1]:
			var offset := Vector2(side*4.621,0)
			strip(road+offset,porch+offset+Vector2.UP*5)
		for start in [R.OFFICE,R.ANNEX]:
			var path: PackedVector2Array = s.path.trace(start,porch,road)
			check(path.size()>=3 and path[0]==start and path[-1]==porch,"target %d"%id)
			for i in range(1,path.size()):
				var a := path[i-1]
				var b := path[i]
				check(aligned(s.path,a,b),"short cut at %s %s %s"%[id,a,b])
				if minf(a.x,b.x)<54 and maxf(a.x,b.x)>70:
					check(roundi(a.y) in R.CROSSINGS and roundi(a.y)==roundi(b.y),"outside bridge "+str(id))
			check(s.path.streets.get_point_count()==s.path.nodes.size(),"temporary vertex")
			paths += 1
	for z in R.CROSSINGS+R.Coast.WATER_GATES:
		var path: PackedVector2Array = s.path.trace(Vector2(50,z),Vector2(74,z))
		check(path.size()==2,"lost bridge %s"%z)
	var detour: PackedVector2Array = s.path.trace(Vector2(51,47),Vector2(74,47))
	check(detour.size()>=4,"river shortcut")
	check(paths==expected_routes and lanes>=150,"route count")

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.started = true
	g.online = true
	g.book.path = "res://.tests/streets_%s.json"%OS.get_process_id()
	g.configure_work(41,false)
	await physics_frame
	examine(g.site)
	g.started = false
	g.online = false
	g.free()
	await process_frame
	if errors==0 and paths==expected_routes:
		print("PASS drivable clearance over %.1f km (%d sections), river crossings, outer bridges and the island causeway, %d routes from both possible warehouse sites"%[span/1000.0,lanes,paths])
	else:
		print("FAILED ",errors)
	quit(int(errors!=0 or paths!=expected_routes))
