extends "res://tests/coast_drive.gd"
## Real inputs through a whole lap with one paid fuel stop. --all adds all
## ten smaller tracks. Default smoke test drives the eight crossings.
const B = Coast.Country
const Fuel = preload("res://village/fuel.gd")
const DT := 1./60
var stopped := 0
var metres := 0.
var max_pitch := 0.
var s

func depart(road: PackedVector2Array):
	route = road
	step = 1
	prev = 0
	var dir := route[0].direction_to(route[1])
	r.transform = B.ground_pose(route[0],atan2(-dir.x,-dir.y))
	r.target_pose = r.transform
	r.force_update_transform()
	r.pilot = 0
	r.rider = 1
	r.speed = 0.
	r.wheel_input = 0.
	r.controls_cab.fuel = 100.
	s.reseat()
	s.mount_item(r,0,0)
	s.settling.clear()
	s.cargo_tick(DT)
	s.goods[0].force_update_transform()

func setup():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.started = true
	g.online = true
	g.album.enabled = false
	g.album.folder = "res://.tests/rural_album"
	g.book.path = "res://.tests/rural_drive_%d.json"%OS.get_process_id()
	g.enter()
	g.book.data.cash = 5000
	g.configure_work(41,false)
	s = g.site
	r = s.rigs[2]

func stop_for_gas():
	g.motion[0] = Vector2.ZERO
	for i in 144:
		await physics_frame
		g.tick(DT)
		if absf(r.speed)<.02:
			break
	var cab = r.controls_cab
	for i in [1,0]:
		g.decide(i,"ride")
		await physics_frame
	var bill: Dictionary = cab.pump.quote(g,cab)
	check(bill.here and bill.units>0 and not g.seat.has(true),"pull over, both exit "+str(r.position))
	var before: int = g.book.data.cash
	var rows: int = g.book.data.rows.size()
	g.decide(0,"dash/%d/2/0/refill"%g.round_id)
	check(cab.fuel==100. and g.book.data.cash==before-bill.units and g.book.data.rows.size()==rows+1,"one paid refill "+str(bill))
	for i in 2:
		g.decide(i,"ride")
		await physics_frame
	check(r.pilot==0 and r.rider==1,"both reboard")
	print("Stopped at ",bill.name,", -",bill.units," coins, ",r.position,", mileage ",metres)
	stopped += 1

func lap() -> PackedVector2Array:
	var circuit: PackedVector2Array = B.roads[0]
	var result := PackedVector2Array()
	for p in circuit:
		if p==Vector2(1830,496):
			for d in [[0.,-32.],[.3,-25.],[5.6,-18.],[11.,-12.],[12.62,-7.],[12.62,-1.],[12.62,7.],[11.,12.],[5.6,18.],[.3,25.],[0.,32.]]:
				result.append(p+Vector2(d[0],d[1]))
		elif absf(p.x-1830.)>4. or absf(p.y-496.)>34.:
			result.append(p)
	return result

func stretch(path: PackedVector2Array,idx: int):
	depart(path)
	var start := metres
	var report_at := metres+1200.
	await physics_frame
	while step<route.size() and not errors:
		var here: Vector2 = s.flat(r.position)
		var next: Vector2 = route[step]
		var left := here.distance_to(next)
		var bay := idx==0 and next.distance_to(Vector2(1830,496))<44.
		var stop := bay and is_equal_approx(next.y,495.)
		if left<(.57 if stop else 1.8 if bay else 3.5):
			if stop:
				await stop_for_gas()
			step += 1
			prev = 0
			continue
		var mid := Geometry2D.get_closest_point_to_segment(here,route[step-1],next)
		worst = maxf(worst,mid.distance_to(here))
		prev += 1
		if prev>455 or r.controls_cab.fuel<=0 or mid.distance_to(here)>5.0 or r.broken>0:
			check(false,"path %d stuck at %s -> %s, step %d, speed %.2f fuel %.3f broken %d"%[idx,r.position,next,step,r.speed,r.controls_cab.fuel,r.broken])
			break
		pilot.go(g,r,next,3.5 if bay else 12.56)
		g.tick(DT)
		if Engine.get_physics_frames()%8==0:
			g.animate(8.*DT)
			check(s.state[0]==s.CARGO and s.goods[0].position.distance_to(s.slot_pose(r,0,0).origin)<.12,"cargo on grade")
			check(g.seat==[true,true] and absf(r.position.y-g.floor_at(r.position))<.014,"crew and height "+str(r.position))
			max_pitch = maxf(max_pitch,absf(r.rotation.x))
		metres += here.distance_to(s.flat(r.position))
		if metres>report_at:
			report_at += 1200.
			print("Road ",idx," at ",roundi(metres)," m, fuel ",r.controls_cab.fuel," point ",r.position)
		await physics_frame
	check(g.live_frame().size()==1076,"unchanged packet size")
	if not errors:
		print("Road ",idx," completed, ",roundi(metres-start)," m, full tank at departure, ",r.controls_cab.fuel," left, no damage")

func run():
	setup()
	await physics_frame
	var all := "--all" in OS.get_cmdline_user_args()
	var loop := all or "--lap" in OS.get_cmdline_user_args()
	if loop:
		await stretch(lap(),0)
		check(stopped==1 and metres>14000. and max_pitch>.081,"lap, hills and service stop")
	if "--lap" not in OS.get_cmdline_user_args():
		for i in range(1,B.roads.size() if all else 9):
			if errors:
				break
			await stretch(B.roads[i],i)
	check(not r.controls_cab.flat and r.broken==0 and worst<4.31,"clear lanes")
	if not errors:
		print("PASS %d m rural roads, loaded pickup, 2 seats, uphill and downhill, %d paid stops, max offset %.2f m"%[roundi(metres),stopped,worst])
	g.started = false
	g.online = false
	g.free()
	await process_frame
	quit(mini(1,errors))
