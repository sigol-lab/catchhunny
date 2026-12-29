extends "res://tests/render_route.gd"
## Same fixture on both revisions. Leave the camera in the original town
## and walk the partner elsewhere. No image readback, editor or vsync.
const Ground = preload("res://village/backroads.gd")
func start():
	if DisplayServer.get_name()=="headless" or Engine.max_fps>300:
		quit(1)
		return
	set_meta("practice_job",41)
	var t := Time.get_ticks_msec()
	root.add_child(g)
	g.solo.follow = false
	g.solo.assist = false
	await RenderingServer.frame_post_draw
	load_ms = Time.get_ticks_msec()-t
	await ticks(104)
	check(g.solo and g.book.memory_only and not g.link.active and not g.cloud,"no external save")
	RenderingServer.frame_post_draw.connect(post)
	watch = true
	record("home")
	await ticks(154)
	section = ""
	var dest := Vector2(-740.,-1046.)
	g.players[1].position = Vector3(dest.x,Ground.elevation(dest)+.11,dest.y)
	g.players[1].velocity = Vector3.ZERO
	g.players[1].reset_physics_interpolation()
	await ticks(108)
	record("apart")
	var physics := []
	var bytes0 := 0
	for i in 358:
		await physics_frame
		physics.append(roundi(1e6*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)))
		if i%18==0: bytes0 = maxi(bytes0,g.live_frame().size())
	watch = false
	RenderingServer.frame_post_draw.disconnect(post)
	physics.sort()
	var distance0 := g.players[0].position.distance_to(g.players[1].position)
	print("Separation ",distance0," physics_us ",physics[179],"/",physics[340],"/",physics[-1]," packet ",bytes0)
	check(g.job==41 and distance0>1100. and bytes0>0 and bytes0<=1076,"distant partner and packet size")
	stats()
	if not errors: print("PASS no follow, two distant districts")
	g.close_game()
