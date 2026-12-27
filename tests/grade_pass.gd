extends "res://tests/contract_play.gd"

func start():
	await town(58)
	g.album.enabled = false
	s = g.site
	var r = s.rigs[0]
	# Start at the foot of the mountain, not halfway up a collision.
	r.transform = Transform3D(Basis.IDENTITY,s.at(5.73,40.9))
	r.force_update_transform()
	r.update_gear()
	var door: Vector3 = s.at(-r.spec[0]*.5-.68,r.spec[5],.088)
	here(0,r.position+door)
	here(1,r.position+door*Vector3(-1,1,1))
	await run_for(16)
	g.request("ride")
	await run_for(11)
	check(g.seat[0] and r.pilot==0,"board")
	if not g.seat[0]:
		await end("cliff road")
		return
	var saw_rise := false
	var saw_top := false
	var saw_decline := false
	var peak := 0.
	for frame in 1240:
		await step(Vector2.UP)
		var pos: Vector3 = r.position
		if pos.z<26. and pos.z>9. and r.basis.z.y<-.16: saw_rise = true
		if pos.z<4. and pos.z> -7. and pos.y>5.: saw_top = true
		if pos.z< -13. and pos.z> -27. and r.basis.z.y>.16: saw_decline = true
		peak = maxf(peak,pos.y)
		if frame%47==0:
			check(g.players[0].global_position.distance_to(r.seat_frame(0).origin)<.18,"seat on slope")
		if pos.z< -30.4: break
	print("Hill ",r.position," peak ",peak," speed ",r.speed," ",saw_rise," ",saw_top," ",saw_decline)
	check(saw_rise and saw_top and saw_decline and r.position.z< -30.,"cross pass")
	await run_for(114)
	g.request("ride")
	await run_for(16)
	check(not g.seat[0] and r.pilot<0,"leave")
	await end("drive over a full 5.26 m ridge, tilt, driver held, both shoulders, stop and exit")
