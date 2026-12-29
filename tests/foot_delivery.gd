extends "res://tests/field_replay.gd"

func run():
	await begin(16)
	for batch in s.DEPARTURES:
		for pair in int(s.BOXES/2):
			var j := pair*2
			var rack: Vector3 = s.home_spot(j)
			await walk(at(-2, rack.z-1.55),at(2,rack.z-1.55))
			await walk(rack+at(0,-1.41),s.home_spot(j+1)+at(0,-1.41))
			for p in 2:
				action(p,"grab")
				check(s.hand[p]==j+p,"pickup")
				if variant: action(p,"strap")
				action(p,"punch")
				if s.upper(j+p): action(p,"ride")
			await advance(22)
			await walk(at(-1.35,rack.z-1.65),at(1.35,rack.z-1.65))
			await walk(at(-1.35,-40),at(1.35,-40),.16,2700)
			var a: Vector3 = s.doorstep(s.address(j))
			var b: Vector3 = s.doorstep(s.address(j+1))
			var az := -41.5
			var bz := -37.5
			await walk(at(-1.35,az),at(1.35,bz))
			if a.x==b.x:
				a.x -= .92
				b.x += .92
			if a.x>b.x:
				await one(0,at(a.x,az))
				await one(1,at(b.x,bz))
			else:
				await walk(at(a.x,az),at(b.x,bz))
			await walk(a+at(0,1.14),b+at(0,1.14))
			await advance(28)
			action(1,"grab")
			action(0,"grab")
			await advance(31)
			check(g.work_done==batch*s.BOXES+j+2,"handoff "+str([s.goods[j].position,s.goods[j+1].position]))
			if resume_walk and batch==0 and pair==2: save_resume()
			if g.finished: break
			await walk(at(a.x,az),at(b.x,bz))
			await one(1,at(1.35,bz))
			await one(0,at(-1.35,az))
			await walk(at(-1.35,35),at(1.35,35),.18,2300)
	await end()
