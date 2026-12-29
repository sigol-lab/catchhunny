extends "res://tests/contract_play.gd"
const Shop = preload("res://valley/motor.gd")
const Gear = Shop.Gear
var shop
var r
var a

func op(cmd: String,k:=0):
	shop.request(shop.stamp(r,cmd,k))

func start():
	await town()
	s = g.street()
	shop = g.life.motor
	for car in s.rigs:
		if car.visible and car.available and car.pickup: r = car
	check(r!=null and r.axles!=null,"pickup condition attached")
	if errors: return await end("")
	a = r.axles
	r.position = Vector3(572,.01,-12.)
	r.rotation = Vector3(0,PI*.5,0)
	r.force_update_transform()
	r.update_gear()
	here(0,r.to_global(Vector3(-1.98,.04,r.spec[5])))
	await frames(8)
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = KEY_F
		e.pressed = down
		root.push_input(e,true)
		if down: await frames(31)
	await frames(3)
	check(g.dashboard.menu.visible and g.dashboard.details.visible,"long F service")
	click(g.dashboard.details.get_global_rect().get_center())
	await frames(2)
	var book = g.life.journal
	check(book.visible and g.life.modules[book.section]==shop,"from dashboard to specific axle")
	await shot("32-work")
	book.close()
	var cash: int = g.book.data.cash
	var k: int = a.nearest(r,g.players[0].global_position)
	check(k>=0 and a.wheel_count==4,"wheels read from GLB")
	var duplicate = shop.stamp(r,"less",k)
	shop.request(duplicate)
	shop.request(duplicate)
	check(a.kpa[k]==204,"one pressure step")
	var stale = shop.stamp(r,"more",k)
	switch(1)
	shop.request(stale)
	check(a.kpa[k]==204,"cannot alter from afar")
	switch(0)
	op("take",k)
	check(not a.missing,"cannot remove on road")
	op("jack")
	op("take",k)
	check(not a.missing,"jack has to extend")
	await run_for(43)
	op("take",k)
	await run_for(8)
	check(a.missing==(1<<k) and not a.anchors[k].visible and g.life.haul.body(42)!=null,"lifted and wheel removed")
	check(r.shell.position.y>.23 and r.controls_cab.locked(),"load carried by jack")
	await shot("32-tyre",r.to_global(Vector3(-.72,.96,.06)),r.to_global(Vector3(-6.,2.36,-3.4)))
	op("swap",k)
	await run_for(4)
	check(a.missing==0 and a.anchors[k].visible and not g.life.haul.body(42) and a.kpa[k]==228,"wheel replacement")
	op("jack")
	await run_for(44)
	shop.request(stale)
	check(a.kpa[k]==228 and r.shell.position.y<.03,"delayed command after repair")
	# Separate contacts injected into the very same solver as road collisions.
	for side in [1.,-1.]:
		r.controls_cab.impact(12.8,r.to_global(Vector3(1.19*side,1.,.062)))
		await run_for(4)
	r.controls_cab.impact(20.6,r.to_global(Vector3(-.85,.72,-2.4)))
	r.controls_cab.impact(-13.2,r.to_global(Vector3(.85,.72,2.4)))
	await run_for(9)
	check(a.missing&1984==1984 and a.missing&63!=0 and a.crank,"both doors, bumpers, hood, axle, starter %d"%a.missing)
	check(not r.controls_cab.running(),"starter failed")
	check(r.pickup.hood_shape.disabled and r.pickup.door_shapes[0].disabled and r.pickup.door_shapes[1].disabled,"detached colliders disabled")
	await shot("32-strike",r.to_global(Vector3(0,1.,0)),r.to_global(Vector3(-5.6,3.9,-5.9)))
	g.life.checkpoint()
	var held = shop.record().duplicate(true)
	check(Shop.valid(held) and not held.c.is_empty(),"condition checkpoint")
	if held.has("c") and not held.c.is_empty():
		held.c.append(held.c[0])
		check(not Shop.valid(held),"no duplicate condition")
	here(0,r.to_global(Vector3(-1.97,.07,.11)))
	await run_for(8)
	op("hood")
	op("motor")
	for panel in range(6,11): op("panel",panel)
	op("hood")
	op("jack")
	await run_for(44)
	for j in a.wheel_count:
		if ((a.leaks|a.missing)&(1<<j))==0: continue
		var pos: Vector3 = r.springs[j][1]
		here(0,r.to_global(Vector3(signf(pos.x)*1.93,.075,pos.z)))
		await run_for(6)
		op("swap",j)
	op("jack")
	await run_for(44)
	check(not a.missing and not a.leaks and not a.failed() and not r.controls_cab.raised,"field repair %s"%[a.row()])
	check(not r.pickup.hood_shape.disabled and not r.pickup.door_shapes[0].disabled,"collider restored")
	here(0,r.to_global(Vector3(-1.88,.08,.1)))
	await run_for(9)
	key(KEY_F)
	await run_for(7)
	g.request("dash/%d/%d/1/start"%[g.round_id,r.machine_id])
	await run_for(5)
	check(g.seat[0] and r.controls_cab.running(),"start after repair")
	var old: Vector3 = r.position
	for j in 155: await step(Vector2.UP)
	check(r.position.distance_to(old)>9. and g.book.data.cash==cash,"repaired drive")
	check(g.encode_state().size()<=1076,"unchanged frame cap")
	await end("3.2 dashboard to tyres, reject remote, wait for jack, pressure retry, 6 lost parts, colliders, starter and repaired drive")
