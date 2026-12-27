extends "res://tests/click.gd"
## Exercise the same GUI path as physical keys. With --gallery, also check
## that F12 captures a rendered frame with the overlay removed.

func shot(name: String):
	if "--gallery" not in OS.get_cmdline_user_args():
		return
	for i in 3:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://.tests/"+name+".png")==OK,"image "+name)

func physical(k: Key,down: bool):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func start():
	# Simulated player has no account. Save the render to an isolated QA directory.
	g.args.append("--tour")
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/keys_%d.json"%OS.get_process_id()
	g.album.folder = "res://.tests/keys_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.enabled = false
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(g.Job.VILLAGE,false)
	var b = g.binds
	await frames(4)
	var defaults: Dictionary = b.bound.duplicate()
	check(b.label("ride")=="F" and b.label("use")=="E" and b.label("photo")=="F12" and b.label("album")=="P","defaults")
	check(g.album.button_capture.text=="촬영  F12" and g.album.button_album.text=="앨범  P" and g.life.journal.fallback.text=="수첩  N","drawer")
	check(b.describe("E 꾹  Q  F+W  W·S  J  P  1P  FPS  Space")=="F 꾹  Q  좌클릭+W  W·S  P  F12  1P  FPS  Space","tokens")
	for name in b.DEFAULT:
		check(b.allowed(b.DEFAULT[name]) and b.TITLES.has(name) and name in b.buttons,"assignable "+name)
	g.panel_hold = 4.
	await frames(3)
	var buttons := [g.album.button_capture,g.album.button_album,g.life.journal.fallback,b.shortcut]
	for j in buttons.size():
		var rect: Rect2 = buttons[j].get_global_rect()
		check(g.album.panel_buttons.get_global_rect().encloses(rect),"button inside strip "+str(j))
		if j: check(not rect.intersects(buttons[j-1].get_global_rect()),"distinct shortcuts "+str(j))
	await shot("drawer21")
	click(g.life.journal.fallback.get_global_rect().get_center())
	check(g.life.journal.visible,"click journal")
	key(KEY_N)
	check(not g.life.journal.visible,"close journal")
	g.panel_hold = 4.
	await frames(2)
	click(b.shortcut.get_global_rect().get_center())
	await frames(3)
	check(b.visible() and not g.hand_available(),"settings modal")
	await shot("controls21")
	click(b.buttons.photo.get_global_rect().get_center())
	key(KEY_P)
	await frames(2)
	check(b.draft.photo==KEY_P and b.draft.album==KEY_F12 and b.bound.photo==KEY_F12 and not g.album.screen.visible,"swap without firing")
	click(b.buttons.use.get_global_rect().get_center())
	key(KEY_F1)
	check(b.targeting=="use" and b.draft.use==KEY_E,"reserved")
	key(KEY_F)
	await frames(1)
	check(b.draft.use==KEY_F and b.draft.ride==KEY_E,"E F swap")
	click(b.buttons.forward.get_global_rect().get_center())
	key(KEY_UP)
	click(b.buttons.build.get_global_rect().get_center())
	key(KEY_U)
	click(b.buttons.map.get_global_rect().get_center())
	key(KEY_N)
	await frames(2)
	await shot("rebind21")
	click(b.confirm.get_global_rect().get_center())
	await frames(2)
	check(not b.visible() and b.bound.use==KEY_F and b.bound.map==KEY_N and b.label("photo")=="P","apply")
	check(b.describe("E  W·S  J  P")=="E  ↑·S  F12  P" and g.album.button_capture.text=="촬영  P","updated labels")
	key(KEY_N)
	await frames(2)
	check(g.minimap.enlarged,"custom map")
	key(KEY_N)
	check(b.bound.notebook==KEY_M and g.life.journal.fallback.text=="수첩  M","swapped map and journal")
	key(KEY_M)
	check(g.life.journal.visible,"swapped journal")
	key(KEY_M)
	check(not g.life.journal.visible,"close swapped journal")
	key(KEY_U)
	await frames(2)
	check(g.town_editor.active,"custom design")
	key(KEY_U)
	await frames(2)
	check(not g.town_editor.active,"custom design exit")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(b.overrides(b.bound)))
	b.reset()
	check(b.bound==defaults and b.restore(saved) and b.bound.build==KEY_U,"reload overrides")
	check(not b.restore({"use":KEY_F}) and not b.restore({"forward":0}) and not b.restore({"ride":"F"}),"malformed mapping ignored")
	check(b.bound.forward==KEY_UP,"reject atomically")
	check(b.restore({"map":KEY_N,"use":KEY_O}) and b.bound.map==KEY_N and b.bound.use==KEY_O and b.bound.notebook!=KEY_N and b.bound.notebook!=b.bound.wardrobe,"legacy N and O")
	check(b.restore(saved),"restore current")
	key(KEY_F1)
	b.defaults()
	key(KEY_ESCAPE)
	check(not b.visible() and b.bound.forward==KEY_UP,"cancel defaults")
	key(KEY_F1)
	b.defaults()
	key(KEY_ENTER)
	check(b.bound==defaults and b.overrides(b.bound).is_empty(),"defaults restored")
	key(KEY_J)
	check(not g.album.screen.visible and not g.album.busy,"J free")
	key(KEY_P)
	await frames(2)
	check(g.album.screen.visible and not g.album.busy,"P album")
	key(KEY_P)
	await frames(2)
	if "--gallery" in OS.get_cmdline_user_args():
		key(KEY_F12)
		check(g.album.busy,"F12 only captures")
		var until := Time.get_ticks_msec()+5000
		while g.album.busy and Time.get_ticks_msec()<until:
			await process_frame
		check(not g.album.busy and g.album.notice.text.contains("저장했어요"),"frame saved")
		key(KEY_P)
		await frames(5)
		check(g.album.file_list.size()==1,"one picture")
		await shot("shot21")
		key(KEY_P)
	key(KEY_V)
	check(g.cam.elevated,"toggle view")
	mouse(true,CENTER,MOUSE_BUTTON_MIDDLE)
	mouse(false,CENTER,MOUSE_BUTTON_MIDDLE)
	check(not g.cam.elevated,"mouse recenter")
	g.players[0].position = g.site.residents[0].position+Vector3(0,0.03,1.5)
	await frames(3)
	key(KEY_E)
	await frames(2)
	check(g.board.visible and not g.acting[0],"E conversation")
	key(KEY_ESCAPE)
	g.configure_work(g.Job.MOVE,false)
	await frames(3)
	physical(KEY_W,true)
	physical(KEY_SHIFT,true)
	await frames(4)
	check(g.sprinting[0] and g.stride(0)>6.5 and g.motion[0].length()>.9,"shift sprint")
	physical(KEY_SHIFT,false)
	physical(KEY_W,false)
	await frames(3)
	check(not g.sprinting[0] and g.motion[0].is_zero_approx() and g.stride(0)<4.8,"walk")
	g.sprinting[0] = true
	g.carried[0] = 1
	check(is_equal_approx(g.stride(0),g.walk_speed(0)),"no cargo boost")
	g.carried[0] = 0
	for mask in [0,1,2,3]:
		g.sprinting[1] = bool(mask&2)
		g.acting[1] = bool(mask&1)
		g.motion[1] = Vector2(.2,.8)
		var packet: PackedByteArray = g.view.motion_frame(g,DT)
		g.sprinting[1] = false
		g.acting[1] = false
		g.on_packet("M",packet)
		check(g.sprinting[1]==bool(mask&2) and g.acting[1]==bool(mask&1),"peer "+str(mask))
		packet.encode_float(8,4.0)
		packet.encode_float(0,.33)
		g.on_packet("M",packet)
		check(is_equal_approx(g.motion[1].x,.2),"reject extra flags")
	g.sound.stop_all()
	g.online = false
	g.started = false
	# The mixer runs on wall time even during fixed-step renders. Give it
	# the same shutdown interval as yard.close_game before freeing the tree.
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(160)
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS settings, map, account overrides, swap, typing guards, sprint, carry, peer flags, rendered=" + str("--gallery" in OS.get_cmdline_user_args()) if not errors else "FAIL controls "+str(errors))
	quit(mini(1,errors))
