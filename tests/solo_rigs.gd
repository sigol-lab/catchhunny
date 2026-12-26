extends "res://tests/solo.gd"
## Use real viewport keyboard and mouse events. No placement, seat mutation,
## work commands or physics shortcuts are allowed outside the in-game preset.
const Layout = preload("res://net/practice.gd")
const V = preload("res://jobs/rig.gd")
const D = preload("res://jobs/chassis.gd")

func show_frame(label: String):
	if DisplayServer.get_name()=="headless": return
	for j in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tests/solo-"+label+".png")

func press(code: Key,delay:=4):
	key(code)
	await frames(delay)

func hold(code: Key,count: int,drag:=false):
	if drag: mouse(true)
	for state in [true,false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = state
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		if state: await frames(count)
	if drag: mouse(false)

func launch(layout: int):
	var scene := 41 if layout in [Layout.TRANSFER,Layout.CREST,Layout.FREIGHT,Layout.GATE] else 40
	set_meta("practice_layout",layout)
	await reset(scene)
	check(not g.solo.follow and g.my==0,"preset starts with crew waiting")
	check(not g.seat.has(true),"no pre-filled seat")
	await press(KEY_F)
	check(g.seat[0],"board primary "+str(layout))

func second(side:=true):
	await press(KEY_F2)
	await press(KEY_F)
	check(g.my==1 and g.seat==[true,true],"switch seats without AI input")
	if side: await press(KEY_F2)

func intact():
	check(not g.cloud and not g.link.active and not g.book.cloud and not g.album.remote and g.book.memory_only,"practice remains isolated")
	check(g.book.data.cash==100000 and g.book.data.rows.is_empty(),"practice no charges")

func lift():
	await launch(Layout.FORK)
	var car = g.site.rigs[V.MINI]
	var lift = g.site.rigs[V.FORK]
	await second()
	await press(KEY_Q)
	check(g.road_hud.gauge.get("title","").contains("정렬"),"aligned forks")
	await hold(KEY_W,116)
	await frames(8)
	print("lift ",lift.height," car ",car.position," mode ",car.dynamics.mode)
	check(car.dynamics.mode==D.FORKS and car.position.y>1.82 and car.pilot==1,"actual lift")
	await press(KEY_F2)
	await press(KEY_F)
	check(g.seat[1] and g.road_hud.gauge.get("title","").contains("운반"),"occupied exit blocked")
	check(g.road_hud.driver_label(g,1,car)=="조작 대기" and not g.keys_label.visible,"no passenger boost or duplicated legend")
	await show_frame("guest")
	await press(KEY_R)
	check(g.seat==[true,false] and not g.players[1].position.is_equal_approx(car.position),"R escape")
	await press(KEY_F2)
	await hold(KEY_S,129)
	await frames(30)
	check(car.dynamics.mode==D.ROAD and not lift.dynamics.engaged() and lift.pilot==0,"return to ground")
	intact()

func swing():
	await launch(Layout.SWING)
	var car = g.site.rigs[V.MINI]
	await second()
	await press(KEY_Q)
	await press(KEY_G)
	await hold(KEY_W,6)
	await hold(KEY_D,33)
	await frames(112)
	print("swing ",car.position," ",car.dynamics.mode)
	check(car.dynamics.mode==D.OVERTURNED and car.pinned,"rollover with human inputs")
	await press(KEY_F2)
	await press(KEY_R,9)
	check(car.pilot==1 and car.dynamics.mode==D.ROAD and car.basis.y.y>.98,"crew recovers")
	await press(KEY_F)
	check(not g.seat[1] and g.seat[0],"exit after recovery")
	intact()

func transfer():
	await launch(Layout.TRANSFER)
	var car = g.site.rigs[3]
	var crane = g.site.rigs[8]
	var tipper = g.site.rigs[9]
	await second()
	check(crane.pilot==0 and tipper.pilot==1,"transfer crew at doors")
	await press(KEY_Q)
	await hold(KEY_W,67,true)
	await hold(KEY_W,60)
	await frames(210)
	click()
	await hold(KEY_W,196,true)
	print("hoist ",crane.height," car ",car.position," mode ",car.dynamics.mode)
	check(car.dynamics.mode==D.HOOK and car.position.y>2.4,"hook")
	await hold(KEY_A,96)
	await frames(224)
	await press(KEY_G,66)
	print("bed ",car.position," mode ",car.dynamics.mode)
	check(car.dynamics.mode==D.BED and tipper.dynamics.load_id==3,"catch")
	await hold(KEY_D,96)
	await press(KEY_F2)
	await press(KEY_Q)
	await hold(KEY_W,80)
	check(car.dynamics.mode==D.BED and car.position.y>1.8,"tailgate")
	click()
	await frames(210)
	check(car.dynamics.mode==D.ROAD and tipper.dynamics.load_id<0,"unload")
	intact()

func start():
	await stage(41)
	await press(KEY_F5)
	check(g.solo.chooser.visible,"practice switch")
	for b in g.solo.chooser.get_children():
		if b is Button: check(g.solo.chooser.get_global_rect().encloses(b.get_global_rect()),"button "+b.text)
	await show_frame("layouts")
	await press(KEY_ESCAPE)
	await lift()
	await swing()
	await transfer()
	set_meta("practice_layout",Layout.FREE)
	await reset(41)
	check(g.solo.follow and g.site.rigs[8].kind==V.FORK and g.site.rigs[9].kind==V.PICKUP,"fresh original garage")
	intact()
	if not errors: print("PASS solo layouts, keyboard and mouse, switches, blocked exit, escape, righting, crane to tipper, unload, data isolation")
	g.sound.stop_all()
	if DisplayServer.get_name()!="headless": OS.delay_msec(160)
	g.queue_free()
	for j in 5: await process_frame
	quit(int(errors>0))
