extends "res://tests/collection.gd"

func put_piece(kind:int,x:int,z:int,who:=0):
	g.decide(who,"home/set,0,%d,%d,%d,0,0,1,%d"%[kind,x,z,g.home.layout.rev])

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/tabletop_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.enabled = false
	g.online = true
	g.enter()
	g.started = true
	g.book.data.plot = {"v":1,"rev":0,"rows":[],"night":false,"wings":3}
	check(g.book.record(1,-1,3),"wages")
	g.configure_work(6,false)
	g.work_ui()
	var ui = g.planner
	var space = g.home.space
	check(L.small(72) and not L.small(105),"eligible props")
	for k in L.TOPS:
		for a in 24:
			var top := [1,k,-400,200,a,0,1,0]
			var watch := [2,72,-400,200,a,0,1,0]
			check(L.supported(watch,top),"clock fits "+str(k))
			watch[L.X] += 125
			check(not L.supported(watch,top),"outside")
			check(not L.supported([2,105,-400,200,a,0,1,0],top),"fire pit never on table")
	put_piece(5,-420,170)
	put_piece(71,-490,170,1)
	put_piece(79,-350,158)
	ui.open()
	ui.zoom = 6.5
	ui.center = Vector2(-4.2,1.7)
	ui.camera()
	await process_frame
	ui.category(8)
	ui.choose(1)
	ui.pointer = g.cam.unproject_position(Vector3(-4.2,1.115,1.7))
	ui.ghost()
	check(ui.available and ui.selection[L.X]==-420 and ui.selection[L.Z]==170,"tabletop cursor "+str(ui.selection))
	check(is_equal_approx(ui.preview.position.y,1.117),"preview height")
	ui.place()
	check(g.home.layout.rev==4,"place from editor "+str(ui.message.text))
	if g.home.layout.rev!=4:
		quit(1)
		return
	for uid in [2,3,4]:
		check(is_equal_approx(space.pieces[uid].position.y,1.117),"placed flush "+str(uid))
	var clock: Array = space.rows[4].duplicate()
	var paid: int = g.book.data.cash
	put_piece(99,-420,170)
	put_piece(79,-420,209)
	put_piece(105,-420,170)
	g.decide(0,"home/set,1,5,0,0,0,0,0,1")
	g.decide(0,"home/set,1,5,0,320,0,0,1,1")
	check(g.home.layout.rev==4 and paid==g.book.data.cash,"no overlap, overhang, store, spawn or debit")
	ui.select(space.rows[1])
	ui.turn(6)
	check(ui.carried.size()==3 and not space.pieces[2].visible,"pick whole desk")
	ui.clear_selection()
	check(space.pieces[2].visible and space.pieces[1].visible,"cancel")
	g.decide(1,"home/set,1,5,-100,-500,6,0,1,1")
	check(g.home.layout.rev==5 and space.rows[2][L.Z]==-430 and space.rows[2][L.ANGLE]==6,"rotate")
	check(space.rows[3][L.X]==-112 and space.rows[3][L.Z]==-570 and space.rows[3][L.REV]==5,"orbit")
	g.decide(0,"home/set,"+",".join(clock))
	check(g.home.layout.rev==5,"reject stale child")
	g.decide(1,"home/undo")
	check(g.home.layout.rev==6 and space.rows[2][L.X]==-490 and space.rows[4][L.ANGLE]==0,"undo group")
	g.decide(1,"home/set,1,5,-420,170,1,0,1,6")
	check(g.home.layout.rev==7 and L.contents(g.home.layout,space.rows[1]).size()==3,"15 degree rotation")
	g.decide(1,"home/undo")
	check(g.book.data.cash==paid and g.book.data.rows.size()==5,"group moves free")
	ui.close()
	put_piece(10,244,174)
	put_piece(100,244,174,1)
	put_piece(62,168,174)
	put_piece(61,318,174)
	check(g.home.layout.rows.size()==8,"dining set")
	if space.pieces.has(8):
		check(is_equal_approx(space.pieces[6].position.y,1.124) and is_equal_approx(space.pieces[7].position.y,1.097),"runner and table heights")
	var wallet = g.Wallet.new()
	wallet.path = g.book.path
	wallet.load_book()
	check(wallet.data.plot==g.home.layout and L.support(wallet.data.plot,wallet.data.plot.rows[1])[L.ID]==1,"load")
	if "--gallery" in OS.get_cmdline_user_args():
		hide_ui()
		g.calendar.restore(665.)
		g.calendar.light(g)
		g.cam.projection=Camera3D.PROJECTION_PERSPECTIVE
		g.cam.fov=40
		g.cam.position=Vector3(-3.32,2.67,4.33)
		g.cam.look_at(Vector3(-4.2,.97,1.7))
		g.home.animate()
		await capture("desk21")
		g.cam.position=Vector3(3.09,2.31,4.12)
		g.cam.look_at(Vector3(2.44,1.07,1.74))
		await capture("table21")
	g.decide(0,"home/set,4,72,150,650,0,0,1,"+str(space.rows[4][L.REV]))
	check(is_equal_approx(space.pieces[4].position.y,.085),"return to floor")
	g.sound.stop_all()
	g.online=false
	g.started=false
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS 8 supports, cursor, overhang, multi-prop rotation, remote conflicts, undo, reload" if not failed else "FAIL tabletop "+str(failed))
	quit(mini(1,failed))
