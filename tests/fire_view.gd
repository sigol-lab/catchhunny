extends "res://tests/showcase.gd"
## Use the actual fire engines, water trajectories and synchronized sweep.
## With a renderer, also sample the same brazier at day, dusk and night.
const Firelight = preload("res://jobs/firelight.gd")
const Peer = preload("res://net/session.gd")
var guest: Peer

func mirror(rejoin:=false):
	if rejoin or not guest:
		if guest:
			guest.get_parent().queue_free()
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.size = Vector2i(768,432)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		root.add_child(viewport)
		guest = Peer.new()
		guest.my = 1
		viewport.add_child(guest)
		guest.create_game(false)
		guest.setup_work()
		guest.configure_work(0,true)
		var camera := Camera3D.new()
		guest.add_child(camera)
		camera.global_transform = g.cam.global_transform
		camera.fov = g.cam.fov
		camera.make_current()
	var state := g.encode_state()
	check(state.size()<=1076,"fits live packet")
	guest.receive_state(state)
	guest.calendar.restore(g.calendar.seconds)
	guest.view.render(guest,1./60)
	guest.animate(1./60)
	check(guest.job==g.job and guest.site.hit_by==g.site.hit_by,"guest hose targets")
	var remote: Firelight = guest.site.ashes[6]
	check(absf(remote.fuel-g.site.ashes[6].fuel)<.002,"matching flame height")
	check(guest.site.ashes[0].fuel==1.,"no cross-dousing")
	for rig in guest.site.rigs:
		check(rig.tool.spray.visible==not rejoin,"guest water "+str(rig.machine_id))
	if rejoin:
		check(not remote.visible and remote.vapour==0.,"cold join has no fake steam")
	else:
		check(remote.visible and remote.vapour>.47,"live steam")

func run_frames(count: int):
	for n in count:
		await physics_frame
		g.tick(1./60)
		g.animate(1./60)

func capture(which: String):
	if DisplayServer.get_name()=="headless":
		return
	for i in 2:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://.tests/fire21_"+which+".png")==OK,"capture "+which)
	if which in ["contact","cold"]:
		var copy := guest.get_viewport().get_texture().get_image()
		check(copy and copy.save_png("res://.tests/fire21_peer_"+which+".png")==OK,"2P image "+which)

func daylight(t: float):
	g.calendar.restore(t)
	g.calendar.light(g)
	if g.job==g.Job.VILLAGE:
		g.site.avenue.spin_now(.33)
		g.site.avenue.spin_now(.033)

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.book.path = "res://.tests/fire_%s.json"%OS.get_process_id()
	g.album.enabled = false
	g.online = true
	g.started = true
	g.enter()
	caption = g.panel(24,26,480,53)
	line = g.label_at(caption,"",19,12,20,"275b55")
	caption.hide()
	g.cam.current = true
	scene(41)
	var point: Vector3
	var found := 0
	var natural := false
	for n in g.site.land.get_children():
		if n is Firelight:
			found += 1
			if n.position.distance_to(Vector3(102,0,-1178))<32.:
				natural = true
			if n.position.distance_to(Vector3(34,.29,-119))<1.:
				point = n.position
	check(found>=3 and natural and point.length()>30.,"town and outdoor fires")
	place(point.x-.11,point.z-1.10,2.58)
	await run_frames(3)
	g.cam.fov = 43
	view(point+Vector3(0,.658,-.28),Vector3(-1.63,.897,3.23))
	daylight(860.)
	await capture("camp")
	daylight(2033.)
	var warm := false
	for light in g.site.avenue.lamps:
		if light.visible and light.position.distance_to(point)<.72 and light.light_energy>.5 and light.omni_range<5.:
			warm = true
	check(warm,"at night a pooled light warms the firepit")
	check(g.sound.nearby_fire(g).x>.85,"audible campfire")
	await capture("night")
	g.book.data.plot = {"v":1,"rev":0,"rows":[[1,44,-716,-765,0,0,1,0]],"night":true,"wings":0}
	scene(6)
	await run_frames(3)
	var wood: Node3D = g.home.space.pieces[1]
	check(wood.get_node("Embers") is Firelight,"firebox")
	g.cam.fov=43.
	view(wood.global_position+Vector3.UP*.914,Vector3(.904,.514,3.004))
	daylight(2091.)
	await capture("stove")
	scene(42)
	await run_frames(2)
	if g.site and g.site.get("fire") is Firelight:
		check(g.site.fire.fuel==1.,"practice")
		g.site.water = .615
		g.site.refresh()
		check(is_equal_approx(g.site.fire.fuel,.385),"practice cools")
	else:
		check(false,"machine workshop")
	shot("pump")
	caption.hide()
	var s = g.site
	var flame = s.ashes[6]
	var cells := 35 if g.light_order else 63
	check(s.ashes.size()==cells and s.steam_jets.size()==cells and flame is Firelight,"site count")
	await run_frames(3)
	daylight(530.)
	g.cam.fov = 48.
	view(s.hotspot(6)+Vector3.UP*1.46,Vector3(2.8,1.89,5.67))
	await capture("blaze")
	frame_camera("pump",.1)
	await capture("twins")
	g.acting[0] = true
	await run_frames(41)
	check(is_equal_approx(flame.fuel,1.) and flame.vapour>.9 and s.spray_time[6]==0,"wet but one hose cannot cool a pair")
	g.acting[1] = true
	await run_frames(135)
	check(flame.fuel>.5 and flame.fuel<.7 and flame.vapour>.9 and s.hit_by==[6,6],"two jets reduce fuel")
	view(s.hotspot(6)+Vector3.UP*1.45,Vector3(3.52,2.23,6.24))
	mirror()
	check(g.sound.nearby_fire(g).y>.2,"steam distance")
	await capture("contact")
	frame_camera("pump",.67)
	await capture("water")
	await run_frames(211)
	check(flame.fuel==0 and not flame.embers.visible and not flame.patch.visible and flame.vapour>.5,"white steam survives dousing")
	view(s.hotspot(6)+Vector3.UP*1.57,Vector3(2.4,2.79,5.8))
	await capture("steam")
	g.acting=[false,false]
	await run_frames(104)
	check(not flame.visible and flame.vapour==0. and s.ashes[0].fuel==1.,"dry and local")
	check(g.sound.nearby_fire(g).y<.001,"quiet steam")
	mirror(true)
	await capture("cold")
	guest.get_parent().queue_free()
	await process_frame
	g.sound.stop_all()
	OS.delay_msec(90)
	g.started = false
	g.online = false
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS campsite, fireplace, practice, two pump trucks, water, steam, guest sync and cold restart" if not errors else "FAIL firelight")
	quit(mini(1,errors))
