extends "res://tests/lag_lift.gd"
## Reproduce a 4.019-m visual correction on the steep recovery road. The
## old predictor mistook the sum of a new target and a resumed walking
## preview for an actual teleport. Drive the full grade with losses too.
const FROM := Vector3(-9.538526,5.164077,7.185762)
const TO := Vector3(-9.538691,5.240836,3.167825)
const JOB := 58

func start_cliff():
	g.configure_work(JOB,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	for who in [g,peer]:
		who.motion.fill(Vector2.ZERO)
		who.acting.fill(false)
		who.sprinting.fill(false)
	g.players[0].position = Vector3(6.,.02,30.)
	g.players[1].position = Vector3(-9.54,.13,27.73)
	for body in g.players:
		body.velocity = Vector3.ZERO
		body.force_update_transform()

func replay(hz: int, start_point: Vector3, end_point: Vector3):
	# Only a normal sub-metre change in the authoritative position.
	# The rest of the observed jump is local input returning after a
	# collision. The opposite correction then drops the preview again.
	var dt := 1./hz
	var direction := (end_point-start_point).normalized()
	var travel := direction*3.56
	g.players[1].position = start_point
	peer.target.clear()
	peer.on_packet("F",g.live_frame())
	peer.view.render(peer,dt)
	check(peer.players[1].position.distance_to(start_point)<.001 and peer.view.longer_approach(peer),"initial foot position")
	var worst := 0.
	for stage in 2:
		var end := end_point if not stage else start_point
		g.players[1].position = end_point-travel if not stage else start_point
		peer.on_packet("F",g.live_frame())
		peer.view.offset = travel if not stage else Vector3.ZERO
		for tick in hz:
			var before: Vector3 = peer.players[1].position
			peer.view.render(peer,dt)
			worst = maxf(worst,before.distance_to(peer.players[1].position))
		check(peer.players[1].position.distance_to(end)<.002,"settled in both directions")
	print("Walk correction ",hz," Hz step ",worst," speed ",worst*hz)
	check(worst<13.01*dt,"one-frame walk correction at "+str(hz))
	# A real jump of the host position or a completely new connection
	# must not sweep the player through a wall.
	for delta in [Vector3(0.,0.,-4.22),Vector3(28.,-5.,31.)]:
		g.players[1].position += delta
		peer.on_packet("F",g.live_frame())
		peer.view.render(peer,dt)
		check(peer.players[1].position.distance_to(g.players[1].position)<.001,"true displacement")
	peer.target.clear()
	g.players[1].position = end_point
	peer.on_packet("F",g.live_frame())
	check(peer.players[1].position.distance_to(end_point)<.001,"first frame of reconnect")

func hill(delay: int):
	reset_network(delay)
	start_cliff()
	var highest := 0.
	var worst := 0.
	var penultimate := Vector3.INF
	var stages := 0
	var idle := 0
	for t in 2800:
		frames += 1
		await physics_frame
		pump_network()
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			var current: Vector3 = peer.players[1].position
			if penultimate.is_finite(): worst = maxf(worst,penultimate.distance_to(current))
			penultimate = current
			highest = maxf(highest,current.y)
			var goal := [-29.,27.73,27.73][stages] as float
			if absf(goal-current.z)<.13:
				stages = mini(stages+1,2)
			peer.motion[1] = Vector2(0.,clampf((goal-current.z)*1.4,-1.,1.)) if stages<2 else Vector2.ZERO
			if stages==2: idle += 1
		g.tick(DT)
		report("M",peer.view.motion_frame(peer,DT))
		if t%2==0: report("F",g.live_frame())
		if idle>150: break
	var final_gap: float = peer.players[1].position.distance_to(g.players[1].position)
	print("Hillside ",roundi(delay*2000./60.)," ms dropped ",dropped," high ",highest," largest ",worst," end gap ",final_gap," stages ",stages," at ",peer.players[1].position)
	check(stages==2 and highest>5.1 and idle>150 and dropped>180,"return over the crest both ways")
	check(worst<.22 and final_gap<.02 and absf(peer.players[1].position.z-27.73)<2.,"paced return and settle")

func shoulders():
	peer.target.clear()
	peer.on_packet("F",g.live_frame())
	await physics_frame
	await physics_frame
	for boundary in [7.,-10.,28.,-31.]:
		for sign0 in [1.,-1.]:
			var least := INF
			var most := 0.
			var blocked := 0
			var average := 0.
			for i in range(1,36):
				var base := Vector3(-8.4 if boundary==-31. else -9.54,0.,boundary-sign0*i*.1)
				base.y = g.floor_at(base)-.017
				g.players[1].position = base
				peer.on_packet("F",g.live_frame())
				var sample: Vector3 = peer.view.preview_walk(peer,Vector3(0,0,sign0*3.6))
				var z: float = sample.z*sign0
				average += z/35.
				if z<1.: blocked += 1
				least = minf(least,z)
				most = maxf(most,z)
			check(least>3.45 and most<3.601 and blocked==0,"clear slope "+str([boundary,sign0,least]))
			print("Grade preview ",boundary," direction ",sign0," min ",least," max ",most," blocked ",blocked," mean ",average)

func barriers():
	# Make sure neither part of a divided sweep skips a real obstacle.
	# Walk towards a barrier on the slope, then one beyond the crest.
	for z in [7.68,5.8]:
		var fence := StaticBody3D.new()
		var fixture := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(4.1,3.,.21)
		fixture.shape = shape
		fence.add_child(fixture)
		fence.position = Vector3(-9.54,6.1,z)
		peer.add_child(fence)
		await physics_frame
		var base := Vector3(-9.54,0.,8.6)
		base.y = g.floor_at(base)-.017
		g.players[1].position = base
		peer.on_packet("F",g.live_frame())
		var sample: Vector3 = peer.view.preview_walk(peer,Vector3.FORWARD*3.6)
		print("Barrier z ",z," stopped at ",base.z+sample.z)
		check(base.z+sample.z>z+.25 and base.z+sample.z<z+.72,"preview hit fence "+str(z))
		fence.free()
	await physics_frame

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	start_cliff()
	await shoulders()
	await barriers()
	for hz in [30,60,75,120,144,165,240]:
		replay(hz,FROM,TO)
		replay(hz,Vector3(-9.540194,5.135353,7.068253),Vector3(-9.540176,5.240837,3.025835))
		replay(hz,Vector3(3.564038,5.047629,7.651604),Vector3(3.564703,5.251365,3.54436))
	if "--only-replay" not in OS.get_cmdline_user_args():
		for delay in [15,18,21,30]:
			await hill(delay)
			if errors: break
	if not errors: print("PASS bounded guest correction in both directions, reconnect, true warps, rejected drift")
	quit(int(errors>0))
