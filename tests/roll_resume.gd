extends "res://tests/rig_dynamics.gd"

func restore_case(reload: bool,midair: bool,owned: bool,blocked:=false,checkpoint:=0):
	var fleet = preload("res://village/fleet.gd")
	g.book.data.garage = [fleet.BONUS|(1<<Rig.DIGGER),Rig.DIGGER,Rig.PICKUP]
	g.round_id += 1
	# Leaving the village writes its parking snapshot. Clear it *after*
	# leaving to keep a previous truck out of the next collision lane.
	if g.job==g.Job.VILLAGE: await stage_site(g.Job.TEST_YARD)
	g.village.parking.clear()
	await stage_site(g.Job.VILLAGE)
	if reload: yard.assign(g.Job.BIG_WASH)
	var id := 9 if owned else 2
	var dig: Rig = yard.rigs[8]
	var car: Rig = yard.rigs[id]
	line(dig,Vector3(-61,0,-15))
	await board(dig,0)
	g.decide(0,"strap")
	g.decide(0,"punch")
	await drive(Vector2.UP,6)
	await drive(Vector2.UP,67,true)
	var pivot := dig.bucket.global_position
	line(car,Vector3(pivot.x+2.24,0,pivot.z))
	if blocked:
		# Another parked pickup interrupts the arc. The moving car should
		# fall back without ejecting either crate through its upright sides.
		line(yard.rigs[2],car.position+Vector3(2.42,0,.033))
	for j in 2: yard.mount_item(car,j,j)
	yard.settling.clear()
	yard.follow_cargo()
	await board(car,1)
	g.decide(1,"dash/%d/%d/1/loosen"%[g.round_id,id])
	await advance(5)
	check(yard.tie_down.free_count(car)==2,"both released")
	g.motion[0] = Vector2.RIGHT
	for tick in 80:
		await advance(1)
		if not blocked and car.dynamics.mode==D.AIR and absf(car.dynamics.lean)>(1.61 if midair else 1.01): break
	g.motion[0] = Vector2.ZERO
	if blocked:
		check(car.dynamics.mode==D.AIR and car.position.y>1. and absf(car.dynamics.lean)<1.3,"obstructed roll")
	else:
		check(car.dynamics.mode==D.AIR and absf(car.dynamics.spin)>2.,"rolling checkpoint")
	check((yard.state[1]==yard.LOOSE)==midair,"before or after ejection")
	replica(car,"pre-checkpoint")
	var pose := car.transform
	var spin := car.dynamics.spin
	var velocity := car.dynamics.loose_velocity
	var loc: Vector3 = yard.goods[1].position
	var packet := {}
	if blocked and checkpoint:
		car.position = Vector3(-57.1711,2.728516,-14.9133)
		car.dynamics.lean = -.46633
		if checkpoint>=2:
			car.position = Vector3(-57.76296,2.681245,-16.89384)
			car.dynamics.lean = -.49394
		if checkpoint==3:
			# The displaced pickup also grazes the corner of a parked cab.
			spin = -.9
			car.dynamics.spin = spin
		if checkpoint==4:
			# Old save after the final bit of momentum was already lost.
			car.position = Vector3(-57.23154,2.433282,-15.6122)
			car.dynamics.lean = -.5982525
			spin = .0
			car.dynamics.spin = spin
		car.rotation = Vector3(0,0,car.dynamics.lean)
		car.dynamics.loose_velocity = Vector3.ZERO
		pose = car.transform
		velocity = car.dynamics.loose_velocity
		car.force_update_transform()
		car.update_gear()
		yard.follow_cargo()
		loc = yard.goods[1].position
	if reload:
		g.shifts.capture(g,packet,packet,false,false)
		check(packet.has("outbound"),"saved at street")
	await stage_site(g.Job.TEST_YARD)
	# Inspect the restored frame before gravity advances the next tick.
	g.configure_work(g.Job.VILLAGE,false)
	yard = g.site
	if reload:
		g.online = true
		check(g.shifts.restore_slot(g,packet),"new world restore")
		g.online = false
	car = yard.rigs[id]
	print("restore ",[reload,midair,owned]," pose ",pose.origin," -> ",car.position," spin ",spin," -> ",car.dynamics.spin," seats ",g.seat)
	check(car.dynamics.mode==D.AIR and absf(car.dynamics.spin-spin)<.052,"spin survives saved frame")
	check(velocity.distance_to(car.dynamics.loose_velocity)<.57,"motion survives saved frame")
	check(pose.origin.distance_to(car.position)<.003 and pose.basis.get_rotation_quaternion().angle_to(car.quaternion)<.005,"restored orientation")
	check(g.seat==([true,true] if reload else [false,false]),"crew or empty parked car")
	check(yard.goods[1].position.distance_to(loc)<.13,"box pose preserved")
	replica(car,"after restore")
	if checkpoint==4:
		g.decide(1,"recover")
		g.decide(1,"ride")
		check(car.dynamics.mode==D.AIR and g.seat[1],"no in-flight release")
		await advance(185)
		print("CHECK saved wedge ",car.position," support ",car.dynamics.resting_on_tool," speed ",car.dynamics.loose_velocity," mode ",car.dynamics.mode)
		check(car.dynamics.lodged() and car.dynamics.mode==D.AIR,"confirmed long contact")
		var hang := car.position
		g.decide(1,"recover")
		await advance(6)
		check(yard.distance(hang,car.position)<2.8 and g.seat[1],"local clearance and retained driver")
	elif checkpoint:
		# These captures predate the continuous wheel contacts. Require
		# the real carried crates, not just the occupant, to come down.
		var ticks := 0
		while ticks<270 and car.dynamics.mode==D.AIR:
			await advance(1)
			ticks += 1
		print("Stationary boom ",checkpoint," landed at tick ",ticks," pose ",car.position)
		await advance(9)
	else:
		await advance(96 if blocked else 210)
	print("after ",car.dynamics.mode," state ",yard.state.slice(0,2)," box ",yard.goods[1].position)
	if blocked:
		check(car.dynamics.mode==D.ROAD and not car.pinned and car.basis.y.y>.97,"settled on wheels")
		check(yard.tie_down.free_count(car)==2 and yard.state[0]==yard.CARGO and yard.state[1]==yard.CARGO,"still in bed")
	else:
		check(car.dynamics.mode==D.OVERTURNED and car.pinned,"completed roll")
		for j in 2:
			check(yard.state[j]==yard.LOOSE and yard.goods[j].visible and yard.goods[j].position.y<1.12,"same box on street")
	if reload:
		g.decide(1,"recover")
		await advance(16)
		g.decide(1,"ride")
		check(car.dynamics.mode==D.ROAD and not g.seat[1],"driver recovery and exit")
	replica(car,"final")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	for combo in [[true,false,false],[true,true,true],[false,false,false]]:
		await restore_case(combo[0],combo[1],combo[2])
		if errors: break
	if not errors: await restore_case(true,false,true,true)
	if not errors: print("PASS obstructed arc, occupied rollover checkpoints, compact and full frames, loose and free loads, empty parked pose")
	quit(int(errors>0))
