extends "res://tests/through_shift.gd"

func start():
	var n := id()
	if n not in [57,58]:
		check(false,"choose parade or cliff")
		return await end("select")
	if not await open(n): return await end("gate")
	if n==57: await parade()
	else: await cliff()
	await finish(s.needed())

func parade():
	if not await via([Vector2(-6.,34.),Vector2(-6.,28.),Vector2(-6.,1.)]): return
	for j in range(3,15):
		if j in s.onsite: continue
		var a: Vector2 = s.flat(s.source(j))
		var b: Vector2 = s.flat(s.goals[j])
		if not await via([Vector2(a.x,1.09)]): return
		if not await lift(j): return
		if not await convey(j,[],b): return
		if not await via([Vector2(a.x,1.09)]): return
	if not await via([Vector2(-14.,1.29),Vector2(-14.,18.07)]): return
	for k in 3:
		var side := -1. if k%2==0 else 1.
		var x: float = s.source(k).x
		if not await via([Vector2(x,18.07)]): return
		if not await lift(k,-1.): return
		var span := [Vector2(x,19.8),Vector2(side*29.9,19.8),Vector2(side*30,-8),Vector2(side*30.,-17.8),Vector2(0.,-36.),Vector2(-side*30.,-17.8),Vector2(-side*30.,-8.),Vector2(-side*30.,32.),Vector2(x,32.)]
		if not await convey(k,span,s.flat(s.goals[k]),true,18): return
		if k<2:
			if not await via([Vector2(x,32.),Vector2(x+6.7,32.),Vector2(x+6.7,18.)]): return
	check(s.number==9 and s.count_fixed()==15,"arch circuit")

func cliff():
	if not await via([Vector2(0.,41.8),Vector2(-5.22,41.8),Vector2(-5.22,-29.)],.79): return
	for j in [0,1,2,9,10,11,12,13,14]:
		if j in s.onsite: continue
		var x: float = s.source(j).x
		var lane := x if j<9 or absf(x)<=10. else signf(x)*9.21
		if not await via([Vector2(x,-29.)]): return
		if not await lift(j): return
		var road := [Vector2(lane,-29.),Vector2(lane,-4.1),Vector2(lane,19.),Vector2(lane,29.28)]
		if not await convey(j,road,s.flat(s.goals[j])): return
		if j<14:
			if not await via([Vector2(x,27.73),Vector2(lane,27.),Vector2(lane,-29.)]): return
	if not await via([Vector2(12.5,27.5),Vector2(5.,27.5),Vector2(5.,41.8)]): return
	for j in [3,6,4,7,5,8]:
		if j in s.onsite: continue
		var x: float = s.source(j).x
		var side := signf(x)
		if not await via([Vector2(x,41.8)]): return
		if not await lift(j,-1.): return
		var path := [Vector2(side*10.155,41.8),Vector2(side*10.155,6.98),Vector2(side*10.155,s.goals[j].z)]
		if not await convey(j,path,s.flat(s.goals[j])): return
		if j<8 and not await via([Vector2(side*10.155,s.goals[j].z),Vector2(side*10.155,41.8)]): return
	check(s.count_fixed()==15 and s.winch==0,"climb without a line")
