extends "res://tests/profession.gd"

func start():
	await story(64,64,"island moving, reversible freight and three channel lights")

func contract(_n: int):
	await picture("dock20",s.at(-4.,22.,1.61),s.at(-13.,47.72,7.91))
	here(0,s.lever(0)+Vector3.BACK*.997)
	here(1,s.treadle(2,-1))
	await run_for(10)
	click()
	click()
	await run_for(37)
	check(s.aims[2]==5 and s.drives==[-1,1] and not s.found,"lever bounce, two players apart")
	here(1,s.treadle(2,1))
	await run_for(37)
	if not full_walk:
		drop_near(2,s.at(-5.8,0,1.1))
		await run_for(158)
		check(s.goods[2].position.z>2.4,"powered return %s"%s.goods[2].position)
		var prior: Vector3 = s.goods[2].position
		click()
		await run_for(211)
		check(s.goods[2].position.z<prior.z-2.4,"reversed under load")
		drop_near(2,s.treadle(0,1)+Vector3.UP*1.06)
		await run_for(105)
		check(s.aims[0]==3,"weight fires once")
		drop_near(2,s.center(0)+Vector3.UP*.353)
		await run_for(76)
		check(s.seats[2]<0,"wrong product")
		mirror()
	here(0,s.at(-17.,7.))
	here(1,s.at(17.,14.))
	for j in 15:
		if full_walk:
			if not await carry_to(j,[]): return
		else:
			var k := (j+5)%15
			drop_near(j,s.center(k)+Vector3.UP*.342,Vector3(-.16,.39,.42))
			await run_for(57)
			check(s.seats[j]==k,"interchangeable "+str(j))
		if j==9:
			mirror()
			if errors: return
	check(s.placements==15 and s.found==0 and not g.finished,"delivery alone no light")
	for i in 3:
		here(1,s.at(-6.66,-39.85))
		here(0,s.selector(i)+Vector3.BACK*1.127)
		await run_for(8)
		for j in 8:
			if s.aims[i]==s.TURNS[i]: break
			click()
			click()
			await run_for(32)
		await run_for(81)
		check(s.found&(1<<i),"beam "+str(i))
		if i==1:
			mirror()
			await picture("port20",s.at(0.,-54.,2.156),s.at(14.36,-39.84,6.465))
	check(s.found==7,"all moved in")
	await picture("welcome20",s.at(-.28,-58.,2.721),s.at(.4,-41.9,4.996))
