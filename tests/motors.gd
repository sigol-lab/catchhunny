extends "res://tests/profession.gd"

func start():
	await story(57,58,"three float loops, nine arches, alternate staging, capstan stops and joint recovery across the pass")

func contract(n: int):
	if n==57: await parade()
	else: await cliff()

func parade():
	here(0,s.at(6.,45.7))
	here(1,s.at(-3.,44.2))
	var order := [3,4,5,6,7,8,9,10,11,12,13,14]
	if not full_walk:
		drop_near(1,s.goals[1]+Vector3.UP*.93)
		await run_for(56)
		check(s.state[1]!=s.FIXED and s.visits[1]==0,"unseen route")
		s.return_item(1)
		drop_near(3,s.goods[0].position+Vector3.UP*1.372)
		await run_for(75)
		check(s.state[3]==s.FIXED,"direct float installation")
		order.erase(3)
	for index in order:
		var j: int = index
		if full_walk:
			if not await carry_to(j,[]): return
		else:
			drop_near(j,s.center(j)+Vector3.UP*.162)
			await run_for(38)
			check(s.state[j]==s.FIXED,"decor "+str(j))
	await picture("parade17",s.at(0.,24.,1.04),s.at(5.64,32.3,4.17))
	mirror()
	for k in 3:
		for j in 4:
			var part = s.installed[4*k+j]
			check(part.visible and absf(part.position.y-.826)<.04,"ornament "+str(k*4+j))
			for other in j: check(part.position.distance_to(s.installed[4*k+other].position)>1.46,"no shared mount")
	for k in 3:
		if full_walk:
			var side := -1. if k%2==0 else 1.
			var via := [Vector2(s.source(k).x,19.8),Vector2(side*29.9,19.8),Vector2(side*30,-8),Vector2(side*30.,-17.8),Vector2(0.,-36.),Vector2(-side*30.,-17.8),Vector2(-side*30.,-8.),Vector2(-side*30.,32.),Vector2(s.goals[k].x,32.)]
			if not await carry_to(k,via,18): return
		else:
			for gate in [1,2,2,0] if k%2 else [2,0,1]:
				drop_near(k,s.ARCH[gate]+Vector3.UP*.967,Vector3(0,0,1.03))
				await run_for(17)
			check(s.visits[k]==7,"alternate arch order "+str(k))
			drop_near(k,s.center(k)+Vector3.UP*.059)
			await run_for(72)
			check(s.state[k]==s.FIXED,"return float")
		if k==1: mirror()
	mirror()
	check(s.number==9 and s.count_fixed()==15,"all three floats")
	await picture("paradefinish17",s.at(0.,39.,1.039),s.at(-4.,47.,4.7))

func cliff():
	await picture("cliff17",s.at(0.,-34.,1.038),s.at(8.,-17.,11.03))
	if not full_walk:
		here(0,s.control(0)+Vector3.BACK*1.523)
		here(1,s.control(2)+Vector3.BACK*1.622)
		await run_for(6)
		click()
		await run_for(74)
		var start_z: float = s.source(0).z
		check(s.winch==1 and s.goods[0].position.z>start_z+.28,"first recovery force")
		mirror()
		click()
		await run_for(32)
		check(s.winch==0,"pause mid-pull")
		click()
		switch(1)
		click()
		switch(0)
		await run_for(28)
		check(s.winch==5,"two lines")
		await run_for(1015)
		for k in [0,2]:
			check(s.goods[k].position.y>s.ALT*.93 and s.goods[k].position.z> -11.,"reel raised "+str(k)+" "+str(s.goods[k].position))
		mirror()
		await picture("recover17",s.at(-9.,-4.,s.ALT+1.),s.at(-2.,6.,s.ALT+6.13))
		here(0,s.at(2.,52.))
		here(1,s.at(-2.,52.))
	var order := [0,1,2,9,10,11,12,13,14,3,6,4,7,5,8]
	for index in order:
		var j: int = index
		if full_walk:
			var x: float = s.source(j).x
			var lane := x
			if j>=9 and absf(x)>10.: lane = signf(x)*9.21
			var via := [Vector2(lane,-29.),Vector2(lane,-4.1),Vector2(lane,19.),Vector2(lane,29.28)]
			if j>=3 and j<9:
				var side := -1 if x<0 else 1
				via = [Vector2(side*10.155,41.8),Vector2(side*10.155,6.98),Vector2(side*10.155,s.goals[j].z)]
			if not await carry_to(j,via): return
		else:
			var dest: int = 2-j if j<3 else 11-j if j<9 else 23-j
			drop_near(j,s.center(dest)+Vector3.UP*.109)
			await run_for(50)
			check(s.state[j]==s.FIXED and s.slots_taken[j]==dest,"any free space "+str(j))
		if j in [1,11,4]: mirror()
	check(s.winch==0 and s.count_fixed()==15,"rescue complete")
	mirror()
