extends "res://tests/road.gd"
## A passenger loosens both straps. The driver opens the actual warning
## during acceleration. Its left click must never reach the tool or the bed.
var truck

func lever(what: String,pn: int):
	g.decide(pn,"dash/%d/%d/1/%s"%[g.round_id,truck.machine_id,what])

func drive(axis: Vector2,n: int):
	g.motion[0] = axis
	for i in n:
		await physics_frame
		g.tick(DT)
		g._process(DT)
	g.motion[0] = Vector2.ZERO
	g.road_hud.refresh(.1)

func start():
	await town()
	var s = g.site
	var meter = g.road_hud
	var card: Control = meter.cargo_card
	truck = s.rigs[2]
	truck.transform = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-49.,0,-10.23))
	truck.update_gear()
	truck.contacts.sync_guard()
	g.Space.place_vehicle(truck)
	for j in 2: s.mount_item(truck,j,j)
	s.settling.clear()
	s.cargo_tick(DT)
	truck.pilot = 0
	truck.rider = 1
	s.reseat()
	s.goal = Vector3(-20,0,-101)
	await drive(Vector2.ZERO,8)
	check(g.seat==[true,true] and not card.visible and not meter.cargo.loose and meter.cargo.total==2,"safe load, no warning")
	lever("loosen",1)
	lever("loosen",1)
	await drive(Vector2.UP,57)
	var speed: float = truck.speed
	check(speed>3. and meter.expanded and card.is_visible_in_tree(),"route, rolling and visible cargo warning")
	check(meter.cargo.loose==2 and meter.cargo.total==2 and meter.cargo.danger>.35,"two loose crates")
	check(not meter.details and "뒤" in meter.cargo.line(),"correct warning and folded by default")
	var tap := card.get_global_rect().get_center()
	mouse(true,tap)
	check(meter.details and not g.mouse_hand and not g.acting[0] and g.seat[0],"no world click-through")
	mouse(false,tap)
	await drive(Vector2.UP,2)
	check(meter.details and Rect2(0,0,1280,720).encloses(card.get_global_rect()),"visible load detail fits")
	check(not card.get_rect().intersects(Rect2(meter.size.x-174,12,174,168)),"clear instruments")
	check(not card.get_rect().intersects(meter.gauge_bounds),"clear special controls")
	await shot("22-truck")
	click(tap)
	check(not meter.details,"fold by hand")
	click(tap)
	check(meter.details,"can reopen")
	key(KEY_I)
	await frames(2)
	check(not meter.visible and not meter.details and not card.is_visible_in_tree(),"book hides details")
	key(KEY_I)
	await drive(Vector2.ZERO,78)
	lever("secure",0)
	lever("secure",0)
	await drive(Vector2.ZERO,46)
	check(not meter.cargo.loose and not card.visible and not meter.details,"re-strap clears warning")
	await end("two actual occupants, 2 crates, loose cargo in motion, open, fold, menu, no grab, secure")
