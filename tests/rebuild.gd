extends "res://tests/click.gd"

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/rebuild_%d.json"%OS.get_process_id()
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(g.Job.VILLAGE,false)
	await frames(4)
	var shortcut := InputEventKey.new()
	shortcut.keycode = KEY_F1
	shortcut.shift_pressed = true
	shortcut.pressed = true
	for mode in [1,2,0]:
		root.push_input(shortcut,true)
		await frames(1)
		check(g.guide.mode==mode and g.guide.visible==(mode!=0),"optional guide cycle")
		if mode==2: check("FPS" in g.guide.text,"live metrics")
	var belt = g.site.art.belt
	check(belt.upgrades.size()==9 and not belt.upgrades[0].visible,"start with no upgrades")
	for id in [5,30,31,23,45]:
		g.book.data.rows.push_front(["d",0,g.Wallet.JOBS[id],100,100])
	belt.rebuild_view(1.)
	check(belt.upgrades[2].visible and belt.upgrades[3].visible and not belt.upgrades[4].visible and belt.upgrades[6].visible,"three project visuals")
	key(KEY_I)
	await frames(2)
	click(g.ledger.global_position+Vector2(566,37))
	await frames(2)
	check(g.project_view.is_visible_in_tree() and g.project_view.get_child(0).text.contains("완공"),"ledger project view")
	key(KEY_ESCAPE)
	g.configure_work(g.Job.HOME,false)
	await frames(3)
	g.planner.open()
	g.planner.choose(0)
	g.planner.dye(5)
	g.planner.turn(1)
	var chord := InputEventKey.new()
	chord.keycode = KEY_D
	chord.ctrl_pressed = true
	chord.pressed = true
	root.push_input(chord,true)
	key(KEY_RIGHT)
	check(g.planner.selection[5]==5 and g.planner.selection[4]==1 and is_equal_approx(g.planner.fine.x,.05),"clone tint, rotation and adjustment")
	g.planner.close()
	if errors==0: print("PASS depot stages, ledger input, blueprint and fine placement")
	g.queue_free()
	await process_frame
	quit(int(errors>0))
