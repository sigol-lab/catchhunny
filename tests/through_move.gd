extends "res://tests/through_shift.gd"

func start():
	var n := id()
	if n not in [50,51]:
		check(false,"choose aquarium or piano")
		return await end("select")
	if not await open(n): return await end("gate")
	if n==50: await aquarium()
	if n==51: await hall()
	await finish(s.needed())

func aquarium():
	# Navigate the staggered median, then come back through the same
	# gap. The helper waits near the south water pump during solo lifts.
	if not await via([Vector2(3.,36.),Vector2(3.,19.95),Vector2(0.,19.95)]): return
	for j in [2,0,1,3,4,7,5,6,8,9]:
		if j in s.onsite: continue
		var a: Vector2 = s.flat(s.source(j))
		var b: Vector2 = s.flat(s.destination(j))
		var bulk: bool = s.heavy(j)
		var legs := 3 if bulk else 1
		if not bulk and not await stride(Vector2(-.91,19.95),Vector2(6.9,16.91)): return
		var x: float = a.x+(-2.89 if a.x>0 else 2.89)
		if not await via([Vector2(x,19.9),Vector2(x,a.y-2.34)],.84,legs): return
		if not await lift(j,-1.): return
		if not await convey(j,[Vector2(a.x,19.51),Vector2(0.,19.51),Vector2(0.,-18.6),Vector2(b.x,-18.6)],b): return
		if not await via([Vector2(b.x,-19.13),Vector2(0,-19.13),Vector2(0,19.94)],1.29,legs): return

func hall():
	var south := Vector2(2.81,15.67)
	if not await via([Vector2(5.,39.),Vector2(5.,15.67),south]): return
	for j in [7,10,1,4,6,9,8,11,2,0,3,5]:
		if j in s.onsite: continue
		var a: Vector2 = s.flat(s.bottom(j))
		var b: Vector2 = s.flat(s.top(j))
		var legs := 3 if s.heavy(j) else 1
		if legs==1 and not await stride(south-Vector2(1.,0.),Vector2(5.72,17.72)): return
		var spare := a.x+(-4.31 if a.x>=0. else 4.31)
		var route := [Vector2(a.x,15.67),south,Vector2(2.8,9.23),Vector2(-2.81,9.23),Vector2(-2.81,2.),Vector2(-11.5,2.),Vector2(-11.5,-17.99)]
		if j%3==1: route.append_array([Vector2(1.2,-17.99),Vector2(1.2,-43.)])
		else: route.append(Vector2(b.x,-17.99))
		if j in [3,4,5]:
			route.push_front(Vector2(spare,15.67))
			route.push_front(Vector2(spare,a.y))
		if j<6:
			if not await via([Vector2(spare,15.67),Vector2(spare,a.y-2.62)],1.04,legs): return
		else:
			if not await via([Vector2(a.x,15.67)],.9,legs): return
		if not await lift(j,-1.): return
		if not await convey(j,route,b): return
		if j==5: break
		var back := [Vector2(b.x,-17.55)]
		if j%3==1: back = [Vector2(1.21,-42.05),Vector2(1.21,-17.55)]
		back.append_array([Vector2(-11.42,-17.55),Vector2(-11.42,2.02),Vector2(-2.89,2.02),Vector2(-2.89,9.06),Vector2(2.75,9.06),south])
		if not await via(back,1.19,legs): return
