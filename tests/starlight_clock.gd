extends "res://tests/contract_play.gd"
## Use real clicks and rigid bodies. Location fixtures skip the long drives.
const Gear = preload("res://village/gear_target.gd")
var h
var haul

func point_player(p: int,at: Vector3,yaw: float):
	place(p,h.flat(at),maxf(.04,at.y))
	g.players[p].rotation.y = yaw

func start():
	await town()
	g.solo.assist = false
	h = g.life.heirloom
	haul = g.life.haul
	check(h.site>=0 and not h.gallery,"unobstructed exhibition, unloaded at workshop")
	if errors: return await end("")
	var paid: int = g.book.data.cash
	var receipts: int = g.book.data.rows.size()
	for k in [0,1,2]:
		switch(k%2)
		point_player(g.my,h.patron(k)+Vector3(0,.04,1.23),PI)
		await frames(5)
		var old: int = h.rev()
		click()
		await frames(10)
		var b: RigidBody3D = haul.body(h.K)
		check(h.task()==k and b!=null,"resident acceptance "+str([k,h.sheet(),g.life.cached_hint]))
		if not b: return await end("")
		h.request("order/%d/%d"%[k,old])
		check(h.rev()==old+1 and Gear.target(g,0,250)==b and Gear.name_of(g,0,250)==h.GOODS[k][0],"idempotent, tool-addressable")
		for p in 2:
			point_player(p,b.position*Vector3(1,0,1)+Vector3((1.72 if k!=2 else 1.49)*(p*2-1),.03,0),PI*.5*(1-2*p))
		await frames(5)
		for p in 2:
			switch(p)
			click()
		await frames(32)
		check(haul.grip==[50,50],"two natural grips "+str([k,haul.grip,b.position]))
		h.request("return/%d/%d"%[h.rev(),k])
		check(h.task()==k,"no cancel while held")
		for p in 2:
			switch(p)
			if haul.busy(p): click()
		await frames(4)
		# Lift dropped or upside down. No premature reward at a matching XZ.
		var goal: Vector3 = h.goal(k)
		point_player(0,goal*Vector3(1,0,1)+Vector3(2.37,.25,1.),PI)
		point_player(1,goal*Vector3(1,0,1)+Vector3(0,.22,1.63),PI)
		b.transform = Transform3D(Basis(Vector3.RIGHT,PI),goal+Vector3.UP*1.81)
		b.linear_velocity = Vector3.DOWN*7.
		b.angular_velocity = Vector3.ZERO
		await frames(90)
		check(h.task()==k and h.fault and g.book.data.cash==paid,"real impact, unpaid "+str([k,h.fault,b.position]))
		if k==0:
			# The body fits the front opening only edge-on.
			var doorway: Vector3 = h.gallery.position+Vector3(0,1.48,4.07)
			check(not g.clear_pose(b,Transform3D(Basis.IDENTITY,doorway)),"door resists full face")
			check(g.clear_pose(b,Transform3D(Basis(Vector3.UP,PI*.5),doorway)),"rotated door clearance")
			check(g.clear_pose(b,Transform3D(Basis.IDENTITY,doorway+Vector3(0,0,-8.14))),"wide loading ramp")
			check(g.clear_pose(b,Transform3D(Basis(Vector3.UP,PI*.5),h.gallery.position+Vector3(5.52,2.16,0))),"open window")
		b.transform = Transform3D(Basis.IDENTITY,goal)
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.sleeping = false
		await frames(28)
		check(h.in_place(b,k),"stable final pose "+str([goal,b.position, b.rotation]))
		h.checkpoint_now()
		var saved: Dictionary = h.sheet().duplicate(true)
		check(h.valid(saved) and saved.fault==1,"save needs repair")
		saved.pose[4] = 9999999
		check(not h.valid(saved),"invalid rotation")
		if k==2: h.water = 33.
		switch(1)
		key(KEY_F)
		await frames(2)
		check(not h.fault,"repair locally using F "+str(k))
		if k==2:
			key(KEY_F)
			await frames(3)
			check(h.water>=70 and not h.flow,"water restored")
			key(KEY_F)
		await frames(86)
		paid += h.FEES[k]+80
		check(h.task()<0 and not haul.body(50) and g.book.data.cash==paid,"paid once "+str([k,h.sheet(),g.book.data.cash,h.safe_time]))
		if errors: return await end("")
		h.finish(k)
		check(g.book.data.rows.size()==receipts+k+1,"no duplicate")
	await end("4.2 three residents, six grips, three entrances, impact damage, repair, tank fill and functional payouts")
