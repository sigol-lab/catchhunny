extends "res://tests/valley_retail.gd"
## Buy an actual order and drive it from the loading strip out to the
## western junction, along the meridian, then back to the cafe via 168.
const Pilot = preload("res://tests/live_drive.gd")
var pilot := Pilot.new()
var pickup
var mileage := 0.
var gap := 0.
var number := 0
var box_id := Shops.FIRST

func go(at: Vector2,cap: float,tolerance:=1.85) -> bool:
	var delta: float = Shops.flat(pickup.position).distance_to(at)
	var max_steps := roundi((delta/1.93+5.)*60.)
	var best := delta
	var last := 0
	for j in max_steps:
		if delta<=tolerance: return true
		var old: Vector3 = pickup.position
		pilot.go(g,pickup,at,cap if delta>12 else minf(cap,4.42))
		await step(g.motion[0])
		mileage += old.distance_to(pickup.position)
		delta = Shops.flat(pickup.position).distance_to(at)
		var cargo: Dictionary = freight.units[box_id]
		gap = maxf(gap,cargo.b.global_position.distance_to(freight.hook(pickup,cargo).origin))
		if delta<best-.15:
			last = j
			best = delta
		if j-last>200: break
	check(false,"stuck "+str([at,pickup.position,pickup.speed,pickup.rotation,best,gap,pickup.axles.row(),g.seat]))
	return false

func start():
	await setup_store()
	await buy(0)
	for r in s.rigs:
		if r.pickup and r.visible and r.available: pickup = r
	if not pickup: return await end("no truck")
	var origin := Shops.bay(0)
	place(0,origin+Vector2(-.98,.05))
	place(1,Front.PLOTTED[1])
	await frames(24)
	var order := token("order",0)
	shop.request(order)
	shop.request(order)
	score -= Shops.WHOLESALE[0]
	check(shop.book().stores[0][6]==1 and g.book.data.cash==score,"single crate paid")
	var b = freight.body(box_id)
	if not b: return await end("")
	pickup.position = Chapter.point(origin+Vector2(2.38,1.519),.034)
	pickup.rotation = Vector3(0,PI,0)
	pickup.force_update_transform()
	pickup.update_gear()
	await run_for(13)
	g.players[0].rotation.y = PI*.5
	click()
	await run_for(8)
	key(KEY_Q)
	await run_for(35)
	check(freight.busy(0),"pick up at factory "+str([b.position,freight.grip,shop.here(0)]))
	for i in 45:
		if freight.deck(box_id)==pickup.machine_id: break
		await step(Vector2.RIGHT)
	print("CHECK loading ",b.position," aim ",freight.hook(pickup,freight.units[box_id]).origin," state ",freight.grip,freight.high," player ",g.players[0].position)
	key(KEY_Q)
	await run_for(7)
	check(freight.units[box_id].rig==pickup.machine_id,"strap "+str([b.position,freight.grip,freight.deck(box_id),freight.hook(pickup,freight.units[box_id])]))
	if errors: return await end("")
	here(0,pickup.to_global(Vector3(-1.864,.11,pickup.spec[5])))
	await run_for(9)
	key(KEY_F)
	await run_for(11)
	check(g.seat[0],"board")
	if errors: return await end("")
	for dest in [[-155.4,-16.6,4.,2.1],[-161.,-12.,4.,2.21],[-190.,-12.,8.9,1.84],[-195.,-6.,4.42,2.25],[-195.,163.,9.9,1.92],[-189.,168.,4.5,2.16],[-59.5,168.,9.73,2.11],[-54.,162.,4.35,2.],[-54.,154.27,3.21,1.46]]:
		if not await go(Vector2(dest[0],dest[1]),dest[2],dest[3]): return await end("")
		if number==4:
			g.life.checkpoint()
			check(Shops.flat(b.position).distance_to(Vector2(shop.book().stores[0][7],shop.book().stores[0][8])*.01)<.15,"checkpoint on road")
		number += 1
	await run_for(113)
	check(shop.book().stores[0][4]==1 and shop.book().stores[0][6]==1 and gap<.04,"no drive-by")
	key(KEY_F)
	await run_for(14)
	here(0,pickup.to_global(Vector3(1.777,.15,1.51)))
	await run_for(8)
	click()
	await run_for(9)
	check(freight.grip[0]==box_id,"release truck "+str([shop.here(0),b.position,g.seat]))
	g.players[0].rotation.y = -PI*.5
	await run_for(44)
	print("CHECK unload ",[b.position,pickup.position,pickup.rotation,g.players[0].position,freight.grip])
	for j in 12: await step(Vector2.RIGHT)
	await run_for(13)
	print("CHECK lowering ",[b.position,b.linear_velocity,g.players[0].position,g.players[0].velocity])
	click()
	await run_for(81)
	if is_instance_valid(b):
		await run_for(27)
		check(Shops.flat(b.position).distance_to(Shops.dock(0))>2.37,"outside dock, not paid")
		g.players[0].rotation.y = PI*.5
		click()
		await run_for(12)
		check(freight.busy(0),"take again after overshooting pad")
		for j in 33:
			if Shops.flat(b.position).distance_to(Shops.dock(0))<1.64: break
			await step(Vector2.LEFT)
		await run_for(17)
		click()
		await run_for(160)
		if is_instance_valid(b): print("CHECK missed ",b.position," ",b.linear_velocity," ",freight.grip)
	check(shop.book().stores[0][4]==5 and not freight.body(box_id),"safe restock "+str([Shops.dock(0),shop.location(0),pickup.position,shop.book().stores[0]]))
	shop.request(order)
	check(g.book.data.cash==score and mileage>350.,"no replay, route %.2f"%mileage)
	await end("3.4 physical order, real pickup drive %.2f m, busy approach, signed delivery, maximum strap drift %.4f m"%[mileage,gap])
