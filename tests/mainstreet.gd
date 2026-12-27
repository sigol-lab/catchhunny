extends "res://tests/click.gd"
## Inspect the live tree rather than the asset loader's reservations.
## No save files, placement or room identity leave this process.
const Collection = preload("res://village/collection.gd")
const Layout = preload("res://net/practice.gd")
const Roads = preload("res://village/addresses.gd")
const Library = "res://assets/village/catalog.json"
var found := {}
var nodes := 0
var count := 0
var biggest := 0
var expected := {}
var surfaces := 0
var witness := {}
var record := true
var visible_types := {}

func inspect(n: Node):
	var mesh: Mesh
	var batch: MultiMesh
	if n is MeshInstance3D:
		mesh = n.mesh
	elif n is MultiMeshInstance3D and n.multimesh:
		batch = n.multimesh
		mesh = batch.mesh
	if mesh and mesh.resource_name in Collection.source:
		var key := mesh.resource_name
		check(Collection.cache[key]==mesh,"shared mesh "+key)
		check(n.is_inside_tree() and n.global_transform.is_finite(),"finite pose "+key)
		var amount := batch.instance_count if batch else 1
		check(amount>0,"empty batch "+key)
		found[key] = found.get(key,0)+amount
		nodes += 1
		count += amount
		biggest = maxi(biggest,amount)
		if record and not witness.has(key):
			var world: Transform3D = n.global_transform*(batch.get_instance_transform(0) if batch else Transform3D.IDENTITY)
			witness[key] = [amount,world.origin.x,world.origin.y,world.origin.z]
		if batch and DisplayServer.get_name()!="headless":
			for i in amount:
				var pose := batch.get_instance_transform(i)
				check(pose.is_finite() and absf(pose.basis.determinant())>.00001,"invalid instance "+key)
	for child in n.get_children(): inspect(child)

func catalog():
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(Library))
	if not manifest is Dictionary:
		check(false,"missing catalogue")
		return
	check(manifest.count==manifest.models.size() and manifest.count>=201,"unique model count")
	var shapes := {}
	var groups := {}
	for row in manifest.models:
		var key: String = row.key
		check(not expected.has(key) and not shapes.has(row.shape),"duplicate shape or ID "+key)
		expected[key] = row
		shapes[row.shape] = true
		groups[row.group] = int(groups.get(row.group,0))+1
		var mesh := Collection.shape(row.group,key)
		check(mesh!=null,"pack "+key)
		if not mesh: continue
		check(mesh.get_surface_count()==1 and mesh.surface_get_material(0)==Collection.material(),"single draw surface "+key)
		check(mesh.surface_get_array_len(0)==row.vertices and mesh.surface_get_array_index_len(0)==3*row.triangles,"size "+key)
		var box := mesh.get_aabb()
		var extent := Vector3(row.extent[0],row.extent[1],row.extent[2])
		check(box.size.is_finite() and (box.size-extent).length()<.004 and box.size.length()<28.,"bounds "+key)
		check(found.has(key) and int(found.get(key,0))>0,"unmounted "+key)
		if row.group not in ["commons","avenue","fair"]:
			check(visible_types.has(key),"missing from regular village "+key)
		surfaces += mesh.get_surface_count()
	var in_town := 0
	for key in Collection.cache:
		if Collection.source[key] not in ["moving","homestead"]: in_town += 1
	check(in_town==expected.size(),"no orphan village models")
	check(groups.size()==12,"all asset groups")
	print("Model groups ",groups)
	print("World and palette ",found.size(),"/",expected.size()," regular world ",visible_types.size()," types max batch ",biggest)
	print("Counts ",JSON.stringify(found))
	if DisplayServer.get_name()!="headless": print("Witness ",JSON.stringify(witness))

func check_weather():
	const Terrain = preload("res://village/surfaces.gd")
	const Floors = preload("res://village/paving.gd")
	var cal = g.calendar
	var then: float = cal.seconds
	var shower := -1.0
	for slot in range(310,371):
		var t := 480.*slot+52.
		if fmod(t,2400.)>1630.: continue
		cal.restore(t)
		if cal.weather()==cal.RAIN:
			shower = t
			break
	check(shower>0,"spring rain sample")
	check(Terrain.finishes.has(3) and Terrain.finishes.has(6),"road and walkways")
	var mats := Collection.dyes.values()
	mats.append(Collection.material())
	check(mats.size()>2 and Floors.shared!=null,"facilities, streets and traffic")
	for sample in [[30.,0.,0.,0.],[510.,0.,1.,0.],[shower,1.,0.,0.],[1880.,0.,0.,1.],[30.,0.,0.,0.]]:
		cal.restore(sample[0])
		cal.light(g)
		var desc := " at "+str(sample[0])
		check(Collection.wet==sample[1] and Collection.snow==sample[2] and Collection.night==sample[3],"weather"+desc)
		check(Floors.wet==sample[1] and Floors.shared.get_shader_parameter("wet")==sample[1],"forecourt"+desc)
		for m in mats+Terrain.finishes.values():
			check(m.get_shader_parameter("wet")==sample[1] and m.get_shader_parameter("snow")==sample[2],"surfaces"+desc)
		for m in mats:
			check(m.get_shader_parameter("night")==sample[3],"light cycle"+desc)
	cal.restore(then)
	cal.light(g)
	print("Changing weather on ",mats.size()," shared finishes and ",Terrain.finishes.size()," terrain shaders")

func start():
	set_meta("practice_job",41)
	set_meta("practice_layout",Layout.FREE)
	root.add_child(g)
	for i in 7: await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	check(g.solo and g.book.memory_only and not g.link.active and not g.cloud,"isolated")
	var scene = g.street()
	var art = scene.art
	check(art.collection.enabled and not art.collection.skipped,"no missing assets")
	check(art.collection.groups.is_empty(),"no unflushed batches")
	# Traffic is instantiated on demand. Visit each route at its current
	# physical location and let the regular visibility manager populate it.
	var player: Node3D = g.players[g.my]
	var start_pose := player.transform
	var sim = scene.traffic
	for i in [0,3,1,2,4,6]:
		var p: Vector2 = sim.centre[i]
		player.position = Vector3(p.x,0,p.y)
		sim.draw(scene,DT)
		check(sim.visuals[i]!=null,"civilian on route "+str(i))
		if sim.visuals[i]:
			var car: Dictionary = sim.visuals[i]
			var key: String = sim.Models.COACHES[sim.Models.style(i)]
			var body: MeshInstance3D = car.cabin.get_node_or_null("Village_"+key)
			check(body!=null and body.material_override.get_shader_parameter("coach"),"livery "+key)
			check(car.spokes.size()==4 and car.lights.size()==4,"civilian moving parts "+key)
	player.transform = start_pose
	sim.draw(scene,DT)
	inspect(scene)
	visible_types = found.duplicate()
	var placements := count
	check(art.FEATURES.size()==96,"complete town catalogue")
	check(Roads.LOTS.size()==Roads.M.SITES.size()+5 and Roads.LOTS.has(40) and Roads.LOTS.has(42),"contracts and both training sites")
	check(art.paving.areas==[Roads.LOTS.size(),1,0,art.Fuel.PUMPS.size()],"cover all entrances, dealer and pumps")
	var flooring: MeshInstance3D = scene.land.get_node("Forecourt")
	check(flooring.mesh.surface_get_array_len(0)==6*art.paving.strips,"shared paving vertices")
	check(art.belt.depot.has_node("Forecourt"),"movable depot markings")
	var expected_nodes := nodes
	var counts := found.duplicate()
	var shelf: Node3D = art.belt.shelves
	for key0 in art.belt.SHELF_KEYS:
		var item = shelf.get_node_or_null("Village_"+key0)
		check(item!=null and item.mesh.get_aabb().size.y<.597,"shelf fit "+key0)
	var w = scene.avenue.spinning[&"fixed"]
	var spin0: Array = []
	for entry in w:
		if entry[1]==84:
			spin0 = entry
			break
	check(not spin0.is_empty(),"windmill")
	if spin0:
		var blades: Node3D = spin0[0]
		check(blades.get_node_or_null("Village_wind_sails")!=null,"working sails attached")
		var old := blades.transform
		g.elapsed += .44
		scene.avenue.spin_now(.44)
		check(not old.basis.is_equal_approx(blades.basis),"windmill rotation")
		check(blades.position==old.origin,"rotation pivot stays on spindle")
	var tested := {}
	for rig in w:
		var kind: int = rig[1]
		if tested.has(kind): continue
		tested[kind] = true
		var hub: Node3D = rig[0]
		check(hub.get_node_or_null("Village_"+str(art.HINGES[kind][2]))!=null,"moving part "+str(kind))
		if kind!=-1: continue
		check(rig[3].size()==12,"twelve gondolas")
		for step in 81:
			g.elapsed += .59
			scene.avenue.spin_now(.59)
			for cabin in rig[3]:
				check(cabin.global_basis.y.dot(Vector3.UP)>.999998,"upright gondola")
				check(cabin.global_position.y>1.945 and cabin.global_position.y<13.475,"wheel clearance")
				check(absf(hub.global_position.distance_to(cabin.global_position)-5.76)<.001,"axle distance")
	for k in art.HINGES: check(tested.has(k),"missing rotor "+str(k))
	for i in 2:
		var preview := Node3D.new()
		scene.add_child(preview)
		for k in art.FEATURES:
			var pos := Transform3D(Basis(Vector3.UP,i*.63),Vector3(k,0,294))
			check(art.improved_landmark(k,pos,preview,2+i),"palette preview "+str(k))
		art.collection.flush()
		check(preview.get_child_count()>=art.FEATURES.size(),"full garden preview")
		for item in preview.get_children():
			check(item is GeometryInstance3D and not item is CollisionObject3D,"no new colliders")
		if not i: inspect(preview)
		preview.free()
	catalog()
	check_weather()
	check(counts.size()>=170 and not art.collection.skipped,"palette integrity")
	for id in Roads.LOTS:
		var door: Node3D = art.belt.fronts[id]
		art.belt.interior(id,true)
		check(not door.visible,"remove closed site "+str(id))
		art.belt.interior(id,false)
		check(door.visible,"restore site "+str(id))
	var datum: Vector3 = scene.datum
	scene.rebase(Vector3(335.,0,-437.))
	check(scene.scenery.position==Vector3(-335.,0,437.),"origin shift")
	scene.rebase(datum)
	found.clear()
	nodes = 0
	count = 0
	record = false
	inspect(scene)
	check(found==counts and count==placements and nodes==expected_nodes,"stable tree after unloads and rebase")
	if not errors:
		print("PASS world ",found.size(),", with editor ",expected.size()," models, ",count," placements, ",nodes," render nodes, ",Roads.LOTS.size()," gate cycles, 96 facilities, 972 suspended poses, origin rebase")
	g.close_game()
