extends "res://tests/contract_play.gd"
## Final street approach is a fixture. From the doorway to the real settlement
## there are no pose writes, teleports, missing collision layers or forced flags.
func start():
	await town()
	g.solo.assist = false
	var h = g.life.heirloom
	var c: Vector2 = h.LOTS[h.site]
	place(0,h.flat(h.patron(0))+Vector2(.0,-1.))
	await frames(4)
	click()
	await frames(4)
	var b: RigidBody3D = g.life.haul.body(50)
	if not b: check(false,"clock at source"); return await end("")
	var before: int = g.book.data.cash
	b.transform = Transform3D(Basis(Vector3.UP,PI*.5),h.world(c+Vector2(.0,8.5),1.09))
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	for i in 2:
		place(i,c+Vector2(0.,8.5+1.72*(2*i-1)))
		g.players[i].rotation.y = PI*i
	await run_for(24)
	for i in 2:
		switch(i)
		click()
	await run_for(40)
	for i in 2:
		switch(i)
		key(KEY_Q)
	await run_for(38)
	check(g.life.haul.grip==[50,50],"captured")
	var steps := 0
	var worst := .0
	while b.position.z-c.y>-.08 and steps<440:
		await step(Vector2.UP*.72,Vector2.UP*.72)
		worst = maxf(worst,absf(b.position.x-c.x))
		steps += 1
		if g.life.haul.grip!=[50,50]: break
	print("Clock crossing ",[steps,g.life.haul.grip,b.position-h.goal(0),b.rotation,g.players[0].position,g.players[1].position])
	await run_for(24)
	for i in 2:
		switch(i)
		if g.life.haul.busy(i): click()
	await run_for(143)
	check(h.task()<0 and g.book.data.cash==before+610,"final resting pose "+str([h.safe_time,h.fault,b.position-h.goal(0) if is_instance_valid(b) else Vector3.ZERO]))
	await end("4.2 edge-on tandem entrance, %d drive ticks, lateral drift %.3f m"%( [steps,worst] ))
