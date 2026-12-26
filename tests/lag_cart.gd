extends "res://tests/lag_lift.gd"
## A remote driver takes the public cart through the first narrow bridge.
## The driver only observes the guest's render and ordinary speed readout.
const Trip = preload("res://tests/live_split.gd")

func cross(delay: int):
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
	g.players[1].position = Vector3(5.08,.07,4.588)
	g.players[1].force_update_transform()
	var car: Rig = yard.rigs[0]
	var driver := Trip.new()
	var passed := false
	var worst := 0.
	var lead := 0.
	var progress := 0.
	var stopped := 0
	for tick in 3600:
		frames += 1
		await physics_frame
		pump_network()
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			var other: Rig = peer.street().rigs[0]
			peer.motion[1] = Vector2.ZERO
			if tick==145: send_guest("ride")
			if other.pilot==1:
				driver.east(peer,other,238.62)
				lead = maxf(lead,other.position.distance_to(other.target_pose.origin))
		g.tick(DT)
		if tick%6==0: g.animate(DT)
		report("M",peer.view.motion_frame(peer,DT))
		if tick%2==0: report("F",g.live_frame())
		if tick>280 and car.pilot!=1:
			check(false,"guest seat "+str([car.kind,car.position,g.players[1].position]))
			return
		if car.position.x>50. and car.position.x<73.:
			worst = maxf(worst,absf(car.position.z+12.))
		if car.position.x>70.: passed = true
		if driver.way==5 and absf(car.speed)<.15 and passed:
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
	for delay in [18,1,3,9,15,21,30]:
		if delay!=18:
			g.free()
			view.free()
			await process_frame
			g = Game.new()
			peer = Game.new()
			view = SubViewport.new()
		setup_pair()
		g.legacy_test = true
		await cross(delay)
		if errors: break
	if not errors: print("PASS guest drove over bridge under loss")
	quit(int(errors>0))
