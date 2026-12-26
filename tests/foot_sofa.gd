extends "res://tests/field_replay.gd"

func run():
	viewer.own_world_3d = true
	root.add_child(viewer)
	root.add_child(g)
	viewer.add_child(peer)
	peer.my = 1
	peer.online = true
	for side in [g,peer]:
		side.create_game(false)
		side.setup_work()
	g.book.path = "res://.tests/sofa_foot_%d.json"%Time.get_ticks_usec()
	if from_town:
		if not await Journey.approach(g,0):
			quit(1)
			return
		for i in 240:
			await physics_frame
			for p in 2:
				var gap: Vector3 = at(1.95*(2*p-1),3)-g.players[p].position
				g.motion[p] = (Vector2(gap.x,gap.z)*3.).limit_length()
			g.tick(DT)
			if g.motion[0].length()+g.motion[1].length()<.08: break
		g.motion = [Vector2.ZERO,Vector2.ZERO]
	else:
		g.configure_work(0,false)
		g.visit.prepare_fleet(g)
	for n in 40:
		await physics_frame
		g.tick(DT)
	g.acting = [false,false]
	for p in 2: action(p,"grab")
	for i in 950:
		await physics_frame
		# Set down mid-trip, re-grip in reverse order, then deliver.
		if i==151 or i==217:
			action(1,"grab")
			action(0,"grab")
		if i==206:
			if g.carried!=[0,0] or not g.book.data.rows.is_empty():
				print("FAIL roadside payment")
				quit(1)
				return
		for p in 2:
			var d: Vector3 = g.RUG+at(1.93*(2*p-1),0)-g.players[p].position
			g.motion[p] = Vector2(d.x,d.z).limit_length()
			if i<36 or (i>=137 and i<245): g.motion[p] = Vector2.ZERO
		g.tick(DT)
		if i==33 and g.carried!=[-1,1]:
			print("FAIL grip ",g.carried)
			quit(1)
			return
		if i>100 and absf(g.sofa.position.z-g.RUG.z)<.14 and g.carried[0]:
			action(1,"grab")
			action(0,"grab")
		if g.finished: break
	sync()
	if g.finished and not g.parked and not g.belted and g.book.data.rows.size()==1 and g.book.data.cash==g.Atlas.payment(0,g.elapsed) and not g.truck.visible:
		print("PASS sofa carried direct, one payment")
		if "--round-trip" in OS.get_cmdline_user_args():
			if not await preload("res://tests/homeward.gd").check_trip(g):
				quit(1)
				return
		quit()
	else:
		print("FAIL ",g.sofa.position,g.carried)
		quit(1)
