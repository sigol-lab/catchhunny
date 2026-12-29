extends "res://tests/through_shift.gd"

func start():
	var n := id()
	if n not in [55,56]:
		check(false,"choose refuge or flood")
		return await end("select")
	if not await open(n): return await end("gate")
	if n==55: await refuge()
	else: await flood()
	await finish(s.needed())

func refuge():
	if not await via([Vector2(3.,42.),Vector2(3.,8.5),Vector2(0.,8.5)],.9): return
	for j in 15:
		if j in s.onsite: continue
		var a: Vector2 = s.flat(s.source(j))
		var b: Vector2 = s.flat(s.goals[j])
		var x := a.x+(-3. if a.x>0. else 3.)
		if not await via([Vector2(x,8.5),Vector2(x,a.y-2.321)],.856): return
		if j<5:
			if not await via([a-Vector2.DOWN*1.572],1.13): return
			# A running follower can frighten a rescue. Stand quietly and
			# approach from the occupied shoulder before trying to lift.
			await run_for(62 if alone_mode else 18)
			await push(0 if alone_mode and pilot.follow_route else j%2,KEY_Q)
			await run_for(121)
			if alone_mode and s.trust[j]<1.:
				for tick in 342:
					if s.trust[j]>=1.: break
					await step()
			check(s.trust[j]==1.,"calm at shoulder "+str([j,s.trust]))
		if not await lift(j,-1.): return
		var route := [Vector2(a.x,8.5),Vector2(0.,8.5),Vector2(0.,-11.72),Vector2(b.x,-11.72)]
		if not await convey(j,route,b): return
		if not await via([Vector2(b.x,-11.72),Vector2(0.,-11.72),Vector2(0.,8.5)],1.4): return
	check(s.trust.count(1.)==5 and s.count_fixed()==15,"all recovered")

func flood():
	if not await via([Vector2(.0,39.),Vector2(-5.64,39.),Vector2(-5.64,-2.96)]): return
	for j in 3:
		var x: float = s.source(j).x
		if not await via([Vector2(x,-3.14)]): return
		if not await lift(j): return
		var pedal := Vector2(s.PEDALS[j].x,s.PEDALS[j].z)
		if not await convey(j,[Vector2(x,-1.56),Vector2(pedal.x,1.)],pedal,false,86): return
		check(bool(s.pump&(1<<j)),"pedal "+str(j))
		if not await via([Vector2(pedal.x,-2.96)]): return
	check(s.clear_bits==7 and s.pump==7,"flow opened")
	for j in [3,4,5,12,13,14,6,7,8,9,10,11]:
		if j in s.onsite: continue
		var x: float = s.source(j).x
		var b: Vector2 = s.flat(s.goals[j])
		var lane := -5.6 if x<=0. else 5.53
		var dest := [Vector2(lane,-17.),Vector2(lane,14.)]
		if j<6 or j>=12:
			var z := -43.11 if j<6 else -28.12
			var north := -2.96 if j==3 else 15.73
			if not await via([Vector2(lane,north),Vector2(lane,z),Vector2(x,z)]): return
			if not await lift(j): return
			if j<6: dest.push_front(Vector2(lane,-43.11))
			dest.append(Vector2(b.x,16.11))
			if not await convey(j,dest,b): return
			if not await via([Vector2(b.x,15.73)]): return
		else:
			if not await via([Vector2(lane,15.73),Vector2(lane,38.3),Vector2(x,38.3)]): return
			if not await lift(j,-1.): return
			if not await convey(j,[Vector2(x,38.4),Vector2(lane,38.4),Vector2(lane,-22.),Vector2(x,-28.4)],b): return
			if not await via([Vector2(b.x,-28.4),Vector2(lane,-22.),Vector2(lane,15.73)]): return
	await run_for(770)
	check(s.water<.139 and s.pump==7 and s.clear_bits==7,"pumped")
