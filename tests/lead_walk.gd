extends "res://tests/contract_play.gd"
## Start in front of a just-adopted pet, then turn around twice in
## the same lane. A stationary animal should not pin its walker.
const IDS := [0,1,2,15,16]

func start():
	await town()
	s = g.street()
	var pets = s.pets
	var family = g.life.companions
	g.album.enabled = false
	var test := 0
	var moves := 0
	for k in IDS:
		var base := Vector2(-11.,22.1)
		place(0,base)
		place(1,base+Vector2(1.78,.61))
		s.contacts.users[s.traffic.N+k].retire()
		var a: Dictionary = pets.animals[k]
		a.pos = base+Vector2(0.,1.12)
		a.pace = 0.
		a.yaw = PI
		a.dir = Vector2.ZERO
		a.left = 2.
		await frames(4)
		g.request("liftpet")
		await frames(3)
		if pets.carried[0]!=k:
			check(false,"lift "+str([k,pets.carried,a.pos]))
			break
		key(KEY_N)
		g.life.journal.select(6)
		key(KEY_2)
		await frames(3)
		key(KEY_ESCAPE)
		g.request("liftpet")
		await frames(4)
		family.submit("leash",k,family.rev())
		await frames(5)
		check(family.leash[0] and family.owners[0]==k,"adopt and lead")
		for pass0 in 3:
			var initial: Vector2 = s.flat(s.here(0))
			var steer := Vector2.DOWN if pass0%2==0 else Vector2.UP
			var biggest := 0.
			var previous: Vector2 = a.pos
			var max_gap := 0.
			for tick in 300:
				await step(steer*.61,steer*.61)
				biggest = maxf(biggest,a.pos.distance_to(previous))
				max_gap = maxf(max_gap,a.pos.distance_to(s.flat(s.here(0))))
				previous = a.pos
			var dist: float = (s.flat(s.here(0))-initial).dot(steer)
			print("Walk ",k," pass ",pass0," metres ",dist," gap ",max_gap," step ",biggest," actor ",s.here(0)," pet ",a.pos)
			check(dist>10. and max_gap<5.29 and biggest<.25,"free lane "+str([k,pass0]))
			moves += 1
			await run_for(55)
		family.submit("rest",k,family.rev())
		await run_for(15)
		test += 1
		if "--one" in OS.get_cmdline_user_args(): break
	check(test==(1 if "--one" in OS.get_cmdline_user_args() else 5) and moves==3*test,"all passes")
	await end("walker can approach, reverse and pass each pet with a physical lead")
