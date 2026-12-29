extends "res://tests/valley_arms.gd"

func point_at(limb: int) -> Vector2:
	var camera = g.cam
	var other: Node3D = g.players[1]
	var side := -1 if limb%2==0 else 1
	var spot := other.to_global(Vector3(side*(.439 if limb<2 else .197),.924 if limb<2 else .224,.027))
	var aim := other.global_position+Vector3.UP*.753
	camera.global_position = aim+Vector3(.05,1.046,3.918)
	camera.look_at(aim)
	camera.reset_physics_interpolation()
	return camera.unproject_position(spot)

func start():
	await start0()
	if errors: return await end("")
	at0(0,Vector2(.2,.147))
	at0(1,Vector2(1.713,.147))
	await run_for(24)
	mouse(true,point_at(0))
	await run_for(23)
	check(team.hold[0][1]==0 and team.mode[0]==Team.LATCH,"wrist "+str([team.hold,team.mode,g.playtime.kind,g.players[1].position]))
	if errors: return await end("")
	var pos: Vector3 = g.players[1].position
	var first: int = team.keys[0][1]
	mouse(true,point_at(1),MOUSE_BUTTON_RIGHT)
	await run_for(27)
	check(team.hold[0].min()>=0,"two different limbs")
	mouse(false,CENTER,MOUSE_BUTTON_RIGHT)
	check(team.hold[0]==[-1,0],"release one limb")
	team.request(team.token(0,"open",1,first+182))
	check(team.hold[0][1]==0,"out-of-order release")
	for t in 59: await step(Vector2.LEFT)
	var d: float = pos.x-g.players[1].position.x
	print("CHECK tow ",[pos,g.players[1].position,team.mode,team.hold,team.tension])
	check(d>1.38 and team.mode[0]==Team.LATCH,"drag partner")
	mouse(false)
	await run_for(6)
	g.decide(1,"gentle")
	mouse(true,point_at(3))
	await run_for(27)
	check(team.mode[0]==Team.NONE,"opt out")
	mouse(false)
	g.decide(1,"gentle")
	await run_for(104)
	at0(0,Vector2(.2,.147))
	at0(1,Vector2(1.613,.147))
	await run_for(12)
	mouse(true,point_at(3))
	await run_for(24)
	check(team.hold[0][1]==3,"ankle")
	var rag := .0
	for j in 50:
		await step(Vector2.LEFT)
		rag = maxf(rag,g.hit[1])
	mouse(false)
	check(rag>.585 and team.mode[0]==Team.NONE,"stumble and release "+str([rag,team.tension]))
	await run_for(107)
	at0(0,Vector2(.2,.147))
	at0(1,Vector2(1.491,.147))
	await run_for(21)
	click(point_at(1))
	await run_for(25)
	check(g.playtime.kind==[Play.Act.LINK,Play.Act.LINK],"quick hand hold")
	var gap := 0.
	pos = g.players[1].position
	for j in 69:
		await step(Vector2.RIGHT)
		gap = maxf(gap,g.players[1].position.distance_to(g.players[0].position))
	check(g.players[1].position.distance_to(pos)>1.28 and gap<2.3,"balanced walk")
	await end("3.6 direct wrist and ankle mouse contacts, %.2fm arm drag, safety release, ankle stumble %.3fs, linked walk"%[d,rag])
