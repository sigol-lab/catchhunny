extends "res://tests/live_village.gd"
## Cross the sill from opposite sides of the same car. Both programs
## verify springs under two people, one person and an empty roof.
const Rig = preload("res://jobs/rig.gd")

func step(g,p: int,dt: float,send: Callable) -> bool:
	g.motion[p] = Vector2.ZERO
	age += dt
	if phase==16: return age>1.8-.72*p
	if g.job!=g.Job.TEST_YARD or not g.site or (p==1 and g.target.is_empty()): return false
	var car: Rig = g.site.rigs[Rig.MINI]
	var state = car.dynamics
	var path := Vector2.RIGHT if p else Vector2.LEFT
	if age>14 or g.seat.has(true) or g.hit[p]>.05:
		print("FAIL roof ",phase," role ",p," bodies ",g.players[0].position," ",g.players[1].position," load ",state.load_kg," springs ",state.compression," crew ",g.seat)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if not sent and p==0:
				car.transform = Transform3D(Basis.IDENTITY,Vector3(0,0,6))
				car.update_gear()
				g.Space.place_vehicle(car)
				g.players[0].position = Vector3(1.54,.055,6.2)
				g.players[1].position = Vector3(-1.54,.055,5.33)
				sent = true
			if age>.95 and absf(car.position.z-6.)<.05:
				g.motion[p] = path
				send.call("jump")
				advance(1)
		1:
			if age<.64: g.motion[p] = path
			if state.standing==2 and state.load_kg==140. and state.compression>.061:
				print("pair mass ",state.load_kg," compression ",state.compression)
				advance(2)
		2:
			if p==1 and age>1.25:
				g.motion[p] = -path
				send.call("jump")
				advance(3)
			elif not p and state.standing==1: advance(3)
		3:
			if p and age<.81: g.motion[p] = -path
			if state.load_kg==70. and state.standing==1 and state.compression<.043 and g.players[1].position.y<.08:
				print("one mass ",state.load_kg," compression ",state.compression)
				advance(4)
		4:
			if not p and age>1.2:
				g.motion[p] = -path
				send.call("jump")
				advance(5)
			elif p and not state.standing: advance(5)
		5:
			if not p and age<.81: g.motion[p] = -path
			if state.load_kg==0. and state.compression<.0001 and g.players[0].position.y<.10 and g.players[1].position.y<.10:
				advance(16)
	return false
