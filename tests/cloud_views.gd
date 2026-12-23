extends "res://tests/showcase.gd"
## Quick visual review of actual menus and vehicles. Used without real accounts.
func start():
	g.args.append("--test-accounts")
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/view_%d.json"%OS.get_process_id()
	g.album.folder = "res://.tests/pump_album"
	g.album.enabled = false
	g.cloud = preload("res://net/cloud.gd").new()
	g.add_child(g.cloud)
	g.cloud.setup(g)
	g.account.setup(g,g.cloud)
	await shot_image("login_test")
	g.account.swap()
	await shot_image("signup")
	g.account.box.hide()
	g.online = true
	g.started = true
	g.enter()
	g.configure_work(41,false)
	g.book.record(0,-1,3)
	g.sync_book()
	place(0.4,5.5)
	await run_frames(4)
	await shot_image("walk")
	g.toggle_map()
	await run_frames(3)
	await shot_image("island")
	g.toggle_map()
	r = g.site.rigs[2]
	r.transform = Transform3D(Basis.IDENTITY,Vector3(-32.62,0,-37.67))
	r.target_pose = r.transform
	r.controls_cab.fuel = 19.33
	r.force_update_transform()
	place(-30.29,-37.62,1.24)
	g.cam.center()
	g.cam.yaw = 0.5
	g.cam.fresh = true
	await run_frames(6)
	await shot_image("bay")
	g.cam.fov = 47
	g.cam.position = r.position+Vector3(8.91,5.11,-12.8)
	g.cam.look_at(r.position+Vector3(-2.0,2.2,0))
	await shot_image("station")
	check(g.dashboard.begin(),"hold")
	for i in 29:
		g.dashboard.advance(1.0/60)
	g.dashboard.end()
	await shot_image("pump")
	g.dashboard.select("refill")
	await shot_image("paid")
	g.dashboard.close()
	g.toggle_book()
	await shot_image("wallet")
	g.toggle_book()
	for kind in [4,3]:
		g.site.bring_out(0,kind)
		r = g.site.rigs[8]
		r.transform = Transform3D(Basis.IDENTITY,Vector3(-20,0,33))
		r.force_update_transform()
		r.target_pose = r.transform
		r.pilot = 0
		g.players[1].position = Vector3(-17.5,0.06,31.4)
		g.site.reseat()
		g.cam.fresh = true
		g.decide(0,"strap")
		await run_frames(12)
		await shot_image("work"+str(kind))
		g.cam.fov = 41
		g.cam.position = r.position+Vector3(10.5,3.12,-3.63)
		g.cam.look_at(r.position+Vector3(0,1.62,-1.39))
		await shot_image("side"+str(kind))
		r.pilot = -1
		g.site.reseat()
		g.cam.fov = 53
	print("PASS rendered screens" if not errors else "FAIL render")
	g.started = false
	g.online = false
	quit(mini(1,errors))

func run_frames(n: int):
	for i in n:
		await physics_frame
		g.tick(1.0/60)
		g._process(1.0/60)

func shot_image(which: String):
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tests/view20_"+which+".png")
