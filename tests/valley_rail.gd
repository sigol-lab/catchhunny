extends "res://tests/valley_retail.gd"
## Walking against a parked pickup with a raised case used to launch the case
## backwards over 20m/s. Do not use Q on approach, so the rail still collides.
func start():
	await setup_store()
	await buy(0)
	var r
	for car in s.rigs:
		if car.pickup and car.visible and car.available: r = car
	check(r!=null,"pickup")
	if not r: return await end("")
	var at := Shops.bay(0)
	place(0,at+Vector2(-.98,.05))
	await frames(24)
	call_it("order",0)
	var b = freight.body(Shops.FIRST)
	r.position = Chapter.point(at+Vector2(2.38,1.519),.034)
	r.rotation = Vector3(0,PI,0)
	r.force_update_transform()
	r.update_gear()
	await run_for(13)
	g.players[0].rotation.y = PI*.5
	click()
	await run_for(8)
	key(KEY_Q)
	await run_for(35)
	var peak := 0.
	var hand := 0.
	var close := false
	for j in 109:
		await step(Vector2.RIGHT if j<45 else Vector2.ZERO)
		peak = maxf(peak,b.linear_velocity.length())
		hand = maxf(hand,Shops.flat(b.position).distance_to(Shops.flat(g.players[0].position)))
		if freight.deck(Shops.FIRST)==r.machine_id: close = true
	check(peak<6.4 and hand<2.65 and freight.busy(0) and close,"rail velocity %.3f reach %.3f soft=%d"%[peak,hand,b.softened])
	await end("3.4 stopped pickup contact %.3f m/s, reach %.3f m, softened %d, no separation"%[peak,hand,b.softened])
