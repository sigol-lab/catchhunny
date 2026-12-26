extends "res://tests/rig_dynamics.gd"
## Village trials use both garage slots. Only initial parking and foot
## placement beside the driver's door are staged (including the change of rig).
const Fleet = preload("res://village/fleet.gd")

func trial(kind: int,blocked: bool,low: bool,reload: bool):
	g.book.data.garage = [Fleet.BONUS|(1<<Rig.DIGGER)|(1<<kind),Rig.DIGGER,kind]
	g.round_id += 1
	if g.job==g.Job.VILLAGE: await stage_site(g.Job.TEST_YARD)
	g.village.parking.clear()
	await stage_site(g.Job.VILLAGE)
	if reload: yard.assign(g.Job.BIG_WASH)
	var dig: Rig = yard.rigs[8]
	var alt: Rig = yard.rigs[9]
	var car: Rig = yard.rigs[3]
	line(dig,Vector3(-61,0,-15))
	var pivot := dig.bucket.global_position
	line(car,Vector3(pivot.x+1.97,0,pivot.z))
	line(alt,Vector3(-49,0,pivot.z),PI*.5)
	await board(dig,0)
	await board(car,1)
	g.decide(0,"strap")
	g.decide(0,"punch")
	await drive(Vector2.UP,7)
	await drive(Vector2.RIGHT,33)
	await advance(100)
	check(car.dynamics.mode==D.OVERTURNED and car.pilot==1,"real digger hit")
	replica(car,"inverted")
	# A bucket just beyond the car blocks the driver's escape arc.
	await drive(Vector2.LEFT,34 if blocked else 105)
	g.decide(0,"strap")
	await advance(5)
	g.decide(0,"ride")
	check(g.seat==[false,true],"switch to alternate machine")
	await board(alt,0)
	g.decide(0,"strap")
	await drive(Vector2.UP,88 if kind==Rig.FORK else 44 if low else 63)
	g.decide(0,"strap")
	var pre := car.position
	var start := -1
	for n in 145:
		g.motion[0] = Vector2.UP if n<115 and start<0 else Vector2.ZERO
		await advance(1)
		if start<0 and car.dynamics.mode==D.AIR:
			start = n
			check(car.dynamics.spin>1. and car.dynamics.lean<0. and car.pilot==1,"opposite rotation from fork or shovel")
			replica(car,"gear strike")
			if reload:
				var packet := {}
				g.motion[0] = Vector2.ZERO
				g.shifts.capture(g,packet,packet,false,false)
				await stage_site(g.Job.TEST_YARD)
				g.configure_work(g.Job.VILLAGE,false)
				yard = g.site
				g.online = true
				check(g.shifts.restore_slot(g,packet),"resume loaded rotation")
				g.online = false
				car = yard.rigs[3]
				alt = yard.rigs[9]
				check(car.dynamics.spin>1. and car.dynamics.lean<0. and g.seat==[true,true],"momentum and roles")
				replica(car,"restarted")
	g.motion[0] = Vector2.ZERO
	await advance(87)
	print("gear ",[kind,blocked,low,reload]," first ",start," mode ",car.dynamics.mode," distance ",pre.distance_to(car.position))
	check(start>0 and alt.pilot==0 and car.pilot==1,"contact and both drivers")
	if low or blocked:
		check(car.dynamics.mode==D.OVERTURNED and pre.distance_to(car.position)>.35,"blocked by boom or insufficient torque")
		g.decide(1,"recover")
		await advance(36)
	else:
		check(pre.distance_to(car.position)>3. and car.basis.y.y>.98,"physical righting")
	check(car.dynamics.mode==D.ROAD and not car.pinned,"free to drive")
	replica(car,"landed")
	g.decide(1,"ride")
	check(g.seat==[true,false],"dismount")
	check(g.book.data.rows.is_empty() and not g.finished,"no payout")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await trial(Rig.FORK,false,false,true)
	await trial(Rig.LOADER,false,false,false)
	await trial(Rig.LOADER,false,true,false)
	await trial(Rig.FORK,true,false,false)
	if not errors: print("PASS fork and wheel loader right a car, restart at first impact, blocked arc and weak strike")
	quit(int(errors>0))
