extends "res://tests/lag_lift.gd"
const Driver = preload("res://tests/live_roll.gd")

func case(delay: int,assist: bool):
	reset_network(delay)
	var first := Driver.new(assist)
	var second := Driver.new(assist)
	g.configure_work(g.Job.TEST_YARD,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var car: Rig = yard.rigs[Rig.CART]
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
			var remote: Rig = peer.site.rigs[Rig.CART]
			if remote.dynamics.mode==D.AIR:
				replies += 1
				check(remote.pilot==1 and remote.rider==-1 and peer.seat==[true,true],"in flight role")
				check(remote.dynamics.spin<0. and remote.target_pose.origin.y>-.02,"replicated trajectory")
		g.tick(DT)
		if car.dynamics.mode==D.AIR and absf(car.dynamics.lean)>1. and not rejoined and (not assist or first.phase==7):
			rejoined = true
			queue.clear()
			commands.clear()
			var mid := car.transform
			var velocity := car.dynamics.loose_velocity
			var spin := car.dynamics.spin
			g.on_packet("-",PackedByteArray())
			for gap in 18: await physics_frame
			check(not g.online and mid==car.transform and not g.acting[1],"flight paused")
			g.start_play()
			peer.start_play()
			check(car.dynamics.mode==D.AIR and velocity==car.dynamics.loose_velocity and spin==car.dynamics.spin,"momentum preserved")
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2:
			var packet := g.live_frame()
			check(packet.size()<=1076,"datagram")
			report("F",packet)
		if done0 and done1:
			if assist: check(first.lifted and second.lifted,"saw second roll after reconnect")
			check(rejoined and dropped>50 and first.inverted and second.inverted,"both see same overturned car")
			var remote: Rig = peer.site.rigs[Rig.CART]
			check(not g.seat.has(true) and peer.seat==g.seat and remote.position.distance_to(car.position)<.08 and remote.dynamics.mode==D.ROAD,"recover and exit")
			for j in [2,4]:
				check(yard.owner_id[j]==-1 and peer.site.state[j]==yard.LOOSE and peer.site.goods[j].position.distance_to(yard.goods[j].position)<.13,"single free load synced")
			check(g.book.data.rows.is_empty() and not g.finished,"no unintended payment")
			print("Rescue " if assist else "Roll ",roundi(lag*2000./60.)," ms dropped ",dropped," samples ",replies," rest ",car.position)
			return
	check(false,"timed out phases "+str([first.phase,second.phase]))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for delay in [15,18,21,30]:
		for assist in [false,true]:
			await case(delay,assist)
			if errors: break
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms, guest reconnect during roll, restraints, R and physical rescue")
	quit(int(errors>0))
