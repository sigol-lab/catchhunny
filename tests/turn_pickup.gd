extends "res://tests/split_shift.gd"
## A relief pickup returns from the depot and turns left over the westbound
## lane. Vary when the oncoming car approaches the long front corner.
const Pilot = preload("res://tests/live_split.gd")
const USER := 21
const TARGET := Vector2(238.62,-14.24)
var bumps := 0
var passed := 0
var longest := 0
var pilot := Pilot.new()

func turn(s,r,span: float):
	var sim = s.traffic
	var b = s.contacts.users[USER]
	r.transform = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(226.,0,-12.))
	r.pilot = 0
	r.wheel_input = 0.
	r.speed = 5.1
	s.Space.place_vehicle(r)
	r.update_gear()
	s.reseat()
	pilot.way = 2
	sim.elapsed = 0.
	for j in sim.CARS:
		if j==USER or sim.centre[j].distance_to(TARGET)>42: continue
		sim.phase[j] = fposmod(sim.phase[j]+130,sim.paths[j].length)
		sim.locate(j)
		s.contacts.users[j].retire()
	sim.phase[USER] = sim.paths[USER].closest(TARGET)-span
	sim.pace[USER] = 8.86
	sim.locate(USER)
	b.retire()
	s.contacts.step(s,DT)
	await physics_frame
	var touched := false
	for j in 900:
		pilot.east(g,r,TARGET.x)
		g.tick(DT)
		await physics_frame
		if not touched and b.lean.length()>.04:
			bumps += 1
			touched = true
		if r.position.z< -19.:
			check(absf(r.position.x-TARGET.x)<1.15 and absf(r.rotation.y)<.5,"turned onto access road "+str(r.position))
			longest = maxi(longest,j)
			passed += 1
			return
	check(false,"stalled while turning "+str([span,r.position,r.rotation.y,b.position,b.backing]))

func start():
	await boot()
	space.own_world_3d = true
	root.add_child(space)
	space.add_child(peer)
	peer.create_game(false)
	peer.setup_work()
	D.ask(g,0)
	var issue := D.equip(g)
	if check(issue.is_empty(),"rental "+issue):
		var s = g.street()
		D.stand(g,1,Vector3(222,0,-25))
		for k in 28:
			await turn(s,s.rigs[s.HIRES],-2.+k*1.2)
			if errors>4: break
	check(passed==28 and bumps>2,"turn coverage "+str([passed,bumps]))
	g.started = false
	g.online = false
	g.free()
	space.free()
	await process_frame
	if not errors:
		print("PASS %d pickup turns through oncoming traffic, %d impacts, longest %.2f s"%[passed,bumps,longest*DT])
	quit(int(errors>0))
