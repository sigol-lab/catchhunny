extends "res://tests/two_jobs.gd"
## Keep the two normal small-wash triggers down at 60Hz. In a second,
## isolated scene feed animated fire/cooling progress into the actual
## brigade renderer. This does not pretend to complete 30 minutes of jobs.
var changes := [0,0]
var max_mem := 0
var warm := 0
var nodes := 0
var orphans := 0
var samples := PackedInt64Array()
var wraps := 0
var full := "--long" in OS.get_cmdline_user_args()
var steps := 108000 if full else (7200 if "--timing" in OS.get_cmdline_user_args() else 900)
var spent := 0

func mark(index: int):
	changes[index] += 1

func prepare():
	view.own_world_3d = true
	root.add_child(view)
	root.add_child(g)
	view.add_child(peer)
	for node in [g,peer]:
		node.create_game(false)
		node.setup_work()
		node.online = true
		node.started = true
		node.book.memory_only = true
		node.configure_work(g.Job.WASH if node==g else 48,false)
	g.truck.transform = Transform3D(Basis.IDENTITY,g.PAD)
	g.truck.force_update_transform()
	for idx in 2:
		g.players[idx].position = g.PAD+Vector3(-4.12,.053,1.28 if idx else -.93)
		g.players[idx].rotation.y = PI/2.
		g.players[idx].force_update_transform()
		g.jets[idx].visibility_changed.connect(mark.bind(idx))
	for i in range(0,g.spots.size(),2): g.spots[i].value = 1.
	g.acting = [true,true]
	await physics_frame
	var cells := 35 if peer.light_order else 63
	check(peer.site.ashes.size()==cells and peer.site.steam_jets.size()==cells and peer.site.spray_time.size()==2*cells,"all fires and vents")
	check(g.job==g.Job.WASH and g.foam_mode==[true,false],"both tools")

func inspect(tick: int):
	var mem := OS.get_static_memory_usage()
	if tick==300:
		warm = mem
		nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if tick>=300:
		max_mem = maxi(max_mem,mem)
		check(mem<warm*1.10 and int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))==nodes,"stable memory and nodes")
		check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))<=orphans,"no detached objects")
	check(g.live_frame().size()<=1076 and peer.live_frame().size()<=1076,"packet sizes")
	for i in 2:
		var jet = g.jets[i]
		var muzzle: Vector3 = g.sprayers[i].transform*Vector3(0,.10,.70)
		check(jet.position.distance_to(muzzle)<.002 and jet.end_point.is_finite(),"muzzle and contact "+str(i))
		check(jet.custom_aabb.has_point(jet.arc_point(.5)-muzzle),"bounded arc")
		check(jet.flow.get_shader_parameter("foam")==1.-i,"both materials")
		check(jet.flow.get_shader_parameter("clock")>=0 and jet.flow.get_shader_parameter("clock")<600.01,"shader clock")
	if tick%18000==0: print("seconds ",tick/60," mem ",mem," nodes ",nodes," detached ",orphans," visibility ",changes," elapsed ",(Time.get_ticks_msec()-spent)/1000.)

func fire_tick(tick: int):
	var site = peer.site
	var cells: int = site.ashes.size()
	var stage := (tick/150)%cells
	var progress := mini(tick%150,120)/120.
	var previous := posmod(stage-1,cells)
	peer.elapsed = tick*DT
	site.spray_time[previous] = 0.
	site.spray_time[previous+cells] = 0.
	site.spray_time[stage] = progress
	site.spray_time[stage+cells] = progress
	site.hit_by[0] = stage if progress<1 else -1
	site.hit_by[1] = stage+cells if progress<1 else -1
	site.refresh()
	if tick%30==0:
		check(absf(site.ashes[stage].fuel-(1.-progress))<.001 and site.ashes[previous].fuel>.999,"flame reset")
		check(site.rotors[stage].visible==(progress<1) and site.rotors[previous].visible,"rotor restore")
		if progress<1: check(site.steam_jets[stage].visible and site.ashes[stage].vapour>.98,"wet targets")

func run():
	await prepare()
	spent = Time.get_ticks_msec()
	var clock := 0.
	for i in steps:
		await physics_frame
		var start := Time.get_ticks_usec()
		g.tick(DT)
		g.animate(DT)
		fire_tick(i)
		if i>240: samples.append(Time.get_ticks_usec()-start)
		var now: float = g.jets[0].flow.get_shader_parameter("clock")
		if now<clock: wraps += 1
		clock = now
		check(g.jets[0].visible and g.jets[1].visible,"continuous foam and water "+str(i))
		if (i+1)%60==0: inspect(i+1)
		if errors>0: break
	g.acting.fill(false)
	g.animate(DT)
	check(not g.jets[0].visible and not g.jets[1].visible,"triggers up")
	check(changes==[2,2],"continuous triggers only show once and hide once")
	if full: check(wraps>=2,"long clock")
	if not samples.is_empty():
		samples.sort()
		var n := samples.size()
		print("ticks us ",samples[n/2],"/",samples[n*95/100],"/",samples[n*99/100]," memory ",warm," peak ",max_mem," clock wraps ",wraps," changes ",changes)
	for node in [g,peer]: node.online = false
	if not errors: print("PASS ",steps," ticks, two simultaneous streams, ",peer.site.ashes.size()," fires and vents with synthetic cooling, trigger release")
	quit(int(errors>0))
