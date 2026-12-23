extends SceneTree
## Static, metric layout reference for DCC tools. Uses an isolated default town.
## Needs a real renderer for MultiMesh transforms. This is a one-way export.
const Game = preload("res://yard.gd")
const R = preload("res://village/addresses.gd")
const B = R.Coast.Country
const H = preload("res://village/highlands.gd")
const Fuel = preload("res://village/fuel.gd")
const Surface = preload("res://village/surfaces.gd")
const PARTS := ["City","Beach","Sea","Coast_road","Road_edge","Fields","Streets","Wheat","Lavender","Leaves","Furrows","Tide"]
const GROUND := ["87af6e","f1d29c","5cabb9","777877","d5b991","8da36a","858381","d69d50","9675b8","729e50","916d4d","dfc587"]
var g := Game.new()
var world := Node3D.new()
var path := "res://.tests/Catch-hunny-Map.glb"

func _initialize():
	call_deferred("run")

func group(parent: Node3D,label: String,location:=Vector3.ZERO) -> Node3D:
	var obj := Node3D.new()
	obj.name = label
	obj.position = location
	parent.add_child(obj)
	return obj

func put(parent: Node3D,label: String,mesh: Mesh,color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = .98
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.resource_name = label
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = mat
	parent.add_child(node)
	return mat

func landscape():
	# One welded mesh. Tile edges reference the very same height-grid point.
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var coords := PackedVector2Array()
	var triangles := PackedInt32Array()
	var index := PackedInt32Array()
	index.resize(B.NX*B.NZ)
	index.fill(-1)
	for tile in H.tiles:
		var data: Array = tile.surface_get_arrays(0)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var norm: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		for k in data[Mesh.ARRAY_INDEX]:
			var p := verts[k]
			var xy := Vector2(p.x,p.z)+B.EXTENT
			var i := roundi(xy.x/B.STEP)+B.NX*roundi(xy.y/B.STEP)
			if index[i]<0:
				index[i] = vertices.size()
				vertices.append(p)
				normals.append(norm[k])
				coords.append((xy+Vector2.ONE*.5)/Vector2(B.PIXELS,B.ROWS))
			triangles.append(index[i])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TEX_UV] = coords
	data[Mesh.ARRAY_INDEX] = triangles
	var land := ArrayMesh.new()
	land.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mat := put(world,"01_Highlands",land,Color.WHITE)
	# Bake the shared road mask and relief into an ordinary portable texture.
	var im := Image.create_from_data(B.NX,B.NZ,false,Image.FORMAT_RGBA8,B.relief)
	im.resize(B.NX*B.STEP,B.NZ*B.STEP,Image.INTERPOLATE_BILINEAR)
	im = im.get_region(Rect2i(B.STEP/2,B.STEP/2,B.PIXELS,B.ROWS))
	im.convert(Image.FORMAT_RGB8)
	var rgb := im.get_data()
	for i in B.distance_field.size():
		var weight := B.distance_field[i]
		if weight<115:
			continue
		rgb[i*3] = 212 if weight<202 else 188
		rgb[i*3+1] = 160 if weight<202 else 130
		rgb[i*3+2] = 111 if weight<202 else 83
	var texture := ImageTexture.create_from_image(Image.create_from_data(B.PIXELS,B.ROWS,false,Image.FORMAT_RGB8,rgb))
	texture.resource_name = "Roads_and_relief"
	mat.albedo_texture = texture
	print("Terrain ",vertices.size()," vertices ",triangles.size()/3," triangles")

func surfaces():
	var under := group(world,"02_Surfaces")
	for n in g.site.land.get_children():
		if not n is MeshInstance3D or not str(n.name).begins_with("Terrain"):
			continue
		var mode := int(str(n.name).trim_prefix("Terrain"))
		if mode==Surface.WATER:
			var plane := PlaneMesh.new()
			plane.size = B.EXTENT*2
			plane.center_offset.y = -.106
			put(under,PARTS[mode],plane,Color(GROUND[mode]))
		else:
			put(under,PARTS[mode],n.mesh,Color(GROUND[mode]))

class Layer:
	var v := PackedVector3Array()
	var colors := PackedColorArray()
	var ix := PackedInt32Array()
	var count := 0

	func include_piece(data: Array,transform: Transform3D,tint: Color):
		var offset := v.size()
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		v.append_array(transform*verts)
		var hues := PackedColorArray()
		hues.resize(verts.size())
		hues.fill(tint.srgb_to_linear())
		colors.append_array(hues)
		if data[Mesh.ARRAY_INDEX]!=null:
			for k in data[Mesh.ARRAY_INDEX]:
				ix.append(k+offset)
		else:
			for k in verts.size():
				ix.append(k+offset)
		count += 1

	func geometry() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = colors
		arr[Mesh.ARRAY_INDEX] = ix
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		return mesh

func landmarks():
	# Keep structural masses, piers and roofs at their true bounds. Skip
	# characters, trees, interiors, lighting, small decoration and collision.
	var layers := {"Town":Layer.new(),"Outskirts":Layer.new(),"Bridges":Layer.new(),"Lookouts":Layer.new()}
	var cache := {}
	var box := BoxMesh.new().get_mesh_arrays()
	var keep: Transform3D = g.site.land.global_transform.affine_inverse()
	for n in g.site.land.find_children("*","MultiMeshInstance3D",true,false):
		var mm: MultiMesh = n.multimesh
		var mesh := mm.mesh
		if not mesh or mesh is SphereMesh or mesh is TorusMesh or not mesh.get_aabb().size.is_equal_approx(Vector3.ONE):
			continue
		if not cache.has(mesh):
			cache[mesh] = mesh.surface_get_arrays(0) if mesh is CylinderMesh else box
		var origin: Transform3D = keep*n.global_transform
		for i in mm.instance_count:
			var pose := origin*mm.get_instance_transform(i)
			var p := Vector2(pose.origin.x,pose.origin.z)
			var dims := pose.basis.get_scale()
			if p.abs().x>B.EXTENT.x or p.abs().y>B.EXTENT.y or pose.origin.y<-.72:
				continue
			var extent := maxf(dims.x,maxf(dims.y,dims.z))
			if extent<2.29 or (extent<6. and minf(dims.x,dims.z)<.35):
				continue
			var key := "Town"
			if not B.inner(p) and B.on_bridge(p,10.):
				key = "Bridges"
			elif not B.inner(p) and B.land(p):
				key = "Lookouts"
			elif absf(p.x)>170 or absf(p.y)>145:
				key = "Outskirts"
			var tint := mm.get_instance_color(i) if mm.use_colors else Color("dfc78d")
			layers[key].include_piece(cache[mesh],pose,tint)
	var parent := group(world,"03_Massing")
	for key in layers:
		var part: Layer = layers[key]
		print(key," ",part.count," blocks")
		if part.count:
			put(parent,key,part.geometry(),Color.WHITE).vertex_color_use_as_albedo = true

func tracks():
	# Editable edge chains follow each road, without floating above dips
	# between waypoints. They do not add a second overlapping road surface.
	var paths := group(world,"07_Rural_paths")
	for i in B.roads.size():
		var line: PackedVector2Array = B.roads[i]
		var positions := PackedVector3Array()
		var edges := PackedInt32Array()
		for k in range(1,line.size()):
			var start := line[k-1]
			var end := line[k]
			var n := ceili(start.distance_to(end))
			for j in range(0 if k==1 else 1,n+1):
				var point := start.lerp(end,float(j)/n)
				if positions.size():
					edges.append(positions.size()-1)
					edges.append(positions.size())
				positions.append(Vector3(point.x,B.elevation(point),point.y))
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = positions
		data[Mesh.ARRAY_INDEX] = edges
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,data)
		var title := "Loop" if i==0 else "Link_%02d"%i if i<=8 else "Trail_%02d"%(i-8)
		put(paths,title,mesh,Color("c7965e"))

func anchors():
	var lots := group(world,"04_Job_origins")
	for id in R.LOTS:
		group(lots,"Lot_%02d"%(id+1),R.origin(id))
	var stops := group(world,"05_Lookouts")
	for i in B.STOPS.size():
		var p: Vector2 = B.STOPS[i][1]
		group(stops,"Vista_%02d_%s"%[i+1,B.STOPS[i][0]],Vector3(p.x,B.elevation(p),p.y))
	var petrol := group(world,"06_Stations")
	var number := 0
	for pump in Fuel.list(g):
		var p: Vector2 = pump[0]
		number += 1
		group(petrol,"Pump_%02d_%s"%[number,pump[2]],Vector3(p.x,B.elevation(p),p.y))

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Use a windowed or hidden render device for MultiMesh instance data.")
		quit(1)
		return
	if OS.get_cmdline_user_args():
		path = OS.get_cmdline_user_args()[0]
	if not path.ends_with(".glb") or FileAccess.file_exists(path):
		printerr("Choose a new .glb output path")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.started = true
	g.online = true
	g.book.path = "res://.tests/export_%d.json"%OS.get_process_id()
	g.album.enabled = false
	g.enter()
	g.configure_work(41,false)
	await RenderingServer.frame_post_draw
	world.name = "Catch_hunny_reference"
	landscape()
	surfaces()
	landmarks()
	anchors()
	tracks()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(world,state)
	if err==OK:
		err = doc.write_to_filesystem(state,ProjectSettings.globalize_path(path))
	print("PASS map reference "+path if err==OK else "FAIL GLB "+str(err))
	state = null
	doc = null
	world.free()
	g.sound.stop_all()
	g.started = false
	g.online = false
	g.queue_free()
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	quit(int(err!=OK))
