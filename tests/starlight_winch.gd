extends "res://tests/contract_play.gd"
## Both the gantry and line are general workshop tools. The target, constraints,
## forces and payment are created and removed by game input.
const K = preload("res://village/gear_art.gd")
const G = preload("res://village/gear_target.gd")

func start():
	await town()
	g.solo.assist = false
	g.solo.follow = false
	var kit = g.life.rigging
	var h = g.life.heirloom
	var c: Vector2 = h.LOTS[h.site]
	place(0,h.flat(h.patron(0))+Vector2(0,-1.))
	await frames(4)
	click()
	await frames(6)
	var b: RigidBody3D = g.life.haul.body(50)
	if not b: check(false,"no clock"); return await end("")
	var before: int = g.book.data.cash
	var start_rows: int = g.book.data.rows.size()
	place(1,c+Vector2(3.72,.31),.245)
	place(0,c+Vector2(0,-.94),.451)
	b.transform = Transform3D(Basis(Vector3.UP,PI*.5),h.world(c+Vector2(.0,-8.9),1.07))
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	await run_for(32)
	g.players[0].rotation.y = 0.
	kit.choose(K.HOIST)
	click()
	await step()
	if kit.devices.size()!=1: check(false,"gantry "+g.life.notice_line.text); return await end("")
	var id: int = kit.devices[0][0]
	var pulley = kit.supports[id]
	var height: float = G.aim(pulley,id).y
	place(0,c+Vector2(.12,-7.26),.16)
	await run_for(7)
	g.players[0].rotation.y = PI
	kit.choose(K.CORD)
	click()
	await step()
	check(kit.picked[0]==[0,250,-1] and G.target(g,0,250)==b and G.weight(b,250)==79.,"dial anchor "+str(kit.picked))
	place(0,c+Vector2(.0,1.23),.42)
	await run_for(6)
	click()
	await step()
	check(kit.picked[0]==[0,250,id],"gantry "+str(kit.picked))
	place(0,c+Vector2(.0,5.37),.171)
	await run_for(8)
	click()
	await run_for(4)
	check(kit.joints.size()==1 and kit.tied(0,250) and kit.tied(0,id),"three-point rope")
	if errors: return await end("")
	var turns := 0
	var rise := .0
	var t0: Vector3 = b.position
	var last := .0
	for tick in 630:
		if tick%23==0 and turns<17:
			key(KEY_Q)
			turns += 1
		if tick%46==0: print("q ",turns," ",b.position-h.goal(0)," player ",g.players[0].position-h.goal(0)," v ",b.linear_velocity)
		await step(Vector2.DOWN*.28)
		if not is_instance_valid(b): break
		rise = maxf(rise,b.position.y-t0.y)
		last = b.position.z-t0.z
		if b.position.z>c.y-1.6: break
	kit.collect_mine()
	await run_for(264)
	if is_instance_valid(b):
		check(b.basis.y.y<.915 and g.book.data.rows.size()==start_rows,"tipped clock is not delivery")
		switch(1)
		for n in 31: await step(Vector2.ZERO,Vector2.LEFT)
		await run_for(14)
		print("Partner distance ",h.where(1).distance_to(b.position))
		key(KEY_R)
		await run_for(148)
		if is_instance_valid(b): print("Tilt ",b.basis.y," v ",b.linear_velocity," spin ",b.angular_velocity," safe ",h.safe_time)
	print("Gantry ",height," turns ",turns," rise ",rise," shift ",last," state ",h.task()," fault ",h.fault," delta ",b.position-h.goal(0) if is_instance_valid(b) else Vector3.ZERO)
	check(kit.joints.is_empty() and kit.devices.is_empty(),"line safely detached")
	check(last>7.3 and rise>.27 and h.task()<0 and g.book.data.cash==before+610 and g.book.data.rows.size()==start_rows+1,"winch approach and single payout")
	await end("4.2 rear ramp, real pulley with different anchors and no vehicle")
