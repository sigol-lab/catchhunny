extends "res://tests/lag_lift.gd"
const Climb = preload("res://tests/live_platform.gd")

func ride_case(delay: int,pn: int):
	reset_network(delay)
	var first := Climb.new()
	var second := Climb.new()
	first.who = pn
	second.who = pn
	g.configure_work(g.Job.MACHINES,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var lift: Rig = yard.rigs[1]
	var samples := 0
	var crossed := 0.
	var gap := 0.
	var offside := 0.
	for tick in 2150:
		frames += 1
		await physics_frame
		pump_network()
		var done0 := first.step(g,0,DT,send_host)
		var done1 := false
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			done1 = second.step(peer,1,DT,send_guest)
			if second.phase in [4,5] and peer.site.rigs[1].height>1.85 and first.phase<7:
				var rel: Vector3 = peer.site.rigs[1].bucket.to_local(peer.players[pn].global_position)
				gap = maxf(gap,absf(rel.y-.056))
				offside = maxf(offside,maxf(absf(rel.x)-.56,absf(rel.z)-.42))
			if second.phase==5 and first.phase==5:
				var copy: Rig = peer.site.rigs[1]
				var pos: Vector3 = peer.target[pn].origin
				samples += 1
				crossed = maxf(crossed,absf(pos.y-(copy.bucket.global_position.y+.056)))
				check(not peer.seat[pn] and peer.hit[pn]<=.01,"free rider on guest")
		g.tick(DT)
		if first.phase in [4,5] and lift.height>1.:
			if not g.footing[pn].on(lift.contacts.guard) or g.hit[pn]>0.:
				if not errors or errors%13==0:
					print("contact ",tick," phase ",first.phase," p ",pn," deck ",lift.bucket.global_position," foot ",g.players[pn].position," hit ",g.hit[pn]," floor ",g.players[pn].is_on_floor()," speed ",g.players[pn].velocity)
				check(false,"no lost contact")
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2: report("F",g.live_frame())
		if done0 and done1:
			print("Platform rider ",pn," RTT ",delay*2000/60," drop ",dropped," dual samples ",samples," drift ",crossed," visible ",gap," outside ",offside)
			check(samples>5 and gap<.005 and offside<.025 and crossed<.005 and first.elevation>4.95 and second.elevation>4.95,"visible rider")
			check(g.seat==peer.seat and g.seat[1-pn] and not g.seat[pn] and lift.pilot==1-pn,"roles")
			check(not g.finished and g.book.data.rows.is_empty(),"no accidental reward")
			return
	check(false,"timeout "+str([delay,pn,first.phase,second.phase]))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for delay in [15,18,21,30]:
		for pn in [0,1]:
			await ride_case(delay,pn)
			if errors: break
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms jump on and off, both drivers, unseated riders, reordered burst loss and occupied return")
	quit(int(errors>0))
