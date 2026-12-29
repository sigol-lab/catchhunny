extends "res://tests/starlight_market.gd"

func start():
	await build()
	j = g.life.journey
	var cash: int = g.book.data.cash
	at(0,Vector3(.0,.0,-3.26))
	await run_for(10)
	await controls(0,"ride")
	switch(0)
	click()
	await run_for(48)
	check(j.running() and c.seats==[0,-1] and not c.aboard(1),"one travelling alone")
	if errors: return await end("")
	var target: int = 3
	var npc: int = D.resident(target)
	Driver.stand(g,1,g.street().residents[npc].position+Vector3.BACK*1.52)
	await run_for(4)
	g.decide(1,"take/3")
	check(g.street().ticket==3,"partner accepted move")
	var start_m: float = rail.meters
	Driver.stand(g,1,g.street().check_in()-Vector3.BACK*.53)
	await run_for(48)
	for i in 38: await step(Vector2.ZERO,Vector2.UP)
	await run_for(4)
	check(g.job==target and not g.on_road(1) and g.on_road(0),"entered alone "+str([g.job,g.on_road(1),g.on_road(0)]))
	check(j.running() and c.seats==[0,-1] and c.aboard(0) and rail.meters>start_m,"seat survives origin shift "+str([rail.pack(),c.seats,c.where(0),c.local_pos(0)]))
	if errors: return await end("")
	var at0: Vector3 = g.grip_world(0,-1)-g.loads[0].basis.x*.64
	g.players[1].position = Vector3(at0.x,.04,at0.z)
	g.players[1].velocity = Vector3.ZERO
	await run_for(4)
	g.decide(1,"grab")
	await run_for(15)
	check(g.grabbing[1]==0 and g.grabbing[0]==-1 and c.sitting(0),"work on sofa "+str(g.grabbing))
	var profile := .0
	var max_frame := 0
	var t0 := Time.get_ticks_usec()
	for i in 360:
		await step(Vector2.ZERO,Vector2.LEFT*.4 if i<26 else Vector2.ZERO)
		if i==50 and g.grabbing[1]>=0: g.decide(1,"grab")
		if i%5: continue
		profile = maxf(profile,c.local_pos(0).distance_to(c.Art.SEAT[0]))
		max_frame = maxi(max_frame,g.live_frame().size())
	print("Split samples 72 gap ",profile," frame ",max_frame," ticks 360 elapsed_us ",Time.get_ticks_usec()-t0)
	check(profile<.01 and max_frame<=1076 and rail.meters-start_m>29. and g.job==3,"train/sofa split")
	await final_curve()
	check(c.sitting(0) and j.sheet().first>=0 and j.sheet().trips==[1,0,0,0],"arrive from other job")
	check(g.job==3 and g.moving_count()==12 and not g.finished and g.book.data.cash==cash,"job untouched")
	await controls(0,"ride")
	check(not c.sitting(0) and c.aboard(0) and g.on_road(0),"leave window in translated world")
	await end("5.0 one rider through scene rebase, second partner taking job and lifting sofa, independent arrival")
