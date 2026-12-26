extends "res://tests/field_replay.gd"

func run():
	await begin(43)
	for row in s.STOPS:
		var z: float = s.lane(row)
		await walk(at(-6.5,z+8),at(-2.5,z+8))
		g.sprinting = [true,true]
		g.acting = [true,true]
		await walk(at(-6.5,z-8),at(-2.5,z-8))
		var bin_z: float = s.CHUTES[0 if row==0 else 1]
		await walk(at(-6.5,bin_z),at(-2.5,bin_z))
		g.acting = [false,false]
		g.sprinting = [false,false]
		check(s.swept_total>=(row+1)*30,"sweep "+str(s.swept_total))
		for k in 2:
			var j: int = row*4+k
			var a: Vector3 = s.goods[j].position
			var b: Vector3 = s.goods[j+2].position
			await walk(at(-7,a.z),at(7,b.z))
			await walk(a+at(1.24,0),b+at(-1.24,0))
			g.sprinting = [true,true]
			g.acting = [true,true]
			await advance(159)
			g.acting = [false,false]
			g.sprinting = [false,false]
			for p in 2: action(p,"grab")
			check(s.hand==[j,j+2],"bale")
			await advance(25)
			var x: float = s.depot(row,s.band(j)).x
			var y: float = s.depot(row,s.band(j+2)).x
			await walk(at(-15,a.z),at(15,b.z))
			await walk(at(-15,z+6.35),at(15,z+6.35))
			if x>0:
				await one(1,at(18,z+9.46))
				await walk(at(x,z+6.35),at(y,z+9.46))
				await one(1,at(y,z+6.35))
			else:
				await walk(at(x,z+6.35),at(y,z+6.35))
			await advance(29)
			for p in 2: action(p,"grab")
			await advance(39)
			check(s.sorted==row*4+2*(k+1),"bin")
			if x>0:
				await one(0,at(x,z+9.46))
				await walk(at(-6,z+9.46),at(6,z+6.35))
			await walk(at(-7,z+6.35),at(7,z+6.35))
		if resume_walk and row+1==s.STOPS/2: save_resume()
	await end()
