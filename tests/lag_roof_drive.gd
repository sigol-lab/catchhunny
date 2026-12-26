extends "res://tests/lag_lift.gd"
## Drive a curve with a second worker on the roof, exchange roles, and
## step across the roof before jumping off while the car is still moving.

func press(p: int,key: String):
	if p: send_guest(key)
	else: send_host(key)

func cross_roof(delay: int,rider: int):
	var driver := 1-rider
	reset_network(delay)
	g.configure_work(g.Job.TEST_YARD,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var car: Rig = yard.rigs[Rig.MINI]
	line(car,Vector3(0,0,6))
	arrange(driver,car.to_global(Vector3(1.68,.06,.1)))
	arrange(rider,car.to_global(Vector3(-1.54,.06,-.23)))
	var start := Vector3.INF
	var moving_samples := 0
	var supported := 0
	var max_height := 0.
	var turn := 0.
	var moved := 0.
	var top := 0.
	var jump := Vector3.INF
	var jump_tick := -1
	var jump_speed := 0.
	var travel := 0.
	var seat_errors := 0
	var land := 0
	var high := 0.
	# The destination car and start positions are the only fixture setup.
	# From here the guest sends unreliable axes and reliable jump/ride intents.
	for tick in 724:
		frames += 1
		await physics_frame
		pump_network()
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			var copy: Rig = peer.site.rigs[Rig.MINI]
			if copy.dynamics.standing and absf(copy.speed)>1.:
				var visible: Vector3 = copy.to_local(peer.players[rider].global_position)
				var remote: Vector3 = copy.target_pose.affine_inverse()*peer.target[rider].origin
				moving_samples += 1
				max_height = maxf(max_height,absf(visible.y-remote.y))
				if not peer.seat[driver] or peer.seat[rider] or copy.dynamics.load_kg!=70.: seat_errors += 1
		g.motion[0] = Vector2.ZERO
		peer.motion[1] = Vector2.ZERO
		var car_input := Vector2.ZERO
		var walk := Vector2.ZERO
		# Board, climb, accelerate, walk right, jump left and exit.
		if tick==77: press(driver,"ride")
		if tick>=120 and tick<159: walk = Vector2.RIGHT
		if tick>=246 and tick<369: car_input = Vector2.UP if tick<319 else Vector2(.26,-.90)
		if tick>=286 and tick<293: walk = Vector2.RIGHT
		if tick>=332 and tick<390: walk = Vector2.LEFT
		g.motion[0] = walk if rider==0 else car_input
		peer.motion[1] = walk if rider==1 else car_input
		if tick in [120,332]: press(rider,"jump")
		if tick==593: press(driver,"ride")
		g.tick(DT)
		var p = g.players[rider]
		var pos: Vector3 = car.to_local(p.global_position)
		if tick==237:
			start = pos
			check(g.seat[driver] and not g.seat[rider] and g.footing[rider].on(car),"first jump to roof")
		if tick>=246 and tick<332:
			if g.footing[rider].on(car) and not g.seat[rider] and car.dynamics.load_kg==70.: supported += 1
			moved = maxf(moved,pos.x-start.x)
		if tick>=332 and tick<420 and jump_tick<0 and pos.y>start.y+.09:
			jump = p.position
			jump_tick = tick
			jump_speed = absf(car.speed)
		if jump_tick>=0:
			high = maxf(high,p.position.y-jump.y)
			if tick==jump_tick+10: travel = jump.z-p.position.z
			if p.is_on_floor() and p.position.y<.10 and g.hit[rider]<=0.: land += 1
		if tick>=310 and tick<420:
			turn = maxf(turn,absf(car.rotation.y))
			top = maxf(top,absf(car.speed))
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2: report("F",g.live_frame())
	print("Drive roof ",delay*2000/60,"ms rider ",rider," support ",supported,
		" samples ",moving_samples," vertical error ",max_height," step ",moved,
		" turn ",turn," top speed ",top," launch ",jump_speed," travel ",travel,
		" rise ",high," grounded ",land," seat errors ",seat_errors," loss ",dropped)
	check(supported==86 and moving_samples>=35 and max_height<.005 and seat_errors==0,"supported while driving")
	check(moved>.12 and turn>.09 and top>4. and jump_speed>2.5 and travel>.22 and high>.62 and land>80,"step, corner and take momentum into jump")
	check(g.seat==[false,false] and g.seat==peer.seat and car.dynamics.load_kg==0. and dropped>200 and g.book.data.rows.is_empty() and not g.finished,"both down without a ghost or receipt")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for delay in [15,18,21,30]:
		for id in 2:
			await cross_roof(delay,id)
	if not errors: print("PASS both drivers, roof walk and moving jumps with burst loss at 500/600/700/1000ms")
	quit(int(errors>0))
