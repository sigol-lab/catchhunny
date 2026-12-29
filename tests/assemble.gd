extends "res://tests/field_replay.gd"

func run():
	await begin(18)
	for project in s.SETS:
		if variant:
			await walk(at(-2.82,2.99),at(2.82,2.99))
			for p in 2:
				for i in s.shim(p):
					action(p,"strap")
				await advance(4)
			check(s.level(),"level surface")
		for pair in 4:
			var j := 2*pair
			var left: Vector3 = s.stock(j)
			await walk(at(-13.86,left.z),at(13.86,left.z))
			await walk(left,s.stock(j+1),1.16)
			for p in 2:
				action(p,"grab")
			check(s.hand==[j,j+1],"parts")
			for rot in range(7 if creative else 3):
				for p in 2:
					if rot<s.quarter(j+p)+(4 if creative else 0):
						action(p,"strap")
				await advance(6)
			await walk(at(-10.6,left.z),at(10.6,left.z))
			var z: float = s.bench(j).z
			await walk(at(-5.51,z),at(5.51,z))
			await walk(at(-2.54,z),at(2.54,z),0.071)
			await advance(25)
			for p in 2:
				action(p,"grab")
				check(s.state[j+p]==s.RESTING,"dry fit %d at %s angle %s side %s"%[j+p,s.goods[j+p].position,s.goods[j+p].rotation.y,s.quarter(j+p)])
			if project==s.SETS-1 and pair==2:
				save_resume()
			await advance(12)
			if project==0 and pair==0:
				action(0,"punch")
				check(s.screwed==0,"missing counterhold")
			for p in ([1,0] if creative else [0,1]):
				g.acting[1-p] = true
				await advance(4)
				action(p,"punch")
				g.acting[1-p] = false
				await advance(8)
			check(s.screwed==j+2,"joint")
		await walk(at(-2.26,0),at(2.26,0))
		action(0,"grab")
		action(1,"grab")
		check(s.hand==[8,8],"completed furniture")
		await advance(23)
		var target: Vector3 = s.stand(project)
		await walk(target+at(-2.22,0),target+at(2.22,0),0.29)
		await advance(38)
		check(s.hand==[8,8],"carry to rug")
		var first := int(creative)
		action(first,"grab")
		if s.hand[1-first]>=0:
			action(1-first,"grab")
		await advance(8)
		check(g.work_done==(project+1)*9,"display "+str(s.goods[8].position))
		print("Set ",project+1," t=",int(g.elapsed))
		if project+1<s.SETS:
			await walk(at(-3.16,-4.16),at(3.16,-4.16))
	await end()
