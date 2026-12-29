extends "res://tests/starlight_rail.gd"
var c
var h
func build():
	await town()
	g.solo.assist = false
	g.solo.follow = false
	rail = g.life.rail
	c = g.life.carriage
	h = g.life.haul
	s = g.street()
	for row in [[1,1],[2,0],[0,0],[0,1],[1,0],[2,1]]: rail.finish(0,row[0],row[1])
	await run_for(12)
	check(rail.ready() and c.active(),"unlocked")
func at(p: int,v: Vector3):
	var a: Vector3 = c.deck.transform*v
	place(p,Vector2(a.x,a.z),a.y+.098)
	g.players[p].rotation.y = c.deck.rotation.y
func controls(p: int,op: String):
	switch(p)
	var before0: Array = c.seats.duplicate()
	check(g.life.intercept(op),"input "+str([op,p,before0,c.local_pos(p),c.cue(p)]))
	await run_for(4)
func prepare_luggage():
	at(0,Vector3(.0,.0,.5))
	await run_for(6)
	switch(0)
	c.request("case/"+str(c.rev()))
	await run_for(5)
	check(c.bag()!=null,"suitcase")
	if not c.bag(): return
	var b: RigidBody3D = c.bag()
	b.global_position = c.deck.to_global(c.Art.STOW+Vector3.UP*.688)
	b.linear_velocity = Vector3.ZERO
	at(0,Vector3(.03,.0,-4.08))
	await run_for(7)
	check(h.deck(55)==63,"rack recognised "+str([b.position,c.deck.to_local(b.global_position),h.units[55].rig]))
	await controls(0,"strap")
	check(h.units[55].rig==63 and c.sheet().bag==2,"Q secured once "+str(c.sheet()))
func start():
	await build()
	if not c.active(): return await end("")
	var money: int = g.book.data.cash
	stand(1,rail.mid(0,Vector3(-6.041,.0,.0)),1.147)
	await run_for(35)
	for j in 181:
		if c.local_pos(1).x>-.33: break
		await step(Vector2.ZERO,Vector2.UP)
	print("Walk-in ",c.local_pos(1)," actual ",c.where(1))
	check(c.aboard(1),"walk through sliding door")
	switch(1)
	click()
	await run_for(6)
	check(g.life.journal.visible,"book at hatch")
	if not g.life.journal.visible: c.show_tab()
	c.show_plan()
	await run_for(3)
	var plan = g.life.journal.drawing
	check(is_instance_valid(plan),"floor planner")
	if not is_instance_valid(plan): return await end("")
	plan.pick(2)
	plan.rotate_plan()
	plan.publish([2,120,180,1,1])
	await run_for(3)
	check(c.rev()==1 and c.cabin.edits==1,"first fitting "+str(c.sheet()))
	c.write_plan(0,0,-1,[9,125,15,0,1])
	check(c.rev()==1,"stale plan")
	for v in [[2,120,180,1,0],[0,0,0,0,1],[11,-111,-33,1,1],[8,122,-484,0,1],[0,127,438,1,0]]:
		check(not c.legal_plan(0,-1,v),"protected space "+str(v))
		c.write_plan(0,c.rev(),-1,v)
	check(c.rev()==1,"no hidden overlap")
	for v in [[8,-112,188,0,0],[11,-118,314,0,1]]:
		check(c.legal_plan(0,-1,v),"available space "+str(v))
		c.write_plan(0,c.rev(),-1,v)
		await run_for(4)
	for i in [0,2,1]:
		c.request("mode/%d/%d"%[c.rev(),i])
		await run_for(2)
		check(c.sheet().kind==i and c.cabin.edits==3,"change use")
	c.request("name/%d/"%c.rev()+c.encoding("다정한 오후"))
	await run_for(6)
	g.life.journal.close()
	check(c.sheet().name=="다정한 오후" and c.cabin.solid.size()==3,"renamed")
	await prepare_luggage()
	rail.request("trial/"+str(rail.stamp))
	check(not rail.running,"no empty trial with baggage")
	at(0,Vector3(0,0,3.261))
	at(1,Vector3(-1.991,0,0))
	await run_for(5)
	await controls(0,"ride")
	check(c.driving(0),"take wheel "+str(c.seats))
	c.request("ring/"+str(rail.stamp))
	check(not rail.running,"doorway blocks departure")
	at(1,Vector3(0,0,-3.247))
	await controls(1,"ride")
	check(c.seats==[2,0],"take seats "+str(c.seats))
	await controls(1,"strap")
	g.cam.follow(g,.016)
	check(c.window[1] and c.deck.to_local(g.cam.global_position).x< -1.212,"window camera "+str([c.window,g.cam.global_position,c.deck.position]))
	switch(0)
	click()
	await run_for(8)
	check(rail.running and not rail.trial,"manual start "+str([rail.pack(),c.pack(),c.gate_safe()]))
	if not rail.running: return await end("")
	var spill := false
	var max_roll := .0
	var gap := .0
	var drift := .0
	var first: Vector3 = c.cabin.frames[1].position
	for n in 332:
		await step(Vector2.UP)
		spill = spill or c.cabin.wet0
		max_roll = maxf(max_roll,c.cabin.roll.length())
		gap = maxf(gap,c.local_pos(1).distance_to(c.Art.SEAT[0]))
		drift = maxf(drift,first.distance_to(c.cabin.frames[1].position))
	var high: float = rail.speed
	await controls(0,"grab")
	await run_for(106)
	check(rail.speed==0. and high>5.84 and rail.brake,"hard brake "+str([high,rail.speed,rail.brake]))
	check(max_roll>.022 and drift>.04 and gap<.182,"sliding, sway and seat "+str([max_roll,drift,gap]))
	check(c.cabin.wet0 and not c.wipe(1),"spill, wait until station")
	print("Braking ",high," sway ",max_roll," unbolted ",drift," seat ",gap," cup ",spill)
	await controls(0,"ride")
	await controls(1,"ride")
	check(not c.sitting(0) and not c.sitting(1),"rise")
	for k in 207: await step()
	check(rail.speed>3. and c.aboard(0) and c.aboard(1),"resident takes over and standing crew "+str([rail.speed,c.local_pos(0),c.local_pos(1)]))
	# Request a recovery with both people on the floor.
	switch(0)
	c.request("abort/"+str(rail.stamp))
	await run_for(10)
	check(not rail.running and rail.dock==0 and c.aboard(0) and c.aboard(1),"rewind everyone "+str([rail.pack(),c.local_pos(0),c.local_pos(1)]))
	check(c.bag() and h.units[55].rig==63 and c.deck.to_local(c.bag().global_position).distance_to(c.Art.STOW)<.892,"one bag "+str(c.sheet()))
	at(0,Vector3(-.237,0,-1.583))
	await run_for(3)
	await controls(0,"grab")
	check(not c.cabin.wet0,"clean at station")
	at(1,Vector3(.0,.0,3.535))
	await controls(1,"ride")
	check(c.driving(1),"switch driver at stop")
	switch(1)
	c.request("ring/"+str(rail.stamp))
	await run_for(35)
	c.peer_left(1)
	await run_for(24)
	check(c.pilot()<0 and rail.speed>0. and not rail.brake,"driver loss to NPC")
	check(g.book.data.cash==money,"no ticket fees")
	await end("4.9 walk aboard, planner and locks, 3 themes, moving cup and shelf, driver exchange, emergency stop and recovery")
