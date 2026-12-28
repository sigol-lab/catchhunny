extends RefCounted
## Compatibility compiles lighting and instancing variants on the first draw.
## Keep the initial pass in its own small world. A reconnect also needs a
## one-frame street pass in the main viewport, behind the camera.
const Art = preload("res://village/field_art.gd")
static var loaded := false
static var ready_for_return := false
static var ready_modes := {}

static func preview(shelf: Node,cube: BoxMesh,mat: Material,instanced:=false,custom:=false,colors:=false) -> GeometryInstance3D:
	var model: GeometryInstance3D
	if instanced:
		var batch := MultiMeshInstance3D.new()
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.mesh = cube
		data.use_custom_data = custom
		data.use_colors = colors
		data.instance_count = 1
		data.set_instance_transform(0,Transform3D.IDENTITY)
		batch.multimesh = data
		model = batch
	else:
		var part := MeshInstance3D.new()
		part.mesh = cube
		model = part
	model.material_override = mat
	if shelf is Node3D:
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.custom_aabb = AABB(Vector3(-.54,-.54,-8.),Vector3(1.08,1.08,9.))
	shelf.add_child(model)
	return model

# A guest reconnecting inside a furnished house builds the street but
# hides it before the first draw. Prepare the already loaded street passes
# under the connection screen so walking out does not compile them all.
static func prepare_return(g):
	if ready_for_return or DisplayServer.get_name()=="headless": return
	var surfaces: Dictionary = preload("res://village/surfaces.gd").finishes
	var parking: ShaderMaterial = preload("res://village/paving.gd").shared
	var hills: ShaderMaterial = preload("res://village/highlands.gd").landscape
	var shade: PlaneMesh = preload("res://village/contact.gd").plane
	if surfaces.is_empty() or not parking or not hills or not shade: return
	var shelf := Node3D.new()
	shelf.name = "ReturningStreet"
	shelf.position.z = 4.
	g.cam.add_child(shelf)
	var cube := BoxMesh.new()
	for mat in [Art.material(),surfaces.values().front(),parking,hills]:
		preview(shelf,cube,mat)
	preview(shelf,cube,Art.material(),true)
	preview(shelf,cube,shade.material,true,true)
	ready_for_return = true
	RenderingServer.frame_post_draw.connect(shelf.queue_free,CONNECT_ONE_SHOT)

static func prepare(g):
	if loaded or DisplayServer.get_name()=="headless": return
	loaded = true
	prepare_mode(g)

# A display preset may change the shadow technique or MSAA while the
# player is outside. Update a pending pass in place during launch. Only
# record the combination that the renderer actually saw.
static func prepare_mode(g):
	if not loaded or DisplayServer.get_name()=="headless": return
	var key := Vector2i(g.life.preferences.shadow,g.get_viewport().msaa_3d)
	prepare_view(g,key,"InitialSurfaces")
	# On the extended-distance preset the yard has four splits and the
	# street two. Cover both before the first trip, once per display mode.
	if key.x==2: prepare_view(g,Vector2i(1,key.y),"StreetSurfaces")

static func prepare_view(g,key: Vector2i,title: String):
	var pending: SubViewport = g.cam.get_node_or_null(NodePath(title))
	if pending:
		set_lighting(g,pending,key)
		return
	if ready_modes.has(key): return
	var room := SubViewport.new()
	room.name = title
	room.size = Vector2i(96,64)
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	room.world_3d = World3D.new()
	room.world_3d.environment = g.day_env
	g.cam.add_child(room)
	var sun: DirectionalLight3D = g.day_sun.duplicate(0)
	sun.name = "Sun"
	room.add_child(sun)
	set_lighting(g,room,key)
	var camera := Camera3D.new()
	camera.position.z = 6.5
	room.add_child(camera)
	# Pairs of rows have distinct light masks. Prepare just sunlight (1),
	# a nearby lamp (2), vehicle headlights (4), and lamps plus beams (8).
	var bulb := OmniLight3D.new()
	bulb.position.z = 2.
	bulb.light_cull_mask = 2|8
	bulb.omni_range = 8.
	room.add_child(bulb)
	# Vehicles switch on real spotlights at boarding. Objects beside a
	# shop or streetlamp can also have an omni light at the same time.
	var headlight := SpotLight3D.new()
	headlight.position.z = 6.
	headlight.spot_angle = 59.
	headlight.spot_range = 17.
	headlight.light_cull_mask = 4|8
	room.add_child(headlight)
	var solids := [Art.ground(Art.SLAB,"bc9e7f"),Art.material(),Art.shelter(),
		g.paint("545454"),g.lens("ffe7ae",1.35)]
	var singles := [preload("res://home/outfit.gd").fabric("ffffff"),g.mats.plush_face,
		swatch(preload("res://jobs/coach_finish.gdshader")),swatch(preload("res://village/paving.gdshader")),
		swatch(preload("res://village/highlands.gdshader"))]
	# Cabinets use single panes. The greenhouse has enough matching
	# panes for batch_props to combine them into a plain MultiMesh.
	# Painted souvenirs need a different format with per-instance tint.
	var cabinet := swatch(preload("res://village/clearcoat.gdshader"))
	var keepsake := swatch(preload("res://village/keepsake.gdshader"))
	var outline := swatch(preload("res://village/outline.gdshader"))
	var glazing := preload("res://village/passers.gd").windscreen()
	var groups := [swatch(preload("res://village/windowlight.gdshader")),swatch(preload("res://village/contact.gdshader")),
		swatch(preload("res://village/reflected.gdshader")),swatch(preload("res://village/track.gdshader")),
		swatch(preload("res://village/soft_air.gdshader")),outline,glazing]
	# Generate only the formats used by each material. Tracks and air
	# effects use instance data. The silhouette uses a plain MultiMesh.
	# The transparent windscreens have per-instance colours. On a return
	# from indoors this is the first batch drawn after the traffic report.
	var formats := [solids+singles,solids+groups]
	var cube := BoxMesh.new()
	cube.size = Vector3(.91,.91,.91)
	for row in 8:
		var instanced := row%2==1
		var materials: Array = formats[row%2]
		# The yard receives sunlight and local lamps, never headlights.
		if row<4: materials = materials+([keepsake,cabinet] if instanced else [cabinet])
		for i in materials.size():
			var mat: Material = materials[i]
			var colors := mat==glazing or mat==keepsake
			var custom := instanced and i>=solids.size() and mat!=outline and mat!=cabinet and not colors
			var model := preview(room,cube,mat,instanced,custom,colors)
			model.position = Vector3(i-(materials.size()-1)*.5,row-3.5,0.)
			model.layers = 1<<(row>>1)
	await RenderingServer.frame_post_draw
	if is_instance_valid(room):
		ready_modes[room.get_meta("mode")] = true
		room.queue_free()

static func swatch(program: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = program
	return material

static func set_lighting(g,room: SubViewport,key: Vector2i):
	room.set_meta("mode",key)
	room.msaa_3d = g.get_viewport().msaa_3d
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.shadow_enabled = key.x!=0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if key.x==2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
