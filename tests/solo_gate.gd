extends "res://tests/solo_rigs.gd"
## Use the same F5 layout, keyboard events, work trigger and controls as
## the normal Solo launcher. Never move a vehicle in the test.
func start():
	await stage(41)
	await press(KEY_F5)
	var matches := 0
	var occupied := []
	for b in g.solo.chooser.get_children():
		if not b is Button: continue
		for rect in occupied: check(not rect.intersects(b.get_global_rect()),"overlap "+b.text)
		var bounds: Rect2 = b.get_global_rect()
		occupied.append(bounds)
		check(g.solo.chooser.get_global_rect().encloses(bounds),"menu bounds")
		if b.text.contains("현장 통과"): matches += 1
	check(matches==1,"one new layout")
	await show_frame("gate-choices")
	await press(KEY_ESCAPE)
	await launch(Layout.GATE)
	var s = g.street()
	var shown = g.visit.preview.site
	var car: V = s.rigs[3]
	var lift: V = s.rigs[8]
	check(s.ticket==14 and lift.pilot==0 and not s.issued.has(true),"barn, real village forklift")
	await second()
	await press(KEY_Q)
	await hold(KEY_W,121)
	await frames(18)
	check(car.dynamics.mode==D.FORKS and car.pilot==1 and car.position.y>1.87,"occupied car firmly supported")
	await press(KEY_Q)
	await hold(KEY_W,292)
	await frames(84)
	print("Parked inside ",g.job," delta ",lift.position-s.gate()," height ",car.position.y," seats ",g.seat)
	check(is_instance_valid(shown) and g.site==shown and shown.game==g,"same field at the gate")
	check(g.job==14 and g.street_plot and lift.position.z<s.gate().z-2. and s.working.is_empty(),"gate remains active")
	check(g.seat==[true,true] and car.dynamics.mode==D.FORKS and lift.dynamics.load_id==3,"no surprise drop")
	check(g.on_road(0) and g.on_road(1) and g.at_site(0) and g.at_site(1),"town controls at work")
	check(g.counting_time() and g.elapsed>1. and g.waybill.earnings(g).contains("보너스"),"bonus clock advances inside")
	check(g.waybill.summary_only(g) and g.waybill.partner().contains("현장"),"compact active job")
	check(s.path.route.is_empty() and not s.compass.visible and s.path.remaining==0. and not s.path.destination.is_finite(),"stop U-turn at active lot")
	check(g.road_hud.visible and g.road_hud.gauge_bounds.position.y>0,"gauge remains without directions")
	await show_frame("gate-in")
	s.goal = s.depot_point()+s.datum
	await frames(8)
	check(not s.path.route.is_empty() and s.path.remaining>100. and not g.waybill.summary_only(g),"manual route still works")
	s.goal = Vector3.INF
	await frames(8)
	check(s.path.route.is_empty(),"dismiss manual route")
	await press(KEY_F2)
	await press(KEY_F)
	check(g.my==1 and g.mounted_body(1)==car and g.seat[1],"exit blocked in air")
	await press(KEY_F2)
	await press(KEY_Q)
	await hold(KEY_S,154)
	await frames(34)
	check(car.position.y<.04 and not lift.dynamics.engaged(),"set down")
	await press(KEY_Q)
	await press(KEY_F2)
	await press(KEY_F)
	check(g.seat==[true,false],"car exit")
	await press(KEY_F2)
	await hold(KEY_S,114)
	await frames(107)
	print("Retreat ",g.mounted_body(0).position-s.gate()," transfer ",s.transfers)
	check(s.working.has(8) and not lift.available and g.mounted_body(0)!=lift and g.seat[0],"handoff with no cargo")
	await press(KEY_F)
	check(not g.seat.has(true),"leave work vehicle")
	intact()
	set_meta("practice_layout",Layout.FREE)
	await reset(41)
	check(g.solo.follow and g.site.ticket<0 and g.site.rigs[8].dynamics.load_id<0 and g.site.rigs[3].position.y<.01 and not g.book.data.has("visit"),"reset isolated")
	intact()
	if not errors: print("PASS F5 village entrance, F2, occupied car, drive, unload, switch to job controls, fresh town")
	g.sound.stop_all()
	g.queue_free()
	for j in 5: await process_frame
	quit(int(errors>0))
