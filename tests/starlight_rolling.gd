extends "res://tests/starlight_carriage.gd"
## Several guest physics ticks can run before the next draw. Both a remote
## boat and the local cabin must carry their own secured goods on every tick.
func start():
	await build()
	await prepare_luggage()
	var b = g.life.barge
	var surface: Vector3 = b.deck.transform*Vector3(.91,.86,-.45)
	var sign0 = h.make(54,0,0,surface)
	check(sign0 and b.strap(54),"sign on deck")
	if errors: return await end("")
	h.latch(54,62)
	h.follow_decks()
	var rack: Vector3 = c.deck.to_local(c.bag().global_position)
	var hold: Vector3 = b.deck.to_local(sign0.global_position)
	var start_at: Vector3 = c.deck.position
	var moored: Vector3 = b.deck.position
	var solo0 = g.solo
	g.solo = null
	g.my = 1
	b.received = 1
	b.dock = -1
	b.ramp = 0.
	b.target = b.point0
	b.velocity = Vector2(5.14,.24)
	rail.received = 1
	rail.running = true
	rail.speed = 6.31
	rail.target = rail.meters
	c.seats = [0,1]
	var peak := Vector3.ZERO
	for i in 360:
		if i%7==0:
			b.feed.time = .0
			b.trim = Vector2(-.13 if i%2 else .082,.06)
			b.target += b.velocity*7./60.
			rail.lag = .0
			rail.target += rail.speed*7./60.
		# No intervening _process or full vehicle pass.
		rail.advance(1./60.)
		c.advance(1./60.)
		b.advance(1./60.)
		peak.x = maxf(peak.x,c.deck.to_local(c.bag().global_position).distance_to(rack))
		peak.y = maxf(peak.y,b.deck.to_local(sign0.global_position).distance_to(hold))
		peak.z = maxf(peak.z,c.local_pos(1).distance_to(c.Art.SEAT[1]))
		if i%5==4: h.follow_decks()
	var distance0: float = start_at.distance_to(c.deck.position)
	var distance1: float = moored.distance_to(b.deck.position)
	g.solo = solo0
	g.my = 0
	print("Five substeps, 360 samples, train+boat metres ",distance0," / ",distance1,", peak rack, sign, passenger metres ",peak)
	check(distance0>31. and distance1>26. and h.units[54].rig==62 and h.units[55].rig==63,"independent decks")
	check(peak.x<.001 and peak.y<.001 and peak.z<.001,"secure each physics tick")
	await end("4.7+4.9 simultaneous boat and carriage, secured passenger and two loads across 360 guest substeps")
