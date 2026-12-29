extends "res://tests/valley_works.gd"
func start():
	await setup()
	var c = g.calendar
	r.request(token("rate",0))
	c.restore(6499)
	await run_for(104)
	check(r.current<0 and r.book().rate==0,"never force when off")
	r.request(token("rate",3))
	c.restore(r.book().next+2)
	await run_for(110)
	check(r.current>=0 and r.book().event==1,"scheduled incident")
	var original = r.current
	r.request(token("quit",r.current))
	if not await mobilize(7): return await end("")
	var center: Vector2 = r.center
	for i in [1,2,0]: await unload(7,i)
	place(1,center+Vector2(3.81,9.69))
	var pickup
	for t in s.rigs:
		if t.visible and t.pickup and t.available: pickup = t
	await rig_at(pickup,center+Vector2(-9.62,0),-PI*.5)
	var height := .0
	var done := false
	var ticks := 0
	for j in 467:
		await step(Vector2.UP)
		if absf(pickup.position.x-center.x)<1.83:
			ticks += 1
			height = maxf(height,pickup.position.y)
		if r.solved(3):
			done = true
			break
	print("CHECK pickup ",[original,ticks,height,pickup.position,pickup.speed,r.here(0),r.crossed])
	check(height>.39 and done and ticks>=8 and g.seat[0],"bridge driver")
	await run_for(98)
	check(r.current<0 and g.book.data.cash==initial_cash+810,"payment")
	await end("3.5 scheduled emergency, remap/disable, actual pickup crossing ticks %d, deck %.3f m"%[ticks,height])
