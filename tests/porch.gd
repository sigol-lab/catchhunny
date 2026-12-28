extends "res://tests/click.gd"

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.memory_only = true
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(g.Job.VILLAGE,false)
	g.input_delay = .61
	var s = g.site
	var guest := g.players[1] as CharacterBody3D
	var doto: Vector3 = s.residents[1].global_position
	var mover: Vector3 = s.residents[0].global_position
	guest.position = doto+Vector3.BACK*3.32
	await physics_frame
	g.decide(1,"vote6")
	check(g.porch.key=="vote6" and g.votes==[-1,-1],"last step still missing")
	g.decide(1,"vote6")
	g.porch.advance(g,.12)
	guest.position = doto+Vector3.BACK*2.9
	g.porch.advance(g,.1)
	check(g.porch.key.is_empty() and g.votes==[-1,6],"one request at physical range")
	g.decide(0,"decline")
	for interruption in ["moved","timeout","decline","other","round","seat"]:
		guest.position = doto+Vector3.BACK*3.43
		g.decide(1,"vote6")
		check(g.porch.key=="vote6","queued "+interruption)
		match interruption:
			"moved": guest.position.x += 11.
			"timeout": g.porch.advance(g,.7)
			"decline": g.decide(1,"decline")
			"other": g.decide(0,"decline")
			"round": g.round_id += 1
			"seat": g.seat[1] = true
		if interruption!="moved": guest.position = doto+Vector3.BACK*2.
		if g.porch.key: g.porch.advance(g,.2)
		g.seat[1] = false
		if g.porch.key: g.porch.advance(g,.48)
		check(g.porch.key.is_empty() and g.votes==[-1,-1],"abandon "+interruption)
	guest.position = doto+Vector3.BACK*11.
	g.decide(1,"vote6")
	check(not g.porch.key and g.votes==[-1,-1],"no distant requests")
	guest.position = mover+Vector3.BACK*3.62
	g.decide(1,"take/3")
	check(g.porch.key=="take/3" and s.ticket<0,"wait on direct order also")
	guest.position = mover+Vector3.BACK*2.41
	g.porch.advance(g,.16)
	check(s.ticket==3 and not g.porch.key,"direct order when in reach")
	if not errors: print("PASS late guest movement, duplicate, left, expired, either cancellation, round change, seat, distant refusal, individual task")
	quit(int(errors>0))
