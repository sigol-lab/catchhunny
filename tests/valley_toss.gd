extends "res://tests/valley_arms.gd"

func start():
	await start0()
	if errors: return await end("")
	at0(1,Vector2(-4.873,8.012),PI)
	await run_for(18)
	click()
	await run_for(95)
	var carrier = haul.body(BASE)
	check(carrier.position.y>.874 and carrier.angular_velocity.length()<.61,"stable small load before release")
	check(haul.grip[0]==BASE,"take")
	switch(1)
	right()
	await run_for(7)
	check(team.mode[1]==Team.READY,"receiving")
	switch(0)
	key(KEY_G)
	var top := 0.
	var far := 0.
	for t in 109:
		await step()
		var b = haul.body(BASE)
		top = maxf(top,b.linear_velocity.length())
		far = maxf(far,b.position.z-field.y-T.GEAR[0].y)
		if haul.grip[1]==BASE: break
	check(top>6. and far>1.43 and haul.grip[1]==BASE and haul.grip[0]<0 and team.caught[1]==1,"catch "+str([top,far,haul.grip,team.mode,team.caught,haul.body(BASE).position]))
	await run_for(25)
	check(haul.left[1] and haul.body(BASE).position.y>.74,"ready in offhand")
	switch(1)
	right()
	await run_for(9)
	check(not haul.busy(1),"let go")
	if errors: return await end("")
	var start1 := Vector2(.842,3.94)
	at0(0,start1)
	await run_for(18)
	for j in 76: await step(Vector2.RIGHT)
	var beginx: float = g.players[0].position.x
	check(team.slip[0],"ice")
	await run_for(30)
	var delta: float = g.players[0].position.x-beginx
	check(delta>1.12,"coast "+str([delta,team.balance]))
	at0(0,Vector2(-5.,.1))
	await run_for(12)
	for j in 76: await step(Vector2.RIGHT)
	beginx = g.players[0].position.x
	await run_for(30)
	check(not team.slip[0] and absf(g.players[0].position.x-beginx)<.071,"dry stop")
	await end("3.6 live throw %.2fm/s, flight %.2fm into second hand, ice coast %.2fm vs immediate dry stop"%[top,far,delta])
