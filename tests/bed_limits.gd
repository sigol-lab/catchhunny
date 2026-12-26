extends "res://tests/bed_freight.gd"
## No edits to cargo velocities or angles. The wall is 4 cm thick.

func worst_overlap(n: int) -> float:
	var worst := 0.
	for j in n:
		var a: Vector3 = pickup.plate.to_local(yard.goods[j].global_position)
		for k in range(j+1,n):
			var b: Vector3 = pickup.plate.to_local(yard.goods[k].global_position)
			var depth: Vector3 = (yard.dims[j]+yard.dims[k])*.5-(a-b).abs()
			worst = maxf(worst,minf(depth.x,depth.z))
	return worst

func bend():
	await setup_load(3)
	lever("loosen",1)
	check(yard.fit_slot(pickup,4)<0,"no extra cargo while sliding")
	var lateral := 0.
	var depth := 0.
	for tick in 171:
		g.motion[0] = Vector2.UP if tick<58 else Vector2(.68,-1.) if tick<99 else Vector2.ZERO
		await advance(1)
		lateral = maxf(lateral,absf(offset(2).x))
		depth = maxf(depth,worst_overlap(3))
	print("curve max slip ",lateral," overlap ",depth," speed ",pickup.speed)
	check(yard.tie_down.free_count(pickup)==3 and lateral>.067,"lateral load transfer")
	check(depth<.012,"three boxes remain separated")
	compare("bend")
	lever("secure",1)
	await advance(35)
	check(yard.tie_down.motion.is_empty() and worst_overlap(3)<.001,"three retied")
	var exit: String = peer.intent("ride")
	g.decide(0,"ride")
	check(pickup.pilot==1 and g.seat==[false,true],"passenger becomes driver")
	g.decide(1,exit)
	g.decide(1,exit)
	check(g.seat==[false,false] and pickup.pilot<0,"one exit despite driver change and duplicate")
	g.decide(1,"dash/%d/2/1/loosen"%g.round_id)
	check(yard.tie_down.motion.is_empty(),"stale command from cab")
	arrange(1,pickup.to_global(Vector3(1.93,0,1.56)))
	await advance(5)
	g.decide(1,"dash/%d/2/0/loosen"%g.round_id)
	check(yard.tie_down.free_count(pickup)==3,"nearby helper on foot")

func carriers(kind: int):
	g.round_id += 1
	await stage_site(g.Job.TEST_YARD)
	pickup = yard.rigs[kind]
	line(pickup,Vector3(-3,0,4.8))
	await board(pickup,0)
	if kind in [Rig.VAN,Rig.MINI]:
		g.decide(0,"strap")
		await advance(36)
	for j in [2,4]:
		var slot: int = yard.fit_slot(pickup,j)
		check(slot>=0,"fits "+str([kind,j]))
		if slot>=0: yard.mount_item(pickup,j,slot)
	if kind==Rig.VAN:
		g.decide(0,"strap")
		await advance(36)
	if kind==Rig.MINI:
		check(yard.fit_slot(pickup,1)<0,"insufficient real width despite free slot")
	lever("loosen")
	await drive(Vector2.UP,76)
	var delta := offset(2)
	await advance(69)
	print("carrier ",kind," slots ",yard.slot," travel ",delta," return ",offset(2))
	check(yard.tie_down.free_count(pickup)==2 and delta.distance_to(offset(2))>.09,"both loads moving "+str(kind))
	lever("secure")
	await advance(88)
	check(yard.tie_down.motion.is_empty() and yard.lines[4].visible and yard.lines[2].visible,"retied "+str(kind))
	sync()

func wall_brake():
	await setup_load(2)
	lever("loosen",1)
	g.decide(0,"strap")
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	yard.add_child(wall)
	wall.position = pickup.position+Vector3(0,2,4.83)
	g.solid(wall,Vector3.ZERO,Vector3(4.6,2.86,.04))
	await advance(43)
	check(yard.tie_down.free_count(pickup)==2 and pickup.open,"two parcels and open ramp")
	await drive(Vector2.DOWN,40)
	var edge := -INF
	for tick in 82:
		await advance(1)
		edge = maxf(edge,yard.goods[0].position.z+yard.dims[0].z*.5)
	var gap: float = wall.position.z-edge
	print("wall ",wall.position," gap ",gap," car ",pickup.position," slide ",offset(0)," box ",yard.goods[0].position)
	check(gap>0. and gap<.1,"stopped at thin wall")
	check(yard.state[0]==yard.CARGO and not yard.tie_down.tail_clear(pickup),"straddling gate")
	g.decide(0,"strap")
	check(pickup.open and not pickup.controls_cab.allow(g,0,"tail"),"cannot close through box")
	lever("secure")
	await advance(68)
	g.decide(0,"strap")
	await advance(37)
	check(not pickup.open and pickup.tail.rotation.x<.01 and yard.lines[0].visible,"recover from blocked gate")
	compare("wall")
	wall.queue_free()

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await bend()
	for k in [Rig.MINI,Rig.CART,Rig.VAN]: await carriers(k)
	await stage_site(g.Job.VILLAGE)
	pickup = yard.rigs[2]
	check(yard.tie_down.free_count(pickup)==3 and not g.seat.has(true),"return to parked loads without crew")
	check(worst_overlap(3)<.002,"parked separated")
	await stage_site(g.Job.TEST_YARD)
	# Start a clean wall fixture. A parked vehicle already carries the
	# previous scenario's third free parcel, so reusing it is not valid.
	g.village.parking.clear()
	await wall_brake()
	if not errors: print("PASS turn, 3 loads, simultaneous exit, outside straps, mini, cart, van, thin wall and gate recovery")
	quit(int(errors>0))
