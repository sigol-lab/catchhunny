extends "res://tests/starlight_rail.gd"
func start():
	await town()
	g.solo.assist = false
	rail = g.life.rail
	tr = g.life.roam
	s = g.street()
	var w = g.life.works
	stand(0,w.bench+Vector2(-.71,1.55))
	await run_for(4)
	w.request("draw/0/0/13/"+w.encoding("남는 판"))
	w.request("build/1/0")
	await run_for(37)
	var cart: RigidBody3D = w.cart()
	check(cart!=null,"make hinged rail")
	if not cart: return await end("")
	var hour = g.life.heirloom
	var clock: Dictionary = hour.BLANK.duplicate(true)
	clock.won = 1
	clock.runs = 1
	check(hour.save(0,clock),"clock-first fixture")
	await tap(1,0,0)
	# Place the tool on the inspection pad instead of touching it again.
	cart.position = A.ground(A.CHECK,.213)
	cart.rotation = Vector3.ZERO
	cart.linear_velocity = Vector3.ZERO
	await run_for(84)
	check(rail.repaired(0),"weight check "+str([rail.sheet(),cart.position,cart.mass]))
	# The input replay ticks as host. Switch to the visitor's camera before
	# inspecting the clock since 1P is still at the distant workbench.
	check(rail.art.stations[0].is_empty(),"no host station trim")
	switch(1)
	await frames(4)
	check(is_instance_valid(rail.art.stations[0].get("clock")),"early clock from 2P")
	switch(0)
	var xz: Vector2 = rail.contact(2,0)+Vector2(.0,2.32)
	cart.position = A.ground(xz,.122)
	cart.rotation = Vector3.ZERO
	cart.sleeping = false
	stand(0,xz+Vector2(-1.3,0))
	await run_for(57)
	check(rail.sheet().jack==0,"no folded support")
	switch(0)
	w.request("wing/"+str(w.rev()))
	await run_for(43)
	check(w.opened() and rail.sheet().jack==1,"reuse platform support "+str([w.sheet(),rail.sheet(),cart.position,cart.basis.y,cart.linear_velocity,rail.where(0)]))
	stand(1,rail.mid(0,Vector3(-14.4,.0,.88)))
	for k in 208:
		if rail.here(1).y< -1033.: break
		await step(Vector2.ZERO,Vector2.UP)
	check(rail.where(1).y>17.737 and rail.here(1).y< -1033.,"walk onto ramp "+str(rail.where(1)))
	await end("4.8 old clock present, pressure pad from free cargo, hinged support reuse, walk onto platform")
