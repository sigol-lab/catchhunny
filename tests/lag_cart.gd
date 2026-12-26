extends "res://tests/lag_lift.gd"
## A guest takes the public cart and a spare pickup over the first bridge.
## Only stage the spare and an oncoming car. All turns are normal inputs.
## The driver only observes the guest's render and ordinary speed readout.
const Trip = preload("res://tests/live_split.gd")

const ONCOMING := 21

func cross(delay: int,span:=0.):
	reset_network(delay)
	g.book = g.Wallet.new()
	g.book.memory_only = true
	peer.book = peer.Wallet.new()
	peer.book.memory_only = true
	g.started = true
	g.round_id += 1
	g.configure_work(g.Job.VILLAGE,false)
	g.start_play()
	peer.start_play()
	await physics_frame
	yard = g.site
	yard.assign(0)
	var spare := span>0.
	if spare:
		yard.rent(0)
		yard.add_spare()
		yard.loan_rev += 1
		g.players[1].position = Vector3(36.57,.07,-1.54)
	else:
		g.players[1].position = Vector3(5.08,.07,4.588)
	g.players[1].force_update_transform()
	var slot: int = yard.HIRES+1 if spare else 0
	var car: Rig = yard.rigs[slot]
	var closest := INF
	var body = yard.contacts.users[ONCOMING]
	var driver := Trip.new()
	var passed := false
	var worst := 0.
	var lead := 0.
	var progress := 0.
	var stopped := 0
	for tick in 3600:
		if spare and tick==145:
			var sim = yard.traffic
			body.retire()
			sim.phase[ONCOMING] = sim.paths[ONCOMING].closest(Vector2(50.,-14.24))-span
			sim.pace[ONCOMING] = 8.86
			sim.locate(ONCOMING)
			sim.elapsed = 0.
			yard.contacts.step(yard,DT)
		frames += 1
		await physics_frame
		pump_network()
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			var other: Rig = peer.street().rigs[slot]
			peer.motion[1] = Vector2.ZERO
			if tick==145: send_guest("ride")
			if other.pilot==1:
				driver.east(peer,other,238.62,spare)
				lead = maxf(lead,other.position.distance_to(other.target_pose.origin))
		g.tick(DT)
		if tick%6==0: g.animate(DT)
		report("M",peer.view.motion_frame(peer,DT))
		if tick%2==0: report("F",g.live_frame())
		if tick>280 and car.pilot!=1:
			check(false,"guest seat "+str([car.kind,car.position,g.players[1].position]))
			return
		if spare:
			if body.active:
				closest = minf(closest,car.position.distance_to(body.position))
			if car.position.x>46. and car.position.x<73.:
				worst = maxf(worst,absf(car.position.z+10.28))
			if car.position.x>77.:
				print("PASS pickup ",delay*2000/60," ms, offset ",worst," m, closest centres ",closest," m, ticks ",tick)
				check(worst<1.8 and lead<13.501,"pickup stays in lane and preview bounds")
				check(closest>3. and closest<5.8,"passes oncoming traffic without overlap")
				return
		elif car.position.x>50. and car.position.x<73.:
			worst = maxf(worst,absf(car.position.z+12.))
		if car.position.x>70.: passed = true
		if not spare and driver.way==5 and absf(car.speed)<.15 and passed:
			print("PASS road ",delay*2000/60," ms inside ",tick," ticks, peak offset ",worst," m, lead ",lead," m, stop ",car.position)
			check(worst<1.8 and lead<13.501,"inside lane and preview bounds")
			check(absf(car.position.x-238.62)<5. and car.position.z< -26.,"arrival")
			return
		if car.position.x>progress+.5:
			progress = car.position.x
			stopped = 0
		elif driver.way==2:
			stopped += 1
			if stopped>450: break
	check(false,"cart stuck "+str([delay,driver.way,car.position,car.rotation.y,car.speed,worst,lead]))

func start():
	var cases: Array = [[18,0.],[1,0.],[3,0.],[9,0.],[15,0.],[21,0.],[30,0.],[30,36.],[30,56.],[21,48.5]]
	for i in cases.size():
		if i>0:
			g.free()
			view.free()
			await process_frame
			g = Game.new()
			peer = Game.new()
			view = SubViewport.new()
		setup_pair()
		g.legacy_test = true
		await cross(cases[i][0],cases[i][1])
		if errors: break
	if not errors: print("PASS guest crossed bridge under loss, 7 cart deliveries and 3 oncoming pickup encounters")
	quit(int(errors>0))
