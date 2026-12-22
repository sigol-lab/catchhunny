extends SceneTree
## Sweep a truck-sized rectangular volume through the built scene, including
## all navigable sections of the two axes and the final turn into every bay.
const Session = preload("res://net/session.gd")
const D = preload("res://tests/drive_steps.gd")
const R = D.R
var g := Session.new()
var errors := 0
var lanes := 0
var span := 0.0
var paths := 0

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
	var size := (a-b).abs()
	var horizontal := size.x>size.y
	shape.size = Vector3(size.x if horizontal else width,2.48,width if horizontal else size.y)
	q.shape = shape
	q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY,Vector3(p.x,1.31,p.y))
	for hit in g.get_world_3d().direct_space_state.intersect_shape(q,12):
		var body = hit.collider
		var i: int = body.shape_find_owner(hit.shape)
		var obstacle = body.shape_owner_get_owner(i)
		check(false,"obstruction %s to %s around %s on %s"%[a,b,obstacle.global_position,body])
	lanes += 1
	span += a.distance_to(b)

func examine(s):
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
				check(is_equal_approx(a.x,b.x) or is_equal_approx(a.y,b.y),"short cut at %s %s %s"%[id,a,b])
				if minf(a.x,b.x)<54 and maxf(a.x,b.x)>70:
					check(roundi(a.y) in R.CROSSINGS and roundi(a.y)==roundi(b.y),"outside bridge "+str(id))
			check(s.path.streets.get_point_count()==s.path.nodes.size(),"temporary vertex")
			paths += 1
	for z in R.CROSSINGS:
		var path: PackedVector2Array = s.path.trace(Vector2(50,z),Vector2(74,z))
		check(path.size()==2,"lost bridge %s"%z)
	var detour: PackedVector2Array = s.path.trace(Vector2(51,47),Vector2(74,47))
	check(detour.size()>=4,"river shortcut")
	check(paths==96 and lanes>=150,"route count")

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
	if errors==0 and paths==96:
		print("PASS drivable clearance over %.1f km (%d sections), all 7 bridges, %d routes from both possible warehouse sites"%[span/1000.0,lanes,paths])
	else:
		print("FAILED ",errors)
	quit(int(errors!=0 or paths!=96))
