extends "res://tests/through_shift.gd"

func start():
	var n := id()
	if n not in [59,60,61]:
		check(false,"choose outdoor lot")
		return await end("select")
	if not await open(n): return await end("gate")
	if n==59: await timber()
	elif n==60: await winds()
	else: await mail()
	await finish(s.needed())

func timber():
	if not await via([Vector2(4.15,55.),Vector2(4.15,12.)]): return
	for i in 3:
		var tree: Vector2 = s.flat(s.base_of(i))
		var side := -1. if i%2 else 1.
		if not await via([Vector2(4.2*side,12.),Vector2(4.2*side,tree.y)]): return
		if not await stride(tree+Vector2(1.28*side,0.),tree+Vector2(1.69*side,1.08)): return
		await run_for(8)
		for p in [0,1,0]:
			await push(0 if no_switch else p)
			await run_for(26)
		await run_for(187)
		check(s.direction[i]==-side and bool(s.fallen&(1<<i)),"fell "+str(i))
		if errors: return
		var x := -side*10.53
		if not await via([Vector2(3.3*side,tree.y+4.),Vector2(x,tree.y+4.)]): return
		for k in [2,1,0]:
			var j: int = i*3+k
			if j in s.onsite: continue
			var a: Vector2 = s.flat(s.goods[j].position)
			var b: Vector2 = s.flat(s.goals[j])
			if not await via([Vector2(a.x,tree.y+4.)]): return
			if not await lift(j): return
			if not await convey(j,[Vector2(x,tree.y),Vector2(x,12.),Vector2(b.x,12.)],b): return
			if not await via([Vector2(b.x,12.)]): return
			if k>0 and not await via([Vector2(x,12.),Vector2(x,tree.y+4.)]): return
	for j in range(9,15):
		if j in s.onsite: continue
		var b: Vector2 = s.flat(s.goals[j])
		var a: Vector2 = s.flat(s.goods[j].position)
		var x := signf(b.x)*11.6
		if not await via([Vector2(x,12.),Vector2(x,36.12),Vector2(a.x,36.12)]): return
		if not await lift(j,-1.): return
		if not await convey(j,[Vector2(a.x,36.2),Vector2(x,36.2),Vector2(x,8.9)],b): return
		if not await via([Vector2(x,9.)]): return

func winds():
	if not await via([Vector2(3.8,48.),Vector2(3.8,17.)]): return
	for j in 15:
		if j in s.onsite: continue
		var a: Vector2 = s.flat(s.source(j))
		var b: Vector2 = s.flat(s.goals[j])
		var side := -1. if j<9 else 1.
		var lane := a.x+3.91 if a.x<0. else a.x-3.91
		var row := a.y+side*3.23
		if not await via([Vector2(lane,0.),Vector2(lane,row),Vector2(a.x,row)]): return
		if not await lift(j,side): return
		if not await convey(j,[],b): return
		if not await via([Vector2(b.x,1.1)]): return
	before_last_machine()
	var fan: Vector2 = s.flat(s.FAN)
	# Approach both controls from the public side. The fan motor and
	# the nearby fence are solid, and the left switch is a foot plate.
	if not await stride(fan+Vector2(-2.31,2.72),fan+Vector2.DOWN*2.72): return
	if no_switch:
		if not await pilot.assign(self,fan+Vector2.LEFT*2.31,[fan+Vector2(-2.31,2.),fan+Vector2.DOWN*1.57]): return
	elif not await stride(fan+Vector2.LEFT*2.31,fan+Vector2.DOWN*1.57): return
	await run_for(6)
	await push(0 if no_switch else 1)
	await run_for(265)
	check(s.completed==s.total,"inflate after tying")

func mail():
	var at_row := 63.
	for j in 15:
		if j in s.onsite: continue
		var a: Vector2 = s.flat(s.source(j))
		var b: Vector2 = s.flat(s.goals[j])
		var x: float = s.X[j%3]
		var lane := x+(10.63 if j>=12 or j<9 else -10.63)
		var side := -1. if j<3 or j>=9 else 1.
		var slot := a.y+side*3.86
		if not await via([Vector2(lane,at_row),Vector2(lane,slot),Vector2(a.x,slot)]): return
		if not await lift(j,side): return
		var path := []
		if j in [6,7,8]: path = [Vector2(lane,-40.),Vector2(lane,1.)]
		if j>=9: path = [Vector2(lane,43.),Vector2(lane,-29.74)]
		if not await convey(j,path,b): return
		at_row = -8.36 if j<3 else 8.31 if j<9 else -33.36
		if not await via([Vector2(b.x,at_row)]): return
	check(s.completed==s.needed(),"prepare all three")
	# The two outside burners start separately. One operator then walks
	# over to the central valve, while the other remains at the pedal.
	if not await stride(Vector2(-32.6,-32.),Vector2(32.6,-32.)): return
	if not await stride(Vector2(-32.6,-10.),Vector2(32.6,-10.)): return
	var pedal: Vector2 = s.flat(s.tread(0))
	var destination: Vector2 = s.flat(s.valve(2))+Vector2.DOWN*1.42
	if no_switch:
		if not await pilot.assign(self,pedal,[Vector2(-32.6,-10.),Vector2(32.6,-10.),destination]): return
	elif not await stride(pedal,destination): return
	await run_for(5)
	await push(0 if no_switch else 1)
	await run_for(235)
	if no_switch:
		if not await pilot.approach(self,0,s.flat(s.valve(1))+Vector2.DOWN*1.41): return
	elif not await stride(Vector2.INF,s.flat(s.valve(1))+Vector2.DOWN*1.41): return
	await push(0 if no_switch else 1)
	await run_for(915)
	check(s.received==7 and s.delivered==7,"all flights "+str([s.delivered,s.received,s.rise]))
