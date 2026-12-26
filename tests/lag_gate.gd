extends "res://tests/lag_walk.gd"
## Independent town and job datagrams. A delayed guest lifts the host,
## disconnects on a seam and reverses through the same doorway after
## unloading. Keep an old street packet to replay after the handoff.
const Driver = preload("res://tests/live_gate.gd")

func crossing(delay: int):
	reset_network(delay)
	streets.clear()
	var host := Driver.new()
	var guest := Driver.new()
	g.book = g.Wallet.new()
	g.book.memory_only = true
	peer.book = peer.Wallet.new()
	peer.book.memory_only = true
	g.started = true
	g.round_id += 1
	g.configure_work(g.Job.VILLAGE,false)
	g.start_play()
	peer.start_play()
	await physics_frame
	var before := PackedByteArray()
	var replica := false
	var switched := false
	var verified := false
	for tick in 3100:
		frames += 1
		await physics_frame
		pump_network()
		pump_street()
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			guest.step(peer,1,DT,send_guest)
			if peer.street_plot and peer.street() and peer.street().ticket==Driver.JOB:
				var s = peer.street()
				var mini: Rig = s.rigs[Driver.MINI]
				if mini.dynamics.mode==D.FORKS:
					replies += 1
					check(s.rigs[Driver.BAY].available and s.working.is_empty() and mini.pilot==0,"visible paired vehicles")
					replica = replica or rejoined and mini.position.y>1.5
				if not verified and s.working.has(Driver.BAY):
					verified = true
					peer.on_packet("T",before)
					check(s.working.has(Driver.BAY) and s.transfers[1]==Driver.BAY and not s.rigs[Driver.BAY].available,"old street cannot undo new cab")
		host.step(g,0,DT,send_host)
		g.tick(DT)
		if tick%6==0: g.animate(DT)
		if g.street_plot:
			var s = g.street()
			var fork: Rig = s.rigs[Driver.BAY]
			var car: Rig = s.rigs[Driver.MINI]
			if not rejoined and fork.position.z<s.gate().z+.7:
				check(car.dynamics.mode==D.FORKS and fork.pilot==1 and car.pilot==0,"loaded arrival")
				rejoined = true
				g.on_packet("-",PackedByteArray())
				var pose := car.transform
				queue.clear()
				commands.clear()
				streets.clear()
				for i in 12: await physics_frame
				check(pose==car.transform and not g.online,"disconnected carrier paused")
				g.start_play()
				peer.start_play()
			if not s.working.is_empty():
				switched = true
				check(fork.dynamics.load_id<0 and car.dynamics.mode==D.ROAD and g.visit.incoming_cars.size()==1,"only free exchange")
			if tick%3==0 and tick%17!=0 and tick%150>=14:
				var street := g.visit.live_packet(g)
				if not switched and car.dynamics.mode==D.FORKS: before = street
				streets.append([frames+delay+(tick%13-6),street])
				if tick%21==0: streets.append([frames+delay+24,street])
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2: report("F",g.live_frame())
		if host.phase==16 and guest.phase==16:
			check(rejoined and switched and replica and verified and replies>30 and dropped>100 and not before.is_empty(),"coverage "+str([rejoined,switched,replica,verified,replies,dropped]))
			check(g.seat==[false,false] and peer.seat==g.seat and g.book.data.rows.is_empty() and peer.book.data.rows.is_empty(),"empty seats and ledger")
			print("Gate ",roundi(delay*2000./60.)," ms, loaded reports ",replies," lost ",dropped," frames ",frames)
			return
		if errors: return
	check(false,"timeout phases "+str([host.phase,guest.phase]))

func start():
	setup_pair()
	for delay in [30,21,18,15]:
		await crossing(delay)
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms forklift arrival, loss, reorder, restart, both exits, single job cab")
	quit(int(errors>0))
