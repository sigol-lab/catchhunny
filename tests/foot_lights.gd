extends "res://tests/field_replay.gd"

func run():
	await begin(45)
	if from_town:
		# Pass either side of the first streetlight support.
		await walk(at(-3.8,56.31),at(2.6,56.31))
		await walk(at(-3.8,51.14),at(2.6,51.14))
	else:
		await one(1,at(-2.6,51.14))
		await one(1,at(2.6,51.14))
	for i in s.SPANS:
		for k in s.EACH:
			var a: Vector3 = s.lanterns[i*s.EACH+k].position
			var b: Vector3 = s.lanterns[(i+s.SPANS)*s.EACH+k].position
			await walk(a,b+at(-.88,0),.23)
			g.acting = [true,true]
			g.sprinting = [true,true]
			await advance(276)
			g.acting = [false,false]
			g.sprinting = [false,false]
		check(s.completed>=(i+1)*12,"lights "+str(s.lit))
		if resume_walk and i+1==s.SPANS/2: save_resume()
	await end()
