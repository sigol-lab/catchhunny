extends "res://tests/click.gd"
## Exercise the real keyboard, drawer and thumbnail buttons. All play is
## in memory, including both characters' outfits when F5 reloads the map.
const O = preload("res://home/outfit.gd")
const OUT := "res://.tests/wardrobe/"
var gpu := DisplayServer.get_name()!="headless"

func shot(name: String):
	if not gpu: return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.save_png(OUT+name+".png")==OK,"capture "+name)

func press(b: Button):
	check(b.is_visible_in_tree() and not b.disabled,"enabled "+b.text)
	click(b.get_global_rect().get_center())

func rotate_mouse(center: Vector2):
	mouse(true,center)
	var event := InputEventMouseMotion.new()
	event.position = center+Vector2(80,0)
	event.global_position = event.position
	event.relative = Vector2(80,0)
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event,true)
	mouse(false,event.position)

func start():
	if gpu: DirAccess.make_dir_recursive_absolute(OUT)
	set_meta("practice_job",g.Job.VILLAGE)
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.solo.follow = false
	if "--soak" in OS.get_cmdline_user_args():
		await soak()
		return
	await frames(12)
	var w = g.wardrobe
	check(g.book.memory_only and not g.cloud and not g.link.active,"isolated practice")
	check(g.outfits.worn==[O.PLAIN,O.PLAIN] and not w.visible(),"defaults")
	var before := g.book.data.duplicate(true)
	var anchor := g.players[0].transform
	g.panel_hold = 2.
	await frames(3)
	await shot("drawer")
	press(w.shortcut)
	await frames(4)
	check(w.visible() and not g.hand_available() and w.part==O.SET,"drawer wardrobe")
	if not w.visible():
		quit(1)
		return
	press(w.cards[0].button)
	await frames(6)
	check(w.draft==O.SETS[0] and g.dolls[0].look==O.PLAIN,"preview isolated")
	await shot("fitting")
	for k in [KEY_F2,KEY_F3,KEY_F5,KEY_F12,KEY_P,KEY_T,KEY_W,KEY_E,KEY_F,KEY_B,KEY_I,KEY_G,KEY_SPACE]:
		key(k)
	await frames(4)
	check(g.my==0 and not g.solo.follow and not g.album.busy and not g.ledger.visible and not g.town_editor.active and not g.solo.chooser.visible and not g.acting[0] and not g.seat[0],"modal")
	check(g.players[0].position.distance_to(anchor.origin)<.12,"no travel while trying on")
	var center: Vector2 = w.portrait.get_global_rect().get_center()
	var angle: float = w.booth.yaw
	rotate_mouse(center)
	mouse(true,center,MOUSE_BUTTON_WHEEL_UP)
	mouse(false,center,MOUSE_BUTTON_WHEEL_UP)
	press(w.walking)
	await frames(3)
	check(w.booth.walking and w.booth.zoom>1. and angle!=w.booth.yaw,"turn walk zoom")
	var clip: Control = w.portrait.get_parent()
	check(clip.clip_contents and clip.get_global_rect().position.y>w.heading.get_global_rect().get_center().y,"zoom respects title")
	key(KEY_ESCAPE)
	check(not w.visible() and w.booth.render_target_update_mode==SubViewport.UPDATE_DISABLED and g.outfits.worn[0]==O.PLAIN,"cancel")
	key(KEY_O)
	await frames(2)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	check(w.draft==O.SETS[1],"navigate from custom look")
	key(KEY_TAB)
	check(w.part==O.COAT,"keyboard next tab")
	key(KEY_6)
	check(w.part==O.BAG,"bag shortcut")
	key(KEY_DOWN)
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = KEY_Z
	e.ctrl_pressed = true
	root.push_input(e,true)
	check(w.draft==O.SETS[1],"keyboard undo")
	w.shuffle()
	check(O.read(w.draft)==w.draft and w.part==O.SET,"shuffle")
	w.undo()
	check(w.draft==O.SETS[1],"shuffle undo")
	key(KEY_O)
	check(not w.visible() and g.dolls[0].look==O.PLAIN,"toggle cancels")
	key(KEY_O)
	await frames(2)
	press(w.cards[1].button)
	press(w.tabs[1])
	await frames(3)
	check(w.part==O.COAT and w.draft[O.COAT]==2,"outfit to shirt")
	press(w.dyes[9])
	await frames(5)
	await shot("coat")
	check(w.draft[5]==9,"cloth dye")
	press(w.tabs[2])
	await frames(2)
	press(w.cards[1].button)
	press(w.dyes[4])
	await frames(4)
	await shot("shoes")
	press(w.tabs[3])
	await frames(3)
	await shot("hats")
	press(w.tabs[4])
	await frames(2)
	press(w.cards[1].button)
	await frames(3)
	await shot("glasses")
	press(w.tabs[5])
	await frames(2)
	press(w.cards[5].button)
	await frames(25)
	await shot("bags")
	var saved: Array = w.draft.duplicate()
	press(w.base_colors[10])
	check(w.draft[O.BASE]==10,"hood")
	press(w.undo_button)
	check(w.draft==saved and saved[O.BAG]==5 and saved[O.FRAME]==1 and saved[6]==4,"undo")
	press(w.apply_button)
	await frames(4)
	check(not w.visible() and g.dolls[0].look==saved and g.dolls[1].look==O.PLAIN and not g.mouse_hand,"apply own")
	check(g.dolls[0].pieces[O.BOOT].size()==2 and not g.dolls[0].boots[0].visible,"pair of boots")
	key(KEY_F2)
	key(KEY_O)
	await frames(2)
	check(g.my==1 and w.visible() and w.draft==O.PLAIN,"switch")
	press(w.base_colors[8])
	press(w.match_button)
	check(w.draft.slice(0,10)==saved.slice(0,10) and w.draft[10]==8 and g.dolls[0].look==saved,"match partner without changing hood")
	press(w.cards[7].button)
	check(w.draft[O.BASE]==8,"preset keeps hood")
	press(w.base_colors[0])
	await frames(6)
	await shot("bunny")
	key(KEY_ENTER)
	await frames(5)
	check(g.outfits.worn==[saved,O.SETS[7]] and g.dolls[1].look==O.SETS[7],"different looks")
	check(g.book.data.cash==before.cash and g.book.data.rows==before.rows and g.book.data.owned==before.owned,"no change to wallet")
	check(get_meta(g.outfits.PRACTICE)==g.outfits.worn,"remember while practising")
	var side = g.roster.ensure(g)
	check(side and side.dolls[0].look==saved and side.dolls[1].look==O.SETS[7],"second site")
	key(KEY_O)
	await frames(2)
	w.reset_look()
	key(KEY_ENTER)
	await frames(3)
	check(g.dolls[1].look==O.PLAIN and side.dolls[1].look==O.PLAIN and side.dolls[0].look==saved,"restore on both sites")
	g.roster.clear(g)
	check(g.binds.restore({"pose":KEY_O}) and g.binds.bound.pose==KEY_O and g.binds.bound.wardrobe!=KEY_O,"legacy binding wins")
	key(g.binds.bound.wardrobe)
	await frames(2)
	check(w.visible(),"fallback binding")
	w.close()
	if gpu: await outside()
	g.sound.stop_all()
	if gpu: OS.delay_msec(160)
	if not errors: print("PASS wardrobe input, switching, fitting, controls, colour, books and simultaneous lots")
	quit(int(errors>0))

func outside():
	g.ui.hide()
	var lens := Camera3D.new()
	g.add_child(lens)
	lens.current = true
	lens.fov = 33.
	lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var at := (g.players[0].position+g.players[1].position)*.5+Vector3(-2.57,0,.64)
	for p in 2:
		g.players[p].position = at+Vector3((p*2-1)*.716,.023,0.)
		g.players[p].rotation.y = (.15 if p==0 else -.16)
		g.players[p].reset_physics_interpolation()
	lens.position = at+Vector3(.75,1.97,5.08)
	lens.look_at(at+Vector3.UP*1.04)
	for i in 6:
		g.outfits.show(g,0,O.SETS[i*2])
		g.outfits.show(g,1,O.SETS[i*2+1])
		await frames(7)
		await shot("pair%d"%i)
	g.outfits.show(g,0,O.SETS[0])
	g.outfits.show(g,1,O.SETS[7])
	lens.look_at(at+Vector3.UP*1.18)
	g.decide(0,"pose/1")
	g.decide(1,"pose/3")
	await frames(24)
	await shot("hello")
	for i in 2:
		g.players[i].rotation.y += PI
	g.playtime.reset()
	await frames(4)
	await shot("back")

# Run on demand. Let village streaming settle before checking the mirror
# subtree, as other scene nodes may still change as traffic moves.
func soak():
	await frames(910)
	var w = g.wardrobe
	var before := g.book.data.duplicate(true)
	var count := -1
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var samples := []
	for i in 120:
		var start_us := Time.get_ticks_usec()
		key(KEY_O)
		if i>=24: samples.append(Time.get_ticks_usec()-start_us)
		if not w.visible():
			check(false,"missing wardrobe")
			break
		check(w.booth.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"active mirror")
		await frames()
		w.choose(i%12)
		w.choose_color(true,i%13)
		w.choose_tab((i/2)%5)
		w.choose_color(false,(i*7)%13)
		w.walk()
		w.booth.change_zoom(1.39)
		await frames(2)
		if i in [7,65,75,119]:
			await frames(28)
			await shot("zoom%d"%i)
		key(KEY_ENTER)
		check(not w.visible() and w.booth.render_target_update_mode==SubViewport.UPDATE_DISABLED,"sleeping mirror")
		await frames()
		key(KEY_F2)
		await frames()
		if i%30==29:
			var n: int = w.shade.find_children("*","",true,false).size()
			if count<0: count = n
			check(n==count and w.booth.pivot.get_child_count()==1,"one reusable preview, stable tree")
			print("Closet ",i+1," nodes ",n," GPU MB ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.)
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)<=orphans,"orphan nodes")
	check(g.book.data.cash==before.cash and g.book.data.rows==before.rows and not g.cloud,"isolated wallet")
	samples.sort()
	g.sound.stop_all()
	if gpu: OS.delay_msec(160)
	if not errors: print("PASS 120 fittings and switches, warm open p50 / p95 us ",samples[48]," / ",samples[91])
	quit(int(errors>0))
