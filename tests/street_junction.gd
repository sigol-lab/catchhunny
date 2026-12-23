extends "res://tests/split_shift.gd"
## The relief cart used to pin a car in place forever beside this junction.
## Vary the crossing time on both approaches. Never lighten the throttle
## to help the ambient car. It must detect when it can finish the turn.
const CROSSING := Vector2(197.24,-12.)
const USER := 11
var hits := 0
var trials := 0
var slowest := 0
var reverse := 0

func crossing(direction: int,span: float,blocked:=false):
	var s = g.street()
	var sim = s.traffic
	var cart = s.rigs[0]
	var path = sim.paths[USER]
	var b = s.contacts.users[USER]
	var start := Vector3(CROSSING.x-direction*13.26,0,CROSSING.y)
	D.stand(g,0,Vector3(200,0,-24))
	cart.transform = Transform3D(Basis(Vector3.UP,-direction*PI*.5),start)
	s.Space.place_vehicle(cart)
	cart.update_gear()
	cart.speed = 12.36
	cart.pilot = 1
	s.reseat()
	g.motion[1] = Vector2.UP
	sim.elapsed = 0.
	# Re-stage the junction between trials without another crossing stream.
	for j in sim.CARS:
		if j==USER or sim.centre[j].distance_to(CROSSING)>38: continue
		sim.phase[j] = fposmod(sim.phase[j]+120,sim.paths[j].length)
		sim.locate(j)
		s.contacts.users[j].retire()
	sim.phase[USER] = path.closest(CROSSING)-span
	sim.pace[USER] = 7.5
	sim.locate(USER)
	b.retire()
	s.contacts.step(s,DT)
	await physics_frame
	var hit := false
	var reversing := false
	var wait := 0
	var stamp := 0.
	var last: Vector3 = b.position
	for j in 900:
		g.tick(DT)
		await physics_frame
		var pos: Vector3 = b.position
		if not check(pos.distance_to(last)<.37 and absf(pos.x-CROSSING.x)<1.1,"continuous street motion "+str([direction,span,last,pos])): return
		last = pos
		if not hit and b.lean.length()>.1:
			hits += 1
			hit = true
		if not reversing and b.backing>0.:
			reverse += 1
			reversing = true
			if blocked:
				stamp = pos.z
				D.stand(g,0,pos+Vector3.BACK*2.68)
				wait = 92
		if wait>0:
			if not check(g.hit[0]==0. and pos.z-stamp<.31,"no backing into 1P "+str([pos,stamp])): return
			wait -= 1
			if not wait:
				D.stand(g,0,Vector3(200,0,-24))
		if (cart.position.x-CROSSING.x)*direction>7.:
			if blocked: check(reversing and not wait,"rear was actually obstructed")
			slowest = maxi(slowest,j)
			trials += 1
			return
	check(false,"stalled at "+str([direction,span,cart.position,b.position,sim.pace[USER],b.backing]))

func start():
	await boot()
	space.own_world_3d = true
	root.add_child(space)
	space.add_child(peer)
	peer.create_game(false)
	peer.setup_work()
	for direction in [-1,1]:
		for k in 21:
			await crossing(direction,-1.+k*.74)
			if errors>4: break
		await crossing(direction,7.14,true)
	check(trials==44 and hits>=10 and reverse>1 and reverse<hits,"coverage "+str([trials,hits,reverse]))
	g.started = false
	g.online = false
	g.free()
	space.free()
	await process_frame
	if not errors:
		print("PASS %d junction approaches, %d impacts, %d retreats, two obstructed reversals, longest crossing %.2f s"%[trials,hits,reverse,slowest*DT])
	quit(int(errors>0))
