extends "res://tests/field_replay.gd"

func run():
	await begin(20)
	for wall in s.FACADES:
		for column in 6:
			var a: Vector3 = s.base(wall)+at(column-5.5,1.52)
			var b := a+at(6,0)
			await walk(a,b,.07)
			g.sprinting = [true,true]
			g.acting = [true,true]
			for row in s.ROWS:
				await advance(149)
				for dx in [-.31,.31,0.]:
					await walk(a+at(dx,0),b+at(dx,0),.05)
					if dx: await advance(56)
				if s.stage!=wall or g.finished: break
			g.sprinting = [false,false]
			g.acting = [false,false]
			if s.stage!=wall or g.finished: break
		check(s.swept[wall]>=s.NEED,"facade "+str(s.swept))
		if resume_walk and wall==0: save_resume()
	await end()
