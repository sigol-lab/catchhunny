extends "res://tests/lag_lift.gd"
const Driver = preload("res://tests/live_crest.gd")

func case(delay: int):
	reset_network(delay)
	var first := Driver.new()
	var second := Driver.new()
	g.configure_work(g.Job.VILLAGE,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var car: Rig = yard.rigs[3]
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
			var remote: Rig = peer.site.rigs[3]
			if remote.dynamics.mode==D.FLIGHT:
				replies += 1
				check(remote.pilot==1 and remote.rider==0 and peer.seat==[true,true],"in flight role")
				check(remote.speed>13.5 and remote.position.y>-.02,"replicated trajectory")
		g.tick(DT)
		if first.phase==4 and first.samples>28 and not rejoined:
			rejoined = true
			queue.clear()
			commands.clear()
			var mid := car.transform
			var velocity := car.dynamics.loose_velocity
			g.on_packet("-",PackedByteArray())
			for gap in 18: await physics_frame
			check(not g.online and mid==car.transform and not g.acting[1],"flight paused")
			g.start_play()
			peer.start_play()
			check(car.dynamics.mode==D.FLIGHT and velocity==car.dynamics.loose_velocity,"velocity preserved")
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2:
			var packet := g.live_frame()
			check(packet.size()<=1076,"datagram")
			report("F",packet)
		if done0 and done1:
			check(rejoined and dropped>50 and replies>=10 and first.landed and second.landed,"rejoin at crest")
			check(absf(first.peak-second.peak)<.53 and first.peak>1.,"clearance sync")
			var remote: Rig = peer.site.rigs[3]
			check(not g.seat.has(true) and peer.seat==g.seat and remote.position.distance_to(car.position)<.08 and remote.dynamics.mode==D.ROAD,"recover, land and exit")
			print("Crest ",roundi(lag*2000./60.)," ms dropped ",dropped," reports ",replies," apex ",first.peak," vs ",second.peak)
			return
	check(false,"timed out phases "+str([first.phase,second.phase]))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	for delay in [15,18,21,30]:
		await case(delay)
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms, lost reports, mid-air guest reconnect, trajectory, touchdown and exit")
	quit(int(errors>0))
