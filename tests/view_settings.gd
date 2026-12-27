extends "res://tests/road.gd"
var gpu := DisplayServer.get_name()!="headless"
var opt

func sample(label: String):
	if not gpu: return
	for k in 7: await RenderingServer.frame_post_draw
	var wall := Time.get_ticks_usec()
	for i in 38: await RenderingServer.frame_post_draw
	var elapsed := (Time.get_ticks_usec()-wall)*.001/38.
	print("View ",label," avg ms=",snappedf(elapsed,.01)," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func start():
	await town()
	var ui = g.life.journal
	opt = g.life.preferences
	check(opt.storage.is_empty() and opt.values()==opt.STOCK,"safe launch")
	opt.storage = "res://.tests/road20/settings"+str(OS.get_process_id())+".cfg"
	var book: Dictionary = g.book.data.duplicate(true)
	var rate := Engine.physics_ticks_per_second
	var s = g.street()
	var id := 5
	place(1,s.pets.animals[id].pos+Vector2.DOWN*1.39)
	await frames(5)
	var body = s.contacts.users[s.traffic.N+id]
	check(body.active and not s.pets.animals[id].node.visible,"distant 2P contact")
	var before := g.life.packed_at
	for mode in [2,0,1]:
		key(KEY_N)
		ui.select(7)
		key(KEY_1)
		await frames(2)
		check(opt.values()==[mode,mode,mode,mode,0],"preset "+str(mode))
		if mode==0: await shot("quality16")
		key(KEY_ESCAPE)
		await frames(6)
		check(g.day_sun.shadow_enabled==(mode>0) and body.active and root.msaa_3d==[0,2,3][mode],"local rendering without changing contact")
		check(Engine.physics_ticks_per_second==rate and g.life.packed_at==before,"simulation independence")
		await sample(opt.GRADES[mode])
	key(KEY_N)
	ui.select(7)
	key(KEY_2)
	key(KEY_3)
	key(KEY_3)
	key(KEY_4)
	key(KEY_RIGHT)
	key(KEY_1)
	key(KEY_2)
	check(opt.values()==[2,0,2,2,1] and Engine.max_fps==60,"mix")
	opt.apply(opt.STOCK)
	opt.restore()
	check(opt.values()==[2,0,2,2,1],"disk")
	key(KEY_3)
	key(KEY_ESCAPE)
	check(opt.values()==opt.STOCK and Engine.max_fps==0 and book==g.book.data,"reset and no save impact")
	g.configure_work(10,false)
	await frames(5)
	if g.route.panels.is_empty():
		check(false,"fixture glass")
	else:
		for index in 3:
			opt.apply([1,index,1,1,0])
			g.route.set_glass(0,false)
			var n: int = g.route.fragments.size()
			g.route.set_glass(1,true)
			check(g.route.fragments.size()==n+[6,16,24][index] and g.route.panels[0].collision_layer==0 and g.route.shattered==1,"shatter "+str(index))
	opt.apply(opt.STOCK)
	if gpu:
		g.sound.stop_all()
		g.queue_free()
		await process_frame
		await process_frame
		if not errors: print("PASS rendered graphics, presets, both players' collision range and breakable details")
		quit(int(errors>0))
		return
	await end("local display presets, persisted overrides, physics contacts, shards and no shared state changes")
