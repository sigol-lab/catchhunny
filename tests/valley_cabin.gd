extends "res://tests/valley_camper.gd"

func join(p: int):
	switch(p)
	here(p,van.to_global(Vector3(-2.008 if not p else 2.008,.05,van.spec[5])))
	await run_for(13)
	key(KEY_F)
	await run_for(9)
	check(g.seat[p],"board "+str(p))

func start():
	await town()
	s = g.street()
	g.solo.assist = false
	g.book.data.cash = 6350
	c = g.life.coach
	h = g.life.haul
	await rebuild(0)
	if errors: return await end("")
	await take_out()
	if errors: return await end("")
	van.position = Vector3(608,.02,-12.)
	van.rotation.y = PI*.5
	van.force_update_transform()
	van.update_gear()
	here(0,van.to_global(Vector3(-2.16,.07,.54)))
	here(1,van.to_global(Vector3(2.16,.07,.54)))
	await run_for(8)
	for j in 3: call_it("open",str(j))
	check(c.outside==7,"deployed")
	await shot("33-day",van.to_global(Vector3(.87,1.83,.24)),van.to_global(Vector3(10.6,5.52,8.11)))
	await join(0)
	await join(1)
	switch(0)
	var m = c.rider_space
	check(m.belt and m.seat==0 and m.rider==1,"belted and on sofa")
	var old: Vector3 = van.position
	for j in 193: await step(Vector2(0,-1))
	print("CHECK van at speed ",van.speed," kg ",van.dynamics.load_kg," seating ",m.network())
	var speed: float = van.speed
	check(c.outside==0 and speed>4.9 and van.dynamics.load_kg>=270.,"weight and automatic retraction")
	await shot("33-road",van.to_global(Vector3(0,1.66,0)),van.to_global(Vector3(9.,4.62,-7.9)))
	await run_for(120)
	check(m.bodies.back().pin and absf(m.flip)<.001 and m.bodies.back().at==m.bodies[0].at,"belt holds")
	check(m.bodies[1].at.y<-.41,"escaped fridge "+str(m.network()))
	switch(1)
	key(KEY_Q)
	await run_for(7)
	check(not m.belt,"unbuckle via strap")
	switch(0)
	for j in 205: await step(Vector2(.06 if j>90 and j<99 else 0.,-1))
	var peak := .0
	var advanced := .0
	for j in 133:
		await step()
		peak = maxf(peak,absf(m.flip))
		advanced = maxf(advanced,1.1-m.bodies.back().at.y)
		if j==57:
			g.my = 1
			await step()
			g.my = 1
			c.advance(.00001)
			c.after_drive(.00001)
			await shot("33-roll",van.to_global(Vector3(0,1.57,1.196)),van.to_global(Vector3(2.98,7.4,4.72)))
			g.my = 0
	check(peak>.5 and advanced>.39,"body rolled on brake %.3f  %.3f"%[peak,advanced])
	check(m.bodies[0].at.distance_to(Vector2(-.58,1.1))<.003,"anchored sofa")
	check(van.position.distance_to(old)>23.,"mileage")
	call_it("mount","0")
	check(c.installed(),"cannot pop occupied shell")
	var chart: Array = m.network()
	c.read({"v":c.rev(),"flags":0,"run":[3,0,-1,90003,0,0,0],"rest":0})
	check(chart==m.network(),"bad position packet")
	switch(1)
	key(KEY_F)
	await run_for(27)
	switch(0)
	key(KEY_F)
	await run_for(27)
	check(not g.seat.has(true),"disembarked")
	g.life.checkpoint()
	check(c.record().rooms[0][1][2]<-41,"commit fridge position "+str(c.record()))
	await end("3.3 final speed %.2fm/s, sofa restrained, fridge slid, rider moved %.2fm, rolled %.2frad, both off, checkpoint"%[speed,advanced,peak])
