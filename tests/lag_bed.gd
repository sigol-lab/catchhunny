extends "res://tests/lag_lift.gd"
const Driver = preload("res://tests/live_bed.gd")

func case(delay: int):
	reset_network(delay)
	var first := Driver.new()
	var second := Driver.new()
	g.configure_work(g.Job.VILLAGE,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var car: Rig = yard.rigs[2]
	var palms := 0
	var peak_error := 0.
	for tick in 2100:
		frames += 1
		await physics_frame
		pump_network()
		var done0 := first.step(g,0,DT,send_host)
		var done1 := false
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			done1 = second.step(peer,1,DT,send_guest)
			var remote: Rig = peer.site.rigs[2]
			var scene = peer.site
			if scene.hand[1]==1:
				var visual: Vector3 = scene.skin[1].global_position-scene.global_position
				var centre: Vector3 = (scene.hand_point(1,0)+scene.hand_point(1,1))*.5
				check(centre.distance_to(visual)<.0002,"held box follows both palms")
				peak_error = maxf(peak_error,visual.distance_to(scene.goods[1].position))
				palms += 1
			if peer.site.tie_down.free_count(remote)==2:
				replies += 1
				check(remote.pilot==0 and remote.rider==1 and peer.seat==[true,true],"no seat drift")
				check(not peer.site.lines[1].visible and peer.site.state[1]==yard.CARGO,"loose on bed")
		g.tick(DT)
		if yard.tie_down.departing.has(1) and not rejoined:
			rejoined = true
			queue.clear()
			commands.clear()
			var body: RigidBody3D = yard.goods[1]
			var mid := body.transform
			var velocity := body.linear_velocity
			var speed := car.speed
			g.on_packet("-",PackedByteArray())
			for gap in 21: await physics_frame
			check(not g.online and mid==body.transform and not g.acting[1],"free body paused")
			g.start_play()
			peer.start_play()
			check(not body.freeze and velocity.distance_to(body.linear_velocity)<.01 and is_equal_approx(car.speed,speed),"momentum on reconnect")
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2:
			var packet := g.live_frame()
			check(packet.size()<=1076,"datagram")
			report("F",packet)
		if done0 and done1:
			check(rejoined and dropped>50 and replies>=10 and first.stored and second.stored,"retied and rejoined")
			check(first.caught and second.caught and absf(first.shifted-second.shifted)<.2,"second box carried by guest")
			var remote: Rig = peer.site.rigs[2]
			check(not g.seat.has(true) and peer.seat==g.seat and remote.position.distance_to(car.position)<.08,"same stop")
			check(yard.hand[1]==1 and peer.site.hand[1]==1 and peer.site.goods[1].position.distance_to(yard.goods[1].position)<.34,"same recovered item")
			check(palms>30 and peak_error<.1901,"bounded display while held")
			print("grip ",palms," samples at most ",peak_error)
			check(g.book.data.rows.is_empty(),"no duplicate payment")
			print("Bed ",roundi(lag*2000./60.)," ms dropped ",dropped," reports ",replies," shift ",first.shifted," vs ",second.shifted)
			return
	check(false,"timed out phases "+str([first.phase,second.phase]))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	for delay in [15,18,21,30]:
		await case(delay)
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms, lost reports, duplicate straps, mid-spill reconnect, both exit and second box recovered")
	quit(int(errors>0))
