extends "res://tests/bed_freight.gd"

func reload_fleet():
	var data := {}
	g.shifts.capture(g,data,data,false,false)
	check(data.has("outbound"),"snapshot")
	await stage_site(g.Job.TEST_YARD)
	await stage_site(g.Job.VILLAGE)
	g.online = true
	check(g.shifts.restore_slot(g,data),"restore route")
	g.online = false
	pickup = yard.rigs[2]
	check(g.seat==[true,true] and pickup.pilot==0 and pickup.rider==1,"same seats")
	compare("reload")

func falling():
	await setup_load(1)
	yard.assign(g.Job.BIG_WASH)
	lever("loosen")
	g.decide(0,"strap")
	await advance(40)
	g.motion[0] = Vector2.UP
	for i in 112:
		await advance(1)
		if yard.state[0]==yard.LOOSE: break
	g.motion[0] = Vector2.ZERO
	await advance(5)
	var before: Vector3 = yard.goods[0].position
	var v: Vector3 = yard.goods[0].linear_velocity
	var spin: Vector3 = yard.goods[0].angular_velocity
	var truck_speed := pickup.speed
	compare("fall before")
	await reload_fleet()
	var restored: RigidBody3D = yard.goods[0]
	print("landing saved ",before," v ",v," after ",restored.position," v ",restored.linear_velocity)
	check(yard.state[0]==yard.LOOSE and restored.position.distance_to(before)<.005 and not restored.freeze,"loose state")
	check(restored.linear_velocity.distance_to(v)<.66,"loose momentum")
	print("spin ",spin," -> ",restored.angular_velocity)
	check(spin.distance_to(restored.angular_velocity)<.72,"tumble momentum")
	check(pickup.tail.rotation.x>1.4 and absf(pickup.speed-truck_speed)<.01,"coast with gate down")
	check(yard.tie_down.departing.get(0,-1)==pickup.machine_id and yard.owner_id[0]==-1,"source is not owner")
	await advance(115)
	check(pickup.speed==0.,"no stale throttle")
	check(restored.position.y<.51 and restored.visible and restored.position.z<before.z-.25 and restored.position.z>before.z-6,"land in same street")
	compare("down")

func mid_strap():
	await setup_load(2)
	yard.assign(g.Job.BIG_WASH)
	lever("loosen",1)
	await drive(Vector2.UP,33)
	var shift := offset(0)
	var rolling: Vector4 = yard.tie_down.motion[0]
	await reload_fleet()
	check(shift.distance_to(offset(0))<.006 and not yard.lines[0].visible,"loose and moving in save")
	check(absf(yard.tie_down.motion[0].w-rolling.w)<.26,"restored slide")
	check(pickup.speed>1. and g.motion[0]==Vector2.ZERO,"inertia without latched throttle")
	await drive(Vector2.UP,27)
	check(offset(0).y>.58,"still sliding")
	await advance(58)
	check(offset(0).y<.1,"braking reverses slide")
	await drive(Vector2.DOWN,45)
	await advance(47)
	print("after reverse braking ",offset(0)," speed ",pickup.speed)
	check(offset(0).y>.4 and pickup.speed==0.,"loose at rest")
	lever("secure",1)
	await advance(7)
	var midway := offset(0)
	check(midway.y>.08 and midway.y<.68,"in progress")
	await reload_fleet()
	check(yard.lines[0].visible and yard.tie_down.securing.has(0) and offset(0).distance_to(midway)<.006,"resume tightening")
	lever("loosen")
	await advance(45)
	check(yard.tie_down.motion.is_empty() and yard.lines[0].visible and yard.lines[1].visible,"completed")
	compare("retied")

func passenger_cases():
	await setup_load(1)
	yard.assign(g.Job.BIG_WASH)
	yard.attach_case(0,0,pickup,true)
	yard.attach_case(1,1,pickup,false)
	var k: int = yard.FIRST_KIT
	lever("loosen",1)
	check(yard.tie_down.free_count(pickup)==1,"side cases excluded")
	g.decide(0,"strap")
	await advance(45)
	await drive(Vector2.UP,108)
	check(yard.state[0]==yard.LOOSE,"other goods spilled")
	compare("cases")
	for j in [k,k+1]:
		check(yard.state[j]==yard.CARGO and yard.owner_id[j]==pickup.machine_id and yard.lines[j].visible and yard.slot[j]>=6,"both cases intact")
	await advance(142)
	lever("loosen",1)
	check(yard.tie_down.free_count(pickup)==0 and not pickup.controls_cab.allow(g,1,"loosen"),"cannot release quest gear")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await mid_strap()
	await falling()
	await passenger_cases()
	if not errors: print("PASS restore mid-slide, ratcheting, falling after departure, same load identities and both special cases")
	quit(int(errors>0))
