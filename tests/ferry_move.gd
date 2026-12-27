extends "res://tests/contract_play.gd"
## Hired pickup after a live contract handoff, not a street rig. The whole
## plot is offset from town, including a free sofa and the second partner.
const I = preload("res://village/islet.gd")
const Art = preload("res://village/gear_art.gd")
var f
var origin: Vector3

func truck_at(x: float):
	g.truck.transform = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(x,0,I.SEA)-origin)
	g.Space.place_vehicle(g.truck)
	g.speed = 0.
	g.last_truck_z = g.truck.position.z

func sofa_at(x: float):
	var sofa: RigidBody3D = g.loads[0]
	sofa.transform = Transform3D(Basis.IDENTITY,Vector3(x,.626,I.SEA-4.14)-origin)
	sofa.linear_velocity = Vector3.ZERO
	sofa.angular_velocity = Vector3.ZERO
	sofa.force_update_transform()
	PhysicsServer3D.body_set_state(sofa.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,sofa.global_transform)
	sofa.sleeping = false

func start():
	await town()
	g.solo.assist = false
	g.album.enabled = false
	f = g.life.voyage.ferry
	Driver.ask(g,3)
	var problem := Driver.approach(g)
	if problem or g.job!=3 or not g.truck.visible or not g.truck.collision_layer:
		check(false,"rental transfer "+problem)
		await end("moving setup")
		return
	s = g.street()
	origin = g.road_origin()
	await run_for(15)
	check(not origin.is_zero_approx() and not g.visit.incoming_cars.is_empty(),"nonzero contract offset")
	place(0,Vector2(772.4,I.SEA+4.26))
	place(1,Vector2(751.,I.SEA+4.16))
	truck_at(760.84)
	check("트럭" in f.barrier(),"chassis on ramp")
	truck_at(766.96)
	g.speed = 1.04
	check("트럭" in f.barrier(),"rolling rental")
	g.speed = 0.
	sofa_at(760.93)
	check("가구" in f.barrier(),"overhanging furniture")
	sofa_at(769.)
	var lines = g.life.rigging
	lines.install(0,0,Art.HOIST,0)
	check(lines.devices.is_empty(),"no permanent stand aboard")
	await run_for(41)
	var cash: int = g.book.data.cash
	var start_load: Vector3 = g.loads[0].position
	var start_car: Vector3 = g.truck.position
	var other: Vector3 = g.players[1].position
	print("Relative origin ",origin," bounds ",g.bounds," car ",start_car+origin," loose ",start_load+origin," cue ",f.token(0)," barrier ",f.barrier())
	check((start_load+origin).distance_to(Vector3(769.,.56,I.SEA-4.14))<.33,"furniture remains in the open world")
	click()
	if not f.moving:
		check(false,"crew cannot depart "+str([f.choice(0),f.barrier(),g.life.notice_line.text,g.job]))
		await end("ferry")
		return
	g.sample_actors(g)
	check(g.previous_positions.has(f.view.ship) and g.previous_positions.has(g.loads[0]) and g.previous_positions.has(g.truck),"same rendering clock with active plot")
	var max_dev := 0.
	for i in 1101:
		await step()
		max_dev = maxf(max_dev,absf(g.loads[0].position.x-start_load.x-(f.x-770.)))
		max_dev = maxf(max_dev,absf(g.truck.position.x-start_car.x-(f.x-770.)))
		if i%180==0: check(g.live_frame().size()<=1076,"packet size")
	g.sample_actors(g)
	check(not g.previous_positions.has(f.view.ship) and not g.previous_positions.has(g.loads[0]) and g.previous_positions.has(g.truck),"release after docking")
	print("Crossing deviation ",max_dev," loose ",g.loads[0].position+origin," truck ",g.truck.position+origin)
	check(max_dev<.16 and not f.moving and f.dock==1 and g.job==3 and g.bay[0]==g.FREE,"loose and transferred pickup stay aboard")
	check(g.players[1].position.distance_to(other)<.55 and g.book.data.cash==cash and g.work_done==0,"unrelated actor, contract and ledger remain unchanged")
	await end("job pickup, loose furniture, gangway and hoist, partner ashore, live origin")
