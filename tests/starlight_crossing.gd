extends "res://tests/starlight_market.gd"
## Main line on the way back. Reverse the passenger order relative to
## the trial, stop for a walker and remain stopped for an overlapping car.
func start():
	await first()
	if errors: return await end("")
	var cash: int = g.book.data.cash
	await controls(1,"ride")
	stand(1,Track.CROSS+Vector2(.0,.64))
	await run_for(22)
	check(c.seats==[0,-1] and not c.aboard(1) and rail.blocked(),"crossing occupied")
	await repeat_mode(1)
	rail.meters = rail.path.crossing+47.
	c.deck.jump(c.pose())
	c.fix_seat(0,true)
	var samples := 0
	for n in 660:
		await step()
		samples += 1
		if rail.obstructed and rail.speed==0.: break
	var stop: float = rail.meters
	check(rail.running and rail.obstructed and rail.speed<.01 and absf(stop-rail.path.crossing-20.)<.14,"reverse stop for second player "+str(rail.pack()))
	if errors: return await end("")
	var car = g.truck
	var old: Transform3D = car.global_transform
	var prior: bool = car.visible
	car.global_position = s.scenery.to_global(A.ground(Track.CROSS,.13))
	car.visible = true
	# Keep a parked truck behind the walker. The first clear contact
	# cannot resume driving while the other contact remains.
	stand(1,Track.CROSS+Vector2(-.7,12.91))
	await run_for(70)
	check(rail.obstructed and absf(stop-rail.meters)<.015,"both contacts must clear")
	car.global_transform = old
	car.visible = prior
	var tight := INF
	for n in 730:
		await step()
		if absf(rail.meters-rail.path.crossing)<10.: tight = minf(tight,rail.speed)
		if rail.meters<rail.path.crossing-15.: break
	print("Reverse stop at ",stop," road ",rail.path.crossing," speed over crossing ",tight," ticks to stop ",samples)
	check(tight>.7 and is_finite(tight) and rail.meters<rail.path.crossing-15. and not rail.obstructed and c.sitting(0),"pass after both clear")
	await final_curve()
	check(rail.dock==0 and j.sheet().trips==[1,1,0,0] and g.book.data.cash==cash and not c.aboard(1),"second player remains outdoors")
	await end("return crossing, external pedestrian, overlapping vehicle, rear seat and safe restart")
