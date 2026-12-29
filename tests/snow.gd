extends "res://tests/field_replay.gd"

func run():
	await begin(26)
	var r: Rig = s.driver
	await walk(at(-2.08,76.95),at(5.51,67.9))
	action(0,"ride")
	action(0,"strap")
	check(r.pilot==0 and r.blade_down,"plow")
	for j in int(s.STOPS/2):
		await straight(0,r,at(0,62.22-j*12.0),false,0.24)
		check(s.held>0,"filled blade")
		if j==int(s.STOPS/4)-1:
			save_resume()
			r = s.driver
			check(s.held>0 and r.blade_down,"resume plow")
		action(0,"punch")
		action(0,"grab")
		check(s.held==0,"unload")
	action(0,"strap")
	await straight(0,r,at(0,68.-s.LENGTH),false)
	await advance(15)
	action(0,"ride")
	check(s.cached_path<s.LENGTH and s.cached_path>0,"icy gap")
	await one(1,at(4.68,73.8-s.LENGTH),0.3,4500)
	print("Plowed ",floori(g.elapsed))
	for j in range(int(s.STOPS/2)-1,-1,-1):
		var z: float = s.pile(2*j).z
		var dz := -0.5
		await walk(at(-0.6,z+dz),at(0.6,z+dz))
		for pass_id in 2:
			for k in (1 if pass_id else 2):
				var a := j*12+5+k if pass_id==0 else j*12+4
				if not variant and pass_id:
					break
				var pos0: Vector3 = s.point(a*8+3)
				var pos1: Vector3 = s.point(a*8+4)
				await walk(pos0,pos1)
				await advance(16)
				for pn in 2:
					action(pn,"punch")
				await advance(29)
				for pn in 2:
					action(pn,"grab")
				await advance(31)
				check(s.layer[a*8+3]==0 and s.layer[a*8+4]==0,"broken ice")
			if pass_id and not variant:
				break
			await walk(s.pile(j*2),s.pile(j*2+1))
			for pn in 2:
				action(pn,"strap")
				check(s.tool[pn]==0,"empty shovel")
		var p0 := j*2
		var p1 := p0+1
		for trip in 9:
			if s.porch(p0)==8 and s.porch(p1)==8:
				break
			for k in 2:
				var next := [HOLD,HOLD]
				for pn in 2:
					for id in range(s.ROAD+(p0+pn)*8,s.ROAD+(p0+pn+1)*8):
						if s.layer[id]!=0:
							next[pn] = s.point(id)
							break
				await walk(next[0],next[1])
				await advance(10)
				var frozen := false
				for pn in 2:
					var hit: int = s.target(pn)
					if hit>=0 and s.layer[hit]==2:
						action(pn,"punch")
						frozen = true
				if frozen:
					await advance(28)
				for pn in 2:
					if next[pn].is_finite():
						action(pn,"grab")
				await advance(31)
			await walk(s.pile(p0),s.pile(p1))
			for pn in 2:
				action(pn,"strap")
			await advance(9)
		check(s.porch(p0)==8 and s.porch(p1)==8,"shovel")
		if j%3==0:
			print("Route ",j," ",s.cached_path," at ",floori(g.elapsed))
	check(s.cached_path==s.LENGTH,"connected lanes")
	await end()
