extends "res://tests/photo_field.gd"
## Native diagnostic. Report frames without using screenshot reads or the
## user's book. Compare each location with the street and its shadows alone.
const D = preload("res://tests/drive_steps.gd")

func sample(tag: String):
	for i in 5:
		await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	for i in 36:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec()-start)*0.001/36
	print("%s   %.2f ms    %.0f draws   %.0f primitives"%[tag,ms,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])

func compare(tag: String,town):
	await sample(tag)
	g.day_sun.shadow_enabled = false
	await sample("  without shadows")
	town.land.hide()
	await sample("  without landscape")
	town.land.show()
	g.day_sun.shadow_enabled = true

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.book.path = "res://.tests/diagnostic_%d.json"%OS.get_process_id()
	g.online = true
	g.started = true
	g.enter()
	g.album.enabled = false
	g.configure_work(41,false)
	await physics_frame
	g.cam.follow(g,1)
	var town = g.site
	await compare("square",town)
	for id in [0,48,43]:
		D.ask(g,id)
		D.stand(g,0,town.gate()+Vector3(0,0,14.9))
		g.cam.follow(g,1)
		await sample("porch "+str(id))
		var issue := D.approach(g)
		if issue:
			print("FAIL "+issue)
			quit(1)
			return
		g.cam.follow(g,1)
		await compare("work "+str(id),town)
		g.decide(0,"vote41")
		g.decide(1,"vote41")
		await physics_frame
	g.started = false
	g.online = false
	g.set_process(false)
	g.configure_work(0,true)
	await process_frame
	g.free()
	for i in 6:
		await RenderingServer.frame_post_draw
	quit()
