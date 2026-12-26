extends "res://tests/coast_drive.gd"
## Endurance opt-in. Start at an existing fuel station, drive a closed
## circuit, get out to pay, switch drivers, and keep the same game alive.
const PUMP := Vector2(-657.38,-395.)
const JOIN := Vector2(-713,-473)
const DT := 1./60.
var laps := 0
var aim := 1
var entry := 0
var last_knot := 0
var best := 0.
var maximum := 0.
var ticks := 0
var snapshots := 0
var phased := 0
var memory := 0
var high := 0
var orphans := -1
var stops := 0
var by := 0
var started_at := 0

func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--laps="): aim = clampi(int(arg.split("=")[1]),1,100)
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.started = true
	g.online = true
	g.album.enabled = false
	g.album.folder = "res://.tests/coast_album"
	g.book.path = "res://.tests/loop_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.book.calendar = g.calendar
	for j in 5: check(g.book.record(j%2,-1,3),"temporary trip allowance")
	g.enter()
	g.configure_work(41,false)
	var road: PackedVector2Array = Coast.roads[0]
	var first := road.find(JOIN)
	check(first>0,"connection")
	route = PackedVector2Array([PUMP,Vector2(-657.38,-384),Vector2(-660,-378),Vector2(-667,-378),Vector2(-670,-384),Vector2(-670,-402),Vector2(-670,-425),Vector2(-670,-447),Vector2(-681,-456),Vector2(-694,-463),Vector2(-705,-469),JOIN])
	entry = route.size()-1
	for i in range(1,road.size()): route.append(road[(first+i)%(road.size()-1)])
	last_knot = route.size()-1
	route.append_array(PackedVector2Array([Vector2(-703,-468),Vector2(-681,-456),Vector2(-665,-445),Vector2(-658,-431),Vector2(-657.38,-414),Vector2(-657.38,-402),PUMP]))
	r = g.site.rigs[2]
	place(0)
	for j in 2: g.site.mount_item(r,j,j)
	g.site.settling.clear()
	g.site.follow_cargo()
	await physics_frame
	print("route ",route.size()," knots ",entry,"/",last_knot," target ",aim," start ",r.position)
	started_at = Time.get_ticks_msec()
	physics_frame.connect(drive)

func receipt():
	var payer := 1-by
	var due := ceili(100.-r.controls_cab.fuel)
	var cash: int = g.book.data.cash
	check(r.controls_cab.pump.quote(g,r.controls_cab).here and due>=65 and due<97,"arrived on a full tank "+str([r.position,r.controls_cab.fuel]))
	for who in [payer,by]:
		g.decide(who,"dash/%d/2/0/refill"%g.round_id)
	check(g.book.data.cash==cash-due and r.controls_cab.fuel==100. and g.book.data.rows[0][1]==payer,"one real payment "+str([cash,due,g.book.data.cash,r.controls_cab.fuel,g.players[payer].position]))
	check(g.book.data.rows.size()==6+laps,"one line per trip")
	var saved := g.Wallet.new()
	saved.path = g.book.path
	saved.load_book()
	check(saved.data.cash==g.book.data.cash and saved.data.rows.size()==6+laps and saved.data.tanks[r.controls_cab.tag]==100 and absf(saved.data.village_seconds-g.calendar.seconds)<.02,"saved receipt and fuel")

func board():
	by = 1-by
	g.decide(by,"ride")
	g.decide(1-by,"ride")
	check(r.pilot==by and r.rider==1-by and g.seat==[true,true],"reversed seats")
	laps += 1
	var used := OS.get_static_memory_usage()
	var lost := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if laps==mini(3,aim):
		memory = used
		orphans = lost
	if memory:
		high = maxi(high,used)
		check(high<=memory*1.1 and lost<=orphans,"retained objects")
	var elapsed := (Time.get_ticks_msec()-started_at)/1000.
	print("lap ",laps," game %.1fs wall %.1fs distance %.2fm speed %.2f fuel %.1f paid %d max offset %.2f cash %d mem %.2fMB orphans %d phase %d"%[g.calendar.seconds,elapsed,total,maximum,r.controls_cab.fuel,-g.book.data.rows[0][3],worst,g.book.data.cash,used/1048576.,lost,phased])
	check(g.site.tie_down.count(r)==2 and not r.controls_cab.flat and r.broken==0,"cargo and glass")
	check(total-best>6950 and worst<6.8,"full closed circuit")
	best = total
	step = 1
	stops = 0
	prev = 0
	if laps==aim: end()

func drive():
	if errors:
		end()
		return
	var here: Vector2 = g.site.flat(r.position)
	g.motion.fill(Vector2.ZERO)
	g.sprinting.fill(false)
	if stops:
		stops += 1
		if stops==11: receipt()
		elif stops==24: board()
	elif step==route.size()-1 and here.distance_to(PUMP)<1.84 and absf(r.speed)<.08:
		g.decide(1-by,"ride")
		g.decide(by,"ride")
		check(not g.seat.has(true),"both dismounted "+str([here,r.speed,g.seat,g.players[0].position,g.players[1].position]))
		stops = 1
	else:
		var ring := step>entry+3 and step<last_knot-3
		if step<route.size()-1 and here.distance_to(route[step])<(3.61 if ring else 2.9):
			step += 1
			prev = 0
		prev += 1
		if prev>520 or r.position.y< -2.:
			check(false,"blocked "+str([step,here,route[step],r.speed,r.rotation.y,r.controls_cab.fuel,ticks,by,worst]))
			end()
			return
		var center := Geometry2D.get_closest_point_to_segment(here,route[step-1],route[step])
		worst = maxf(worst,center.distance_to(here))
		var limit := 5.74
		if ring:
			var bend := absf((route[step]-route[step-1]).angle_to(route[step+1]-route[step]))
			limit = clampf(15.9-bend*18.,7.,15.9)
			g.sprinting[by] = true
		elif step==route.size()-1: limit = clampf(here.distance_to(PUMP)*1.12-1.22,0.,5.)
		if step<route.size()-1 or here.distance_to(PUMP)>1.23:
			pilot.go(g,r,route[step],limit)
			if by:
				g.motion[1] = g.motion[0]
				g.motion[0] = Vector2.ZERO
	g.calendar.run(g,DT)
	g.tick(DT)
	ticks += 1
	maximum = maxf(maximum,absf(r.speed))
	if ticks%6==0: g.animate(.1)
	if ticks%12==0:
		snapshots += 1
		check(g.live_frame().size()==1076 and g.site.tie_down.count(r)==2,"load and wire size")
	if g.calendar.phase_id()!=phased:
		phased += 1
		check(g.calendar.phase_id()==phased and g.calendar.night()==(phased%2==1) and not g.calendar.failed,"day or night")
	total += here.distance_to(g.site.flat(r.position))
	if ticks%6000==0 and laps<2: print("step ",step," position ",here," fuel ",r.controls_cab.fuel," deviation ",worst," at ",ticks)

func end():
	if not errors and laps==aim:
		var balance := 0
		for row in g.book.data.rows: balance += roundi(row[3])
		check(balance==g.book.data.cash,"balanced book")
		if aim==100: check(phased>=20,"at least twenty sunrises and sunsets")
	if not errors and laps==aim: print("PASS ",laps," laps, %.2f km"%[total/1000.]," ",ticks," ticks, ",phased," phase changes, ",snapshots," frames, payers and drivers alternated, charges ",10500-g.book.data.cash," memory ",memory," peak ",high)
	g.started = false
	g.online = false
	quit(mini(errors,1))
