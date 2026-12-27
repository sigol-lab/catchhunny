extends "res://tests/profession.gd"

func start():
	await story(55,56,"animal trust, swapped shelter, pumps, floating debris, water level, residents, full ledger and rejoin")

func contract(n: int):
	if n==55: await rescue()
	else: await drain()

func rescue():
	await picture("refuge16",s.at(0,14.,1.18),s.at(3,23.,4.611))
	if not full_walk:
		here(0,s.source(0)+Vector3.BACK*1.56)
		here(1,s.source(4)+Vector3.BACK*1.39)
		await run_for(3)
		click()
		await step()
		check(s.hand[0]<0 and s.touch[0]>0. and s.trust[0]<1.,"frightened before calm")
		drop_near(11,s.source(1)+s.at(.0,1.71,.68))
		drop_near(10,s.center(4)+Vector3.UP*.23)
		await run_for(155)
		check(s.trust[0]==1. and s.trust[1]==1. and s.trust[4]>0. and s.trust[2]==0.,"quiet contact and a snack")
		check(s.state[10]!=s.FIXED,"wrong zone remains movable")
		s.return_item(11)
		s.return_item(10)
		mirror()
	for j in s.COUNT:
		if j<5 and s.trust[j]<1.:
			here(0,s.source(j)+Vector3.BACK*1.48)
			here(1,s.source(j)+Vector3.RIGHT*1.421)
			await run_for(5)
			click()
			await run_for(115)
			check(s.trust[j]==1.,"reassure "+str(j))
		if full_walk:
			var x: float = s.source(j).x
			var path := [Vector2(x,8.5),Vector2(0.,8.5),Vector2(0.,-11.72),Vector2(x,-11.72)]
			if not await carry_to(j,path): return
		else:
			var dest = j/5*5+(j%5+2)%5
			drop_near(j,s.center(dest)+Vector3.UP*.105)
			await run_for(50)
			check(s.state[j]==s.FIXED and s.allocated[j]==dest,"interchangeable if calm "+str(j))
		if j in [3,10]: mirror()
	await picture("shelter16",s.at(0,-39.,1.61),s.at(7.,-22.,7.83))
	check(s.trust.count(1.)==5 and s.count_fixed()==15,"all settled")
	mirror()

func drain():
	here(0,s.at(-9,14.))
	here(1,s.at(9,14.))
	await run_for(6)
	check(s.clear_bits==0 and s.water>1.,"blocked inlets")
	await picture("flood16",s.at(0,-7.,.46),s.at(-11,11.,8.4))
	if not full_walk:
		drop_near(0,s.at(-8.2,-17.,2.))
		drop_near(11,s.at(9.1,-17.,1.92))
		await run_for(135)
		check(s.goods[0].position.y>s.goods[11].position.y+.15 and s.clear_bits==1,"log floats, bag sinks")
		s.return_item(0)
		s.return_item(11)
		await run_for(10)
		check(s.clear_bits==0,"debris can return")
	for i in 3:
		if full_walk:
			var x: float = s.source(i).x
			if not await carry_to(i,[Vector2(x,-1.56),Vector2(s.PEDALS[i].x,1.),s.flat(s.PEDALS[i])],86,false,false): return
		elif i==0:
			drop_near(i,s.PEDALS[i]+Vector3.UP*.561)
			await run_for(163)
		elif i==1:
			drop_near(i,s.at(-4.1,-26.,1.5))
			here(1,s.PEDALS[i])
			await run_for(122)
		else:
			drop_near(i,s.at(7.24,-31.,1.4))
			here(0,s.PEDALS[i]+Vector3.BACK*2.39)
			await run_for(4)
			click()
			await run_for(123)
		check(bool(s.pump&(1<<i)),"pump "+str(i))
		if i==1: mirror()
	check(s.clear_bits==7 and s.pump==7 and s.water>.99,"leak not repaired")
	var order := [3,4,5,12,13,14,6,7,8,9,10,11]
	for k in order:
		var j := int(k)
		if full_walk:
			# Slalom around the pumps and leave the dry pens accessible.
			var x: float = s.source(j).x
			var lane := -5.6 if x<=0 else 5.53
			var via := [Vector2(lane,-17.),Vector2(lane,14.)]
			if j<6:
				via.push_front(Vector2(lane,-43.11))
				via.append(Vector2(s.goals[j].x,16.11))
			elif j>=12: via.append(Vector2(s.goals[j].x,16.11))
			else: via = [Vector2(x,38.4),Vector2(lane,38.4),Vector2(lane,-22.),Vector2(x,-28.4)]
			if not await carry_to(j,via): return
		else:
			drop_near(j,s.center(j)+Vector3.UP*.132)
			await run_for(61)
			check(s.state[j]==s.FIXED,"shelter supplies "+str(j))
		if j in [4,14,9]: mirror()
	await run_for(770)
	check(s.water<.139 and s.pump==7 and s.clear_bits==7 and s.count_fixed()==12,"three channels and repaired bank, no specified vehicle")
	mirror()
	await picture("rescue16",s.at(0,31.,1.73),s.at(-8.,45.,7.18))
