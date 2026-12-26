extends "res://tests/lag_lift.gd"
const Walk = preload("res://tests/live_roof.gd")

func people(delay:int):
	reset_network(delay)
	var first := Walk.new()
	var second := Walk.new()
	g.configure_work(g.Job.TEST_YARD,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var car: Rig = yard.rigs[Rig.MINI]
	var received := 0
	for tick in 2200:
		frames += 1
		await physics_frame
		pump_network()
		var d0 := first.step(g,0,DT,send_host)
		var d1 := false
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			d1 = second.step(peer,1,DT,send_guest)
			var copy: Rig = peer.site.rigs[Rig.MINI]
			if copy.dynamics.standing==2:
				check(copy.dynamics.load_kg==140. and not peer.seat.has(true),"two free riders")
				received += 1
		g.tick(DT)
		if not rejoined and received>=15 and first.phase==2:
			rejoined = true
			queue.clear()
			commands.clear()
			g.on_packet("-",PackedByteArray())
			var points := [g.players[0].position,g.players[1].position]
			for step in 180: await physics_frame
			for p in 2: check(points[p].distance_to(g.players[p].position)<.003,"frozen")
			g.start_play()
			peer.start_play()
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2: report("F",g.live_frame())
		if d0 and d1:
			check(not g.seat.has(true) and not peer.seat.has(true) and rejoined and received>=20 and dropped>20,"resume without changing seat")
			check(car.dynamics.standing==0 and car.dynamics.load_kg==0. and g.book.data.rows.is_empty(),"no ghosts or rewards")
			print("Roof ",delay*2000/60,"ms views ",received," dropped ",dropped)
			return
	check(false,"roof timeout "+str([delay,first.phase,second.phase]))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for delay in [15,18,21,30]:
		await people(delay)
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms roof pressure, reconnect and release")
	quit(int(errors>0))
