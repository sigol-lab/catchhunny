extends SceneTree
## Render one indexed reference image per distinct model using the real
## materials, not Blender previews. Can be run without a player profile.
const Catalog = preload("res://village/collection.gd")
const INDEX := "res://assets/village/catalog.json"
const OUT := "res://.tests/samples/"
var asset := MeshInstance3D.new()
var rig := Node3D.new()
var lens := Camera3D.new()
var base := MeshInstance3D.new()
var failed := 0

func _initialize():
	call_deferred("start")

func illuminant(tone: String,watts: float,tilt: float,bearing: float,casts: bool):
	var sun := DirectionalLight3D.new()
	rig.add_child(sun)
	sun.light_color = Color(tone)
	sun.light_energy = watts
	sun.rotation_degrees = Vector3(tilt,bearing,0.)
	sun.shadow_enabled = casts
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 27.
	sun.shadow_blur = 1.53
	sun.shadow_bias = .052
	sun.shadow_normal_bias = .81
	sun.shadow_opacity = .743

func start():
	if DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(OUT)!=OK:
		quit(1)
		return
	root.add_child(rig)
	rig.add_child(asset)
	rig.add_child(base)
	var plinth := PlaneMesh.new()
	plinth.size = Vector2(160.,160.)
	base.mesh = plinth
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color("c4d2d1")
	coat.roughness = 1.
	base.material_override = coat
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(lens)
	lens.current = true
	lens.environment = Environment.new()
	lens.environment.background_mode = Environment.BG_COLOR
	lens.environment.background_color = Color("cee0e5")
	lens.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color = Color("e9f0ff")
	lens.environment.ambient_light_energy = .473
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.near = .12
	lens.far = 44.
	lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.msaa_3d = Viewport.MSAA_4X
	illuminant("fff1dc",.323,-48.,-34.,true)
	illuminant("cedfff",.073,-23.,74.,false)
	illuminant("ffdaab",.183,-38.,145.,false)
	var selected := OS.get_cmdline_user_args()
	var index := INDEX
	for pack in ["moving","homestead"]:
		if pack in selected: index = "res://assets/"+pack+"/catalog.json"
	var book = JSON.parse_string(FileAccess.get_file_as_string(index))
	var amount := 0
	for record in book.models:
		if selected.size() and record.group not in selected and record.key not in selected: continue
		var id: String = record.key
		asset.mesh = Catalog.shape(record.group,id)
		if not asset.mesh:
			print("FAIL missing ",id)
			failed += 1
			continue
		stage(record.group,id)
		for i in 3: await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if picture.is_empty() or picture.save_webp(OUT+id+".webp",true,.94)!=OK:
			print("FAIL save ",id)
			failed += 1
			continue
		amount += 1
		if amount%25==0: print("Rendered ",amount," through ",id)
	if selected.is_empty() and amount!=book.count: failed += 1
	if not failed: print("PASS model portraits ",amount)
	quit(mini(failed,1))

func stage(group: String,id: String):
	var asphalt := id in ["crossing","centerline","clover","attention","reflector","finger_joint","wheel_stop","whale_tail"]
	base.material_override.albedo_color = Color("495864" if asphalt else "c4d2d1")
	var box := asset.mesh.get_aabb()
	var toward := Vector3(.651,.521,1.)
	if group=="traffic":
		toward = Vector3(-.814,.519,1.)
	elif id in ["shelf","dispatch","dealer","rental_terminal","toast_stall","arcade","bread_bin","cabinetry"]:
		toward.x = .414
	elif id in ["bridge_rail","chalkboard","attention","ticket","service_strut","hanging_board","sun_wheel","crossroads"]:
		toward = Vector3(.352,.288,1.)
	if box.size.y<maxf(box.size.x,box.size.z)*.29:
		toward = Vector3(.556,1.275,1.)
	var axes := Basis.looking_at(-toward.normalized(),Vector3.UP)
	var scale_factor := 4.85/box.size.length()
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var vertices: PackedVector3Array = asset.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var back := axes.inverse()
	for pt in vertices:
		var at := back*(pt-box.get_center())*scale_factor
		lo = lo.min(at)
		hi = hi.max(at)
	var aspect := root.get_visible_rect().size.aspect()
	var span := maxf(hi.y-lo.y,(hi.x-lo.x)/aspect)
	asset.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),-box.get_center()*scale_factor)
	asset.lod_bias = 128.
	base.position.y = -box.size.y*.5*scale_factor-.004
	lens.size = span*1.227
	lens.transform = Transform3D(axes,axes*((lo+hi)*.5+Vector3.BACK*10.))
