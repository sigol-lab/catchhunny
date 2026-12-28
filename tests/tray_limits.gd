extends "res://tests/flatbed.gd"

func other_car(model: int):
	g.round_id += 1
	await stage_site(g.Job.TEST_YARD)
	unit = yard.rigs[Rig.TOW]
	cargo = yard.rigs[model]
	line(unit,Vector3.FORWARD*4)
	line(cargo,Vector3.BACK*4)
	await board(cargo,1)
	await board(unit,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,81)
	await advance(6)
	gear("n")
	await clip()
	var before := cargo.position
	await drive(Vector2.ZERO,339,true)
	await advance(22)
	print("type ",model," position ",cargo.position," tow ",unit.position," attached ",unit.attached," towed ",unit.dynamics.tow_id)
	if model==Rig.CART:
		inspect_tray("cart")
		check(unit.reach==0. and cargo.position.y>.74,"cart aboard")
		g.decide(0,"strap")
		await advance(82)
		await drive(Vector2.UP,71)
		await advance(73)
		g.decide(0,"recover")
		await advance(235)
		check(not unit.attached and cargo.dynamics.mode==D.ROAD,"cart drove and rolled off")
	else:
		check(not unit.attached and cargo.dynamics.mode==D.ROAD and not cargo.dynamics.supported(),"too large for tray")
		check(cargo.position.z<before.z-.38,"rope can still pull")
		if model==Rig.FORK:
			var halt := unit.position
			await drive(Vector2.ZERO,105,true)
			check(unit.dynamics.stop_length>2.90 and unit.position.distance_to(halt)<.02 and absf(unit.position.z+4.)<.52 and unit.dynamics.strain<.03,"mast and forks do not create perpetual motion")
		if unit.dynamics.tow_id>=0: g.decide(0,"recover")

func low_bridge():
	await prepare()
	await clip()
	await drive(Vector2.UP,303)
	g.decide(0,"strap")
	await advance(105)
	var top := StaticBody3D.new()
	top.collision_layer = 1
	yard.add_child(top)
	top.position = unit.position+Vector3(0,2.76,-3.98)
	g.solid(top,Vector3.ZERO,Vector3(6,.12,.071))
	await advance(2)
	var before := unit.position
	await drive(Vector2.UP,178)
	print("lintel ",top.position," car ",cargo.position," travel ",before.z-unit.position.z," blocked ",unit.dynamics.blocked)
	check(before.z-unit.position.z>3.75 and before.z-unit.position.z<4.75 and unit.dynamics.blocked,"car stops the whole truck under bridge")
	inspect_tray("under bridge")
	# Even a sub-millimetre error per step can let the tug creep away
	# from its cargo after a few seconds against a thin lintel.
	var pinned := unit.position
	var stopped := cargo.position
	var most := 0.
	for n in 90:
		await drive(Vector2.UP,1)
		most = maxf(most,unit.position.distance_to(pinned))
	check(most<.003 and cargo.position.distance_to(stopped)<.003 and unit.dynamics.blocked,"no sub-step creep under continued throttle")
	inspect_tray("still pinned")
	var halt := unit.position
	await drive(Vector2.DOWN,75)
	check(unit.position.z>halt.z+.85 and not unit.dynamics.blocked,"back out")
	top.collision_layer = 0
	await advance(73)
	await drive(Vector2.UP,148)
	check(unit.position.z<top.position.z-1.,"continue when clear")
	inspect_tray("clear")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	for model in [Rig.CART,Rig.PICKUP,Rig.FORK]:
		await other_car(model)
	await low_bridge()
	if not errors: print("PASS golf cart on tray, pickup and heavy fork on cable only, low bridge, back out and retry")
	quit(int(errors>0))
