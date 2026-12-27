extends "res://tests/click.gd"
const Fuel = preload("res://village/fuel.gd")
const V = preload("res://jobs/vehicle_art.gd")
const D = preload("res://tests/drive_steps.gd")
const Hints = preload("res://jobs/hints.gd")
var town
var rig
var cab

func park(pos: Vector2,angle:=0.0):
	rig.transform = Transform3D(Basis(Vector3.UP,angle),Vector3(pos.x,0,pos.y))
	rig.target_pose = rig.transform
	rig.force_update_transform()
	rig.speed = 0
	for p in 2:
		D.stand(g,p,rig.to_global(Vector3((1.21+p*0.31)*1.31,0.03,0.33*p)))
		g.hit[p] = 0

func request(p: int,op: String,id:=2):
	g.decide(p,"dash/%d/%d/0/%s"%[g.round_id,id,op])

func open_panel():
	check(g.dashboard.begin(),"vehicle inspection by hand")
	g.dashboard.advance(0.72)
	g.dashboard.end()
	check(g.dashboard.menu.visible and g.dashboard.buttons.refill.visible,"exterior pump button")

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/pump_%d.json"%OS.get_process_id()
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(41,false)
	town = g.site
	rig = town.rigs[2]
	cab = rig.controls_cab
	g.book.data.cash = 142
	await physics_frame
	check(cab.tag=="road-2-1","tag "+cab.tag)
	check(Fuel.list(g).size()==20,"fixed station count")
	var maximum := 0.0
	for origin in [Vector2(98,-410),Vector2(-96,365),Vector2(-110,21),
		Vector2(708,470),Vector2(-1068,-218),Vector2(1055,108),Vector2(120,518),Vector2(0,0)]:
		var q := Fuel.nearest(g,origin)
		var matched := false
		for s in Fuel.list(g):
			var route := Fuel.drive_path(town.path,origin,s,Fuel.approach(s,origin))
			var alt := Fuel.distance(route)
			if route[-1].is_equal_approx(q.point):
				matched = is_equal_approx(alt,q.metres)
			if route.size()>2:
				check(is_equal_approx(route[-1].x,route[-2].x),"lane alignment")
			check(q.metres<=alt+0.01,"best road "+str(origin))
		check(matched,"route tracked "+str(origin))
		maximum = maxf(maximum,q.goal)
		check(q.goal>q.metres*Fuel.RATE and q.goal<=q.metres*Fuel.RATE*1.07+0.281,"bounded reserve")
	for s in Fuel.list(g):
		# Leave enough space for both lanes and the turn from the main road.
		var x: float = Fuel.curb(s[0])
		var zone := Rect2(Vector2(minf(s[0].x-5.4,x-2.),s[0].y-12.8),Vector2(23.4,25.6))
		for id in D.R.NEW_STOPS:
			check(not D.R.plot(id).intersects(zone),"new worksite %d blocks %s"%[id,s[2]])
		var pos := Fuel.approach(s,s[0]+Vector2.RIGHT*10)
		var q := Fuel.nearest(g,pos)
		check(q.here and q.name==s[2],"each pad is usable "+str(s[0]))
		for side in [-1,1]:
			var p: Vector2 = s[0]+Vector2.RIGHT*side*3.38
			var origin: Vector3 = Vector3(p.x,Fuel.Rural.elevation(p)+0.81,p.y+11.1)
			var dest := origin-Vector3.BACK*22.2
			var query := PhysicsRayQueryParameters3D.create(origin,dest,1)
			check(g.get_world_3d().direct_space_state.intersect_ray(query).is_empty(),"blocked fuel lane "+str(p))
	park(Vector2(-20,72))
	await physics_frame
	check(g.cockpit(0)==cab and g.cockpit(1)==cab,"standing at pickup")
	cab.fuel = 16.0
	request(0,"refill")
	request(1,"rescue")
	check(cab.fuel==16.0 and g.book.data.rows.is_empty(),"remote paid or rescue rejected")
	cab.fuel = 0.0
	cab.ignition = false
	var help: Dictionary = cab.pump.quote(g,cab)
	open_panel()
	check(g.dashboard.navigate.visible and not g.dashboard.buttons.refill.disabled and "무료" in g.dashboard.note.text,"roadside offer")
	g.dashboard.close()
	request(0,"rescue",1)
	check(cab.fuel==0.0,"wrong car rejected")
	request(0,"rescue")
	check(cab.fuel==help.goal and cab.fuel<6 and not cab.ignition and g.book.data.cash==142 and g.book.data.rows.is_empty(),"limited emergency fuel and no bill")
	check(town.flat(town.goal).is_equal_approx(help.point),"rescue sets local route")
	request(0,"rescue")
	check(cab.fuel==help.goal,"no stacking")
	park(help.point)
	await physics_frame
	cab.fuel = 35.78
	rig.speed = 0.7
	request(1,"refill")
	check(cab.fuel==35.78,"stop before fuelling")
	rig.speed = 0
	rig.pilot = 0
	request(1,"refill")
	check(cab.fuel==35.78,"occupied car refused")
	rig.pilot = -1
	open_panel()
	check("1%당" in g.dashboard.note.text and "35.8%" in g.dashboard.values.text and "65 코인" in g.dashboard.buttons.refill.text,"precise fuel quote")
	g.dashboard.close()
	request(1,"rescue")
	check(cab.fuel==35.78,"no emergency at station")
	request(1,"refill")
	request(0,"refill")
	check(g.book.data.cash==77 and cab.fuel==100 and g.book.data.rows.size()==1,"guest charge once "+str(g.book.data.rows))
	if g.book.data.rows:
		check(g.book.data.rows[0].slice(1)==[1,"픽업트럭 주유 · 65칸",-65,77],"ledger row")
	cab.fuel = 12.0
	open_panel()
	check("77%" in g.dashboard.note.text and "77 코인" in g.dashboard.buttons.refill.text,"partial quote")
	g.dashboard.close()
	request(0,"refill")
	request(0,"refill")
	check(cab.fuel==89 and g.book.data.cash==0 and g.book.data.rows.size()==2,"partial and no overdraft")
	var saved := g.Wallet.new()
	saved.path = g.book.path
	saved.load_book()
	check(saved.data.get("tanks",{}).get(cab.tag)==89,"fuel and ledger in one save")
	g.book.data.cash = 50
	var layout = g.village.layout
	layout.rev += 1
	layout.rows.append([1,70,140,200,6,0,1,layout.rev])
	park(Vector2(35,48))
	await physics_frame
	check(cab.pump.quote(g,cab).here,"rotated player-built pump")
	request(0,"refill")
	check(g.book.data.cash==39 and cab.fuel==100,"player-built service")
	layout.rev += 1
	layout.rows[0][6] = 0
	cab.fuel = 77
	request(0,"refill")
	check(cab.fuel==77 and g.book.data.cash==39,"stored facility disabled")
	cab.ignition = true
	cab.advance(4.0,3.0)
	g.configure_work(41,false)
	town = g.site
	rig = town.rigs[2]
	cab = rig.controls_cab
	check(absf(cab.fuel-76.88)<0.001,"fuel on re-enter "+str(cab.fuel))
	var balance: int = g.book.data.cash
	var count: int = g.book.data.rows.size()
	var expected := 76.88
	for j in 3:
		cab.advance(3.67,.63)
		expected -= 3.67*.63*Fuel.RATE
		g.configure_work(g.Job.HOME,false)
		g.configure_work(g.Job.VILLAGE,false)
		town = g.site
		rig = town.rigs[2]
		cab = rig.controls_cab
		check(absf(cab.fuel-expected)<.000001,"exact fuel after visit "+str([j,expected,cab.fuel]))
	check(g.book.data.cash==balance and g.book.data.rows.size()==count,"parking is free")
	print("Three home returns ",cab.fuel," expected ",expected)

	town.bring_out(0,V.DIGGER)
	rig = town.rigs[8]
	rig.controls_cab.advance(5,35)
	var saved_fuel: float = rig.controls_cab.fuel
	town.bring_out(0,V.FORK)
	town.bring_out(0,V.DIGGER)
	rig = town.rigs[8]
	check(absf(rig.controls_cab.fuel-saved_fuel)<0.001,"dealer recall")
	for n in range(V.REFUSE+1):
		if n==V.BOAT:
			continue
		town.bring_out(0,n)
		rig = town.rigs[8]
		check(rig.board(0),"board machine")
		town.link_crew()
		g.seat[0] = true
		var text := Hints.controls(g,0)
		check(not text.is_empty() and not "WASD" in text and not "이동" in text and not "하차" in text,"no base instructions "+str(n)+" "+text)
		if rig.tool or n in [V.CRANE,V.TOW]:
			rig.operating = true
			text = Hints.controls(g,0)
			check(not text.is_empty() and not "WASD" in text and not "하차" in text and not "지도" in text and not "주행" in text,"special controls "+text)
			if n in [V.FORK,V.DIGGER]:
				check("W·S" in text and "A·D" in text,"hydraulics")
			if n in [V.TOW,V.CRANE]:
				town.code = "tow" if n==V.TOW else "salvage"
				text = Hints.hydraulic(rig,0)
				check("좌클릭" in text and not "운전" in text and not "지도" in text,"worksite hints "+text)
				town.code = "village"
		g.seat[0] = false
		rig.pilot = -1
		town.link_crew()
	if not errors:
		print("PASS 20 pump sites, 40 clear lanes, closest road reserve up to %.1f%%, stopped guest charge, no doubles, custom station, recall, special hints"%maximum)
	quit(int(errors>0))
