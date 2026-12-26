extends "res://tests/showcase.gd"
## Regression survey for visual changes. Compare the sorted, live physics
## signatures of every set before/after modifying the scenery. No RPCs,
## account prompts, real player data or changes to the player camera.
const Catalog = preload("res://village/collection.gd")
const Names = preload("res://jobs/manifest.gd")
const SHOTS := {
	"front":[0,Vector3(-4.,2.98,8.15),Vector3(.29,1.18,.28),46.],
	"bakery":[0,Vector3(-1.17,2.83,-16.16),Vector3(9.4,2.08,-21.83),46.],
	"lane":[0,Vector3(-3.53,3.19,-11.51),Vector3(.65,1.93,-23.73),52.],
	"loft":[0,Vector3(1.14,3.75,6.23),Vector3(-9.67,1.94,-.63),50.],
	"porch":[16,Vector3(1.77,3.77,12.4),Vector3(10.,1.7,7.67),52.],
	"shops":[17,Vector3(1.38,3.13,-9.351),Vector3(11.25,2.31,-18.87),49.],
	"orchard":[31,Vector3(13.48,2.37,16.85),Vector3(20.96,2.28,10.64),51.],
	"harbor":[24,Vector3(3.39,4.73,-32.18),Vector3(-6.,1.28,-41.28),48.],
	"station":[26,Vector3(2.3,3.61,-49.23),Vector3(14.1,1.71,-54.),52.],
	"safety":[40,Vector3(8.,4.71,21.7),Vector3(.3,1.8,3.),49.],
	"street":[44,Vector3(-1.51,4.42,49.6),Vector3(1.8,1.63,20.38),49.],
	"unlit":[45,Vector3(-2.4,3.416,63.62),Vector3(-7.11,4.27,53.31),55.],
	"lit":[45,Vector3(-2.4,3.416,63.62),Vector3(-7.11,4.27,53.31),55.],
	"nightshift":[45,Vector3(-1.27,4.89,32.6),Vector3(-13.4,2.3,13.21),53.],
	"crossing":[3,Vector3(-1.14,4.67,-10.91),Vector3(.02,1.18,-28.04),59.],
	"wheel":[11,Vector3(-2.31,3.43,-18.78),Vector3(-10.33,1.94,-12.86),50.],
	"yard":[6,Vector3(7.14,6.78,13.71),Vector3(.35,1.47,-3.85),54.],
	"inn":[9,Vector3(-1.91,4.23,11.64),Vector3(3.,1.42,-7.),53.],
	"breaker":[7,Vector3(4.,4.72,10.43),Vector3(-.31,1.73,-6.41),53.],
	"bank":[26,Vector3(-5.786,1.79,37.04),Vector3(-1.,.19,32.24),49.],
	"mowing":[30,Vector3(6.42,1.41,41.21),Vector3(1.,.19,36.24),47.],
	"marina":[34,Vector3(2.82,2.37,77.07),Vector3(-4.89,1.61,58.41),47.],
	"campsite":[49,Vector3(10.54,2.832,32.17),Vector3(19.15,1.68,24.95),47.],
	"rescue":[49,Vector3(-4.69,4.48,43.58),Vector3(-14.67,2.73,27.86),52.]
}
var folder := ""
var tags := {}
var bodies: PackedStringArray
var models := 0
var all_shapes := 0

func inspect(n: Node):
	if n.is_queued_for_deletion(): return
	if n is CollisionShape3D and n.shape and n.is_inside_tree():
		var sh: Shape3D = n.shape
		var sizes := ""
		if sh is BoxShape3D: sizes = str(sh.size)
		elif sh is SphereShape3D: sizes = str(sh.radius)
		elif sh is CylinderShape3D or sh is CapsuleShape3D: sizes = str(sh.height,"/",sh.radius)
		elif sh is ConvexPolygonShape3D: sizes = str(sh.points)
		elif sh is ConcavePolygonShape3D: sizes = str(sh.get_faces().size())
		elif sh is HeightMapShape3D: sizes = str(sh.map_width,"/",sh.map_depth)
		var parent := n.get_parent()
		if parent is CollisionObject3D:
			bodies.append(str(sh.get_class()," ",sizes," ",n.global_transform," ",n.disabled," ",parent.get_class()," ",parent.collision_layer," ",parent.collision_mask))
	elif n is GeometryInstance3D and n.is_visible_in_tree():
		var mesh: Mesh
		if n is MeshInstance3D: mesh = n.mesh
		if n is MultiMeshInstance3D and n.multimesh: mesh = n.multimesh.mesh
		if mesh and Catalog.cache.get(mesh.resource_name)==mesh:
			models += n.multimesh.instance_count if n is MultiMeshInstance3D else 1
			# The dummy renderer has no aggregate MultiMesh AABB. Inspect
			# source geometry everywhere and live instances on real devices.
			check(n.global_transform.is_finite() and mesh.get_aabb().size.length_squared()>.00001,"mesh bounds "+mesh.resource_name)
			if n is MultiMeshInstance3D:
				check(n.multimesh.instance_count>0,"nonempty "+mesh.resource_name)
				if DisplayServer.get_name()!="headless":
					for i in n.multimesh.instance_count:
						var x: Transform3D = n.multimesh.get_instance_transform(i)
						check(x.is_finite() and absf(x.basis.determinant())>.00001,"transform "+mesh.resource_name)
	for child in n.get_children(): inspect(child)

func capture(id: String):
	for _i in 6: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder+id+".png")==OK,id)
	print("Take ",id," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func start():
	var args := OS.get_cmdline_user_args()
	seed(1791)
	var real := DisplayServer.get_name()!="headless"
	if real:
		var name := args[0].get_file() if not args.is_empty() else "field"
		folder = "res://.tests/"+name+"/"
		check(DirAccess.make_dir_recursive_absolute(folder)==OK,"folder")
	super.start()
	physics_frame.disconnect(step)
	g.cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.cam.current = true
	check(g.book.memory_only and not g.cloud and not g.link.active,"isolation")
	g.ui.hide()
	if real:
		for id in SHOTS:
			if args.size()>1 and not id in args: continue
			var row: Array = SHOTS[id]
			scene(row[0])
			g.calendar.restore(1878. if id in ["nightshift","unlit","lit"] else 30.)
			g.calendar.light(g)
			g.animate(.1)
			g.ui.hide()
			if id in ["unlit","lit"]:
				var lamp: OmniLight3D = g.site.lights[0]
				var actor = g.site.actor(g.my)
				actor.position = Vector3(lamp.position.x,.08,lamp.position.z+3.)
				actor.reset_physics_interpolation()
				for k in g.site.EACH: g.site.fixes[k] = 1. if id=="lit" else 0.
				g.site.refresh()
				check(lamp.visible==(id=="lit") and (lamp.light_energy>0.)==lamp.visible,"near lamp "+id)
			g.cam.fov = row[3]
			g.cam.look_at_from_position(row[1],row[2])
			await capture(id)
			bodies.clear()
			models = 0
			inspect(g)
			check(models>0 and g.field_art.skipped==0,"rendered model "+id)
	else:
		for i in Names.TITLE.size():
			scene(i)
			bodies.clear()
			models = 0
			inspect(g)
			bodies.sort()
			all_shapes += bodies.size()
			var key := ("\n".join(bodies)).sha256_text()
			tags[i] = key
			if g.field_art.enabled:
				check(models>0 and g.field_art.skipped==0 and g.field_art.groups.is_empty(),"complete scenery "+str(i))
			check(not bodies.is_empty(),"colliders "+str(i))
			print("Assembly ",i," ",key," ",bodies.size()," models ",models)
			await process_frame
		check(tags.size()==50,"all sites")
		print("Combined ",("".join(PackedStringArray(tags.values()))).sha256_text())
	if not errors:
		if real: print("PASS field stills")
		else: print("PASS field survey ",tags.size()," sets and ",all_shapes," shapes")
	g.sound.stop_all()
	g.online = false
	g.started = false
	# Match the normal close path, so the mixer can release its WAV handles.
	if DisplayServer.get_name()!="headless": await create_timer(.2).timeout
	quit(mini(1,errors))
