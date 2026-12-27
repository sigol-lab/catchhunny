extends "res://tests/solo_cycle.gd"
## Enter every new trade through a real mouse event and move both players.
## F5 should never reach cloud authentication or carry money into a new room.
const Jobs = preload("res://jobs/manifest.gd")
func move(down: bool):
	var e := InputEventKey.new()
	e.keycode = KEY_W
	e.physical_keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func shot(id: String):
	if "--pictures" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.tests/road20/soloTrade20"+id+".png")

func run():
	set_meta("practice_job",41)
	change_scene_to_file("res://yard.tscn")
	await wait_frames(18)
	var n := 0
	for id in Jobs.NEW_TRADES:
		var old = current_scene
		tap(KEY_F5)
		await wait_frames(2)
		var button: Button
		for item in old.solo.chooser.get_children():
			if item is Button and item.text.contains("새 직업"): button = item
		check(button and button.is_visible_in_tree() and not old.hand_available(),"chooser")
		if failures: break
		if not n:
			await shot("home")
			for key in [KEY_ESCAPE,KEY_F5]:
				press(button)
				await wait_frames(2)
				check(old.solo.trades.is_visible_in_tree() and not old.hand_available(),"preview")
				tap(key)
				check(not old.solo.trades.is_visible_in_tree() and old==current_scene,"back")
				if key==KEY_F5:
					check(not old.solo.chooser.visible,"close")
					tap(KEY_F5)
				check(button.is_visible_in_tree(),"shortcut restored")
				await wait_frames(2)
		press(button)
		await wait_frames(3)
		check(old.solo.trades and old.solo.trades.is_visible_in_tree() and not button.is_visible_in_tree(),"trade list")
		if failures: break
		if not n: await shot("")
		var choice: Button
		var rects: Array[Rect2] = []
		for b in old.solo.trades.get_children():
			if not b.has_meta("practice_trade"): continue
			var bounds: Rect2 = b.get_global_rect()
			check(old.solo.chooser.get_global_rect().encloses(bounds) and b.get_minimum_size().x<=226.,"fits card")
			for prev in rects: check(not prev.intersects(bounds),"choice collision")
			rects.append(bounds)
			if b.get_meta("practice_trade")==id: choice = b
		check(rects.size()==15 and choice and choice.text.contains(Jobs.TITLE[id]) and choice.text.contains(str(Jobs.REWARD[id])),"all trades")
		if failures: break
		old.book.data.cash = id
		press(choice)
		await wait_frames(19)
		var g = current_scene
		check(not is_instance_valid(old) and g and g.solo and g.job==id and g.site and g.site.order_id==id,"direct "+str(id))
		if failures: break
		check(g.my==0 and not g.seat.has(true) and not g.solo.chooser.visible and g.solo.assist and g.solo.follow,"new crew")
		check(not g.cloud and not g.link.active and not g.book.cloud and not g.album.remote and not g.album.enabled,"no connection")
		check(g.book.memory_only and g.book.data.cash==100000 and g.book.data.rows.is_empty(),"fresh purse")
		if not n: await shot("visit")
		var shortcut := InputEventKey.new()
		shortcut.keycode = KEY_F1
		shortcut.shift_pressed = true
		shortcut.pressed = true
		root.push_input(shortcut,true)
		await wait_frames(4)
		check(g.guide.visible and g.guide.mode==1 and g.guide.text.contains(Jobs.TITLE[id]) and g.guide.text.contains(Jobs.NOTE[id-Jobs.FIRST]),"site guide "+str(id))
		check(g.guide.get_line_count()<=3 and g.guide.size.y<100.,"three lines "+str(id))
		if id in [50,56]: await shot("info"+str(id))
		for p in 2:
			if p: tap(KEY_F2)
			var origin: Vector3 = g.players[p].position
			move(true)
			await wait_frames(19)
			move(false)
			await wait_frames(3)
			var at: Vector3 = g.players[p].position
			var dist := Vector2(at.x-origin.x,at.z-origin.z).length()
			check(g.my==p and dist>.19 and dist<4. and absf(at.y-origin.y)<1.5,"walk %d %d %s -> %s"%[id,p,origin,at])
		check(not g.hint.visible and not g.prompt().contains("상대의 신호"),"solo cannot lose server")
		for m in [2,0]:
			root.push_input(shortcut,true)
			await wait_frames(3)
			check(g.guide.mode==m and g.guide.visible==(m!=0),"guide cycle")
			if m==2:
				check("FPS" in g.guide.text and not "최근 수신" in g.guide.text,"offline diagnostics")
		print("Entered ",id," ",g.site.main_title," positions ",g.players[0].position," ",g.players[1].position)
		n += 1
		if failures: break
	if current_scene: current_scene.sound.stop_all()
	await wait_frames(5)
	if not failures: print("PASS ",n," fresh F5 practice trades, F2, movement, input isolation and offline only")
	quit(int(failures>0))
