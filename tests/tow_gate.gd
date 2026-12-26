extends "res://tests/loaded_gate.gd"
## Cross a real recovery entrance with the personal flatbed or a hired
## winch. The hired one was already promised to the job before connection.
const Steps = preload("res://tests/drive_steps.gd")

func reserve(cab: Rig):
	# Only shorten the long delivery drive. Load and hand off both boxes
	# with two workers, then leave the entry mat before the site opens.
	var spot: Vector3 = yard.gate()+Vector3(-2.,0,10.)
	line(cab,spot)
	yard.follow_cargo()
	yard.cooldown = [0.,0.]
	for k in 2:
		var j: int = yard.FIRST_KIT+k
		yard.amount[j] = yard.distance(yard.depot_point(),yard.check_in())+1.
		var pos: Vector3 = yard.goods[j].position
		Steps.stand(g,k,Vector3(pos.x+(k*2-1)*.84,0,pos.z))
		g.decide(k,"grab")
		check(yard.hand[k]==j,"unload "+str(k))
		Steps.stand(g,k,yard.check_in()+Vector3((k*2-1)*.85,0,0))
		g.decide(k,"grab")
		check(yard.delivered(k),"deliver "+str(k))
	check(yard.transfers[0]==cab.machine_id,"equipment reservation")

func run_tow(leased: bool):
	g.round_id += 1
	g.book.data.garage = [Rig.GaragePaint.MAXIMUM,Rig.TOW,Rig.CRANE]
	await stage_site(g.Job.VILLAGE)
	var id := 12 if leased else 13
	Steps.ask(g,id)
	car = yard.rigs[3]
	if leased:
		var issue := Steps.equip(g)
		check(not issue,issue)
		if errors: return
		fork = yard.rigs[yard.HIRES]
		reserve(fork)
	else:
		fork = yard.rigs[Fleet.FIRST]
		line(fork,yard.gate()+Vector3(2.,0,15.))
	line(car,fork.position+Vector3(0,0,8.),0. if leased else PI)
	await board(car,1)
	await board(fork,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,81)
	await advance(4)
	g.decide(1,"dash/%d/%d/1/n"%[g.round_id,car.machine_id])
	g.decide(0,"grab")
	await advance(4)
	check(fork.dynamics.tow_id==car.machine_id and car.dynamics.tow_owner==fork.machine_id and fork.dynamics.tow_rear!=leased,"hitch "+str([fork.position,car.position,fork.reach,fork.dynamics.tow_id,car.dynamics.tow_owner]))
	if errors: return
	if not leased:
		await drive(Vector2.ZERO,296,true)
		check(car.dynamics.mode==D.BED and fork.attached,"two axles boarded")
	g.decide(0,"strap")
	await advance(85)
	var start_at: Vector3 = car.position-yard.gate()
	g.motion[0] = Vector2(0,-.44)
	for i in 640:
		await advance(1)
		if not fork.available or g.street_plot and fork.position.z<yard.gate().z-7.5: break
	g.motion[0] = Vector2.ZERO
	await advance(140)
	print("At gate ",id," leased ",leased," vehicle ",fork.position-yard.gate()," cargo ",car.position-yard.gate()," mode ",car.dynamics.mode," tow ",fork.dynamics.tow_id," work ",yard.transfers)
	check(g.job==id and fork.position.z<yard.gate().z-7. and car.position.z-yard.gate().z<minf(-1.,start_at.z-6.),"road through gate")
	check(fork.available and car.available and g.seat==[true,true] and fork.pilot==0 and car.pilot==1,"keep seats")
	check(g.visit.incoming_cars.is_empty() and yard.transfers[0]==-1,"no pending switch")
	if errors: return
	observe()
	await checkpoint()
	if leased:
		check(yard.supplied() and fork.dynamics.tow_id==car.machine_id and car.dynamics.tow_owner==fork.machine_id,"supplies and tow at once")
		g.decide(0,"punch")
		await advance(8)
	else:
		check(car.dynamics.mode==D.BED and fork.dynamics.load_id==car.machine_id and fork.attached,"locked deck restored")
		g.decide(0,"strap")
		await advance(62)
		g.decide(0,"punch")
		await advance(218)
	check(not fork.dynamics.engaged() and not car.dynamics.engaged() and car.position.y<.04,"released")
	observe()
	if leased:
		# Back the mini clear, then drive the original rental across the
		# line. Its completed cases must not permanently prevent transfer.
		g.decide(1,"dash/%d/%d/1/auto"%[g.round_id,car.machine_id])
		await drive(Vector2.DOWN,164,false,1)
		await advance(84)
		check(car.position.z>yard.gate().z+3.,"mini out of path "+str(car.position-yard.gate()))
	g.decide(1,"ride")
	await advance(6)
	if leased:
		g.motion[0] = Vector2.DOWN
		for i in 115:
			await advance(1)
			if yard.working.has(fork.machine_id): break
		g.motion[0] = Vector2.ZERO
		await advance(92)
		observe()
		check(yard.working.has(fork.machine_id) and yard.supplied() and not fork.available and g.mounted_body(0)==g.site.winch,"rental enters regular job after release")
	g.decide(0,"ride")
	await advance(6)
	observe()
	check(not g.seat.has(true) and not g.finished and g.book.data.rows.is_empty(),"leave both with no payment")

func start():
	setup_pair()
	g.started = true
	g.online = true
	g.book.memory_only = true
	peer.book.memory_only = true
	var hired := "--hired" in OS.get_cmdline_user_args()
	await run_tow(hired)
	if not errors: print("PASS active recovery gate with occupied ",("rental cable and reserved equipment" if hired else "reverse deck"),", reconnect and safe dismount")
	quit(int(errors>0))
