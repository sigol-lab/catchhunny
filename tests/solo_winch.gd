extends "res://tests/solo_rigs.gd"

func winch():
	await launch(Layout.WINCH)
	var tow = g.site.rigs[V.TOW]
	var car = g.site.rigs[V.MINI]
	await second()
	await press(KEY_Q)
	await hold(KEY_S,88)
	await frames(7)
	print("aim ",tow.tow_pos," ",tow.reach," ",g.road_hud.gauge)
	check(g.road_hud.gauge.get("title","").contains("연결 가능"),"approach front")
	click()
	await frames(10)
	check(tow.dynamics.tow_id==0 and car.dynamics.tow_owner==V.TOW,"front hook")
	if DisplayServer.get_name()!="headless":
		check(tow.cable and tow.cable.visible,"winch line visible")
	await show_frame("winch")
	var start := Vector3(car.position)
	mouse(true)
	await frames(76)
	mouse(false)
	await frames(31)
	print("reel ",tow.position," length ",tow.reach," car ",car.position," owner ",car.dynamics.tow_owner)
	check(car.position.z<start.z-1.05 and car.dynamics.mode==D.ROAD,"winch reel")
	await press(KEY_Q)
	start = car.position
	await hold(KEY_W,58)
	await frames(34)
	print("drive ",tow.position," car ",car.position," speed ",car.speed)
	check(car.position.z<start.z-.7 and car.dynamics.tow_owner==V.TOW,"rolling tow")
	await show_frame("ride")
	await press(KEY_F2)
	check(g.my==1 and g.road_hud.gauge.get("title","").contains("견인"),"trailing gauge")
	await press(KEY_R)
	check(car.dynamics.tow_owner<0 and tow.dynamics.tow_id<0 and g.seat==[true,true],"emergency unhook in car")
	check(not tow.cable or not tow.cable.visible,"stow line")
	await frames(96)
	await press(KEY_F)
	await press(KEY_F2)
	await press(KEY_F)
	check(g.seat==[false,false],"exit")
	intact()

func start():
	await stage(41)
	await winch()
	g.sound.stop_all()
	if DisplayServer.get_name()!="headless": OS.delay_msec(160)
	g.queue_free()
	for j in 4: await process_frame
	if not errors: print("PASS winch with real keys, two drivers, reel, road tow and quick release")
	quit(int(errors>0))
