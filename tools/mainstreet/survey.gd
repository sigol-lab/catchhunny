extends SceneTree
## Fixed in-world views in the memory-only solo village. Compare the same
## positions, dates and lenses across builds without using a player's album.
const VIEWS := {
	"doto":[Vector3(-3.41,4.72,4.51),Vector3(-10.21,2.43,-4.1),51.],
	"rose":[Vector3(-8.991,1.938,-.368),Vector3(-8.22,1.793,-3.16),45.],
	"glassside":[Vector3(-3.05,3.314,-81.36),Vector3(4.561,2.323,-89.72),54.],
	"river":[Vector3(45,3.59,-8.47),Vector3(63,1.4,-12.45),50.],
	"trees":[Vector3(20,3.18,12.8),Vector3(13,2.7,3.6),49.],
	"apples":[Vector3(36.,1.92,-50.33),Vector3(35.,1.98,-56.89),45.],
	"pine":[Vector3(-80.23,2.94,-120.56),Vector3(-76.63,2.746,-128.31),46.],
	"orchard":[Vector3(30.83,2.1,-50.16),Vector3(31.622,2.136,-58.71),52.],
	"handover":[Vector3(27.62,3.773,-5.96),Vector3(34.,2.015,7.116),48.],
	"dealer":[Vector3(-113.132,2.413,110.014),Vector3(-108.71,1.55,103.884),49.],
	"wayboard":[Vector3(-302.,2.503,-15.192),Vector3(-305.68,1.83,-21.),48.],
	"milling":[Vector3(-296.64,2.02,-33.13),Vector3(-302.412,2.132,-42.344),46.],
	"lodge":[Vector3(-592.67,5.613,-25.117),Vector3(-600.17,4.106,-50.448),47.],
	"upper":[Vector3(298.186,4.577,423.189),Vector3(293.487,4.224,401.494),36.],
	"cold":[Vector3(-368.824,3.272,-207.395),Vector3(-370.643,2.712,-223.765),52.],
	"stormgate":[Vector3(-363.,3.44,-196.135),Vector3(-355.824,1.895,-214.673),51.],
	"job":[Vector3(-305.,5.476,-16.133),Vector3(-295.,2.024,-42.498),49.],
	"gate":[Vector3(-309.137,3.519,-27.898),Vector3(-297.903,2.819,-40.97),51.],
	"farmgate":[Vector3(275.624,5.56,159.913),Vector3(264.722,3.719,136.013),52.],
	"bay":[Vector3(417.034,3.56,152.919),Vector3(424.,2.272,137.862),49.],
	"gatehouse":[Vector3(304.874,5.031,428.195),Vector3(295.,3.192,408.113),49.],
	"fleet":[Vector3(-107.2,6.17,126.463),Vector3(-109.,1.962,106.271),48.],
	"copse":[Vector3(30.118,1.27,-55.552),Vector3(27.29,1.074,-58.459),45.],
	"green":[Vector3(-.795,1.67,-86.313),Vector3(3.03,1.16,-89.211),41.],
	"planks":[Vector3(56.42,1.351,-8.21),Vector3(61.214,.727,-7.285),48.],
	"beacon":[Vector3(147.74,3.766,115.86),Vector3(141.3,2.86,107.5),48.],
	"wind":[Vector3(-98.94,4.61,-73.21),Vector3(-105.84,4.03,-85.6),46.],
	"tank":[Vector3(-28.72,2.384,-33.55),Vector3(-36.,2.43,-37.59),50.],
	"nozzle":[Vector3(-32.747,1.681,-35.72),Vector3(-36.,1.511,-36.763),47.],
	"flyover":[Vector3(-21.28,13.4,-25.72),Vector3(-36.,3.666,-37.43),49.],
	"lamp":[Vector3(-4.427,3.143,.931),Vector3(-6.822,2.57,-2.9),50.],
	"splash":[Vector3(4.864,2.789,.248),Vector3(.31,1.39,-3.22),54.],
	"deck":[Vector3(56.,1.67,-9.23),Vector3(69.43,.724,-9.61),58.],
	"bridge":[Vector3(52.43,2.889,-14.74),Vector3(64.43,.87,-11.2),54.],
	"sundown":[Vector3(-28.13,2.211,-14.73),Vector3(-12.5,1.57,-10.8),46.],
	"roof":[Vector3(1.54,8.12,10.44),Vector3(-7.723,2.58,-3.21),43.],
	"shop":[Vector3(-96.21,3.5,107.35),Vector3(-101.4,2.47,96.93),47.],
	"depot":[Vector3(-113.23,3.274,-25.66),Vector3(-104.23,2.136,-35.),49.],
	"heights":[Vector3(-32.,8.,7.),Vector3(-50.,2.7,-2.),50.],
	"forecourt":[Vector3(-24.1,3.148,-27.63),Vector3(-36.,2.251,-37.7),50.],
	"sewing":[Vector3(29.31,3.731,28.33),Vector3(23.,2.25,18.),47.],
	"tug":[Vector3(88.214,3.243,13.38),Vector3(82.,2.09,2.36),46.],
	"spa":[Vector3(31.912,3.678,109.52),Vector3(25.,2.046,99.47),48.],
	"home":[Vector3(-5.3,3.65,4.82),Vector3(-10.,2.26,-4.13),52.],
	"porch":[Vector3(-10.05,1.7,1.34),Vector3(-11.1,1.8,-3.18),47.],
	"square":[Vector3(-4.5,4.7,10.1),Vector3(.4,1.35,-2.2),60.],
	"mail":[Vector3(5.55,3.54,6.65),Vector3(10.91,2.12,-3.75),47.],
	"wash":[Vector3(-47.35,3.37,9.26),Vector3(-54.,1.88,-.37),49.],
	"inn":[Vector3(13.9,3.81,-46.83),Vector3(22.,2.7,-58.4),47.],
	"grove":[Vector3(31.6,2.54,-46.9),Vector3(27.22,2.76,-57.62),42.],
	"glass":[Vector3(10.37,3.95,-78.83),Vector3(4.,2.3,-90.6),48.],
	"barn":[Vector3(-150.24,3.44,-71.67),Vector3(-144.,2.25,-82.31),48.],
	"road":[Vector3(-4.5,2.32,-10.03),Vector3(-26.,.38,-12.44),54.],
	"crossing":[Vector3(-8.65,4.66,-8.62),Vector3(-20.09,.03,-12.03),52.],
	"pines":[Vector3(-71.37,3.6,-114.35),Vector3(-73.,2.35,-125.),52.],
	"yard":[Vector3(16.,4.7,12.4),Vector3(29.,1.27,5.),55.],
	"farm":[Vector3(-95.,5.,-73.),Vector3(-111.,2.4,-86.),48.],
	"verge":[Vector3(-14.,1.28,-8.49),Vector3(-23.,.25,-9.93),54.],
	"island":[Vector3(1062.,3.4,-197.),Vector3(1060.,1.06,-213.),55.],
}
var g := preload("res://yard.gd").new()
var args := OS.get_cmdline_user_args()
var folder: String
var lens := 1
var width := 1440
var good := true
var picked := PackedStringArray()
var seconds := 0.
var count := 0

func _initialize():
	call_deferred("start")

func tick():
	await physics_frame
	g._physics_process(1./60.)
	g._process(1./60.)

func pose(eye: Vector3,aim: Vector3,f: float):
	g.ui.hide()
	for tag in g.tags: tag.hide()
	g.cam.fov = f
	g.cam.global_position = eye
	g.cam.look_at(aim)
	g.cam.reset_physics_interpolation()

static func time_for(cal,variant: String) -> float:
	var day0 := {"summer":151,"rain":151,"winter":1,"snow":0,"autumn":245,"spring":63,"night":151,"dusk":151,"new":0}
	var offset := {"summer":842,"rain":820,"winter":823,"snow":817,"autumn":825,"spring":831,"night":2100,"dusk":1762,"new":30}
	var expect := 1 if variant=="rain" else 3 if variant=="snow" else 0
	for day in range(day0[variant],int(day0[variant])+11):
		var instant: float = 2400.*day+offset[variant]
		cal.restore(instant)
		if cal.weather()==expect: return instant
	push_error("Cannot find weather sample for "+variant)
	return 0.

func stage(eye: Vector3,behind:=3.6):
	for p in 2:
		var actor = g.players[p]
		actor.position = eye+Vector3((p-.5)*1.87,.1,behind)-Vector3.UP*eye.y
		actor.velocity = Vector3.ZERO
		actor.force_update_transform()
		actor.reset_physics_interpolation()

func shots() -> Array:
	return VIEWS.keys()

func shot(view: String):
	var key := view.get_slice("-",0)
	var variant := view.get_slice("-",1) if "-" in view else "summer"
	if not VIEWS.has(key):
		printerr("Unknown view ",key)
		good = false
		return
	var take: Array = VIEWS[key]
	var eye: Vector3 = take[0]
	var aim: Vector3 = take[1]
	seconds = time_for(g.calendar,variant)
	stage(eye,-3.6 if aim.z>eye.z else 3.6)
	for i in 16:
		await tick()
		pose(eye,aim,take[2])
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)<10000 or pic.get_size()!=root.size or pic.save_jpg(folder.path_join(view+".jpg"),.972)!=OK:
		good = false
	else: count += 1
	print("SHOT ",view," season=",g.calendar.season()," weather=",g.calendar.weather()," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," triangles=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func start():
	for arg in args:
		if arg.begins_with("--out="): folder = arg.substr(6)
		if arg.begins_with("--views="): picked = arg.substr(8).split(",",false)
		if arg.begins_with("--width="): width = int(arg.substr(8))
		if arg.begins_with("--grade="): lens = int(arg.substr(8))
	if DisplayServer.get_name()=="headless" or not "--tour" in args or folder.is_empty() or not lens in [0,1,2]:
		printerr("Use a GPU window with -- --tour --out=<directory> [--views=home,home-night]")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	root.size = Vector2i(width,width*9/16)
	set_meta("practice_job",41)
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.solo.follow = false
	g.solo.assist = false
	g.album.enabled = false
	await tick()
	if not g.book.memory_only or g.cloud or g.link.active:
		quit(1)
		return
	g.life.preferences.apply([lens,lens,lens,lens,0])
	if picked.is_empty():
		for key in shots(): picked.append(key)
	for v in picked: await shot(v)
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS" if good else "FAIL"," survey frames ",count," size ",root.size)
	quit(int(not good))
