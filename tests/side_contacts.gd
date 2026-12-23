extends "res://tests/two_jobs.gd"
## A B-crew rental is local to a different site from the main road and
## must still touch traffic, even if player one cannot see its street.
func exercise():
	take(0,3)
	take(1,4)
	if not check(b!=null,"second crew exists"): return
	stand(0,g,g.street().counter()-Vector3.BACK*.76)
	stand(1,b,b.street().counter()-Vector3.BACK*.76)
	g.decide(0,"grab")
	g.decide(1,"grab")
	await step(3)
	await arrive(0,g)
	await arrive(1,b)
	if not check(b.street().rigs.size()==1 and b.position.length()>200.,"separate origins and B lease"): return
	var s = g.street()
	var sim = s.traffic
	var car = s.contacts.users[0]
	var rig = b.street().rigs[0]
	var center := Vector2(42.,-10.28)
	var pos: Vector3 = Vector3(center.x,0,center.y)-b.street().datum+Vector3.RIGHT*5.14
	rig.transform = Transform3D(Basis(Vector3.UP,PI*.5),pos)
	s.Space.place_vehicle(rig)
	rig.update_gear()
	stand(1,b,pos+rig.basis*Vector3(-1.69,0,-.58))
	await step(3)
	g.decide(1,"ride")
	await step(3)
	if not check(rig.pilot==1 and b.seat[1] and not g.seat[0] and g.roster.side==[false,true],"B drives the hire"): return
	car.retire()
	sim.phase[0] = sim.paths[0].closest(center)
	sim.pace[0] = 0.
	sim.locate(0)
	sim.player_blocks(s)
	s.contacts.step(s,DT)
	check(car.active and s.flat(car.position).distance_to(center)<.1,"second driver activates street")
	check(sim.vehicles.has(s.flat(rig.global_position-s.scenery.global_position)),"B vehicle in traffic planner")
	await physics_frame
	rig.speed = 6.5
	var near := 100.
	var impact := false
	for i in 26:
		await step(1)
		near = minf(near,rig.global_position.distance_to(car.global_position))
		if car.backing>0. and car.lean.length()>.08:
			impact = true
			break
	check(impact and near>3.3 and rig.speed<.1,"B bumper hit %.2f m, speed %.2f, lean %s"%[near,rig.speed,car.lean])
	sync()
	var packet: PackedByteArray = s.contacts.packet(s)
	peer.on_packet("W",packet)
	peer.animate(.01)
	var copy = peer.street().contacts.users[0]
	check(copy.active and copy.lean.distance_to(car.lean)<.012,"guest saw impact at other origin")
	check(g.hit[0]==0. and not g.finished and not b.finished and g.book.data.rows.is_empty(),"no stray impact or settlement at A")
	await step(102)
	check(car.position.x<41. and rig.pilot==1,"front car makes space for B")
	g.decide(1,"ride")
	await step(3)
	check(rig.pilot<0 and not b.seat[1] and not g.seat[1],"exit B vehicle after contact")
	check(g.current(1).players[1].global_position.distance_to(car.global_position)>2.,"exit avoids local traffic")

func run():
	join()
	await boot()
	await exercise()
	g.started = false
	g.free()
	peer.free()
	view.free()
	await process_frame
	if not errors:
		print("PASS second job rental, two street origins, head-on bump, guest, retreat, exit and independent progress")
	quit(int(errors>0))
