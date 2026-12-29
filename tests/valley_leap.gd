extends "res://tests/valley_arms.gd"

func start():
	await start0()
	if errors: return await end("")
	# Stage top is at 2.106. Grab the lip at the peak of an unassisted jump.
	at0(0,Vector2(-3.,-2.498),PI)
	at0(1,Vector2(-3.,-4.694),0.,2.26)
	await run_for(24)
	right()
	key(KEY_SPACE)
	var peak := 0.
	for t in 94:
		await step(Vector2.UP)
		peak = maxf(g.players[0].position.y,peak)
		if team.mode[0]==Team.LEDGE: break
	await run_for(26)
	print("CHECK hanging ",[team.mode,peak,g.players[0].position,g.players[1].position,g.players[0].velocity,team.edge,team.face,team.keys])
	check(team.mode[0]==Team.LEDGE and g.players[0].position.y>.62 and peak<1.3,"real lip grab")
	if errors: return await end("")
	await shot("36-save",g.players[0].position+Vector3(0,1.,-.294),g.players[0].position+Vector3(-3.44,2.66,3.632))
	switch(1)
	var pull: String = team.token(1,"lift",1,87,0)
	team.request(pull)
	check(team.mode[1]==Team.LATCH,"can take hand")
	for t in 101:
		await step(Vector2.ZERO,Vector2.UP if t<18 else Vector2.ZERO)
		if not team.mode[0]: break
	await run_for(15)
	print("CHECK saved ",[g.players[0].position,g.players[1].position,team.mode,team.remaining])
	check(g.players[0].position.y>1.98 and g.players[0].is_on_floor() and team.mode==[0,0],"hand rescue")
	if errors: return await end("")
	switch(0)
	at0(0,Vector2(1.56,-.36),0.)
	at0(1,Vector2(.386,-.28),0.)
	await run_for(36)
	mouse(true,CENTER,MOUSE_BUTTON_RIGHT)
	await run_for(27)
	check(team.mode[0]==Team.BRACE,"preparation")
	g.decide(1,"jump")
	var high := 0.
	for t in 88:
		await step()
		high = maxf(g.players[1].position.y,high)
	mouse(false,CENTER,MOUSE_BUTTON_RIGHT)
	check(high>2.31 and team.caught[0]==1,"jump assist "+str([high,team.mode,g.players[1].position]))
	await run_for(54)
	# The helper can brace again as the jumper descends.
	at0(0,Vector2(1.521,-.315))
	at0(1,Vector2(.444,-.381),0.,3.81)
	right()
	await run_for(71)
	check(team.caught[0]==2 and g.hit[1]<=.01,"save falling partner "+str([team.caught,g.players[1].position]))
	g.request("pose/0")
	await run_for(53)
	g.request("pose/31")
	await run_for(23)
	check(g.playtime.kind[1]==Play.Act.PERCH and g.players[1].position.y>.91,"perch")
	await shot("36-perch",g.players[0].position+Vector3.UP*1.12,g.players[0].position+Vector3(2.723,2.,3.753))
	switch(1)
	key(KEY_SPACE)
	var jump0 := .0
	for t in 58:
		await step()
		jump0 = maxf(jump0,g.players[1].position.y)
	check(jump0>2.15 and g.players[1].collision_layer==8,"spring off shoulders "+str(jump0))
	await end("3.6 wall catch from %.2f, pull to 2.1m, kick-up %.2f, catch falling partner, shoulder launch %.2f"%[peak,high,jump0])
