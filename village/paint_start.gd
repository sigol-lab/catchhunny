extends RefCounted
## Warm the same main-view lighting and MSAA variants as a distant lot.
## Compatibility compiles on the first draw, not on resource load. The
## meshes sit behind the eye, outside the clip volume. Their conservative
## bounds reach the frustum for one frame. No pixels, shadows or physics.
const Art = preload("res://village/field_art.gd")
static var loaded := false
static var ready_for_return := false

static func preview(shelf: Node3D,cube: BoxMesh,mat: Material,instanced:=false,custom:=false) -> GeometryInstance3D:
	var model: GeometryInstance3D
	if instanced:
		var batch := MultiMeshInstance3D.new()
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.mesh = cube
		data.use_custom_data = custom
		data.instance_count = 1
		data.set_instance_transform(0,Transform3D.IDENTITY)
		batch.multimesh = data
		model = batch
	else:
		var part := MeshInstance3D.new()
		part.mesh = cube
		model = part
	model.material_override = mat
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
	var shelf := Node3D.new()
	g.cam.add_child(shelf)
	shelf.name = "InitialSurfaces"
	shelf.position.z = 4.
	# One isolated point light covers only the second set. This is the
	# pass used by working street lamps and the first repaired lantern.
	var bulb := OmniLight3D.new()
	bulb.light_cull_mask = 1<<19
	bulb.position = Vector3(1.45,0.,-7.)
	bulb.omni_range = .42
	bulb.light_energy = .001
	shelf.add_child(bulb)
	var cube := BoxMesh.new()
	for mat in [Art.ground(Art.SLAB,"bc9e7f"),Art.material(),g.lens("ffe7ae",1.35)]:
		for instanced in [false,true]:
			var model := preview(shelf,cube,mat,instanced)
			if mat is ShaderMaterial:
				var lit: GeometryInstance3D = model.duplicate()
				lit.layers = 1<<19
				lit.position.x = 1.45
				shelf.add_child(lit)
	RenderingServer.frame_post_draw.connect(shelf.queue_free,CONNECT_ONE_SHOT)
