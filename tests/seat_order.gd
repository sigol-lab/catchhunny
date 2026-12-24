extends "res://tests/vehicle.gd"

func start():
	var g := Game.new()
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.online = true
	g.book.path = "res://.tests/seat_%d.json"%OS.get_process_id()
	for mode in ["simultaneous","late","moving","steering","changed_job"]:
		g.configure_work(3,false)
		g.round_id += 1
		g.input_delay = .7
		await physics_frame
		for p in 2: g.players[p].position = g.truck.to_global(Vector3(2.11,.04,p-.2))
		var wire: String = g.intent("ride")
		g.decide(0,"ride")
		check(g.driver==0,"initial host seat")
		if mode=="changed_job":
			g.round_id += 1
			g.decide(1,wire)
			check(not g.seat[1] and g.driver==0,"stale room request")
			continue
		if mode=="late":
			for j in 28:
				g.tick(1./60.)
				await physics_frame
		if mode=="moving": g.speed = .21
		if mode=="steering": g.motion[0] = Vector2.UP
		g.decide(1,wire)
		g.decide(1,wire)
		check(g.seat==[true,true] and g.driver==(1 if mode=="simultaneous" else 0),"seat order "+mode)
		g.motion[0] = Vector2.ZERO
		g.speed = 0.
		var leave: String = g.intent("ride")
		g.decide(1,leave)
		g.decide(1,leave)
		check(g.seat==[true,false] and g.driver==0,"double exit "+mode)
	var frame := PackedFloat32Array([.5,0.,0.,0.,0.]).to_byte_array()
	frame.encode_u32(12,90)
	frame.encode_u32(16,48)
	g.on_packet("M",frame)
	frame.encode_u32(12,88)
	frame.encode_float(0,-.5)
	g.on_packet("M",frame)
	check(g.motion[1].x==.5 and g.last_input_ack==90,"older move cannot rewind a newer one")
	g.free()
	await process_frame
	if not errors: print("PASS seat ordering, repeat enter/exit, active driver, old job and reordered movement")
	quit(int(errors>0))
