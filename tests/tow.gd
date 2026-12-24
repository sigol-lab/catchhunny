extends "res://tests/field_replay.gd"

func run():
	await begin(12)
	action(0,"ride")
	check(g.driver==0,"drive")
	for i in s.COUNT:
		var r: Rig = s.winch
		var car: RigidBody3D = s.goods[i]
		var start: Vector3 = s.spawn_pos(i)
		var dest: Vector3 = s.destination(i)
		if i:
			await straight(0,r,start+at(0,-9.09),true,0.27)
			await advance(14)
		print("Pickup ",i," at ",r.position," yaw ",r.rotation.y," t=",floori(g.elapsed))
		action(0,"strap")
		check(r.operating,"lower deck")
		if i:
			var x: float = pos(1).x
			if absf(x-start.x)>3.0:
				await one(1,at(x,start.z-4.1))
				await one(1,start+at(2.41,-4.1))
		await one(1,start+at(2.41,1.14))
		action(1,"strap")
		action(1,"punch")
		if s.brakes[i]:
			await one(1,start+at(2.41,3.09))
			await one(1,start+at(-2.41,3.09))
			await one(1,start+at(-1.92,1.44))
			action(1,"punch")
			await one(1,start+at(-2.41,-3.02))
		else:
			await one(1,start+at(2.41,-3.02))
		check(s.neutral[i] and s.brakes[i]==0,"axle and parking")
		await one(1,start+at(0,-3.02))
		action(1,"grab")
		check(r.snare==i,"attach")
		await one(1,start+at(2.61,-3.02))
		g.acting[0] = true
		if creative:
			await advance(44)
			g.acting[0] = false
			await advance(32)
			check(r.snare==i and s.collected==i,"pause under tension")
			g.acting[0] = true
			await advance(73)
		else:
			await advance(117)
		if i==1:
			save_resume()
			r = s.winch
			car = s.goods[i]
			check(r.snare==i and r.operating,"winch restored")
			g.acting[0] = true
		for j in 600:
			if s.state[i]==s.CARGO:
				break
			await advance()
		g.acting[0] = false
		check(s.state[i]==s.CARGO,"decked "+str(r.to_local(car.position)))
		await one(1,r.position+at(2.27,1.11))
		action(1,"strap")
		await one(1,r.position+at(2.27,4.14))
		await one(1,r.position+at(-2.27,4.14))
		await one(1,r.position+at(-2.27,1.11))
		action(1,"strap")
		check(s.wheel_lock==3,"both wheel straps")
		await straight(0,r,dest+at(0,-5.6),false,0.25)
		await advance(9)
		action(0,"strap")
		action(0,"grab")
		action(0,"strap")
		action(0,"ride")
		await one(0,r.position+at(-2.52,5.74))
		action(0,"strap")
		await advance(48)
		await one(0,r.position+at(-2.32,0.68))
		action(0,"ride")
		check(s.collected==i+1,"parking "+str(car.position)+" target "+str(dest)+" truck "+str(r.position))
	await end()
