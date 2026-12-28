extends "res://tests/road.gd"
## Use --fixed-fps 60 --script res://tests/doorway.gd -- --tour --inspect-art
## Add --cycles=12 or --night for the GPU benchmark. No account or local save.
var gpu := DisplayServer.get_name()!="headless"
var cycles := 3
var sun_mode := 1
var world: RID
var previous := 0
var last_draw := 0

func draw_start():
	last_draw = Time.get_ticks_usec()

func frame(job:=-1) -> int:
	await physics_frame
	if job>=0:
		g.shifts.agree(g,job)
		check(g.job==job,"accepted crossing")
	g._physics_process(DT)
	g._process(DT)
	if gpu: await RenderingServer.frame_post_draw
	var now := Time.get_ticks_usec()
	var elapsed := now-previous
	previous = now
	return elapsed

func block(label: String,job: int,count: int):
	var first := await frame(job)
	var draw := previous-last_draw if gpu else 0
	var extra := 0
	var samples := PackedInt64Array()
	for i in count:
		var usec := await frame()
		if i<12: extra = maxi(extra,usec)
		else: samples.append(usec)
	if not gpu: return
	samples.sort()
	var n := samples.size()
	print("Door ",JSON.stringify({"stage":label,"frame_us":first,"draw_us":draw,"next12_us":extra,
		"median_us":samples[n/2],"p95_us":samples[n*95/100],"max_us":samples[-1],
		"calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"nodes":get_node_count()}))

func body_state(node: Node,active: bool):
	for body in node.find_children("*","PhysicsBody3D",true,false):
		var space := PhysicsServer3D.body_get_space(body.get_rid())
		check(space==world if active else not space.is_valid(),"venue physics "+str(body.name))

func start():
	var opts := OS.get_cmdline_user_args()
	if not "--tour" in opts or not "--inspect-art" in opts:
		print("FAIL --tour and --inspect-art required")
		quit(1)
		return
	for opt in opts:
		if opt.begins_with("--cycles="): cycles = clampi(opt.trim_prefix("--cycles=").to_int(),2,40)
		if opt.begins_with("--grade="): sun_mode = clampi(opt.trim_prefix("--grade=").to_int(),0,2)
		if opt.begins_with("--frame-size=") and gpu:
			var parts := opt.trim_prefix("--frame-size=").split("x")
			root.size = Vector2i(int(parts[0]),int(parts[1]))
	set_meta("practice_job",41)
	if gpu: RenderingServer.frame_pre_draw.connect(draw_start)
	var startup := Time.get_ticks_usec()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.solo.follow = false
	g.solo.assist = false
	check(g.job==g.Job.VILLAGE and not g.cloud and g.book.memory_only and not g.link.active,"disconnected practice")
	var shell = g.home.standby
	check(not g.home.space and is_instance_valid(shell) and not shell.visible,"private shell before first visit")
	if errors:
		quit(1)
		return
	check(shell.base.collision_layer==0 and not shell.can_process(),"no hidden floor")
	g.life.preferences.apply([sun_mode,sun_mode,sun_mode,sun_mode,0])
	if "--night" in opts: g.calendar.restore(2000.)
	place(0,Vector2(-10.88,1.15))
	place(1,Vector2(-8.88,1.15))
	g.cam.start_view()
	world = g.get_world_3d().space
	previous = startup
	await block("street",-1,120 if gpu else 20)
	var street = g.street()
	check(not g.cam.has_node("InitialSurfaces") and not g.cam.has_node("StreetSurfaces"),"temporary worlds released")
	if gpu: check(root.get_texture().get_image().get_size()==root.size,"viewport pixel size")
	body_state(shell,false)
	var venues := [g.life.outings,g.life.workshop,g.life.roadtrip,g.life.voyage]
	var ids := {}
	for feature in venues: ids[feature.code] = feature.area.get_instance_id()
	var cash: int = g.book.data.cash
	var total: int = g.book.data.rows.size()
	var row_count: int = g.village.index.fixed.size()
	for turn in cycles:
		previous = Time.get_ticks_usec()
		await block("enter"+str(turn+1),g.Job.HOME,55 if gpu else 16)
		check(g.visit.resting_town==street and not g.street() and not street.visible,"same hidden street")
		check(g.home.space==shell and not g.home.standby and shell.visible and shell.can_process(),"shell promoted once")
		check(shell.base.collision_layer==1 and g.life.annex.model.live,"active house")
		check(g.life.resting_id==street.get_instance_id() and not g.life.stage_id,"only parked stage")
		for feature in venues:
			var node = g.life.resting_areas.get(feature.code)
			check(feature.area==null and is_instance_valid(node) and node.get_instance_id()==ids[feature.code],"parked "+feature.code)
			if is_instance_valid(node): body_state(node,false)
		check(g.day_sun.directional_shadow_mode==(DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if sun_mode==2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS),"yard shadow range")
		previous = Time.get_ticks_usec()
		await block("return"+str(turn+1),g.Job.VILLAGE,55 if gpu else 16)
		check(g.street()==street and street.visible and not shell.visible and not shell.base.collision_layer,"active street")
		check(g.life.resting_areas.is_empty() and not g.life.resting_id,"no second cache")
		for feature in venues:
			var node = feature.area
			check(is_instance_valid(node) and node.get_instance_id()==ids[feature.code],"restored "+feature.code)
			if is_instance_valid(node): body_state(node,true)
		check(g.village.index.fixed.size()==row_count and g.book.data.rows.size()==total and g.book.data.cash==cash,"one set of reservations, unchanged accounts")
		if errors: break
	if not errors:
		# A changed property must never pick up stale shops or colliders.
		await frame(g.Job.HOME)
		await frame()
		g.village.layout.rev += 1
		await frame(g.Job.VILLAGE)
		await frame()
		for tick in 6: await frame()
		check(not is_instance_valid(street) and g.life.resting_areas.is_empty(),"discard old street and venues")
		var mist = g.footprints.mist
		for source in mist.clouds.values():
			check(is_instance_valid(source) and source.get_parent()==g.street().scenery,"current street air effects")
		for feature in venues:
			check(is_instance_valid(feature.area) and feature.area.get_instance_id()!=ids[feature.code],"new "+feature.code)
	if gpu: RenderingServer.frame_pre_draw.disconnect(draw_start)
	await end("private house, isolated physics, %d round trips, venue reuse and invalidation"%cycles)
