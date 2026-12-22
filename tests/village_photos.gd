extends "res://tests/photo_field.gd"
const Step = preload("res://tests/drive_steps.gd")

func photo(tag: String):
	await shot(tag)
	print("draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps=",Engine.get_frames_per_second()," nodes=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.book.path = "res://.tests/travel_photos_%d.json"%OS.get_process_id()
	g.online = true
	g.started = true
	g.enter()
	g.album.folder = "res://.tests/album"
	g.album.enabled = false
	g.configure_work(41,false)
	await physics_frame
	g.cam.follow(g,1)
	await photo("postoffice")
	var s = g.site
	Step.stand(g,0,s.residents[0].position+Vector3(-1,0,1.623))
	g.cam.follow(g,1)
	g.talk_here()
	await photo("offer")
	g.dialogue.cancel()
	g.toggle_map()
	await photo("centre")
	g.toggle_map()
	Step.ask(g,3)
	await photo("offered")
	g.field_ui(9)
	await photo("walkout")
	g.toggle_map()
	await photo("countryside")
	g.toggle_map()
	Step.stand(g,0,s.counter()-Vector3.BACK*0.774)
	Step.stand(g,1,s.counter()+Vector3(2,0,0))
	g.cam.yaw = PI
	g.cam.pitch = 0.43
	g.cam.follow(g,0.99)
	await photo("reception")
	g.decide(0,"grab")
	g.cam.yaw = 2.76
	g.cam.pitch = 0.41
	g.cam.distance = 9.5
	g.cam.follow(g,1)
	await photo("dispatch")
	Step.stand(g,0,s.case_spot(0)-Vector3.BACK*0.81)
	g.decide(0,"grab")
	g.cam.yaw = 0.245
	g.cam.follow(g,0.99)
	await photo("packing")
	s.unhold(0)
	g.site.return_item(s.FIRST_KIT)
	Step.stand(g,0,s.check_in()+Vector3(-0.626,0,10.7))
	Step.stand(g,1,s.check_in()+Vector3(0.926,0,10.15))
	g.cam.yaw = 0.0
	g.cam.follow(g,1)
	await photo("front")
	print("approach ",Step.approach(g))
	g.cam.follow(g,1)
	g.field_ui(8)
	await photo("arrival")
	g.toggle_map()
	await photo("yard_map")
	g.toggle_map()
	g.cam.yaw = PI
	g.cam.follow(g,1)
	await photo("lookback")
	g.set_process(false)
	g.ui.hide()
	aim(Vector3(0,4,16),Vector3(-18,19,21))
	await photo("depot_overview")
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	g.set_process(true)
	g.ui.show()
	g.cam.yaw = 0.0
	g.cam.follow(g,1)
	await photo("return")
	var examples := [0,14,28,43,48] if args.is_empty() else Array(args).map(func(t):return int(t))
	for n in examples:
		Step.ask(g,n)
		Step.stand(g,0,s.gate()+Vector3(0,0,14.9))
		g.cam.follow(g,1)
		await photo("near_%s"%n)
		print("arrival %d "%n,Step.approach(g))
		g.field_ui(9)
		g.cam.follow(g,0.99)
		g.toggle_map()
		await photo("map_%s"%n)
		g.toggle_map()
		g.decide(0,"vote41")
		g.decide(1,"vote41")
		await physics_frame
	g.online = false
	g.started = false
	g.set_process(false)
	g.configure_work(0,true)
	await process_frame
	g.free()
	for i in 6:
		await RenderingServer.frame_post_draw
	quit()
