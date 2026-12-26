extends "res://tests/solo_rigs.gd"

func sprint_key(on: bool):
	var e := InputEventKey.new()
	e.keycode = KEY_SHIFT
	e.physical_keycode = KEY_SHIFT
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func leap():
	await launch(Layout.CREST)
	var r = g.site.rigs[3]
	await second()
	check(r.pilot==0 and r.rider==1 and absf(r.speed)<.1,"both boarded at rest")
	sprint_key(true)
	move(true)
	await frames(201)
	move(false)
	sprint_key(false)
	check(r.dynamics.mode==D.FLIGHT and r.position.y-g.floor_at(r.position)>1. and g.road_hud.gauge.get("title","").contains("떠"),"speed over crest")
	await show_frame("crest")
	await press(KEY_F2)
	await press(KEY_F)
	await press(KEY_R)
	check(g.my==1 and g.seat==[true,true] and r.dynamics.mode==D.FLIGHT,"no exit in flight")
	await press(KEY_F2)
	await frames(80)
	print("landed ",r.position," height ",g.floor_at(r.position)," speed ",r.speed," seats ",g.seat)
	check(r.dynamics.mode==D.ROAD and r.speed>15. and g.seat==[true,true],"resume on ground")
	await frames(232)
	check(absf(r.speed)<.21 and absf(r.position.y-g.floor_at(r.position))<.025,"settle")
	await press(KEY_F)
	await press(KEY_F2)
	await press(KEY_F)
	check(not g.seat.has(true),"land and dismount")
	intact()

func start():
	await stage(41)
	await leap()
	g.sound.stop_all()
	if DisplayServer.get_name()!="headless": OS.delay_msec(160)
	g.queue_free()
	for j in 4: await process_frame
	if not errors: print("PASS real F5 crest, two seats, Shift, W, F2, flight locks, coast, land and dismount")
	quit(int(errors>0))
