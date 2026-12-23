extends "res://tests/convoy.gd"
## Structural and real physics checks. Every road sample must lie on land or
## a bridge, with clearance for two riders and a four-metre wide chassis.
const B = preload("res://village/backroads.gd")
const L = preload("res://village/layout.gd")
const Fuel = preload("res://village/fuel.gd")
var errors := 0
var samples := 0
var max_height := 0.
var max_grade := 0.
var max_reserve := 0.
var steep := Vector2.ZERO
var pickup

func check(ok: bool,why: String):
	if not ok:
		if errors<28:
			print("FAIL ",why)
		errors += 1

func run():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/highlands_%d.json"%OS.get_process_id()
	g.online = true
	g.started = true
	g.configure_work(41,false)
	g.physics_pause(false)
	s = g.site
	pickup = s.rigs[2]
	await physics_frame
	check(g.bounds==Rect2(-B.EXTENT,B.EXTENT*2) and B.EXTENT*2==Vector2(4560,3000),"doubled physical bounds")
	check(B.crossed.size()==8 and B.roads.size()==19 and B.lengths[0]>14000.,"roads and links")
	var world = g.get_world_3d().direct_space_state
	var space := PhysicsShapeQueryParameters3D.new()
	space.collision_mask = 1
	space.exclude = [g.heightfield.get_rid()]
	var box := BoxShape3D.new()
	space.shape = box
	var worst := 0.0
	for i in B.roads.size():
		var path: PackedVector2Array = B.roads[i]
		for j in range(1,path.size()):
			var a := path[j-1]
			var b := path[j]
			var p := (a+b)*.5
			var level := B.elevation(p)
			var dir := a.direction_to(b)
			var angle := atan2(dir.x,dir.y)
			var h := B.elevation(a)
			var end := B.elevation(b)
			var slope := absf(end-h)/a.distance_to(b)
			check(R.Coast.contains(p),"road at sea %d %s"%[i,p])
			check(B.gravel(p)>.82 or B.inner(p),"track missing %s"%p)
			var low := minf(level,minf(h,end))
			var rise := maxf(level,maxf(h,end))-low
			box.size = Vector3(4.01,2.43+rise,a.distance_to(b)+.03)
			space.transform = Transform3D(Basis(Vector3.UP,angle),Vector3(p.x,low+.231+box.size.y*.5,p.y))
			var collision: Array = world.intersect_shape(space,1)
			if collision:
				var hit: Dictionary = collision[0]
				check(false,"road %d seg %d at %s hits %s shape %d"%[i,j,p,hit.collider.name,hit.shape])
			if level>.1:
				var from := Vector3(p.x,level+2.1,p.y)
				var trace := PhysicsRayQueryParameters3D.create(from,from-Vector3.UP*4.2,1)
				var contact: Dictionary = world.intersect_ray(trace)
				var gap := absf(contact.position.y-level) if contact else 4.
				if gap>worst:
					worst = gap
				check(gap<.013,"physical surface %s %s mismatch %.4f"%[p,level,gap])
			if slope>max_grade:
				max_grade = slope
				steep = p
			max_height = maxf(max_height,level)
			samples += 1
		var start: Vector2 = path[0]
		check(s.path.nodes.has(start) and s.path.nodes.has(path[-1]),"road graph "+str(i))
		var id: int = s.path.nodes[start]
		var base: int = s.path.nodes[Vector2(-195,-12)]
		check(s.path.streets.get_point_path(id,base).size()>1,"road link "+str(i))
	print("Road samples ",samples," physical error ",worst," high ",max_height," grade ",max_grade," steep ",steep)
	check(max_grade<.31 and max_height>20,"varied drive")
	for i in B.STOPS.size():
		var stop: Array = B.STOPS[i]
		var dest: Vector2 = stop[1]
		var route: PackedVector2Array = s.path.trace(Vector2(-20,-12),dest)
		check(route.size()>3 and route[-1].is_equal_approx(dest),"out and back "+stop[0])
		var crossing := false
		for link in B.crossed:
			if route.has(link[0]):
				crossing = true
		check(crossing,"directions use a bridge "+stop[0])
		check(R.Coast.stop_name(dest)==stop[0],"caption "+stop[0])
	for road in B.roads:
		for j in range(0,road.size(),13):
			var q := Fuel.nearest(g,road[j])
			max_reserve = maxf(q.metres,max_reserve)
			check(q.metres<2500.0 and q.goal<=26.95,"reserve "+str(road[j]))
	print("Worst service route ",max_reserve," m")
	await crest()
	await landscape()
	g.online = false
	g.started = false
	g.free()
	await process_frame
	if not errors:
		print("PASS 8 bridges, 19 roads, %d clearance & grade samples, 9 lookouts, hill exit, passenger, pose, slope, fuel & village design"%samples)
	else:
		print("FAIL highlands ",errors)
	quit(mini(1,errors))

func crest():
	var road := B.ground_pose(steep,1.080)
	pickup.transform = road
	pickup.target_pose = road
	pickup.force_update_transform()
	pickup.pilot = 0
	pickup.rider = 1
	s.reseat()
	g.animate(DT)
	await physics_frame
	for i in 2:
		check(g.players[i].position.distance_to(pickup.seat_frame(i).origin)<.01,"on slope seat "+str(i))
	var packet := PackedFloat32Array()
	pickup.pack(packet)
	check(packet.size()==14,"packet shape")
	pickup.position = Vector3.ZERO
	pickup.unpack(packet,0,true)
	check(pickup.position.distance_to(road.origin)<.003 and pickup.basis.z.dot(road.basis.z)>.998,"peer tilt")
	check(absf(pickup.basis.determinant()-1.)<.001,"proper rotation")
	for i in [1,0]:
		g.decide(i,"ride")
		check(not g.seat[i],"hill exit "+str(i))
	for frame in 45:
		g.tick(DT)
		await physics_frame
	for i in 2:
		var p: Vector3 = g.players[i].position
		check(absf(p.y-g.floor_at(p))<.13,"boots at ground "+str(i)+" "+str(p))
	var before: Vector3 = g.players[0].position
	g.decide(0,"jump")
	for frame in 10:
		g.tick(DT)
		await physics_frame
	check(g.players[0].position.y>before.y+.31,"jump on mountain")

func landscape():
	var p := Vector2(-599.,-964.)
	var a := [1,0,roundi(p.x*4),roundi(p.y*4),0,0,1,1]
	check(L.inside(a) and L.pose(a).origin.y==B.elevation(p),"regional placement")
	a[L.X] = -614*4
	check(not g.village.index.problem(a,s).is_empty(),"keep route open")
	a[L.X] = -614*4
	a[L.Z] = -762*4
	check(not g.village.index.problem(a,s).is_empty(),"keep bridge open")
	# Preserve quarter-metre coordinates, rotation and custom tint after
	# crossing the old western map limit, including a full JSON round trip.
	var lamp := [1,0,-7339,-2178,7,2,1,1]
	var warning := g.village.index.problem(lamp,s)
	check(warning.is_empty(),"country lamp "+warning)
	var tile: Dictionary = {"last":1,"rev":1,"night":false,"rows":[lamp]}
	var snapshot := L.clean(JSON.parse_string(JSON.stringify(tile)))
	check(snapshot==tile and L.pose(lamp).origin.y>0.,"far facility save "+str(L.pose(lamp).origin))
	for col in [-1950,-1820,-975,1189,1830]:
		var row := [1,0,col*4,-1010*4,0,0,1,1]
		check(L.pose(row).is_finite(),"far pose "+str(col))
