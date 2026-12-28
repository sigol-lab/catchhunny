extends SceneTree
## Measure complete engine frames, including presentation, on real hardware.
## Use a hidden, unthrottled window and the same 60 Hz script in both builds.
## The paths are ordinary local roads or visitor areas. Never open a save.
const SCENES := {
	"square":Vector3(0,.05,5.8),
	"road":Vector3(24,.05,-8.2),
	"wheel":Vector3(-101,.05,485.),
	"market":Vector3(1064,.05,-205.)
}
const WARM := 120
const COUNT := 440
var g := preload("res://yard.gd").new()
var args := OS.get_cmdline_user_args()
var prior := "--previous" in args
var ok := true

func _initialize():
	call_deferred("start")

func spots() -> Dictionary:
	return SCENES

func before_draw():
	pass

func frame():
	await physics_frame
	g._physics_process(1./60)
	g._process(1./60)
	before_draw()
	await RenderingServer.frame_post_draw

func sample(label0: String,mode: int):
	var anchor: Vector3 = spots()[label0]
	if not prior: g.get("life").preferences.apply([mode,mode,mode,mode,0])
	for p in 2:
		var a = g.players[p]
		a.position = anchor+Vector3.RIGHT*(p*1.92-.96)
		a.velocity = Vector3.ZERO
		a.force_update_transform()
		a.reset_physics_interpolation()
	g.cam.start_view()
	for t in WARM: await frame()
	var timings := PackedInt64Array()
	var calls := PackedInt64Array()
	var triangles := PackedInt64Array()
	var start0 := Time.get_ticks_usec()
	var last := start0
	var stalls := 0
	var long_frames := 0
	for _i in COUNT:
		await frame()
		var now := Time.get_ticks_usec()
		var duration := now-last
		if duration>16667: stalls += 1
		if duration>33333: long_frames += 1
		timings.append(duration)
		last = now
		calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		triangles.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	timings.sort()
	calls.sort()
	triangles.sort()
	var median := COUNT/2
	var n := COUNT
	var summary := {
		"spot":label0,"grade":mode,"n":n,"avg_us":(last-start0)/n,
		"median_us":timings[median],"p95_us":timings[n*95/100],"p99_us":timings[n*99/100],
		"over16":stalls,"over33":long_frames,"max_us":timings[-1],
		"calls":calls[median],"primitives":triangles[median],"nodes":get_node_count(),
		"memory":OS.get_static_memory_usage(),"crew":str(g.players[0].position),"camera":str(g.cam.position)
	}
	print("Viewport ",JSON.stringify(summary))
	if g.job!=41 or g.players[0].position.distance_to(anchor)>8. or calls[median]<50 or triangles[median]<10000:
		print("FAIL viewpoint ",label0)
		ok = false

func start():
	if DisplayServer.get_name()=="headless" or not "--tour" in args:
		print("FAIL use GPU and --tour")
		quit(1)
		return
	# A desktop work area can silently clamp the initial window height.
	# Resize before scene creation, then read the actual GPU image once,
	# outside all timed sections. Never relabel a smaller render.
	for opt in args:
		if opt.begins_with("--frame-size="):
			var size := opt.trim_prefix("--frame-size=").split("x")
			root.size = Vector2i(int(size[0]),int(size[1]))
	set_meta("practice_job",41)
	var start0 := Time.get_ticks_usec()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.solo.follow = false
	g.solo.assist = false
	await frame()
	if root.get_texture().get_image().get_size()!=root.size:
		print("FAIL GPU image size differs from requested viewport")
		ok = false
	print("Start us ",Time.get_ticks_usec()-start0," pixels ",root.size," msaa ",root.msaa_3d," physics ",Engine.physics_ticks_per_second)
	if not g.solo or not g.book.memory_only or g.cloud or g.link.active or Engine.physics_ticks_per_second!=60:
		print("FAIL isolated practice")
		quit(1)
		return
	var modes := [1] if prior or "--standard" in args else [1,0,2]
	for mode in modes:
		for label0 in spots(): await sample(label0,mode)
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	await process_frame
	if ok: print("PASS unthrottled 3D frame samples")
	quit(int(not ok))
