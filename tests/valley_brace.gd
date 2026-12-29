extends "res://tests/valley_arms.gd"
const V = preload("res://jobs/rig.gd")
var roof
var samples := []

func trial(ground: Vector2,braced: bool):
	roof.position = Chapter.point(ground,.024)
	roof.rotation = Vector3(0,-PI*.5,0)
	roof.speed = 0.
	roof.lateral = 0.
	roof.force_update_transform()
	roof.update_gear()
	roof.controls_cab.raised = false
	roof.dynamics.kick = Vector3.ZERO
	g.footing[1].reset()
	g.impulses[1] = Vector3.ZERO
	here(1,roof.to_global(Vector3(0,3.,-.1)))
	if roof.pilot<0:
		here(0,roof.to_global(Vector3(-1.83,.055,roof.spec[5])))
		await run_for(9)
		key(KEY_F)
	await run_for(67)
	check(g.footing[1].on(roof) and roof.pilot==0,"roof contact starts "+str([g.seat,roof.position,g.players[1].position,roof.kind]))
	if braced:
		switch(1)
		team.request(team.token(1,"guard",0,51))
		switch(0)
	var high := .0
	var frames0 := 0
	var peak := 0.
	for j in 171:
		await step(Vector2.UP if j<95 else Vector2(.36,-.84) if j<127 else Vector2.DOWN)
		if g.footing[1].on(roof):
			frames0 += 1
			peak = maxf(peak,team.balance[1].length())
			high = maxf(high,absf(roof.speed))
	print("CHECK moving deck ",[braced,frames0,peak,high,team.mode,roof.position,roof.rotation,roof.to_local(g.players[1].global_position)])
	check(frames0>158 and peak>.021 and high>6.3,"supported balance")
	samples.append(peak)
	await run_for(131)

func start():
	await start0()
	if errors: return await end("")
	s.bring_out(0,V.MINI)
	roof = s.rigs[8]
	await trial(Vector2(561,-12.),false)
	if not errors: await trial(Vector2(561,-12.),true)
	if not errors: check(samples[1]<samples[0]*.64,"brace reduces roll")
	await end("3.6 startup, corner and hard braking with a real standing rider, lean amplitudes "+str(samples))
