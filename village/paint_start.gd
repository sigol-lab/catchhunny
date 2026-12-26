extends RefCounted
## Warm the same main-view lighting and MSAA variants as a distant lot.
## Compatibility compiles on the first draw, not on resource load. The
## meshes sit behind the eye, outside the clip volume. Their conservative
## bounds reach the frustum for one frame. No pixels, shadows or physics.
const Art = preload("res://village/field_art.gd")
static var loaded := false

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
		var part := MeshInstance3D.new()
		part.mesh = cube
		var batch := MultiMeshInstance3D.new()
		var data := MultiMesh.new()
		data.mesh = cube
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.instance_count = 1
		data.set_instance_transform(0,Transform3D.IDENTITY)
		batch.multimesh = data
		for model in [part,batch]:
			model.material_override = mat
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			model.custom_aabb = AABB(Vector3(-.54,-.54,-8.),Vector3(1.08,1.08,9.))
			shelf.add_child(model)
			if mat is ShaderMaterial:
				var lit: GeometryInstance3D = model.duplicate()
				lit.layers = 1<<19
				lit.position.x = 1.45
				shelf.add_child(lit)
	RenderingServer.frame_post_draw.connect(shelf.queue_free,CONNECT_ONE_SHOT)
