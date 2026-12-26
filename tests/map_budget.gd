extends SceneTree
## GPU only. Run this same script against each checkout using --fixed-fps 60
## --disable-vsync --resolution 1920x1080. Time.get_ticks_usec is wall time,
## not simulation time. Same pilot, camera, time step and view on each run.
const Game = preload("res://yard.gd")
const Coast = preload("res://village/coast.gd")
const DT := 1./60.
const WARM := 90
const COUNT := 420
var g := Game.new()
var r
var country
var errors := 0
var route := PackedVector2Array()
var index := 1
var mileage := 0.
var output := []
var expanded := false

func _initialize():
	call_deferred("start")

func start():
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if DisplayServer.get_name()=="headless":
		printerr("A real rendering device is required")
		quit(1)
		return
	var tick := Time.get_ticks_usec()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.book.path = "res://.tests/budget_%d.json"%OS.get_process_id()
	g.album.enabled = false
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(41,false)
	g.hud.hide()
	g.room_ui.hide()
	g.minimap.hide()
	g.cam.current = true
	g.cam.fov = 58
	expanded = Coast.EXTENT.x>2000.
	if expanded:
		country = load("res://village/backroads.gd")
	r = g.site.rigs[2]
	await RenderingServer.frame_post_draw
	var cold := (Time.get_ticks_usec()-tick)/1000.
	var scene: Node3D = g.site.scenery
	var info := {"adapter":RenderingServer.get_video_adapter_name(),"resolution":str(root.size),"bounds":str(Coast.EXTENT*2),"first_view_ms":cold,"instances":scene.find_children("*","MultiMeshInstance3D",true,false).size(),"colliders":scene.find_children("*","CollisionShape3D",true,false).size(),"nodes":get_node_count(),"static_mib":OS.get_static_memory_usage()/1048576.,"gpu_mib":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.,"frames":COUNT}
	print("PROFILE ",JSON.stringify(info))
	await sample("square")
	await sample("city")
	await sample("coast")
	if expanded:
		await sample("bridge")
		await sample("forest")
		await sample("ridge")
	await sample("rinse")
	g.sound.stop_all()
	g.started = false
	g.online = false
	# At hundreds of frames per second, two fixed steps do not give the
	# dummy audio mixer enough real time to release the looping WAVs.
	# All timings above are final. Match the normal close_game grace period.
	OS.delay_msec(160)
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS rendered map budget" if not errors else "FAIL rendering test")
	quit(mini(1,errors))

func place(point: Vector2,yaw: float):
	r.transform = country.ground_pose(point,yaw) if expanded else Transform3D(Basis(Vector3.UP,yaw),Vector3(point.x,0,point.y))
	r.target_pose = r.transform
	r.force_update_transform()
	r.pilot = 0
	r.rider = 1
	r.speed = 0.
	r.wheel_input = 0.
	r.controls_cab.fuel = 100.
	g.site.reseat()
	g.cam.fresh = true
	g.cam.seated = false
	g.cam.follow(g,1.0)

func prepare(zone: String):
	mileage = 0.
	index = 1
	route.clear()
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	match zone:
		"city":
			place(Vector2(100,-102),PI)
		"coast","forest":
			var key := Vector2(-614,-615) if zone=="coast" else Vector2(-975,-1208)
			route = Coast.roads[0] if zone=="coast" else country.roads[0]
			index = route.find(key)+1
			var d := route[index]-key
			place(key,atan2(-d.x,-d.y))
		"bridge":
			place(Vector2(-614,-684),0.)
		"ridge":
			place(Vector2(-337,-1110),PI*.5)
		"rinse":
			g.configure_work(4,false)
			g.truck.transform = Transform3D(Basis.IDENTITY,g.PAD)
			g.truck.force_update_transform()
			for p in 2:
				g.players[p].position = g.PAD+Vector3(-4.12,.053,-.93 if p==0 else 1.28)
				g.players[p].rotation.y = PI*.5
				g.players[p].force_update_transform()
			g.acting = [true,true]

func advance(zone: String,fraction: float):
	if zone=="rinse":
		# Hold both tools at the same outlets throughout the close-up.
		g.aiming = [1,3]
		g.spots[1].value = .69
		g.spots[3].value = 2.24
		g.animate(DT)
		var aim: Vector3 = g.PAD+Vector3(-2.43,1.14,.24)
		g.cam.position = aim+Vector3(-3.22,2.56,5.84)
		g.cam.look_at(aim)
		return
	var before: Vector3 = r.position
	if zone in ["city","bridge"]:
		g.motion[0] = Vector2(0.,-.812)
	elif not route.is_empty():
		var pos := Vector2(r.position.x,r.position.z)
		if pos.distance_to(route[index])<3.55:
			index += 1
		var d := route[index]-pos
		var steer := wrapf(atan2(-d.x,-d.y)-r.rotation.y,-PI,PI)
		g.motion[0] = Vector2(clampf(-steer*2.75,-1.,1.),-clampf((9.-r.speed)*.54+.437,0.,1.)).limit_length()
	g.tick(DT)
	g.animate(DT)
	mileage += before.distance_to(r.position)
	if zone=="square":
		var center := Vector3(.0,1.22,4.15)
		g.cam.position = center+Vector3(2.38,3.96,7.1).rotated(Vector3.UP,fraction*1.38-.6)
		g.cam.look_at(center)
	elif zone=="ridge":
		var target := Vector3(-487,17.,-1121)
		g.cam.position = target+Vector3(12.,39.,77.).rotated(Vector3.UP,1.84+fraction*.51)
		g.cam.look_at(target)
	else:
		g.cam.follow(g,DT)

func sample(zone: String):
	prepare(zone)
	var times := PackedFloat64Array()
	var draws := 0.0
	var primitives := 0.0
	var missed := 0
	var prev := 0
	var sum_ms := 0.
	for i in COUNT+WARM:
		await physics_frame
		advance(zone,clampf((i-WARM)/float(COUNT-1),0.,1.))
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i>=WARM:
			var ms := (now-prev)*.001
			times.append(ms)
			sum_ms += ms
			missed += int(ms>1000./60.)
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		prev = now
	times.sort()
	if zone in ["city","coast","bridge","forest"] and mileage<45:
		errors += 1
		print("FAIL short drive ",zone," ",mileage," ",r.position)
	var result := {"zone":zone,"mean_ms":sum_ms/COUNT,"fps":COUNT*1000./sum_ms,"median":times[COUNT/2],"p95":times[roundi(COUNT*.95)],"p99":times[roundi(COUNT*.99)],"over16":missed,"draw_calls":draws/COUNT,"primitives":roundi(primitives/COUNT),"metres":mileage}
	print("RESULT ",JSON.stringify(result))
