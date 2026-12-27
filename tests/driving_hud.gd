extends "res://tests/click.gd"
const Rig = preload("res://jobs/rig.gd")
const HUD = preload("res://village/driving_hud.gd")

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/driving_%d.json"%OS.get_process_id()
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(g.Job.VILLAGE,false)
	var s = g.site
	var car = s.rigs[0]
	g.players[0].position = car.to_global(Vector3(car.spec[0]*.5+.5,.08,0))
	await frames(2)
	g.act(0,"ride")
	check(g.seat[0],"enter town vehicle")
	s.goal = Vector3(116,0,28)
	await frames(5)
	check(g.road_hud.visible and s.path.route.size()>1,"speedometer and route")
	g.panel_hold = 1.
	await frames(3)
	check(g.drawer.visible and g.road_hud.get_global_rect().end.y<g.drawer.get_global_rect().position.y,"toolbar clears entire inset and gauge")
	check(g.road_hud.center.distance_to(g.site.map_point(car.position))<.02 or DisplayServer.get_name()=="headless","vehicle stays centred")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.tests/road20/toolbar20.png")
	g.panel_hold = 0.
	await frames(3)
	check(not g.drawer.visible and g.road_hud.position==Vector2(16,504),"restore bottom placement")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.tests/driving24.png")
	g.minimap.enlarged = true
	await frames(2)
	check(not g.road_hud.visible,"expanded map hides inset")
	g.minimap.enlarged = false
	g.cam.seated = false
	g.cam.free_look = true
	var mouse_motion := InputEventMouseMotion.new()
	mouse_motion.relative = Vector2(50,0)
	g.cam.control(mouse_motion)
	check(g.cam.movement(Vector2.UP,false).x>0.2,"walking view steers forward input")
	g.cam.free_look = false
	var path := PackedVector2Array([Vector2.ZERO,Vector2.RIGHT*2,Vector2(2,-36),Vector2(48,-36)])
	var right := HUD.next_turn(path,Vector2.ZERO,Vector2.UP)
	check(right[2]==1 and absf(right[1]-36)<.2,"next right before junction")
	path[3] = Vector2(-48,-36)
	check(HUD.next_turn(path,Vector2.ZERO,Vector2.UP)[2]==-1,"next left")
	check(HUD.next_turn(path,Vector2.ZERO,Vector2.DOWN)[2]==2,"wrong direction")
	g.configure_work(g.Job.TEST_YARD,false)
	await physics_frame
	var yard = g.site
	var dig = yard.rigs[Rig.DIGGER]
	var fork = yard.rigs[Rig.FORK]
	car = yard.rigs[Rig.MINI]
	var origin := Vector3(110,0,104)
	for rig in yard.rigs:
		print(rig.kind," ",rig.NAMES[rig.kind]," shapes ",rig.contacts.links.size())
	dig.transform = Transform3D(Basis.IDENTITY,origin)
	dig.height = .93
	dig.reach = 4.5
	dig.operating = true
	dig.magnetic = true
	dig.pilot = 0
	dig.update_gear()
	var pivot: Vector3 = dig.bucket.global_position
	car.transform = Transform3D(Basis.IDENTITY,Vector3(pivot.x+1.78,0,pivot.z))
	await physics_frame
	var parked: Vector3 = car.position
	g.motion[0] = Vector2.RIGHT
	for i in 27:
		await physics_frame
		dig.tick(DT)
	print("bucket pushed car ",car.position-parked)
	check(car.position.x>parked.x+.35,"swing moves car sideways")
	g.motion[0] = Vector2.ZERO
	parked = car.position
	for i in 6:
		await physics_frame
		dig.tick(DT)
	check(car.position.distance_to(parked)<.001,"no idle kick")
	fork.transform = Transform3D(Basis.IDENTITY,origin+Vector3.RIGHT*20)
	fork.pilot = 0
	fork.height = .52
	fork.update_gear()
	car.transform = Transform3D(Basis.IDENTITY,fork.position+Vector3.FORWARD*4.9)
	parked = car.position
	g.motion[0] = Vector2.UP
	for i in 36:
		await physics_frame
		fork.tick(DT)
	print("fork pushed car ",car.position-parked)
	check(car.position.z<parked.z-.21,"fork tip contact before chassis")
	car.position = fork.position+Vector3.FORWARD*5.4
	await physics_frame
	var check_hit := KinematicCollision3D.new()
	check(car.test_move(car.global_transform,Vector3.BACK*1.8,check_hit) and check_hit.get_collider()==fork.contacts.guard,"stationary forks block a second car")
	var normal := 0.
	var fast := 0.
	for i in 240:
		normal = g.drive_speed(normal,Vector2.UP,DT,1.)
		fast = g.drive_speed(fast,Vector2.UP,DT,1.,true)
	check(fast==normal*2 and fast==16,"truck 2x forward limit")
	car.position = origin+Vector3.RIGHT*60
	car.pilot = 0
	g.sprinting[0] = true
	for i in 240:
		car.steer(DT,Vector2.UP)
	check(is_equal_approx(car.speed,2*car.spec[2]),"rig boost")
	if errors==0:
		print("PASS HUD, left/right, U-turn, hydraulic shove, fork and boosted speed")
	g.queue_free()
	await process_frame
	quit(int(errors>0))
