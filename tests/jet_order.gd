extends "res://tests/rig_dynamics.gd"
## The guest starts with rinse water. Two requests sent from exactly
## the same observed selection may arrive after the swap cooldown.
func simulate_gap(ticks: int):
	for i in ticks:
		await physics_frame
		g.tick(1./60.)
		g.animate(1./60.)

func report(held: bool):
	g.last_input_ack += 1
	peer.view.sequence = g.last_input_ack
	sync()
	peer.acting[1] = held
	peer.view.render(peer,1./60.)
	peer.animate(1./60.)
	for i in 2:
		var remote = peer.jets[i]
		var local = g.jets[i]
		check(remote.visible==local.visible,"same nozzle state "+str(i))
		if local.visible and remote.visible:
			check(remote.flow.get_shader_parameter("foam")==local.flow.get_shader_parameter("foam"),"same material")
			check(remote.flow.get_shader_parameter("path_vector").is_equal_approx(remote.end_point-remote.position),"correct local vector")
	check(g.nozzle==peer.nozzle and g.foam_mode==peer.foam_mode,"tool agreement")

func start():
	setup_pair()
	g.online = true
	g.legacy_test = true
	g.book.memory_only = true
	peer.book.memory_only = true
	g.round_id = 1
	g.configure_work(g.Job.BIG_WASH,false)
	await simulate_gap(5)
	g.acting.fill(true)
	await simulate_gap(3)
	report(true)
	check(g.jets[0].visible and g.jets[1].visible,"foam and rinse ready")
	var late := g.live_frame()
	for ms in [500,700,1000,500,700,1000]:
		var old: int = g.nozzle[1]
		var action := peer.intent("strap")
		var target := (old+1)%3
		await simulate_gap(ms*3/100)
		g.decide(1,action)
		check(g.nozzle[1]==target,"first request "+str(ms))
		await simulate_gap(ms*3/100)
		g.decide(1,action)
		check(g.nozzle[1]==target,"stale Q should not skip a nozzle "+str(ms))
		await simulate_gap(3)
		report(true)
		peer.on_packet("F",late)
		check(peer.nozzle[1]==target and peer.jets[1].visible==(target!=1),"stale state ignored")
		if errors: break
	var stale := peer.intent("strap")
	g.round_id += 1
	g.configure_work(g.Job.BIG_WASH,false)
	await simulate_gap(20)
	g.decide(1,stale)
	check(g.nozzle[1]==2,"old contract ignored")
	g.acting.fill(false)
	await simulate_gap(2)
	report(false)
	check(not peer.jets[0].visible and not peer.jets[1].visible,"both stopped")
	g.round_id += 1
	g.configure_work(g.Job.WASH,false)
	await simulate_gap(3)
	g.acting.fill(true)
	await simulate_gap(4)
	report(true)
	var swap := peer.intent("ride")
	g.decide(1,swap)
	await simulate_gap(30)
	g.decide(1,swap)
	report(true)
	check(g.foam_mode[1],"small wash returns to soap once")
	g.on_packet("-",PackedByteArray())
	g.start_play()
	peer.start_play()
	await simulate_gap(4)
	report(false)
	check(not g.jets[0].visible and not peer.jets[1].visible,"no ghost flow on rejoin")
	if not errors: print("PASS 500/700/1000 ms repeated guest Q, held trigger, rinse, soap, brush, previous contract and reconnect")
	quit(int(errors>0))
