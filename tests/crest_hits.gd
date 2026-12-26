extends "res://tests/rig_dynamics.gd"
const B = preload("res://village/backroads.gd")

func hit(target: bool):
	g.round_id += 1
	await stage_site(g.Job.VILLAGE)
	var car: Rig = yard.rigs[3]
	var obstacle: Rig = yard.rigs[2]
	var block := StaticBody3D.new()
	yard.add_child(block)
	block.collision_layer = 0
	var before := Vector3.ZERO
	car.transform = B.ground_pose(Vector2(180,1001),0.,1.14)
	car.target_pose = car.transform
	car.update_gear()
	car.contacts.sync_guard()
	g.Space.place_vehicle(car)
	if target:
		obstacle.transform = B.ground_pose(Vector2(180,953.65),PI/2,1.782)
		obstacle.target_pose = obstacle.transform
		obstacle.update_gear()
		obstacle.contacts.sync_guard()
		g.Space.place_vehicle(obstacle)
	else:
		block.collision_layer = 1
		block.position = Vector3(180,9.26,945.7)
		g.solid(block,Vector3.ZERO,Vector3(6.6,8.,.041))
	await board(car,0)
	await board(car,1)
	g.sprinting[0] = true
	g.motion[0] = Vector2.UP
	var start := false
	var airborne := false
	var stopping := false
	var kick := 0.
	var nearest := 9999.
	var turn := 0.
	for frame in 385:
		var old := car.dynamics.mode
		await advance(1)
		kick = maxf(kick,obstacle.dynamics.kick.length())
		nearest = minf(nearest,car.position.z)
		if car.dynamics.mode==D.FLIGHT:
			if not start:
				start = true
				before = obstacle.position
				g.sprinting[0] = false
				g.motion[0] = Vector2.ZERO
			if absf(car.speed)<3.: stopping = true
			if car.position.y>g.floor_at(car.position)+.15: airborne = true
		turn = maxf(turn,absf(obstacle.rotation.z))
		if old==D.FLIGHT and car.dynamics.mode==D.ROAD:
			await advance(70)
			break
	print("target ",target," min z ",nearest," flight ",airborne," stopped ",stopping," broken ",car.broken," side ",before.distance_to(obstacle.position)," impulse ",kick," roll ",turn," final ",car.position)
	check(airborne and stopping and car.broken!=0,"contact in flight")
	check(g.seat==[true,true] and car.dynamics.mode==D.ROAD and absf(car.position.y-g.floor_at(car.position))<.028,"touch down and keep occupants")
	replica(car,"post impact")
	if target:
		check(kick>2.2 or turn>.45,"transfer impact")
		check(before.distance_to(obstacle.position)>.58,"vehicle moved")
		replica(obstacle,"struck vehicle")
	else:
		check(nearest>block.position.z+1.35,"thin barrier held")
		var stop := car.position
		await drive(Vector2.DOWN,86)
		check(car.position.z>stop.z+1.2,"back away")
	g.decide(0,"recover")
	await advance(93)
	g.decide(1,"ride")
	g.decide(0,"ride")
	check(not g.seat.has(true),"both exit")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	await hit(false)
	await hit(true)
	if not errors: print("PASS in-flight impact, thin wall, glass, backing out, striking a pickup, both occupants and release")
	quit(int(errors>0))
