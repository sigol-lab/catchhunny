extends RefCounted
## On a separate stop take the same pickup, use the indicated approach
## lane and click the real refill button twice after leaving both seats.
const Trip = preload("res://tests/share_ride.gd")
const Pumps = preload("res://village/fuel.gd")
const Pilot = preload("res://tests/live_drive.gd")

static func refuel(t) -> bool:
	var g = t.g
	var street = g.street()
	var rig = street.rigs[2]
	var cab = rig.controls_cab
	if not await Trip.enter(t,rig,0) or not await Trip.enter(t,rig,1): return false
	t.switch(0)
	var start: Vector2 = street.flat(rig.position)
	var station: Array = Pumps.list(g)[0]
	var target := Pumps.approach(station,start)
	var route := Pumps.drive_path(street.path,start,station,target)
	if route.size()<2 or cab.fuel>=100: return false
	print("To station ",start," target ",target," fuel ",cab.fuel," route ",route)
	var pilot := Pilot.new()
	var index := 1
	var travelled := 0.
	var last := start
	for step in 3600:
		if not g.seat[0] or not g.seat[1] or rig.pilot!=0 or rig.rider!=1: return false
		var pos: Vector2 = street.flat(rig.position)
		var dist := pos.distance_to(last)
		if dist>.49: return false
		travelled += dist
		last = pos
		if index==route.size():
			g.motion[0] = Vector2.ZERO
			if absf(rig.speed)<.047: break
		else:
			var b := route[index]
			var dir := route[index-1].direction_to(b)
			var remaining := (b-pos).dot(dir)
			var final := index==route.size()-1
			if remaining<(.72 if final else 3.29):
				index += 1
				continue
			var aim := b-dir*maxf(remaining-6.2,0.)
			pilot.go(g,rig,aim,2.35 if final else (4.36 if remaining<18. else 9.2))
		await Trip.update(g)
	print("Pump reached ",last," index ",index," metres ",travelled," speed ",rig.speed)
	if index!=route.size() or not Pumps.contains(station,last) or absf(rig.speed)>=.05: return false
	for who in [1,0]:
		t.switch(who)
		t.key(KEY_F)
		await t.frames(16)
	if g.seat.has(true) or g.cockpit(0)!=cab: return false
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = KEY_F
		e.pressed = down
		t.root.push_input(e,true)
		await t.frames(35 if down else 3)
	var button: Button = g.dashboard.buttons.refill
	if not button.is_visible_in_tree() or button.disabled: return false
	var point := button.get_global_rect().get_center()
	var rows: int = g.book.data.rows.size()
	var cash: int = g.book.data.cash
	var due: int = cab.pump.quote(g,cab).units
	var before: float = cab.fuel
	t.click(point)
	t.click(point)
	await t.frames(8)
	if g.book.data.rows.size()!=rows+1 or g.book.data.cash!=cash-due or due<=0 or cab.fuel!=100: return false
	if g.book.data.rows[0][3]!=-due or g.book.data.tanks[cab.tag]!=100: return false
	print("Fuel receipt ",due," from ",before," to ",cab.fuel," metres ",travelled," tag ",cab.tag)
	g.dashboard.close()
	return true
