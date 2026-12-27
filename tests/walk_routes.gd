extends SceneTree
## Compare the folded map, live first turn and local collision data. The
## --from-town replays separately walk each contract all the way to payout.
const G = preload("res://net/session.gd")
const D = preload("res://tests/drive_steps.gd")
const L = preload("res://village/layout.gd")
const W = preload("res://village/footpath.gd")
const R = D.R
var g := G.new()
var s
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,what: String):
	if not ok:
		print("FAIL ",what)
		failures += 1

func guide(a: Vector2,b: Vector2) -> PackedVector2Array:
	D.stand(g,0,L.Town.point(a)-s.datum)
	s.goal = L.Town.point(b)
	s.path.update(s,0)
	return s.path.route.duplicate()

func rotated_flowerbed():
	var center := Vector2.INF
	var row := []
	for x in range(-96,-36,4):
		for z in range(16,72,4):
			var q := Vector2(x,z)
			var trial := [1,8,x*4,z*4,3,0,1,1]
			if not g.village.index.problem(trial,s).is_empty(): continue
			if not s.path.walk.nearby(Rect2(q-Vector2.ONE*4,Vector2.ONE*8)).is_empty(): continue
			center = q
			row = trial
			break
		if row: break
	check(center.is_finite(),"open building plot")
	if not row: return
	var a := center-Vector2.RIGHT*3.6
	var b := center+Vector2.RIGHT*3.6
	check(guide(a,b).size()==2,"straight when empty")
	var d := {"rev":1,"last":1,"night":false,"row":row}
	g.village.receive(g,d)
	check(not s.path.walk.built and not s.path.last_start.is_finite(),"edit invalidation")
	var detour := guide(a,b)
	check(detour.size()>2,"avoid rotated planter")
	var boxes: Array = s.path.walk.nearby(Rect2(center-Vector2.ONE*3,Vector2.ONE*6))
	for i in range(1,detour.size()):
		check(W.clear(detour[i-1],detour[i],boxes,.34),"clear rotated planter")
	s.rebase(R.origin(27))
	s.path.last_start = Vector2.INF
	var shifted := guide(a,b)
	check(shifted.size()==detour.size() and shifted[1].distance_to(detour[1])<.01,"same corner in shifted coordinates")
	s.rebase(Vector3.ZERO)
	var moved := row.duplicate()
	moved[L.Z] += 11
	moved[L.REV] = 2
	d.rev = 2
	d.row = moved
	g.village.receive(g,d)
	check(guide(a,b).size()==2,"removed old obstruction")
	var x := center+Vector2.DOWN*2.75
	check(guide(x-Vector2.RIGHT*3.6,x+Vector2.RIGHT*3.6).size()>2,"avoid moved planter")
	g.village.receive(g,{"type":"town","town":{"rev":3,"last":1,"night":false,"rows":[]}})
	check(guide(x-Vector2.RIGHT*3.6,x+Vector2.RIGHT*3.6).size()==2,"empty after full resync")

func addresses():
	var avoid := 0
	var count := 0
	var samples := []
	for id in R.LOTS:
		if id in [40,42]: continue
		s.new_ticket(id)
		var person: Node3D = s.residents[D.D.resident(id)]
		var origin: Vector2 = s.map_point(person.position)+Vector2.DOWN*1.72
		D.stand(g,0,L.Town.point(origin))
		var start := Time.get_ticks_usec()
		s.path.update(s,0)
		samples.append(Time.get_ticks_usec()-start)
		var route: PackedVector2Array = s.path.route
		check(route.size()>1 and route[0].is_equal_approx(origin),"starts at NPC "+str(id))
		check(s.path.remaining>100 and s.path.destination.is_equal_approx(R.gate(id)+Vector2.DOWN*R.BAY),"correct address "+str(id))
		g.seat[0] = true
		s.path.update(s,0)
		check(not s.path.on_foot and s.path.route==s.path.trace(origin,s.path.destination,R.road(id)),"unchanged driving path "+str(id))
		if route!=s.path.route: avoid += 1
		g.seat[0] = false
		s.path.update(s,0)
		check(s.path.on_foot and s.path.route==route,"resume walking on dismount "+str(id))
		count += 1
	check(count==46+R.M.NEW_TRADES.size() and avoid>=12,"all addresses and actual detours "+str(avoid))
	samples.sort()
	print("NPC routes ",count," changed ",avoid," median/p95 us ",samples[count/2],"/",samples[int(count*.95)])

func road_lookup():
	var samples := [Vector2(-2150,1240),Vector2(-192,-192),Vector2(0,0),Vector2(54,30),Vector2(71,-224)]
	var rand := RandomNumberGenerator.new()
	rand.seed = 81301
	for i in 240:
		samples.append(Vector2(rand.randf_range(-1.,1.),rand.randf_range(-1.,1.))*R.LIMIT)
	for id in R.LOTS:
		samples.append(R.road(id))
		samples.append(R.gate(id))
	var ref := []
	var start := Time.get_ticks_usec()
	for p in samples:
		ref.append(s.path.nearest(p,s.path.links))
	var elapsed := Time.get_ticks_usec()-start
	var batch := []
	start = Time.get_ticks_usec()
	for p in samples: batch.append(s.path.anchor(p))
	var now := Time.get_ticks_usec()-start
	check(ref==batch,"same projections and ties as complete street graph")
	for i in range(0,samples.size(),9):
		var p: Vector2 = samples[i]
		var visible: Array = s.path.nearby_links(p)
		for link in s.path.links:
			if Geometry2D.get_closest_point_to_segment(p,link[2],link[3]).distance_squared_to(p)<40000.:
				check(visible.has(link),"same inset street at "+str(p))
	print("Anchors ",samples.size()," over ",s.path.links.size()," segments brute/index us ",elapsed,"/",now)

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.memory_only = true
	g.online = true
	g.started = true
	g.configure_work(g.Job.VILLAGE,false)
	s = g.site
	await physics_frame
	for n in 8:
		g.tick(1./60.)
		await physics_frame
	road_lookup()
	addresses()
	s.new_ticket(31)
	D.stand(g,0,Vector3(-209.1,0,410.))
	s.path.update(s,0)
	check(s.path.step.x>=-210 and s.path.route.has(R.road(31)),"go around the garden wall "+str(s.path.route))
	s.new_ticket(-1)
	var river := guide(Vector2(51,64),Vector2(75,64))
	var bridge := false
	for q in river:
		if absf(q.y-86)<.01: bridge = true
	check(bridge,"bridge instead of river")
	var office := guide(Vector2(29.54,10.1),Vector2(29.54,-12.))
	check(office.size()>2,"warehouse counter")
	s.art.belt.locate_depot(R.ANNEX)
	check(guide(Vector2(29.54,10.1),Vector2(29.54,-12.)).size()==2,"old counter is gone")
	s.art.belt.locate_depot(R.OFFICE)
	var car = s.rigs[0]
	var old: Vector3 = car.position
	var a := Vector2(-29.,8)
	var b := Vector2(-29.,-3)
	car.position = Vector3(-29.,0.,2.5)
	s.path.last_start = Vector2.INF
	check(guide(a,b).size()>2,"walk around parked vehicle")
	car.position = old
	s.path.last_start = Vector2.INF
	check(guide(a,b).size()==2,"parking bay clear")
	rotated_flowerbed()
	s.path.route = PackedVector2Array([Vector2(1,1),Vector2(1,1.6),Vector2(1,3.3)])
	s.path.last_start = Vector2(1,1)
	s.path.destination = Vector2(1,3.3)
	guide(Vector2(1,1.55),Vector2(1,3.3))
	guide(Vector2(1,2.2),Vector2(1,3.3))
	check(s.path.step.y>3.,"never point back to a passed corner")
	if not failures: print("PASS ",46+R.M.NEW_TRADES.size()," walking and driving routes, kiosk, bridge, fence, flowerbed rotation and move, parking, rebase and layout resync")
	quit(int(failures>0))
