extends "res://tests/field_replay.gd"

func run():
	await begin(45)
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
	await end()
