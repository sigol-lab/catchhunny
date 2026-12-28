extends "res://tests/lag_lift.gd"
const Driver = preload("res://tests/live_winch.gd")

func tow_case(delay: int,interrupt:=true):
	reset_network(delay)
	var first := Driver.new()
	var second := Driver.new()
	g.configure_work(g.Job.TEST_YARD,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var car: Rig = yard.rigs[Rig.MINI]
	var unit: Rig = yard.rigs[Rig.TOW]
	var last_length := INF
	var pulled_at := 0.
	var stopped_at := 0.
	var delay_on_stop := 0.
	for tick in 2500:
		frames += 1
		await physics_frame
		pump_network()
		var done0 := first.step(g,0,DT,send_host)
		var done1 := false
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			done1 = second.step(peer,1,DT,send_guest)
			var remote: Rig = peer.site.rigs[Rig.TOW]
			var target: Rig = peer.site.rigs[Rig.MINI]
			if remote.dynamics.tow_id==0:
				replies += 1
				check(remote.dynamics.tow_rear and target.dynamics.tow_owner==Rig.TOW and target.pilot==0 and remote.pilot==1,"coupling or pilot")
				check(remote.snare==-1 and remote.dynamics.mode==D.ROAD,"no cargo role")
		g.tick(DT)
		if not interrupt and first.phase in [4,5] and unit.attached:
			check(false,"stopping at the bumper latched the axles "+str([delay,second.phase,pulled_at,last_length,g.input_delay]))
			return
		if not interrupt and first.phase in [4,5] and unit.dynamics.tow_id==0:
			last_length = unit.reach
			if not pulled_at and second.phase>=5: pulled_at = peer.site.rigs[Rig.TOW].reach
			if first.phase==5 and not g.acting[1] and not stopped_at:
				stopped_at = unit.reach
				delay_on_stop = g.input_delay
		if interrupt and first.phase==5 and not rejoined:
			rejoined = true
			queue.clear()
			commands.clear()
			g.on_packet("-",PackedByteArray())
			var pose := car.transform
			for gap in 12: await physics_frame
			check(not g.online and pose==car.transform and not g.acting[1],"pause without runaway winch")
			g.start_play()
			peer.start_play()
			check(car.dynamics.tow_owner==Rig.TOW and unit.dynamics.tow_id==0,"connection after rejoin")
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2:
			var packet := g.live_frame()
			check(packet.size()<=1076,"datagram")
			report("F",packet)
		if done0 and done1:
			check(rejoined==interrupt and dropped>50 and replies>50,"requested reconnect and burst loss")
			if not interrupt:
				print("Brake after release RTT ",delay*2," ticks cycle ",delay_on_stop," release ",pulled_at," stopped ",stopped_at," shortest ",last_length)
				check(pulled_at>2. and pulled_at<3.1 and stopped_at>Rig.Flatbed.LIMIT and absf(stopped_at-last_length)<.01 and stopped_at<=pulled_at+.02,"leave the car on its own wheels")
				check(first.closest<2.1 and second.closest<2.1,"driven on both screens")
			check(not unit.broken and not unit.dynamics.engaged() and not car.dynamics.engaged(),"duplicate unhook did not break glass")
			check(first.hooked and second.hooked and first.peak>.01 and second.peak>.01,"observed strain")
			check(peer.seat==g.seat and not g.seat.has(true) and g.book.data.rows.is_empty(),"both can exit")
			print("Tow ",roundi(lag*2000./60.)," ms dropped ",dropped," replies ",replies," car ",car.position," towing ",unit.position)
			return
	check(false,"timeout "+str([first.phase,second.phase]))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for delay in [15,18,21,30]:
		await tow_case(delay)
		if errors: break
	# Disconnecting at phase 5 clears the held control on the host. The
	# stop report itself must also work without that early cancellation.
	for delay in [30,21,18,15]:
		if errors: break
		await tow_case(delay,false)
	if not errors: print("PASS 500/600/700/1000ms, duplicate winch commands, loss, occupied two-way tow, delayed stop and mid-reel resume")
	quit(int(errors>0))
