extends "res://tests/winch.gd"
## Same sites, deck, seats and control path as a manual tow. Only staging
## transforms, the obstruction, empty tank and reconnect are test fixtures.

func inspect_tray(tag: String):
	replica(cargo,tag)
	var remote: Rig = peer.site.rigs[unit.machine_id]
	check(unit.dynamics.load_id==cargo.machine_id and cargo.dynamics.owner_id==unit.machine_id and cargo.dynamics.mode==D.BED,tag+" authority")
	check(remote.attached and remote.dynamics.load_id==cargo.machine_id and absf(remote.reach-unit.reach)<.002 and remote.operating==unit.operating and remote.magnetic==unit.magnetic,tag+" remote tray")
	check(remote.contacts.docked==remote.bucket and unit.dynamics.tow_id<0 and not unit.can_boost(),tag+" only one joint")
	check(not unit.broken and not cargo.broken and g.seat==peer.seat,tag+" cabin")

func climb(rear: bool):
	await prepare(rear,.055 if rear else 0.)
	gear("n")
	await clip(rear)
	var step := 0.
	var pitch := 0.
	var turn := -1 if rear else 1
	var low := 3.
	g.acting[0] = true
	for tick in 296:
		var was := cargo.position
		await advance(1)
		if was.distance_to(cargo.position)>.052: print("jump tick ",tick," ",was," to ",cargo.position," rear ",rear," reach ",unit.reach)
		step = maxf(step,was.distance_to(cargo.position))
		if cargo.dynamics.mode==D.BED:
			low = minf(low,cargo.position.y)
			pitch = maxf(pitch,absf(cargo.basis.z.y))
			check(cargo.basis.z.dot(unit.basis.z)*turn>.932,"orientation")
		if tick==148:
			inspect_tray("ramp")
			check(unit.dynamics.load_kg>1. and unit.dynamics.load_kg<900.,"first axle carries part of mass")
			g.decide(0,"strap")
			check(unit.operating,"no driving halfway")
			g.decide(1,"ride")
			check(g.seat[1],"passenger cannot step through tray")
	g.acting[0] = false
	print("Rear ",rear," raised ",cargo.position," pitch ",pitch," step ",step," lowest ",low)
	check(low>=-.003 and pitch>.21 and step<.049,"continuous rise")
	inspect_tray("seated")
	check(unit.height==1. and unit.reach==0. and unit.dynamics.load_kg>=975. and cargo.position.y>.76,"full weight")
	g.decide(0,"strap")
	await advance(9)
	check(not unit.operating and unit.height>.65 and unit.height<1.,"gradual hydraulic retraction")
	var start := unit.position
	await drive(Vector2.UP,24)
	check(start.distance_to(unit.position)<.03,"cannot accelerate during fold")
	await advance(50)
	inspect_tray("locked")
	check(unit.height==0. and absf(cargo.basis.z.y)<.08 and unit.dynamics.compression>.045,"stowed weight")
	await drive(Vector2(.28,-1),82)
	check(unit.position.distance_to(start)>1.2 and absf(unit.rotation.y)>.02 and g.players[1].position.distance_to(cargo.seat_frame(1).origin)<.06,"ride through turn")
	inspect_tray("turn")
	g.decide(0,"strap")
	g.decide(1,"recover")
	check(not unit.operating and g.seat.has(true) and g.seat[1],"interlock moving")
	await advance(105)
	g.decide(0,"strap")
	await advance(62)
	g.decide(0,"punch")
	await advance(57)
	check(unit.magnetic and unit.reach>.6 and unit.yaw_arm>1.8,"free descent")
	inspect_tray("unloading")
	await advance(145)
	replica(cargo,"ground")
	check(cargo.dynamics.mode==D.ROAD and not unit.attached and not unit.dynamics.engaged() and not unit.contacts.docked and cargo.position.y<.02,"ground")
	check(unit.get_collision_exceptions().find(cargo)<0 and cargo.get_collision_exceptions().find(unit)<0,"restore collisions")
	g.decide(1,"ride")
	g.decide(0,"ride")
	check(not g.seat.has(true),"both drivers exit")

func reverse_and_block():
	await prepare()
	await clip()
	await drive(Vector2.UP,151)
	await advance(38)
	inspect_tray("stop")
	var at := cargo.position
	await advance(60)
	check(at.distance_to(cargo.position)<.01 and unit.reach>1.,"winch holds on slope")
	await drive(Vector2.DOWN,31)
	check(cargo.position.z>at.z+.25,"back off by hand")
	await drive(Vector2.UP,184)
	await advance(30)
	inspect_tray("retry")
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	yard.add_child(wall)
	wall.position = unit.position+Vector3(0,1.21,5.58)
	g.solid(wall,Vector3.ZERO,Vector3(5,2.42,.044))
	await advance(4)
	g.decide(0,"punch")
	await advance(173)
	print("blocked by wall ",wall.position," car ",cargo.position," progress ",unit.reach," rate ",unit.yaw_arm)
	check(unit.attached and unit.reach>1. and not unit.magnetic and cargo.position.z<wall.position.z-1.4,"thin rear wall")
	await drive(Vector2.UP,164)
	check(unit.attached and unit.reach==0.,"wind away from wall")
	wall.collision_layer = 0
	g.decide(0,"strap")
	await advance(78)
	unit.controls_cab.fuel = 0.
	g.decide(1,"recover")
	check(not g.seat[1] and unit.attached,"emergency dismount")
	g.decide(0,"recover")
	await advance(239)
	check(not unit.attached and cargo.dynamics.mode==D.ROAD and unit.controls_cab.fuel==0.,"no fuel emergency lowering")

func parking():
	g.started = true
	await prepare(true,0.,true)
	await clip(true)
	await drive(Vector2.ZERO,168,true)
	await advance(36)
	inspect_tray("halfway home")
	var before := cargo.position
	g.decide(1,"recover")
	g.decide(0,"ride")
	await advance(8)
	check(not g.seat.has(true) and not yard.obstruction(0).is_empty(),"cannot replace tray")
	g.round_id += 1
	g.configure_work(g.Job.HOME,false)
	await advance(4)
	g.round_id += 1
	await stage_site(g.Job.VILLAGE)
	unit = yard.rigs[8]
	cargo = yard.rigs[3]
	inspect_tray("home")
	await advance(30)
	print("parking ",before," -> ",cargo.position," progress ",unit.reach)
	check(before.distance_to(cargo.position)<.06,"resume position")
	await board(unit,0)
	await drive(Vector2.ZERO,157,true)
	g.decide(0,"strap")
	await advance(74)
	yard.assign(g.Job.BIG_WASH)
	var store := {}
	g.shifts.capture(g,store,store,false,false)
	check(store.has("outbound"),"departure snapshot")
	await stage_site(g.Job.TEST_YARD)
	await stage_site(g.Job.VILLAGE)
	g.online = true
	check(g.shifts.restore_slot(g,store),"restore deck")
	g.online = false
	unit = yard.rigs[8]
	cargo = yard.rigs[3]
	await advance(9)
	inspect_tray("departure")
	var old := cargo.position
	yard.rebase(Vector3(241,0,57))
	await advance(9)
	inspect_tray("rebase")
	yard.rebase(Vector3.ZERO)
	await advance(17)
	check(cargo.position.distance_to(old)<.09,"no snap after rebase")
	g.decide(0,"strap")
	await advance(67)
	await drive(Vector2.DOWN,255)
	await advance(44)
	check(not unit.attached and cargo.dynamics.mode==D.ROAD,"controlled payout after reload")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	await climb(false)
	await climb(true)
	await reverse_and_block()
	await parking()
	if not errors: print("PASS both bumpers on tray, gradual weight, reversing, wall, drive with passenger, rooms, no fuel and downhill release")
	quit(int(errors>0))
