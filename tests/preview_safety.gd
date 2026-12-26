extends "res://tests/lag_lift.gd"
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
	if not errors: print("PASS guest cart swept obstruction, stale reports, unchanged fuel, exit, passenger promotion and reconnect")
	quit(int(errors>0))
