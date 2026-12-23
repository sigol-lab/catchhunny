extends "res://tests/split_shift.gd"
## Isolate the frame in which the first hand-in opens the property.
## Keep simulating the second case against the real chassis for a full
## second before taking it to the mat. Zero-frame handovers miss the kick.

func park_loan(id: int):
	D.ask(g,id)
	var issue := D.equip(g)
	if not check(issue.is_empty(),"two cases on rental "+issue):
		return
	var s = g.street()
	for k in s.models().size():
		var car = s.rigs[s.HIRES+k]
		car.position = s.gate()+Vector3((k*2-1)*4.62,0,10)
		car.force_update_transform()
		car.speed = 2.81
	for k in 2:
		s.amount[s.FIRST_KIT+k] = 65.0
	await advance(28)
	check(s.parked_at_gate(0) and s.parked_at_gate(1),"cars stopped at the address")
	g.visit.message_time = 0.0

func unload(p: int,k: int):
	var s = g.street()
	var j: int = s.FIRST_KIT+k
	var pos: Vector3 = s.goods[j].position
	D.stand(g,p,Vector3(pos.x+(2*k-1)*0.84,0,pos.z))
	g.players[p].rotation.y = PI*(0.5-k)
	g.players[p].velocity = Vector3.ZERO
	g.decide(p,"grab")
	check(s.hand[p]==j and s.owner_id[j]<0,"unclip case "+str(k))

func hand_in(p: int,k: int):
	var s = g.street()
	D.stand(g,p,s.check_in()+Vector3((2*k-1)*0.82,0,0))
	g.decide(p,"grab")
	check(s.delivered(k) and s.hand[p]<0,"hand in "+str(k))

func compare(k: int):
	var s = g.street()
	var other = peer.street()
	var j: int = s.FIRST_KIT+k
	check(other.state[j]==s.state[j] and other.owner_id[j]==s.owner_id[j] and other.hand==s.hand,"peer case state")
	check(other.goods[j].is_visible_in_tree() and other.goods[j].position.distance_to(s.goods[j].position)<0.09,"peer sees same case")

func watch(p: int,k: int,n: int):
	var s = g.street()
	var j: int = s.FIRST_KIT+k
	var box: RigidBody3D = s.goods[j]
	for i in n:
		await advance(1)
		if not check(s.hand[p]==j and box.is_visible_in_tree() and box.position.distance_to(g.players[p].position)<3.0 and box.linear_velocity.length()<12.0,"case stayed in reach "+str(box.position)):
			return

func old_save(p: int,k: int):
	# Stand in for an old save with an unclaimed, launched case. Its
	# driver, mileage, delivery stamp and wallet must survive recovery.
	var s = g.street()
	var j: int = s.FIRST_KIT+k
	var car: int = s.drivers[k]
	var miles: float = s.amount[j]
	var latch: int = s.last_latch
	g.decide(1-p,"recover")
	check(s.hand[p]==j and s.state[j]==s.LOOSE,"cannot take partner's case")
	s.unhold(p)
	s.pin(j,s.LOOSE,Transform3D(Basis.IDENTITY,s.check_in()+Vector3(190,6,0)))
	await reboot()
	s = g.street()
	g.decide(p,"recover")
	check(s.state[j]==s.LOOSE,"no remote recovery away from the mat")
	var vehicle = s.road_body(s.rigs[car])
	var initial: Vector3 = vehicle.position
	vehicle.position.z += 23.0
	g.decide(1-p,"recover")
	check(s.state[j]==s.LOOSE,"same vehicle must be parked")
	vehicle.position = initial
	s.amount[j] = 0.
	g.decide(1-p,"recover")
	check(s.state[j]==s.LOOSE,"cannot skip the drive")
	s.amount[j] = miles
	check(s.recoverable_case(1-p)==k,"recovery offered")
	g.decide(1-p,"recover")
	check(s.state[j]==s.CARGO and s.owner_id[j]==car and s.amount[j]==miles and s.last_latch==latch+1,"same case back on its truck")
	check(s.delivered(1-k) and not s.supplied() and s.recoverable_case(1-p)<0,"no double recovery or delivery")
	await advance(10)
	mirror()
	compare(k)
	unload(p,k)
	await watch(p,k,47)

func exercise(id: int,k: int,early: bool,restore: bool):
	await park_loan(id)
	if errors: return
	unload(0,1-k)
	hand_in(0,1-k)
	if early:
		unload(1,k)
		await watch(1,k,38)
	else:
		await advance(38)
		if restore:
			await reboot()
		unload(1,k)
	if not check(g.street_plot and g.job==id,"first case opened the site"): return
	await watch(1,k,63)
	if errors: return
	mirror(true)
	compare(k)
	if restore:
		await old_save(1,k)
	hand_in(1,k)
	await advance(4)
	check(g.street().supplied() and g.street().has_manifest(),"both handovers count")
	mirror()
	compare(k)
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==41 and g.book.data.cash==0 and g.book.data.rows.is_empty(),"no payout for equipment alone")
	await advance(3)

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	for row in [[4,0,false,false],[36,1,false,true],[3,1,true,false],[5,0,true,false],[14,1,false,false],[12,0,true,false]]:
		await exercise(row[0],row[1],row[2],row[3])
		if errors: break
	g.started = false
	g.online = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors:
		print("PASS second rental case before and after entry, both sides, peer, reload, mat recovery and handover")
	quit(int(errors>0))
