extends "res://tests/lag_lift.gd"
const Driver = preload("res://tests/live_split.gd")
## Separate physics worlds. Stage a door on the guest, withhold snapshots
## and press the accelerator. The host's parked car must never move or spend.
func start():
	setup_pair()
	g.legacy_test = true
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	g.configure_work(g.Job.VILLAGE,false)
	g.start_play()
	peer.start_play()
	await physics_frame
	yard = g.site
	var src: Rig = yard.rigs[0]
	# Slightly different input and render rounding on two clients used to
	# pin the cart against the post office for 90 seconds with W held.
	for gap in [-.15,0.,.15]:
		var start := src.global_transform.translated(Vector3(gap,0,0))
		check(not src.test_move(start,Vector3.FORWARD*12.,null,.004,true),"depot clearance "+str(gap))
	await board(src,1)
	for i in 8:
		sync()
		await physics_frame
		peer.view.render(peer,DT)
		peer.animate(DT)
	var dest: Rig = peer.street().rigs[0]
	check(dest.can_forecast() and dest.pilot==1,"guest drives cart")
	var point := dest.target_pose
	var door := StaticBody3D.new()
	var blocker := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.,3.,.15)
	blocker.shape = box
	door.add_child(blocker)
	peer.street().add_child(door)
	door.transform = point.translated_local(Vector3(0.,1.3,-2.76))
	await physics_frame
	var before := src.transform
	var fuel: int = dest.controls_cab.reserve()
	var moving := false
	var peak_lead := 0.
	for tick in 170:
		peer.motion[1] = Vector2.UP
		peer.sprinting[1] = true
		peer.view.motion_frame(peer,DT)
		peer.view.render(peer,DT)
		peer.animate(DT)
		check(dest.target_pose==point and dest.speed==0. and dest.controls_cab.reserve()==fuel and src.transform==before,"no authoritative writes")
		check(dest.has_forecast and peer.view.road.history.size()<=60,"bounded driver")
		peak_lead = maxf(peak_lead,point.origin.distance_to(dest.position))
		moving = moving or peak_lead>.25
		if peak_lead>1.6 or errors: break
	print("Stalled link, swept door, maximum preview m ",peak_lead)
	check(moving and peak_lead<1.6 and dest.position.z>door.position.z,"wall before chassis")
	door.free()
	await physics_frame
	g.decide(1,"ride")
	for i in 12:
		sync()
		peer.view.motion_frame(peer,DT)
		peer.view.render(peer,DT)
		peer.animate(DT)
	check(not dest.has_forecast and peer.view.road.history.is_empty() and peer.seat==[false,false],"release and clear on dismount")
	check(dest.position.distance_to(point.origin)<.01,"accepted parking pose")
	await board(src,0)
	await board(src,1)
	sync()
	peer.view.motion_frame(peer,DT)
	check(dest.rider==1 and not dest.has_forecast,"no guest throttle from passenger seat")
	g.decide(0,"ride")
	sync()
	peer.view.motion_frame(peer,DT)
	check(dest.pilot==1 and dest.has_forecast,"seat handoff")
	peer.start_play()
	check(peer.view.road.history.is_empty() and not dest.has_forecast,"no old inputs on reconnect")
	check(g.book.data.rows.is_empty() and peer.book.data.rows.is_empty(),"no purchases")
	if not errors:
		g.free()
		view.free()
		await process_frame
		g = Game.new()
		peer = Game.new()
		view = SubViewport.new()
		await bridge_corner()
	if not errors: print("PASS guest cart obstruction, stale reports, fuel, seats, reconnect, pickup at bridge corner and immediate reverse")
	quit(int(errors>0))

# A west bridge post touches the front corner but a large enough turn at
# the start of a prediction would swing the whole cab clear of it.
func bridge_corner():
	setup_pair()
	g.legacy_test = true
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	g.configure_work(g.Job.VILLAGE,false)
	g.start_play()
	peer.start_play()
	await physics_frame
	yard = g.site
	yard.assign(0)
	yard.rent(0)
	var truck: Rig = yard.rigs[yard.HIRES]
	await board(truck,1)
	line(truck,Vector3(51.49782,0,-8.561638),-1.83661735)
	yard.reseat()
	g.motion[1] = Vector2(-.65,-.84).limit_length()
	await advance(18)
	for frame in 10:
		sync()
		await physics_frame
		peer.view.render(peer,DT)
		peer.animate(DT)
	var car: Rig = peer.street().rigs[yard.HIRES]
	var point := car.target_pose
	var pose: Transform3D = car.get_parent().global_transform*point
	var before := truck.transform
	var fuel: int = car.controls_cab.reserve()
	check(absf(truck.speed)<.1 and car.can_forecast(),"stopped at bridge")
	check(car.test_move(pose,-pose.basis.z*.04,null,.001,true),"touching post")
	check(not car.test_move(pose,pose.basis.z*.8,null,.001,true),"room behind truck")
	var lead := 0.
	for turn in [0.,-.15,-.3,-.48,-.61,-.72,-.8,-1.,.14,.51,.89]:
		peer.view.road.reset()
		for tick in 65:
			peer.motion[1] = Vector2(turn,-.84).limit_length()
			peer.view.motion_frame(peer,DT)
			lead = maxf(lead,car.forecast.origin.distance_to(point.origin))
		check(car.has_forecast and point.basis.is_equal_approx(car.forecast.basis),"corner holds wheel "+str(turn))
	check(lead<.01,"no phantom turn around rail")
	# Keep the blocked W samples in history and switch to S. The first
	# reverse entry must take effect without waiting a full RTT.
	for tick in 31:
		peer.motion[1] = Vector2(0,.5)
		peer.view.motion_frame(peer,DT)
		if tick==0: check((car.forecast.origin-point.origin).dot(point.basis.z)>.0001,"immediate release")
	var back := (car.forecast.origin-point.origin).dot(point.basis.z)
	check(back>.55 and back<1.,"reverse while forward samples pending")
	check(car.target_pose==point and car.controls_cab.reserve()==fuel and truck.transform==before,"no host or fuel changes")
	print("bridge 11 steering inputs, corner lead ",lead," m, reverse ",back," m")

	# Release into a live delayed connection. A deliberate reverse must
	# free the same driver and the same truck, without a reset or teleport.
	peer.view.road.reset()
	reset_network(30)
	var driver := Driver.new()
	driver.way = 2
	var rear := truck.position.x
	var reversed := false
	for tick in 1290:
		frames += 1
		await physics_frame
		pump_network()
		peer.view.render(peer,DT)
		peer.animate(DT)
		peer.motion[1] = Vector2.ZERO
		if tick<89:
			peer.motion[1] = Vector2(-.61,-.84).limit_length()
		else:
			driver.east(peer,car,238.62,true,DT)
		g.tick(DT)
		if tick%6==0: g.animate(DT)
		report("M",peer.view.motion_frame(peer,DT))
		if tick%2==0: report("F",g.live_frame())
		if truck.speed< -1.: reversed = true
		rear = minf(rear,truck.position.x)
		if truck.position.x>76.:
			check(rear<50. and reversed and driver.attempts==1,"back off and resume")
			check(truck.pilot==1 and car.pilot==1 and dropped>0,"both seats agree under loss")
			print("bridge reverse and crossing ticks ",tick," minimum x ",rear)
			return
	check(false,"still blocked at bridge "+str([truck.position,truck.rotation.y,truck.speed]))
