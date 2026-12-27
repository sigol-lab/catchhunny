extends "res://tests/profession.gd"

func start():
	await story(59,61,"directional felling, wind and anchoring, mail flight and landing")

func contract(n: int):
	match n:
		59: await lumber()
		60: await inflatables()
		61: await balloon()

func lumber():
	await picture("mill18",s.at(0,-30.,2.9),s.at(13.,-4.,8.66))
	check(s.nearest(0)<0,"entry hands")
	for i in 3:
		var pos: Vector3 = s.base_of(i)
		var side := -1. if i%2 else 1.
		here(0,pos+Vector3.RIGHT*1.278*side)
		here(1,pos+Vector3.RIGHT*1.674*side+Vector3.BACK*1.004)
		await run_for(7)
		if not full_walk and i==1:
			drop_near(14,pos+Vector3(-2.46,1.14,0),Vector3(6.,0.,0.))
			await run_for(38)
			check(s.pressure[i]>.77,"impact wedge")
			s.return_item(14)
		else:
			click()
			click()
			await run_for(19)
			check(is_equal_approx(s.pressure[i],.341),"duplicate wedge ignored")
			switch(1)
			click()
			await run_for(23)
			switch(0)
		click()
		await run_for(24)
		check(s.lean[i]>0. and s.lean[i]<s.UPRIGHT and s.direction[i]==-side,"push side "+str(i))
		if i==0:
			mirror()
			await picture("fall18",s.at(0,-49.,3.16),s.at(5.,-36.,5.85))
		await run_for(185)
		check(s.fallen&(1<<i)!=0 and not s.loose_flags.has(i*3),"separated "+str(i))
		if errors: return
		for k in [2,1,0]:
			var j: int = i*3+k
			if full_walk:
				var x: float = -side*10.53
				var q := Vector2(x,s.PLACES[i])
				var approach := Vector2(x,12.)
				var merge := Vector2(s.goals[j].x,12.)
				if not await carry_to(j,[q,approach,merge]): return
			else:
				var swap: int = i*3+2-k
				drop_near(j,s.center(swap)+Vector3.UP*.371,Vector3(.13,.12,.112))
				await run_for(61)
				check(s.seats[j]==swap,"swapped bay "+str(j))
		here(0,s.at(-12.,.2))
		here(1,s.at(12.,.2))
	await picture("millstack18",s.at(0,23.,1.17),s.at(6.1,7.,5.813))
	mirror()
	for i in range(9,15):
		if full_walk:
			var x := signf(s.goals[i].x)*11.6
			if not await carry_to(i,[Vector2(s.goods[i].position.x,36.2),Vector2(x,36.2),Vector2(x,8.9)]): return
		else:
			drop_near(i,s.center(i)+Vector3.UP*.264)
			await run_for(57)

func inflatables():
	await picture("fair18",s.at(0,-21.,2.67),s.at(4.,3.,8.19))
	if not full_walk:
		# Anyone, an axle or a loose piece of cargo can run the fan.
		var pad0: Vector3 = s.FAN+Vector3.LEFT*2.31
		here(0,pad0)
		here(1,s.FAN+Vector3.BACK*3.5)
		var body: Vector3 = s.goods[0].position
		await run_for(216)
		check(s.pressure[0]>.37 and s.pressure[0]<.46 and s.state[0]==s.LOOSE,"unrepaired leak and release")
		check(absf(s.sway[0])>.005 and not s.balloon_shapes[0].disabled,"real gust and envelope")
		here(0,s.at(-6.,-1.))
		await run_for(48)
		check(s.pressure[0]<.415,"fan stops without pressure")
		drop_near(6,pad0+Vector3.UP*.9)
		await run_for(93)
		check(s.pressure[0]>.39,"sandbag blower")
		mirror()
		here(1,s.at(13.,-32.))
		drop_near(9,s.center(4)+Vector3.UP*.31)
		await run_for(48)
		check(s.seats[9]<0,"mismatched sail")
	for j in (range(15) if full_walk else [9,10,11,12,13,14,3,4,5,6,7,8,0,1,2]):
		if full_walk:
			if not await carry_to(j,[]): return
		else:
			var slot0: int = int(j/3)*3+(j+1)%3
			drop_near(j,s.center(slot0)+Vector3.UP*.44,Vector3(.28,.024,.183))
			await run_for(68)
			check(s.seats[j]==slot0,"free choice of matching stand %d %s"%[j,s.seats])
	check(not g.finished and s.completed==15,"prove air needed")
	here(0,s.FAN+Vector3.BACK*1.57)
	here(1,s.FAN+Vector3.FORWARD*1.59)
	await run_for(5)
	click()
	switch(1)
	click()
	switch(0)
	var air_before: float = s.pressure[1]
	await run_for(31)
	check(s.running and s.pressure[1]>air_before+.11 and not g.finished,"duplicate switch and mid inflation %s %s %s"%[s.running,air_before,s.pressure])
	mirror()
	await run_for(225)
	await picture("fairset18",s.at(0,-20.6,2.66),s.at(-3.8,-3.6,5.19))
	check(s.ropes.all(func(q):return q.visible) and s.completed==18,"latched six ropes and filled")

func balloon():
	await picture("post18",s.at(0,-18.6,2.17),s.at(12.6,4.8,7.94))
	for j in 15:
		if full_walk:
			# Go around the valve on the outgoing trip and keep the path
			# clear of the occupied postal stands with the heavier bottles.
			var path := []
			var lane: float = s.X[j%3]+(10.63 if j>=12 or j<9 else -10.63)
			if j in [6,7,8]:
				path = [Vector2(lane,-40.),Vector2(lane,1.)]
			if j>=9:
				path = [Vector2(lane,43.),Vector2(lane,-29.74)]
			if not await carry_to(j,path): return
		else:
			var k: int = j/3*3+((j+2)%3)
			drop_near(j,s.center(k)+Vector3.UP*.45,Vector3(.112,.21,.111))
			await run_for(64)
			check(s.seats[j]==k,"basket exchange "+str(j))
			if j==2:
				here(0,s.valve(1)+Vector3.BACK*1.12)
				here(1,s.at(-9.,.42))
				await run_for(4)
				click()
				await run_for(167)
				check(s.rise[1]>.91 and not s.delivered,"empty first flight %s"%s.rise[1])
				click()
				await run_for(236)
				check(s.rise[1]<.08 and not s.received,"no mail stamped in the air")
	check(s.completed==15 and not g.finished,"unflown launch")
	for p in 2:
		here(p,s.goal(1)+s.at(1.03 if p==0 else -1.03,1.84))
	await run_for(7)
	for p in 2:
		switch(p)
		key(KEY_F)
		await step()
	switch(0)
	check(s.riders==[1,1],"both in one balloon "+str(s.riders))
	click()
	await run_for(199)
	if errors: return
	check(s.rise[1]>2. and s.rise[1]<10.4 and g.players[0].position.y>2.22,"rise "+str(s.rise))
	mirror()
	await picture("balloon18",s.at(1.,-18.6,s.rise[1]+5.941),s.at(13.,6.85,13.77))
	if not full_walk:
		key(KEY_F)
		check(s.riders==[1,1],"do not drop crew mid-air")
		await run_for(293)
		check(s.rise[1]<.125 and s.riders==[-1,-1] and not s.delivered,"lower and unload")
		here(0,s.valve(1)+Vector3.BACK*1.29)
		await run_for(8)
		click()
	await run_for(626)
	check(s.delivered==2 and s.received==2 and s.riders==[-1,-1],"mail and passenger return "+str([s.delivered,s.received,s.rise,s.riders]))
	here(0,s.tread(0))
	here(1,s.valve(2)+Vector3.BACK*1.44)
	await run_for(5)
	switch(1)
	click()
	click()
	await run_for(178)
	check(s.rise[2]>2. and s.rise[0]>2. and s.rise[1]<.1,"pressure and hand launch")
	await picture("skyline18",s.at(0,-19.,8.18),s.at(16.,38.13,15.179))
	mirror()
	await run_for(609)
	check(s.delivered==7 and s.received==7,"three returns "+str([s.delivered,s.received,s.rise]))
