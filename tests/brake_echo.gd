extends "res://tests/street_contacts.gd"
## The last pre-impact lane update arrives after the reliable contact.
## Drop the next three periodic updates. The car must brake on both clients.
func exercise():
	stand(0,Vector3(-380.,0,290.))
	stand(1,Vector3(22.,0,-6.))
	stage(0,Vector2(18.,-10.28),5.0)
	var car: Body = road.users[0]
	var other = peer.street()
	var remote = other.traffic
	peer.on_packet("F",g.live_frame())
	peer.on_packet("Y",sim.packet())
	print("Lead lane ",sim.pace[0]," limit ",sim.Routes.cruise[0]," received ",remote.received," v ",remote.pace[0])
	check(remote.received and remote.pace[0]>4.9,"saw car approach")
	peer.view.render(peer,.75)
	peer.animate(DT)
	sim.serial += 1
	var before: PackedByteArray = sim.packet()
	before.encode_u32(9,23450)
	stand(1,car.position+Vector3.RIGHT*2.22)
	await advance(5)
	check(sim.pace[0]==0. and car.brake>.1 and g.hit[1]>.2,"actual late impact")
	peer.on_packet("F",g.live_frame())
	peer.view.render(peer,.75)
	var stopping: PackedByteArray = road.packet(s)
	var payload: Dictionary = JSON.parse_string(stopping.get_string_from_utf8())
	check(payload.get("stops",[]).size()==3 and stopping.size()<112,"compact single emergency")
	var held: int = other.contacts.serial
	var phase: float = remote.phase[0]
	for bad in [[],0.,"bad",[0.,0.],[1.,0.,.2],[0.,0.,-1.],[2.,0.,0.,0.,0.],[0.,1.,100.],[1.,0.,4294967295.],[-1.,0.,0.],[0.,0.,0.,37.,100.]]:
		var record := payload.duplicate(true)
		record.stops = bad
		check(not other.contacts.receive(other,record) and remote.pace[0]>4.9 and remote.phase[0]==phase and remote.brake_stamp.is_empty() and other.contacts.serial==held,"bad stop rejected atomically "+str(bad))
	g.on_packet("W",stopping)
	check(road.serial==int(payload.seq) and sim.brake_stamp.is_empty(),"guest cannot halt host traffic")
	peer.on_packet("W",stopping)
	peer.animate(DT)
	check(other.contacts.users[0].lean.length()>.1,"reliable contact arrived")
	check(remote.pace[0]==0.,"emergency brake without a periodic report")
	peer.on_packet("Y",before)
	check(remote.pace[0]==0.,"stale packet must not restart the car")
	check(absf(remote.phase[1]-23.45)<.0001,"other lanes on the very same packet still update")
	var peak := 0.
	for k in 36:
		g.tick(DT)
		if k%2==0: peer.on_packet("F",g.live_frame())
		if k%6==0:
			var message: PackedByteArray = road.packet(s)
			if not message.is_empty(): peer.on_packet("W",message)
		peer.view.render(peer,DT)
		peer.animate(DT)
		await physics_frame
		var copy: Body = other.contacts.users[0]
		peak = maxf(peak,copy.position.distance_to(car.position))
	check(peak<.25,"stopped vehicle continues through walker "+str(peak))
	stand(1,Vector3(21.,0,-5.))
	await advance(135)
	peer.on_packet("Y",sim.packet())
	check(remote.pace[0]>1. and absf(remote.pace[0]-sim.pace[0])<=.026,"newer movement resumes the car")
	var older: Dictionary = JSON.parse_string(stopping.get_string_from_utf8())
	older.seq = other.contacts.serial+1.
	var v: float = remote.pace[0]
	other.contacts.receive(other,older)
	check(remote.pace[0]==v,"delayed contact must not stop a moving car from the past")
	check(remote.brake_stamp.is_empty(),"new lane update releases the per-car guard")
	var loop = sim.get_script().new()
	loop.build()
	var wrap: PackedByteArray = sim.packet()
	wrap.encode_u32(0,4294967294)
	check(loop.receive(wrap),"initial near rollover serial")
	loop.emergency(4294967295,0,7090)
	wrap.encode_u32(0,4294967295)
	check(loop.receive(wrap) and loop.pace[0]==0. and absf(loop.phase[0]-7.09)<.0001,"same stamp held across uint32 end")
	wrap.encode_u32(0,0)
	check(loop.receive(wrap) and loop.pace[0]>1. and loop.brake_stamp.is_empty(),"new stamp after rollover")
	loop.emergency(4294967295,0,7090)
	check(loop.pace[0]>1.,"late pre-rollover event does not rewind")
	print("Brake check peak m ",peak," restart ",v," bytes ",stopping.size())

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	s = g.street()
	sim = s.traffic
	road = s.contacts
	peer_setup()
	await exercise()
	g.started = false
	g.online = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors: print("PASS guest sees emergency brake with missing traffic and late pre-impact lane")
	quit(int(errors>0))
