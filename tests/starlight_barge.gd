extends "res://tests/contract_play.gd"
var b
var h
func board(p: int,at: Vector3):
	place(p,b.address(at),b.deck.position.y+.076)

func press(p: int,key0: String):
	switch(p)
	var ok: bool = g.life.intercept(key0)
	check(ok,"input "+str([key0,p,b.here(p),b.cue(p),h.grip]))
	await run_for(3)

func start():
	await town()
	g.solo.assist = false
	b = g.life.barge
	h = g.life.haul
	var coin: int = g.book.data.cash
	check(b.dock==0 and not b.boat,"idle port")
	# Walk all the way in through the old coastal barrier and down the gangway.
	place(0,Vector2(737.2,-182.21))
	place(1,b.office(0)+Vector2(-.28,-1.13),.68)
	await frames(36)
	switch(1)
	click()
	await run_for(3)
	check(g.life.journal.visible,"office interaction "+str([b.where(1),b.cue(1)]))
	g.life.journal.close()
	b.request("order/0/0")
	await run_for(5)
	check(b.job()==0 and b.object()!=null,"accept sign")
	if not b.object(): return await end("")
	switch(0)
	for i in 585:
		if b.here(0).x>774.678: break
		await step(Vector2.RIGHT)
	print("Walked to ",b.where(0)," boat ",b.point0," ramp ",b.ramp)
	check(b.deck.crew(g,0),"walk from bank onto deck")
	if errors: return await end("")
	board(0,b.Art.HELM+Vector3(-.923,0,0))
	board(1,b.Art.BLOCK+Vector3(-.68,0,.643))
	await run_for(9)
	await press(0,"ride")
	await press(0,"strap")
	check(b.pilot==0 and b.dock<0,"take wheel and untie")
	if errors: return await end("")
	var start_x: float = b.point0.x
	for j in 340:
		if b.point0.x>789.: break
		await step(Vector2.UP)
	await press(0,"grab")
	await run_for(117)
	print("Approach ",b.point0," crew ",b.where(1)," target ",b.object().position," heel ",b.heel," pre ",b.winch_ok(1))
	check(b.point0.x>start_x+10. and b.anchor and b.winch_ok(1),"pilot and rider on moving deck")
	if errors: return await end("")
	await press(1,"ride")
	check(b.line==1,"guest operates winch")
	await run_for(27)
	b.peer_left(1)
	check(b.line<0 and b.pilot==0,"line released on loss")
	await press(1,"ride")
	var peak := .0
	for j in 356:
		peak = maxf(peak,absf(b.heel))
		await step()
		if b.line<0: break
	await run_for(58)
	print("Load ",b.object().position," local ",b.deck.to_local(b.object().global_position)," heel ",peak," crew ",b.where(1))
	check(b.deck.contains(b.object().global_position,.1,2.3) and b.line<0 and peak>.03,"real sign retrieved under load")
	if errors: return await end("")
	if h.units[54].rig<0:
		var local: Vector3 = b.deck.to_local(b.object().global_position)
		board(1,Vector3(local.x,0,local.z+1.23))
		await run_for(5)
		await press(1,"strap")
	check(h.units[54].rig==62,"boat lashing "+str([h.units[54].rig,h.locate(1,2.4)]))
	var offset: Vector3 = b.deck.to_local(b.object().global_position)
	var drift := .0
	await press(0,"grab")
	for j in 1570:
		var dir := Vector2(clampf((-183.-b.point0.y)*.54,-.3,.3),-1.)
		await step(dir)
		drift = maxf(drift,offset.distance_to(b.deck.to_local(b.object().global_position)))
		if b.point0.x>926.: break
	print("Crossed ",b.point0," attached ",h.units[54].rig," drift ",drift," second ",b.where(1))
	check(b.nearest_port()==1 and drift<.067 and b.deck.crew(g,1),"east crossing")
	await press(0,"strap")
	await run_for(223)
	check(b.sheet().port==1 and b.ramp==1.,"other dock ready")
	await press(0,"ride")
	if errors: return await end("")
	board(1,Vector3(offset.x,0,offset.z+1.26))
	await run_for(12)
	await press(1,"grab")
	check(h.grip[1]==54,"unload sign")
	for j in 525:
		if b.object()==null: break
		var delta: Vector2 = b.Art.GOAL[1]-b.flat(b.object().position)
		if delta.length()<.452: break
		await step(Vector2.ZERO,delta.limit_length())
	print("Carry ",b.where(1)," cargo ",b.object().position," goal ",b.goal(1,0))
	await press(1,"grab")
	await run_for(97)
	check(not b.object() and b.sheet().won==1 and g.book.data.cash==coin+392,"earned at east bank "+str([b.sheet(),b.object().position if b.object() else Vector3.ZERO]))
	if errors: return await end("")
	# Other outcomes are independent of pilot, boat or pier.
	for j in [1,2]:
		place(0,b.office(1)+Vector2(0,-1.12),.679)
		await run_for(7)
		switch(0)
		b.request("order/%d/%d"%[b.rev(),j])
		var crate = b.object()
		if not crate:
			check(false,"other retrieval")
			return await end("")
		crate.transform = Transform3D(Basis(Vector3.RIGHT,PI),b.goal(0,j))
		await run_for(71)
		check(b.job()==j,"inverted cargo refused")
		crate.transform = Transform3D(Basis.IDENTITY,b.goal(0,j))
		crate.linear_velocity = Vector3.ZERO
		crate.angular_velocity = Vector3.ZERO
		await run_for(83)
		if j==2:
			check(b.job()==2 and not b.sheet().lit,"dead light")
			place(1,b.Art.GOAL[0]+Vector2(.0,1.46),.64)
			await run_for(6)
			await press(1,"ride")
			await run_for(86)
		check(b.job()<0,"shore recovery without vessel")
	check(b.sheet().won==7 and g.book.data.cash==coin+1285,"three receipts")
	await end("4.7 bank walk, winch interrupted, loaded crossing, opposite landing, sign on foot and two unusual recoveries")
