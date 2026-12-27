extends "res://tests/contract_play.gd"

func start():
	await town(62)
	s = g.site
	g.album.enabled = false
	for j in 15:
		drop_near(j,s.center(j)+Vector3.UP*.44,Vector3(.26,.126,.34))
	await run_for(80)
	check(s.ready_for_test() and s.checked==0,"open for first crossing")
	var r = s.rigs[1]
	r.transform = Transform3D(Basis.IDENTITY,s.at(0,55.62))
	r.force_update_transform()
	r.update_gear()
	var door: Vector3 = s.at(-r.spec[0]*.5-.68,r.spec[5],.088)
	here(0,r.position+door)
	here(1,r.position+door*Vector3(-1,1,1))
	await run_for(16)
	g.request("ride")
	await run_for(11)
	switch(1)
	g.request("ride")
	await run_for(9)
	switch(0)
	check(g.seat==[true,true] and r.pilot==0 and r.rider==1,"driver and passenger")
	if errors:
		await end("test drive")
		return
	var mid := false
	var worst := .0
	for n in 1760:
		await step(Vector2.UP)
		if n%20==0:
			for p in 2: check(g.players[p].global_position.distance_to(r.seat_frame(p).origin)<.176,"seat travel "+str(n))
		if absf(r.position.z)<11.13:
			mid = true
			worst = maxf(worst,absf(r.position.y-s.deck_height(r.position)))
		if r.position.z< -37.7: break
	print("Wheels ",r.position," y error ",worst," tested ",s.checked," peak sag ",s.sag_max)
	check(r.position.z< -36. and mid and s.sag_max>.184 and s.checked==1023 and worst<.41,"loaded deck")
	check(r.broken==0,"no glass impact from an axle on the crest")
	await run_for(136)
	check(absf(s.deflect[5])<.11,"unloaded spring after payout")
	for n in 2780:
		await step(Vector2.DOWN)
		if r.position.z>36.: break
	print("Reverse ",r.position," glass ",r.broken)
	check(r.position.z>35. and not r.broken,"reverse downhill after settlement")
	await run_for(111)
	g.request("ride")
	switch(1)
	g.request("ride")
	await run_for(20)
	check(not g.seat.has(true) and r.pilot<0,"dismount")
	var d = g.life.diary
	var km: int = d.metres(d.journal().m)
	print("Recorded ",km," m for two passengers")
	check(km>=164 and km<219 and d.journal().m[r.kind]==km,"one odometer per cabin")
	check(d.flush() and d.journal()==g.life.state().diary,"flush driving stats")
	await end("driver and passenger, ten moving panels take pickup axle loads")
