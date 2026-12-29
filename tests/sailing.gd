extends "res://tests/contract_play.gd"
const I = preload("res://village/islet.gd")
var f
var r

# Cruise up to the ferry and brake for the actual speed. Drive back from
# its far lip under power, with two passengers, on the second run.
func park(at_x: float) -> bool:
	for tick in 680:
		var gap: float = at_x-r.position.x
		if absf(gap)<.13 and absf(r.speed)<.21: return true
		var target := signf(gap)*minf(7.4,sqrt(12.*maxf(0,absf(gap)-.04)))
		var stick := clampf((target-r.speed)*1.94,-1.,1.)
		await step(Vector2.UP*stick)
	return false

func start():
	await town()
	g.solo.assist = false
	g.album.enabled = false
	f = g.life.voyage.ferry
	s = g.street()
	r = s.rigs[2]
	var voyage = g.life.voyage
	var night := g.calendar.seconds
	g.calendar.restore(101*2400.+1416. if images else 1416.)
	key(KEY_N)
	g.life.journal.select(13)
	await frames(3)
	if images: await shot("isle20")
	key(KEY_1)
	check(s.goal==Chapter.point(I.WEST),"wharf directions")
	s.goal = Vector3.INF
	place(0,Vector2(744.,I.SEA))
	place(1,Vector2(937.,I.SEA))
	r.transform = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(742.7,0,I.SEA))
	r.force_update_transform()
	r.update_gear()
	place(0,Vector2(743.,I.SEA-1.79))
	place(1,Vector2(743.,I.SEA+1.79))
	await run_for(23)
	g.request("ride")
	switch(1)
	g.request("ride")
	switch(0)
	await run_for(20)
	if not (g.seat==[true,true] and r.pilot==0 and r.rider==1):
		check(false,"two seats "+str(g.seat))
		await end("disembark failed")
		return
	if "--lip" in OS.get_cmdline_user_args():
		var front: float = f.extent_at(r,r.spec[0],r.spec[1]).x
		# Bumpers stop this van 12 cm before the end of the nominal deck.
		var reached := await park(f.x+f.BOARD.x-front-.085)
		await run_for(23)
		check(reached and f.fit(s.flat(r.position),f.extent_at(r,r.spec[0],r.spec[1]))==-1,"stopped straddling far edge "+str([r.position,r.speed,front,r.broken]))
		click()
		await run_for(18)
		check(not f.moving and g.seat==[true,true] and f.barrier()!="","do not sail with truck on ramp")
	check(await park(f.x-.31),"park under power "+str([r.position,r.speed]))
	await run_for(54)
	print("Boarded at ",r.position," speed ",r.speed," choice ",f.token(0))
	check(f.within(s.flat(r.position),-2.66) and r.broken==0,"drivable ramp")
	if images:
		g.ui.hide()
		for tag in g.tags: tag.hide()
		await shot("ferry20",Vector3(769,1.,I.SEA),Vector3(752.4,8.91,-195.195))
		await shot("causeway20",Vector3(915.,2.,I.BRIDGE),Vector3(867.,16.,-269.42))
	drop_near(0,Vector3(761.8,.759,I.SEA-3.91))
	drop_near(1,Vector3(760.27,.62,I.SEA+.11))
	await run_for(61)
	click()
	check(not f.moving,"case on dock lip")
	drop_near(1,Vector3(750.16,.487,I.SEA+4.22))
	await run_for(74)
	var offset: float = r.position.x-f.x
	var crate: Vector3 = s.goods[0].position
	var km: int = g.life.diary.metres(g.life.diary.journal().m)
	click()
	click()
	if not f.moving:
		check(false,"cannot depart "+str([f.token(0),f.barrier(),r.position,g.life.notice_line.text]))
		await end("ship launch")
		return
	g.sample_actors(g)
	check(g.previous_positions.has(f.view.ship) and g.previous_positions.has(r) and g.previous_positions.has(s.goods[0]),"match deck to driver and crate")
	check(not g.previous_positions.has(s.goods[1]),"keep the case left at the dock off the deck clock")
	var slip := .0
	var lag := .0
	var same: int = f.id
	var mirror_ship := preload("res://village/ferry.gd").new()
	mirror_ship.reset(g)
	var packet: Array = f.pack().duplicate()
	mirror_ship.read(packet)
	for n in 1105:
		await step()
		slip = maxf(slip,absf(r.position.x-f.x-offset))
		lag = maxf(lag,g.players[1].global_position.distance_to(r.seat_frame(1).origin))
		if n in [21,401,915]:
			g.sample_actors(g)
			check(g.previous_positions.has(s.goods[0]) and g.previous_positions.has(f.view.ship),"follow the crate throughout")
		if n==440:
			check(f.moving and f.id==same and f.x>800 and f.x<854,"one motion")
			g.life.disconnect_peer()
			mirror_ship.read(f.pack())
			check(absf(mirror_ship.x-f.x)<.06 and mirror_ship.moving,"rejoin")
			if images: await shot("sea20",Vector3(f.x,.71,I.SEA),Vector3(f.x-15.08,9.,-191.6))
	print("Crossed ",r.position," slip ",slip," rider ",lag," loose ",s.goods[0].position," charge ",r.controls_cab.fuel)
	check(slip<.111 and lag<.211 and g.seat==[true,true] and not f.moving and f.dock==1,"moored cabin")
	check(s.goods[0].position.distance_to(crate+Vector3.RIGHT*150.)<.283 and s.goods[1].position.x<751.,"loose cargo, shore parcel")
	check(g.life.diary.metres(g.life.diary.journal().m)-km<=1,"no travel on odometer")
	mirror_ship.read(f.pack())
	mirror_ship.read(packet)
	check(mirror_ship.dock==1 and not mirror_ship.moving,"stale ignored")
	for n in 458:
		await step(Vector2.UP)
		if r.position.x>953.: break
	check(r.position.x>952.6 and not r.broken,"drive off")
	await run_for(156)
	g.request("ride")
	switch(1)
	g.request("ride")
	switch(0)
	await run_for(18)
	check(not g.seat.has(true),"exit after landing")
	place(0,Vector2(757.,I.SEA))
	place(1,Vector2(984.,-188.))
	await run_for(12)
	click()
	check(f.moving and f.manifest==0,"empty call")
	await run_for(1111)
	check(f.dock==0 and not f.moving,"empty return")
	if images:
		await shot("market20",Chapter.point(I.MARKET,1.34),Chapter.point(I.MARKET+Vector2(2.219,-9.643),3.48))
		await shot("shoreline20",Vector3(1080.,1.51,-372.),Vector3(1104.,7.5,-342.3))
		await shot("villas20",Vector3(1085.,1.85,-322.),Vector3(1099.,5.,-314.))
		await shot("homes20",Vector3(1059.,3.25,-410.),Vector3(1037.,11.9,-421.))
		await shot("portwalk20",Vector3(1046.,4.1,-421.),Vector3(1049.,3.9,-397.))
		await shot("islewide20",Vector3(1016,3.,-326.),Vector3(899.,92.,-428.))
	g.calendar.restore(night)
	await end("drive-on, gate interlock, loose cargo, concurrent seating, rejoin, odometer, return call")
