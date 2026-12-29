extends "res://tests/field_replay.gd"

# From the village gate, walking diagonally to the far front corner of
# the last car meets its rear bumper. Require that collision, then back
# away on foot and split to either side of the vehicle before servicing it.
func rear_approach(car: RigidBody3D,start: Vector3):
	var contacts := 0
	for tick in 1080:
		toward(0,start+at(-2.21,-4))
		toward(1,start+at(2.21,-4))
		await advance()
		var worker: CharacterBody3D = g.players[0]
		for k in worker.get_slide_collision_count():
			if worker.get_slide_collision(k).get_collider()==car:
				contacts += 1
				break
		if contacts>=4: break
	stop(0)
	stop(1)
	check(contacts>=4 and pos(0).z>start.z+1.4 and s.distance(car.position,start)<.30,"rear bumper blocks direct walk")
	var blocked := pos(0)
	await walk(start+at(-2.52,4.6),start+at(2.52,4.6))
	check(pos(0).z>blocked.z+1.3 and pos(0).x<start.x-2.3,"step away from bumper and go around")
	print("Bumper ",contacts," at ",blocked," retreated to ",pos(0))

func run():
	await begin(12)
	for j in (range(s.COUNT-1,-1,-1) if detour else range(s.COUNT)):
		var car = s.goods[j]
		var start: Vector3 = car.position
		var end_pos: Vector3 = s.destination(j)
		if detour and from_town and j==s.COUNT-1:
			await rear_approach(car,start)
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
		if resume_walk and not checkpointed: save_resume()
	await end()
