extends "res://tests/field_replay.gd"

func run():
	await begin(12)
	for j in ([2,1,0] if detour else [0,1,2]):
		var car = s.goods[j]
		var start: Vector3 = car.position
		var end_pos: Vector3 = s.destination(j)
		await walk(start+at(-2.21,-4),start+at(2.21,-4),.19,2400)
		await walk(start+at(-2.21,1),start+at(2.21,1))
		for p in 2: action(p,"punch")
		action(0,"strap")
		check(not s.brakes[j] and s.neutral[j],"unlocked")
		await walk(start+at(-1.92,3.32),start+at(1.92,3.32))
		for k in 5500:
			if detour and k==100:
				g.motion = [Vector2.ZERO,Vector2.ZERO]
				g.acting = [false,false]
				await advance(75)
			var d: Vector3 = end_pos-car.position
			if variant and j>0 and car.position.z> -16:
				d = at(end_pos.x,-26)-car.position
			d.y = 0
			if d.length()<1.0 or s.state[j]==s.FIXED: break
			var dir := d.normalized()
			var side := dir.cross(Vector3.UP)
			for p in 2:
				var goal: Vector3 = car.position-dir*(1.43+absf(dir.dot(car.basis.z))*.84)+side*(p*2-1)*.56
				toward(p,goal,.05)
				g.sprinting[p] = true
				g.acting[p] = d.length()>3.6 or car.linear_velocity.length()<1.3
			await advance()
		g.sprinting = [false,false]
		stop(0)
		stop(1)
		await advance(188)
		check(s.state[j]==s.FIXED,"bay "+str([j,car.position,car.rotation,car.linear_velocity]))
		print("pushed ",j)
	await end()
