extends "res://tests/find_job.gd"
## Real window pixels including the letterbox, with local coordinates
## disabled on input. Run in a private --tour --inspect-art GPU process.
var buttons := 0
var targets := 0

func hit(widget: Control,near_right:=false):
	var rect := widget.get_global_rect()
	var in_view := rect.get_center()
	if near_right: in_view.x = rect.end.x-6.
	var physical := (root.get_final_transform()*in_view).round()
	var shape := Rect2(Vector2.ZERO,Vector2(root.size))
	check(widget.is_visible_in_tree() and shape.has_point(physical),"off screen "+str([physical,widget.name,rect]))
	var mouse_move := InputEventMouseMotion.new()
	mouse_move.position = physical
	mouse_move.global_position = physical
	root.push_input(mouse_move,false)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = physical
		e.global_position = physical
		root.push_input(e,false)
	buttons += 1
	await frames(2)

func option(panel: Panel,word: String) -> Button:
	for b in panel.get_children():
		if b is Button and word in b.text: return b
	check(false,"missing "+word)
	return null

func resize_to(size: Vector2i):
	root.size = size
	await frames(5)
	await RenderingServer.frame_post_draw
	print("Window ",root.size," canvas ",root.get_visible_rect()," mapping ",root.get_final_transform())
	check(root.size==size and root.get_texture().get_size().x>0,"real window size "+str(size))

func start():
	if DisplayServer.get_name()=="headless" or not "--tour" in OS.get_cmdline_user_args():
		g.free()
		quit(1)
		return
	await town()
	book = g.life.journal
	var modes := [Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(1024,768),Vector2i(2560,1080),Vector2i(1600,900)]
	for i in modes.size():
		if errors: break
		switch(i%2)
		key(KEY_N)
		await frames(3)
		await resize_to(modes[i])
		check(book.visible,"notebook after resizing")
		await hit(book.find_button,i%2==1)
		check(field_open(),"click finder")
		if errors: break
		await type_word("신규")
		key(KEY_ENTER)
		await frames(2)
		for page in 3:
			await hit(book.right,page==2)
			check(book.offset==page+1,"click next page")
		if errors: break
		await hit(book.left)
		check(book.offset==2 and book.finder.found.size()==15,"back with results")
		await hit(book.rows[3][4],true)
		var address: Vector2 = Actors.FOLK[Actors.resident(61)][2]
		check(not book.visible and g.street().flat(g.street().goal).is_equal_approx(address),"select balloon neighbour")
		no_vote(61)
		g.street().goal = Vector3.INF
		key(KEY_F5)
		await frames(3)
		var chooser = g.solo.chooser
		check(chooser.visible,"practice chooser")
		await hit(option(chooser,"새 직업"),true)
		if not g.solo.trades or not g.solo.trades.visible:
			check(false,"open practice")
			break
		var stage: Panel = g.solo.trades
		var ids := []
		for child in stage.get_children():
			if child is Button and child.has_meta("practice_trade"):
				ids.append(child.get_meta("practice_trade"))
				var outer: Rect2 = stage.get_global_rect()
				check(child.is_visible_in_tree() and outer.encloses(child.get_global_rect()) and child.get_minimum_size().x<=child.size.x,"complete button")
				targets += 1
		check(ids.size()==15,"all 15 positions")
		if "--pictures" in OS.get_cmdline_user_args() and i in [3,4]: await shot("practice_px_"+str(i))
		await hit(option(stage,"장소 선택"),true)
		check(chooser.visible and not stage.visible,"return to practice menu")
		await hit(option(chooser,"계속하기"))
		check(not chooser.visible and not g.mouse_hand and g.hand_available(),"no input bleed")
		no_vote(61)
	check(targets==90 and buttons==54,"all sizes completed")
	await end("%d real pixel clicks and %d practice slots across six window sizes"%[buttons,targets])
