extends "res://tests/starlight_visit.gd"
## The shopkeeper refuses to place a new ramp on the second player.
## Walk around to the brake, check the swing arc, then return the build.
var w
var ui
var maker := 0
var helper := 1

func press(i: int,caption: String):
	if errors: return
	var button: Button=ui.rows[i][4]
	check(ui.visible and button.is_visible_in_tree() and button.text==caption and not button.disabled,"button "+caption+" got "+button.text+" page "+str(ui.offset))
	if errors: return
	click(button.get_global_rect().get_center())
	await run_for(8)

func choose_build():
	if errors: return
	switch(maker)
	click()
	await run_for(7)
	await press(1,"꺼내기")
	await run_for(54)

func serve():
	var spot: Vector2=w.bench
	var stripe: Vector2=w.flat(w.lip())
	arrive_on_foot(maker,spot+Vector2(-.93,8.31))
	arrive_on_foot(helper,spot+Vector2(2.05,8.31))
	await run_for(26)
	await walk(helper,stripe+Vector2(0.,.18))
	await walk(maker,spot+Vector2(-1.15,1.59))
	if errors: return
	click()
	await run_for(7)
	await press(1,"설계")
	if errors: return
	click(ui.right.get_global_rect().get_center())
	await run_for(9)
	await press(2,"붙이기")
	if errors: return
	check(w.bits==w.PRESETS[1]+w.PAD,"added rubber pad")
	click(ui.left.get_global_rect().get_center())
	await run_for(7)
	await press(0,"이름 짓기")
	check(ui.prompt.visible and ui.draft.has_focus(),"text input")
	if errors: return
	key(KEY_BACKSPACE)
	await run_for(4)
	check(ui.draft.text.is_empty(),"default name selected")
	ui.draft.insert_text_at_caret("두 손 다리")
	key(KEY_ENTER)
	await run_for(14)
	print("Drew ",w.sheet()," prompt ",ui.prompt.visible," text ",ui.draft.text)
	check(w.rev()==1 and not ui.prompt.visible and w.sheet().plans[1]==["두 손 다리",45],"saved ramp drawing")
	if errors: return
	await press(1,"꺼내기")
	check(not w.cart() and w.active()==-1 and w.rev()==1 and not ui.visible,"no build with a person in the way")
	if errors: return
	await walk(helper,stripe+Vector2(2.43,-.1))
	await choose_build()
	if errors: return
	check(w.active()==1 and w.cart() and w.rev()==2 and w.plan()==45,"build once after worker leaves")
	if errors: return
	var origin: Vector2=w.flat(w.cart().position)
	await walk(helper,origin+Vector2(1.28,-.53))
	if errors: return
	key(KEY_F)
	await run_for(36)
	check(w.sheet().lock and not w.opened(),"brake from side")
	await walk(maker,origin+Vector2(-1.33,.91))
	await walk(maker,origin+Vector2(-1.41,1.74))
	await walk(maker,origin+Vector2(.0,1.86))
	await walk(helper,origin+Vector2(1.32,.87))
	if errors: return
	var stood: Vector3=g.players[maker].global_position
	var before:int=w.rev()
	check(not w.valid_open(),"partner fills swing path")
	key(KEY_F)
	await run_for(19)
	var drift:float=stood.distance_to(g.players[maker].global_position)
	print("Partner movement after blocked F ",drift)
	check(not w.opened() and w.rev()==before and drift<.016,"do not unfold onto a partner")
	if errors: return
	switch(maker)
	key(KEY_F)
	await run_for(14)
	check(not w.opened() and w.rev()==before,"do not unfold onto self")
	await walk(maker,origin+Vector2(-1.73,1.92))
	if errors: return
	switch(helper)
	check(w.valid_open(),"empty path")
	key(KEY_F)
	await run_for(45)
	print("Built ",w.sheet()," on ground ",w.cart().position," hinge ",w.wing_shape.position)
	check(w.opened() and not w.wing_shape.disabled and w.sheet().lock,"unfold while clear")
	if errors: return
	key(KEY_F)
	await run_for(34)
	check(not w.opened() and w.wing_shape.disabled,"fold")
	await walk(maker,spot+Vector2(-1.23,1.61))
	if errors: return
	click()
	await run_for(8)
	await press(1,"보관")
	await run_for(32)
	check(not w.cart() and w.active()==-1 and w.sheet().plans[1]==["두 손 다리",45],"drawing kept after storage")
	check(g.book.data.cash==initial_money and g.book.data.rows.size()==initial_count,"no purchase")

func start():
	await look_around()
	w=g.life.works
	ui=g.life.journal
	if "--guest-builder" in OS.get_cmdline_user_args():
		maker=1
		helper=0
	await serve()
	measured()
	await end("4.3 use both pages, name ramp, refuse unsafe assembly and opening, brake, unfold and store by P%d"%(maker+1))
