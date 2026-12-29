extends "res://tests/through_shift.gd"

func start():
	var n := id()
	if n not in [62,63]:
		check(false,"choose bridge or turbine")
		return await end("gate")
	if not await open(n): return await end("gate")
	if n==62: await bridge()
	else: await power()
	await finish(s.needed())

func bridge():
	if not await via([Vector2(0.,40.54)]): return
	for j in 15:
		if j in s.onsite: continue
		var a: Vector2 = s.flat(s.source(j))
		var b: Vector2 = s.flat(s.goals[j])
		var path := []
		if j<10:
			if not await via([Vector2(a.x,40.54)]): return
			if not await lift(j,-1.): return
		else:
			var x := 11.52 if a.x>0. else -11.52
			if not await via([Vector2(x,40.5),Vector2(x,-43.3),Vector2(a.x,-43.3)]): return
			if not await lift(j): return
			if j==12: path = [Vector2(-11.52,-43.3),Vector2(-11.52,31.51)]
			if j in [10,11]: path = [Vector2(s.SIDE[j%2],28.24)]
		if not await convey(j,path,b): return
		if not await via([Vector2(b.x,40.5)]): return
	check(s.ready_for_test(),"ready for crossing")
	if not await via([Vector2(0.,40.5),Vector2(0.,32.82)],.73): return
	if alone_mode:
		switch(0)
		if not g.solo.follow: key(KEY_F3)
	await run_for(8)
	var highest := 0.
	for i in 1650:
		await step(Vector2.UP,Vector2.UP)
		highest = maxf(highest,g.players[0].position.y)
		if maxf(g.players[0].position.z,g.players[1].position.z)<-18.: break
	print("On footbridge ",s.checked,"/1023 high ",highest," sag ",s.sag_max)
	check(highest>3. and s.sag_max>.092 and s.checked==1023 and maxf(g.players[0].position.z,g.players[1].position.z)<-16.,"both walkers went over")

func power():
	if not await via([Vector2(-4.8,82.),Vector2(-4.8,50.5)]): return
	for j in 15:
		if j in s.onsite: continue
		var a: Vector2 = s.flat(s.source(j))
		var b: Vector2 = s.flat(s.goals[j])
		var path := []
		if j<9:
			if not await via([Vector2(a.x,a.y-2.15)]): return
			if not await lift(j,-1.): return
		else:
			var x := 12.09 if j<12 else 12.63
			var dz := 3.26 if j<12 else -3.26
			var z := a.y+dz
			if j==(12 if 9 in s.onsite else 9) and not await via([Vector2(-9.16,48.21),Vector2(x,48.21)]): return
			if not await via([Vector2(x,z),Vector2(a.x,z)]): return
			if not await lift(j,signf(dz)): return
			path = [Vector2(x,z),Vector2(x,b.y)]
		if not await convey(j,path,b): return
		if j>=9 and not await via([Vector2(12.63,b.y)]): return
	check(s.placements==15 and not g.finished,"power needs controls")
	for i in [2,1,0]:
		var z: float = s.handle(i).z+1.38
		if not await via([Vector2(9.,z)]): return
		if not await stride(s.flat(s.handle(i))+Vector2.DOWN*1.38,Vector2(6.69,z)): return
		await run_for(12)
		await push(0)
		await run_for(32)
		if i==0:
			await push(0)
			await run_for(55)
		if not await via([Vector2(9.,z)]): return
	await run_for(837)
	check(s.connected==7 and s.pitch==[-1,1,1],"three towers including reverse "+str([s.connected,s.pitch]))
