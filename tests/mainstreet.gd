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
	check(manifest.count==manifest.models.size() and manifest.count>=210,"unique model count")
	var shapes := {}
	var panes := 0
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
		var expected_mat := Collection.shelter() if Collection.tall(row.group,key) else Collection.material()
		check(mesh.get_surface_count()==1 and mesh.surface_get_material(0)==expected_mat,"single draw surface "+key)
		check(mesh.surface_get_array_len(0)==row.vertices and mesh.surface_get_array_index_len(0)==3*row.triangles,"size "+key)
		if row.group=="houses" or key=="wind_house":
			var data := mesh.surface_get_arrays(0)
			var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
			var room: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
			check(uv.size()==room.size(),"room UV count "+key)
			var points := 0
			for i in mini(uv.size(),room.size()):
				if uv[i].x<15.5 or uv[i].x>19.5: continue
				check(room[i].is_finite() and room[i].x>.009 and room[i].x<.991 and room[i].y>.009 and room[i].y<.991,"room UV "+key)
				points += 1
			check(points>=16 and points%4==0,"rectangular window panes "+key)
			panes += points/4
		var box := mesh.get_aabb()
		var extent := Vector3(row.extent[0],row.extent[1],row.extent[2])
		check(box.size.is_finite() and (box.size-extent).length()<.004 and box.size.length()<28.,"bounds "+key)
		check(found.has(key) and int(found.get(key,0))>0,"unmounted "+key)
		if row.group not in ["commons","avenue","fair"]:
			check(visible_types.has(key),"missing from regular village "+key)
		surfaces += mesh.get_surface_count()
	# Clothes, commuters and furniture share the cache but own their own
	# catalogues. Check the exact owner and identity of every cached shape.
	var owners := {}
	for key in expected: owners[key] = expected[key].group
	for pack in ["moving","homestead","outfits","neighbours","living"]:
		var directory = JSON.parse_string(FileAccess.get_file_as_string("res://assets/"+pack+"/catalog.json"))
		check(directory is Dictionary and directory.count==directory.models.size(),"valid "+pack+" catalogue")
		for row in directory.models:
			check(row.group==pack and not owners.has(row.key),"unambiguous model "+row.key)
			owners[row.key] = pack
	var in_town := 0
	for key in Collection.cache:
		check(owners.has(key) and Collection.source[key]==owners[key],"unlisted or misplaced model "+key)
		if expected.has(key): in_town += 1
	check(in_town==expected.size(),"every village entry loaded")
	print("Catalogues ",in_town," village models, ",Collection.cache.size()-in_town," separate assets loaded, ",owners.size()," distinct names")
	check(groups.size()==12,"all asset groups")
	check(panes>=322,"missing window or roof lights")
	print("Model groups ",groups," with ",panes," pane quads")
	print("World and palette ",found.size(),"/",expected.size()," regular world ",visible_types.size()," types max batch ",biggest)
	print("Counts ",JSON.stringify(found))
	if DisplayServer.get_name()!="headless": print("Witness ",JSON.stringify(witness))

func check_maps():
	const Maps = preload("res://village/surface_maps.gd")
	const Terrain = preload("res://village/surfaces.gd")
	const Floors = preload("res://village/paving.gd")
	var finish := Collection.material()
	var high := Collection.shelter()
	check(high!=finish and high.shader!=finish.shader,"opaque and sightline effects separate")
	for item in [["trees","mandarin"],["houses","honeysuckle"],["garden","trailing_ivy"]]:
		check(Collection.shape(item[0],item[1]).surface_get_material(0)==high,"foreground occluder "+item[1])
	check(Collection.shape("public","park_bench").surface_get_material(0)==finish,"low furniture remains opaque")
	check(Collection.dyed("abcde1",true).shader==high.shader and Collection.dyed("abcde1").shader==finish.shader,"same paint on a tree and furniture")

	var frosted := Collection.dyed(Collection.FROSTED)
	check(frosted.get_shader_parameter("alpine")==true and frosted!=finish,"independent mountain snow")
	check(finish.get_shader_parameter("alpine")!=true,"seasonal tree pigments")
	for key in ["rooms","macadam","meadow","timber","trunk","render","crown"]:
		var tex := Maps.tile(key)
		var dim := Vector2i(2048,1024) if key=="rooms" else Vector2i(1024,1024) if key=="macadam" else Vector2i(512,512)
		check(tex!=null and tex==Maps.tile(key) and Vector2i(tex.get_size())==dim,"shared texture "+key)
		if tex!=null and DisplayServer.get_name()!="headless":
			var img := tex.get_image()
			check(img!=null and img.has_mipmaps() and img.get_format()==Image.FORMAT_RGBA8,"four channels and mips "+key)
		if key in ["rooms","timber","trunk","render","crown"]:
			check(finish.get_shader_parameter("rooms" if key=="rooms" else "tile_"+key)==tex,"mesh finish "+key)
	var meadow: ShaderMaterial = Terrain.finishes[Terrain.GRASS]
	var paths: ShaderMaterial = Terrain.finishes[Terrain.SHOULDER]
	check(meadow.get_shader_parameter("base")==paths.get_shader_parameter("grass_base"),"trail edge matches the grass palette")
	for surface in [meadow,paths]:
		check(surface.get_shader_parameter("turf")==Maps.tile("meadow"),"continuous turf on the verge")
	for mat in Terrain.finishes.values()+[Floors.shared]:
		check(mat.get_shader_parameter("mineral")==Maps.tile("render"),"masonry map reused")
		check(mat.get_shader_parameter("crushed")==Maps.tile("macadam"),"road aggregate reused")
		for sky in ["sky_day","sky_night"]:
			check(mat.get_shader_parameter(sky)!=null and mat.get_shader_parameter(sky)==finish.get_shader_parameter(sky),"shared sky "+sky)
	print("Surface fields shared across ",Terrain.finishes.size()," ground types, buildings and forecourts")

func check_weather():
	const Terrain = preload("res://village/surfaces.gd")
	const Floors = preload("res://village/paving.gd")
	check_maps()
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
		for m in mats+Terrain.finishes.values()+[Floors.shared]:
			check(m.get_shader_parameter("night")==sample[3],"light cycle"+desc)
	for day in [0,64,152,245]:
		cal.restore(day*cal.PERIOD+846.)
		cal.light(g)
		for surface in [Terrain.GRASS,Terrain.SHOULDER]:
			check(Terrain.finishes[surface].get_shader_parameter("quarter")==cal.season(),"season at path edges day "+str(day))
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
	for model in ["gate_pier","plot_board"]:
		check(counts.get(model,0)==2*Roads.LOTS.size(),"paired markers "+model)
	var loft_count := 0
	var rails := 0
	for id in Roads.LOTS:
		var door: Node3D = art.belt.fronts[id]
		var floor0 := door.get_node_or_null("PlotFloor") as MeshInstance3D
		var dims := Roads.plot(id).size
		var runs := 0
		var storeys := 0
		for item in door.get_children():
			if item is MultiMeshInstance3D and item.multimesh.mesh.resource_name=="paddock":
				runs += item.multimesh.instance_count
			if item is MeshInstance3D and item.mesh.resource_name.ends_with("_loft"):
				storeys += 1
				check(item.scale.y<1.3,"residential door height "+str(id))
		loft_count += storeys
		rails += runs
		var upper: bool = id in [9,19,21,36,37,38,39]
		var expected_storeys := (2 if dims.x>=31 else 1) if upper else 0
		check(storeys==expected_storeys,"storeys "+str(id))
		check(runs==2*(ceili(dims.x/4.48)+ceili(dims.y/4.48)),"perimeter "+str(id))
		check(floor0!=null and floor0.mesh is BoxMesh,"plot terrain "+str(id))
		if floor0:
			check(floor0.mesh.size.is_equal_approx(Vector3(dims.x,.142,dims.y)),"ground footprint "+str(id))
			check(absf(floor0.position.y+floor0.mesh.size.y*.5)<.0001,"flush ground "+str(id))
		art.belt.interior(id,true)
		check(not door.visible and floor0 and not floor0.is_visible_in_tree() and art.belt.closures[id].disabled,"remove closed site "+str(id))
		art.belt.interior(id,false)
		check(door.visible and not art.belt.closures[id].disabled,"restore site "+str(id))
	print("Plot checks ",loft_count," two-storey buildings, ",rails," fence sections, ",Roads.LOTS.size()," floors")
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
