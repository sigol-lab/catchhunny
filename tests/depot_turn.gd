extends "res://tests/split_shift.gd"
## The spare-truck trip used to stall on the cart door after a diagonal
## stop under jitter. Replay the observed foot position, then real exits.
const Pilot = preload("res://tests/live_split.gd")
const BAY := Vector3(43.30197,0,1.269123)
var longest := 0

func approach_desk(cart,yaw: float,observed:=false):
	var pilot := Pilot.new()
	var centre: Vector3 = g.visit.centre
	cart.position = BAY-centre
	cart.rotation.y = yaw
	cart.speed = 0.
	cart.target_pose = cart.transform
	cart.force_update_transform()
	cart.update_gear()
	cart.reset_physics_interpolation()
	mount(0,cart)
	await advance(5)
	g.decide(0,"ride")
	await advance(9)
	check(not g.seat[0],"normal exit")
	if observed:
		D.stand(g,0,Vector3(44.9908,0,1.27148)-centre)
		await advance(14)
	# No position overrides or changes to collisions after setup.
	var previous: Vector3 = g.players[0].position
	var step := 0.
	pilot.advance(76)
	for tick in 240:
		pilot.step(g,0,DT,Callable())
		await advance(1)
		var now: Vector3 = g.players[0].position
		step = maxf(step,previous.distance_to(now))
		previous = now
		if pilot.phase==77:
			longest = maxi(longest,tick+1)
			break
	var end := previous+centre
	check(pilot.phase==77 and Vector2(end.x,end.z).distance_to(Vector2(41.86,4.77))<.32,"walk around cart at "+str(yaw))
	check(step<.1 and (cart.position+centre).distance_to(BAY)<.08,"no warp or moving cart")
	g.motion[0] = Vector2.ZERO
	await advance(4)

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	D.ask(g,0)
	var s = g.street()
	D.stand(g,0,s.counter()+Vector3.RIGHT*2)
	await enter_alone(1,0)
	var cart = s.rigs[0]
	await approach_desk(cart,-2.4424,true)
	for angle in [-2.4424,-2.6,-2.82,-3.0,PI,2.83,2.38]:
		await approach_desk(cart,angle)
	g.started = false
	g.online = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors: print("PASS depot approach, 8 cart exits, max ticks ",longest)
	quit(int(errors>0))
