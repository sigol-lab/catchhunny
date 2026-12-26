extends "res://tests/two_jobs.gd"
## A full village day on the host clock. Use the actual framed local link on
## both sides. Delivery pauses are deterministic and do not simulate a WAN.
var wire_bytes := 0
var batch_high := 0
var joins := 0
var base_nodes := 0
var base_memory := 0
var base_traffic := -1
var traffic_high := 0
var base_orphans := -1
var node_peak := 0
var memory_peak := 0
var times := PackedInt64Array()
var fast := "--short" in OS.get_cmdline_user_args()

func wire(a,receiver):
	var batch: PackedByteArray = a.link.output
	if batch.is_empty(): return
	wire_bytes += batch.size()
	batch_high = maxi(batch_high,batch.size())
	receiver.link.pending.append_array(batch)
	a.link.output.clear()
	receiver.link.drain_packets()

func reset_pair():
	if joins:
		g.on_packet("-",PackedByteArray())
		check(not g.online and not g.seat.has(true) and g.motion[1].is_zero_approx(),"suspended before rejoin")
	for node in [g,peer]:
		node.link.close()
		node.link.active = true
		node.link.authenticated = true
		node.start_play()
	joins += 1
	wire(g,peer)

func observe(tick: int):
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var memory := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	# A local road user is built on its first approach. Account for the
	# actual finite set of visible models, never an arbitrary allowance.
	var traffic_nodes := 0
	var seen := 0
	for world in [g,peer]:
		var traffic = world.street().traffic
		for model in traffic.visuals:
			if not model: continue
			seen += 1
			traffic_nodes += 1+model.root.find_children("*","",true,false).size()
	check(seen<=2*g.street().traffic.N,"bounded roadside art")
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if not base_nodes:
		base_traffic = traffic_nodes
		base_orphans = orphans
		base_nodes = nodes
		base_memory = memory
	check(orphans<=base_orphans,"no orphan accumulation")
	traffic_high = maxi(traffic_high,traffic_nodes)
	node_peak = maxi(node_peak,nodes-traffic_nodes+base_traffic)
	memory_peak = maxi(memory_peak,memory)
	check(g.online and peer.online and g.job==3 and peer.job==3 and b.job==4 and peer.roster.second and peer.roster.second.job==4,"both assignments")
	check(absf(g.calendar.seconds-peer.calendar.seconds)<.4,"clocks")
	check(g.roster.side==peer.roster.side and g.roster.side==[false,true],"one actor in each site")
	check(0==g.book.data.rows.size() and not g.save_error and not g.calendar.failed,"no extra charges")
	check(g.book.data.has("visit") and g.book.data.get("side",{}).has("visit"),"checkpoint spans sites")
	check(g.live_frame().size()<=1076 and g.roster.packet().size()<=1076 and batch_high<65536,"frame and burst budget")
	for p in 2:
		var a: Vector3 = g.current(p).players[p].global_position
		var c: Vector3 = peer.current(p).players[p].global_position
		check(a.is_finite() and c.distance_to(a)<.9,"position converges")
		check(peer.current(p).view.history.size()<=60,"bounded replay history")
	if tick%36000==0 or fast:
		print("pair_day tick ",tick," joins ",joins," nodes ",nodes," traffic ",traffic_nodes," other ",nodes-traffic_nodes," static ",memory," bytes ",wire_bytes)

func run():
	join()
	await boot()
	for node in [g,peer]:
		node.init_link()
		node.book.memory_only = true
		node.book.calendar = node.calendar
	take(0,3)
	take(1,4)
	if not check(b!=null,"two signed contracts"):
		quit(1)
		return
	await arrive(0,g)
	await arrive(1,b)
	await step(60)
	g.shifts.save_current(g)
	reset_pair()
	var duration := 3600 if fast else 144000
	var interval := 600 if fast else 12000
	for i in range(1,duration+1):
		await physics_frame
		if i%interval==1 and i>interval: reset_pair()
		var cycle := i%600
		g.motion[0] = Vector2.RIGHT*.4 if cycle<18 else Vector2.LEFT*.4 if cycle<36 else Vector2.ZERO
		peer.motion[1] = Vector2.LEFT*.32 if cycle<18 else Vector2.RIGHT*.32 if cycle<36 else Vector2.ZERO
		# Delay a batch of snapshots for a quarter second every ten seconds.
		var hold := cycle in range(131,146)
		var stamp := Time.get_ticks_usec()
		peer.simulate(DT)
		if not hold: wire(peer,g)
		g.simulate(DT)
		if not hold: wire(g,peer)
		if i%3==0:
			peer.view.render(peer,DT*3.)
			peer.animate(DT*3.)
			g.animate(DT*3.)
		if i>180: times.append(Time.get_ticks_usec()-stamp)
		if i%600==0:
			observe(i)
			if errors>0: break
	times.sort()
	if not fast:
		check(g.calendar.phase_id()==2 and not g.calendar.night() and g.calendar.date_text()=="1월 2일","day and night")
	check(node_peak-base_nodes<96 and memory_peak-base_memory<12*1024*1024,"bounded growth")
	check(g.shifts.save_current(g),"last checkpoint")
	print("new traffic nodes ",traffic_high-base_traffic," other nodes delta ",node_peak-base_nodes," memory delta ",memory_peak-base_memory," burst ",batch_high," us median/p95/p99 ",times[times.size()/2],"/",times[times.size()*95/100],"/",times[times.size()*99/100])
	if not errors: print("PASS ",duration," ticks, 2 sites, ",joins-1," reconnects, simulated link bursts, clock, checkpoints and bounded resources")
	quit(mini(1,errors))
