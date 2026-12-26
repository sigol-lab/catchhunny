extends "res://tests/rig_dynamics.gd"
## Stage two parked vehicles at an empty corner. Only the bucket, gravity
## and the free cargo bodies may move them after the encounter starts.

func hit(kind: int,strong: bool,tied: bool,side: int):
	g.round_id += 1
	await stage_site(g.Job.TEST_YARD)
	var dig: Rig = yard.rigs[Rig.DIGGER]
	var car: Rig = yard.rigs[kind]
	line(dig,Vector3(0,0,3))
	await board(dig,0)
	g.decide(0,"strap")
	g.decide(0,"punch")
	await drive(Vector2.UP,6 if strong or kind==Rig.PICKUP else 7)
	if strong: await drive(Vector2.UP,67,true)
	var pivot := dig.bucket.global_position
	var offset := 2.42 if kind==Rig.VAN else 2.24 if strong else 1.97 if kind==Rig.PICKUP else 1.84 if kind==Rig.CART else 1.94
	line(car,Vector3(pivot.x+offset*side,0,pivot.z))
	if kind in [Rig.VAN,Rig.MINI]: car.open = true
	var ids := [2,4]
	var pieces := []
	for j in ids:
		var slot: int = yard.fit_slot(car,j)
		check(slot>=0,"real slot "+str([kind,j]))
		yard.mount_item(car,j,slot)
		pieces.append(yard.goods[j])
	yard.settling.clear()
	yard.follow_cargo()
	await board(car,1)
	if kind==Rig.VAN: g.decide(1,"strap")
	if not tied: g.decide(1,"dash/%d/%d/1/loosen"%[g.round_id,car.machine_id])
	await advance(5)
	check(yard.tie_down.free_count(car)==(0 if tied else 2),"initial restraints")
	var rolled := strong or kind in [Rig.MINI,Rig.CART]
	var spills := rolled and not tied and kind in [Rig.PICKUP,Rig.CART]
	var touched := -1
	var down := -1
	var first_free := -1
	var peak := 0.
	var previous := 0.
	for n in 212:
		g.motion[0] = Vector2(side,0) if n<33 else Vector2.ZERO
		await advance(1)
		var d = car.dynamics
		if d.mode==D.AIR:
			peak = maxf(peak,absf(d.lean))
			previous = d.spin
			if touched<0:
				touched = n
				g.decide(1,"ride")
				g.decide(1,"recover")
				check(g.seat[1] and car.pilot==1 and d.mode==D.AIR,"no mid-air dismount")
			if n%3==0 or n==touched:
				replica(car,"falling")
				var copy = peer.site.rigs[kind].dynamics
				check(absf(copy.spin-d.spin)<.052,"replicate spin")
				check(copy.loose_velocity.distance_to(d.loose_velocity)<.57,"replicate velocity")
		elif touched>=0 and down<0:
			down = n
		if yard.state[2]==yard.LOOSE and first_free<0:
			first_free = n
			check(car.basis.y.y<.22 and absf(previous)>.2,"bed turned on side first")
			check(yard.goods[2].linear_velocity.length()>.45,"inherits actual motion")
			check(not yard.lines[2].visible and not yard.goods[2].freeze,"physical release")
			replica(car,"contents")
	print("roll ",[kind,strong,tied,side]," peak ",peak," contact ",touched," finish ",down," free ",first_free," mode ",car.dynamics.mode)
	check(touched>=0 and down>touched and down-touched<121,"no pivot stall")
	check(car.dynamics.mode==(D.OVERTURNED if rolled else D.ROAD),"inversion or settle")
	check(spills==(first_free>=0),"retain enclosed loads, release only free open bed")
	for index in 2:
		var j: int = ids[index]
		var body: RigidBody3D = yard.goods[j]
		check(body==pieces[index] and body.visible and body.position.is_finite(),"same physical piece")
		if spills:
			check(yard.owner_id[j]==-1 and yard.state[j]==yard.LOOSE and body.position.y<.91 and body.position.y>.14,"settled in test area")
		else:
			check(yard.state[j]==yard.CARGO and yard.owner_id[j]==car.machine_id and yard.lines[j].visible==tied,"retained restraints")
	replica(car,"settled")
	if rolled:
		g.decide(1,"recover")
		await advance(20)
	check(car.dynamics.mode==D.ROAD and car.basis.y.y>.97 and car.pilot==1,"right safely")
	g.decide(1,"ride")
	await advance(6)
	check(g.seat==[true,false] and yard.goods[2]==pieces[0] and yard.goods[4]==pieces[1],"exit without duplicating")
	replica(car,"after exit")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await hit(Rig.PICKUP,false,false,1)
	await hit(Rig.PICKUP,true,false,1)
	await hit(Rig.PICKUP,true,true,-1)
	await hit(Rig.CART,false,false,1)
	await hit(Rig.CART,false,true,1)
	await hit(Rig.MINI,false,false,1)
	await hit(Rig.VAN,true,false,1)
	if not errors: print("PASS two-way bucket strikes, tip recovery, roll momentum, open and enclosed loads, guest exits")
	quit(int(errors>0))
