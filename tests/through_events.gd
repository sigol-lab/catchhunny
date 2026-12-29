extends "res://tests/through_shift.gd"
## Transport the whole set through the divided walkways and step on every
## switch. A solo operator can fetch the smaller pieces while the partner
## waits clear of the aisle. No position writes once inside the gate.
const WEDDING := [2,0,4,3,1,7,9,5,8,6,10,11,12,13]
const SCENES := [0,9,6,3,4,1,10,7,8,5,2,11]
const CAKES := [0,3,6,9,1,4,7,10,2,5,8,11]
const BENCH := [1,0,2,3,6,7,4,5,9,8,10,11,12,13]

func start():
	var n := id()
	if n<52 or n>54:
		check(false,"choose event")
		return await end("select")
	if not await open(n): return await end("gate")
	var order: Array = [WEDDING,SCENES,CAKES][n-52].filter(func(j): return j not in s.onsite)
	var south: float = [15.8,15.22,25.][n-52]
	var central: float = [-7.2,4.,0.][n-52]
	var lane := [Vector2(-4.72,47.),Vector2(-4.72,17.),Vector2(central,south)] if n==52 else [Vector2(0.,south+3.),Vector2(central,south)]
	if not await via(lane,.93): return await end("unload")
	for j in order:
		if not await transfer(n,j,central,south,j==order[-1]): break
	if not errors: await switches(n)
	await finish(order.size())

func roads(n: int,x: float) -> Array:
	if n==52: return [Vector2(-7.2,15.8),Vector2(-7.2,.77),Vector2(7.2,.77),Vector2(7.2,-14.)]
	if n==53: return [Vector2(4.,15.22),Vector2(4.,-1.65),Vector2(-4.,-1.65),Vector2(-4.,-17.)]
	var side := 8.8 if x>0. else -8.8
	return [Vector2(0.,25.),Vector2(0.,7.),Vector2(side,7.),Vector2(side,-7.),Vector2(0.,-7.),Vector2(0.,-21.)]

func transfer(n: int,j: int,c: float,z: float,done: bool) -> bool:
	var points := 3 if s.heavy(j) else 1
	var a: Vector2 = s.flat(s.source(j))
	var b: Vector2 = s.flat(s.goals[BENCH[j] if n==52 else j])
	var transit := roads(n,a.x)
	var x := a.x+(3.92 if a.x<0. else -3.92)
	# Keep the second player out of the loaded return path on light runs.
	if points==1:
		if not await stride(Vector2(c-1.,z),Vector2(c+2.06,z+2.)): return false
	elif not await stride(Vector2(c-1.,z),Vector2(c+1.,z)): return false
	if not await via([Vector2(x,z),Vector2(x,a.y-2.42)],.88,points): return false
	if not await lift(j,-1.): return false
	var path := [Vector2(a.x,z)]+transit+[Vector2(b.x,transit[-1].y)]
	if not await convey(j,path,b,n!=54): return false
	if n==54:
		if s.state[j]!=s.FIXED: await run_for(370)
		if s.state[j]!=s.FIXED:
			check(false,"chilled load "+str([j,s.state[j],s.amount[j]]))
			return false
	if done:
		if not await via([Vector2(b.x,transit[-1].y-1.71),Vector2(transit[-1].x-1.53,transit[-1].y-1.71)],1.,1): return false
		# In follower mode the second pilot is already across the wall.
		if points==1 and not (alone_mode and pilot.follow_route) and not await via(transit,1.,2): return false
		return true
	var back := transit.duplicate()
	back.reverse()
	return await via([Vector2(b.x,back[0].y)]+back,1.09,points)

func switches(n: int):
	if n==52:
		if no_switch:
			if not await pilot.assign(self,s.flat(s.FEET[0]),[s.flat(s.FEET[1])]): return
		elif not await stride(s.flat(s.FEET[0]),s.flat(s.FEET[1])): return
		await run_for(160)
		check(s.allocated[5]==7 and s.allocated[4]==6 and s.top_y>3.,"exchanged seats")
	elif n==53:
		for i in [1,2,0]:
			if no_switch:
				if not await pilot.assign(self,s.flat(s.switch_at(i,false)),[s.flat(s.switch_at(i,true))]): return
			elif not await stride(s.flat(s.switch_at(i,false)),s.flat(s.switch_at(i,true))): return
			await run_for(81)
		check(s.exposed==7,"all takes on foot")
	else:
		for i in [0,2]:
			var left: Vector2 = s.flat(s.booth(i))+Vector2.DOWN*3.9
			var right: Vector2 = s.flat(s.booth(i+1))+Vector2.DOWN*3.9
			if no_switch:
				if not await pilot.assign(self,left,[right]): return
			elif not await stride(left,right): return
			await run_for(264)
		check(s.complete_bits==15,"all four foot turns")
