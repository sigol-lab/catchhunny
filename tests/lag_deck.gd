extends "res://tests/lag_lift.gd"
const Driver = preload("res://tests/live_deck.gd")

func deck_case(delay: int):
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
			if remote.attached:
				replies += 1
				check(target.dynamics.mode==D.BED and target.dynamics.owner_id==Rig.TOW and remote.dynamics.load_id==0,"replica tray")
				check(remote.dynamics.tow_id<0 and target.dynamics.tow_owner<0 and target.pilot==0 and remote.pilot==1,"roles on deck")
		g.tick(DT)
		if first.phase==5 and unit.reach<2.4 and not rejoined:
			rejoined = true
			queue.clear()
			commands.clear()
			g.on_packet("-",PackedByteArray())
			var pose := car.transform
			for gap in 12: await physics_frame
			check(not g.online and pose==car.transform and not g.acting[1],"pause without runaway winch")
			g.start_play()
			peer.start_play()
			check(car.dynamics.owner_id==Rig.TOW and unit.dynamics.load_id==0,"connection after rejoin")
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2:
			var packet := g.live_frame()
			check(packet.size()<=1076,"datagram")
			report("F",packet)
		if done0 and done1:
			check(rejoined and dropped>50 and replies>50,"reconnect and burst loss")
			check(not unit.broken and not unit.dynamics.engaged() and not car.dynamics.engaged(),"duplicate unhook did not break glass")
			check(first.travel>1.69 and second.travel>1.69 and first.end and second.end,"tray drive and release")
			check(peer.seat==g.seat and not g.seat.has(true) and g.book.data.rows.is_empty(),"both can exit")
			print("Bed ",roundi(lag*2000./60.)," ms dropped ",dropped," replies ",replies," car ",car.position," towing ",unit.position)
			return
	check(false,"timeout "+str([first.phase,second.phase]))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for delay in [15,18,21,30]:
		await deck_case(delay)
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms, duplicate deck commands, loss, loaded travel, release and reconnect on ramp")
	quit(int(errors>0))
