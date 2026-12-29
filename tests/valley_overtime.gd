extends "res://tests/valley_routes.gd"
# Complete a real original job before/after the extra delivery. The
# transfer to the unload apron is staged. Foam, rinse, collisions and
# the two independent completion witnesses are the game's own logic.
func unload():
	var r = g.life.routes
	var h = g.life.haul
	var a: Array = r.sheet().runs[0]
	var pos := T.end_centre(a)
	for j in a[T.PACK].size():
		var k = T.start_id(0)+j
		var b = h.body(k)
		check(b!=null,"cargo "+str(j))
		if not b: return
		b.position = pos+Vector3(0.,h.units[k].size.y*.5+.412,0.)
		b.rotation = Vector3(0.,-.41,.0)
		b.linear_velocity = Vector3(.17,-.2,.18)
		b.angular_velocity = Vector3.ZERO
		b.sleeping = false
		for n in 215:
			await step()
			if not h.body(k): break
		check(not h.body(k),"missing pad "+str([j,b.position if h.body(k) else "-",pos]))
		if errors: return

func start():
	await town()
	g.solo.assist = false
	s = g.street()
	var watch = g.life.routes
	var old: int = g.book.data.cash
	var count: int = g.book.data.rows.size()
	var first := "--ship-first" in OS.get_cmdline_user_args()
	await order(1,0)
	if errors: return await end("")
	if first:
		await unload()
		if errors: return await end("")
		check(T.delivered(watch.sheet().runs[0]) and g.book.data.rows.size()==count,"shipping first")
	for p in 2: Driver.stand(g,p,s.check_in()+Vector3(p*1.9-.95,0,-.53))
	for n in 90:
		await frames()
		if g.job==1 and g.street_plot: break
	check(g.job==1 and g.street_plot and not g.visit.incoming_cars,"arrived without rentals")
	if errors: return await end("")
	g.sprinting.fill(true)
	g.acting.fill(true)
	for n in 5000:
		var move := []
		for p in 2:
			var end0 := 1. if n%600<300 else -1.
			var gap: Vector3 = g.truck.position+Vector3(2.43*g.SIDES[p],0.,3.63*end0)-g.players[p].position
			move.append(Vector2(gap.x,gap.z)*3.)
		await step(move[0],move[1])
		if g.finished or watch.sheet().runs[0][T.BASE]>=0: break
	check(g.work_done==24,"24 original targets "+str([g.work_done,g.on_road(0),g.sprinting,g.acting]))
	if errors: return await end("")
	g.sprinting.fill(false)
	g.acting.fill(false)
	if not first:
		check(not g.finished and not g.save_error and g.visit.waiting_for==-1 and watch.sheet().runs[0][T.BASE]>=0,"no fake loading screen")
		var author: int = watch.sheet().runs[0][T.BASE]
		g.pay_work(1-author)
		await run_for(51)
		check(g.book.data.rows.size()==count and watch.sheet().runs[0][T.BASE]==author,"one witness preserved")
		await unload()
		if errors: return await end("")
	await run_for(22)
	check(g.finished and not g.save_error and watch.sheet().wins==1 and watch.sheet().runs[0].is_empty(),"both witnesses settle")
	check(g.book.data.cash==old+Names.payment(1,g.elapsed) and g.book.data.rows.size()==count+1,"exactly one receipt")
	g.pay_work(1)
	g.life.ask("routes/return/0/1/0/1")
	await run_for(35)
	check(g.book.data.rows.size()==count+1 and not g.life.haul.body(29),"late duplicate")
	print("CHECK before ",count," after ",g.book.data.rows.size()," posted ",g.book.data.cash-old," time ",g.elapsed," main ",g.work_done)
	await end("3.9 NPC, empty-handed site, cross-zone handover, one payout, shipped first = "+str(first))
