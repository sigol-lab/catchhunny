extends "res://tests/starlight_carriage.gd"
func start():
	await build()
	await prepare_luggage()
	at(1,Vector3(.0,.0,-3.31))
	at(0,Vector3(.0,.0,.073))
	await controls(1,"ride")
	var stale: String = c.local_action(1,"ride")
	c.request("ring/"+str(rail.stamp))
	await run_for(17)
	check(c.seats==[-1,0] and rail.running and c.pilot()==-1,"one passenger")
	if not rail.running: return await end("")
	var loose := .0
	var seat_gap := .0
	var upright := 1.
	var crew_peak := .0
	var walk := 0
	var step_peak := .0
	var start0: Vector3 = c.local_pos(0)
	var prior: Vector3 = start0
	for j in 1966:
		var pad := Vector2.ZERO
		if j%160<34: pad = Vector2.RIGHT if (j/160)%2==0 else Vector2.LEFT
		await step(pad)
		var local: Vector3 = c.local_pos(0)
		var a := local.distance_to(prior)
		step_peak = maxf(step_peak,a)
		prior = local
		if a>.01: walk += 1
		crew_peak = maxf(crew_peak,local.length())
		upright = minf(upright,c.deck.basis.y.y)
		seat_gap = maxf(seat_gap,c.local_pos(1).distance_to(c.Art.SEAT[0]))
		loose = maxf(loose,c.deck.to_local(c.bag().global_position).distance_to(c.Art.STOW+Vector3.UP*.565))
		if not c.aboard(0):
			check(false,"walker off "+str([j,rail.meters,local,prior,c.here(0),g.players[0].velocity]))
			break
	print("Walk ",walk," max step ",step_peak," max displacement ",crew_peak," seat ",seat_gap," rack ",loose," slope ",upright," meters ",rail.meters)
	check(walk>135 and upright<.985 and rail.meters>175. and step_peak<.48 and loose<.1 and seat_gap<.1,"walk over the entire hill")
	switch(1)
	c.request(stale)
	await run_for(17)
	check(c.seats[1]==-1 and c.aboard(1),"stand in motion")
	var shift0: float = absf(c.local_pos(1).z-c.Art.SEAT[0].z)
	print("Stand at ",rail.speed," m/s, aisle displacement ",shift0)
	check(shift0<.224 and g.footing[1].on(c.deck),"stand without rolling down the cabin")
	c.request(stale)
	check(c.seats[1]==-1,"stale release")
	# Leave for home and return from a newly mounted town. Recover to the
	# last paid-for layout and the previous platform, not mid-air.
	g.life.checkpoint()
	g.configure_work(g.Job.HOME,false)
	await frames(14)
	g.configure_work(g.Job.VILLAGE,false)
	await frames(36)
	check(c.active() and c.seats==[-1,-1] and not rail.running and rail.dock==0,"restart at station")
	check(h.units.keys().count(55)==1 and h.units[55].rig==63 and c.sheet().bag==2,"one bag after interruption")
	check(c.deck.to_local(c.bag().global_position).distance_to(c.Art.STOW+Vector3.UP*.565)<.113,"restored rack")
	await end("4.9 190m on foot and seated, slope, moving switch, exit while travelling and restore one tied bag at last station")
