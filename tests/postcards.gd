extends "res://tests/road.gd"
## Real viewport, camera, obstruction, local album and old/new server contracts.
var gpu := DisplayServer.get_name()!="headless"

func idle():
	var t := Time.get_ticks_msec()+8000
	while (g.album.busy or g.album.loading_local) and Time.get_ticks_msec()<t:
		await process_frame
	check(not g.album.busy and not g.album.loading_local,"album request returned")

func start():
	await town()
	var a = g.album
	var f = a.finder
	var cam = g.cam
	a.enabled = false
	a.folder = "res://.tests/photos27_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	place(0,Vector2(-3,-12))
	place(1,Vector2(-1.7,-12))
	await frames(5)
	var p := g.players[0].global_position+Vector3.UP*1.07
	var block := StaticBody3D.new()
	g.add_child(block)
	block.global_position = p.lerp(cam.global_position,.42)
	g.solid(block,Vector3.ZERO,Vector3.ONE*2.3)
	g.box(block,Vector3.ZERO,Vector3.ONE*2.3,"b39978")
	await physics_frame
	cam.outline.update(g,cam,.2)
	if gpu:
		check(cam.outline.blocked[0] and cam.outline.forms[0].visible,"visible through blockage")
		await shot("27-wall")
	block.queue_free()
	await frames(3)
	key(KEY_F12,true)
	await frames(2)
	check(f.active and not g.ui.visible and not g.hand_available() and not cam.outline.visible_count,"open unobstructed photo mode")
	var guide: int = f.GUIDES
	check(cam.cull_mask&guide==0 and g.site.compass.layers==guide and g.site.residents[0].quest.layers==guide,"clean invitation markers and directions")
	var start_turn: float = f.turn
	mouse(true)
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(34,9)
	root.push_input(e,true)
	mouse(false)
	mouse(true,CENTER,MOUSE_BUTTON_WHEEL_UP)
	mouse(false,CENTER,MOUSE_BUTTON_WHEEL_UP)
	key(KEY_C)
	key(KEY_C)
	key(KEY_TAB)
	key(KEY_F)
	await frames(3)
	check(f.zoom<5.76 and start_turn!=f.turn and not f.aim_both and not f.grid and not g.mouse_hand and not g.carried[0] and not g.seat[0],"photo input isolation")
	key(KEY_TAB)
	key(KEY_F)
	await frames(2)
	key(KEY_R)
	check(is_equal_approx(f.turn,start_turn),"reset orbit")
	key(KEY_V)
	await frames(2)
	check(absf(cos(f.turn-start_turn)+1.)<.01,"reverse for portrait")
	await shot("27-finder")
	if gpu:
		key(KEY_F12)
		await idle()
		check(f.active and f.visible and not g.ui.visible and a.cards.next==2,"photo stayed in camera")
	key(KEY_ESCAPE)
	await frames(3)
	check(cam.cull_mask&guide!=0,"restore directions")
	check(g.ui.visible and not f.active and g.hand_available() and cam.fov>52.,"return to street")
	if gpu:
		key(KEY_F12)
		await idle()
		check(cam.cull_mask&guide!=0 and g.ui.visible,"restore after quick shot")
		key(KEY_P)
		await idle()
		await frames()
		check(a.screen.visible and a.file_list.size()==2,"quick shot and arranged shot")
		if a.file_list.size()==2:
			check(a.cards.icon==0,"quick shot is undecorated")
			a.advance(1)
			await idle()
			var path: String = a.file_list[a.moment_index]
			var raw := path.trim_suffix("_frame.png")+"_original.png"
			var hash_before := FileAccess.get_sha256(raw)
			check(hash_before and a.cards.icon==2 and a.details.get("location")=="마을 광장" and a.details.get("season")==g.calendar.season(),"place, sticker and season")
			click(a.cards.star.get_global_rect().get_center())
			await idle()
			check(a.details.get("favorite")==true,"favourite saved")
			click(a.cards.sticker.get_global_rect().get_center())
			a.memo_field.text = "배달 가는 길"
			a.date_field.text = "2028-02-29"
			a.time_field.text = "09:03"
			a.preview_edit("")
			click(a.cards.jump.get_global_rect().get_center())
			check(a.has_draft() and a.moment_index==1,"jump protects pending memo")
			click(a.save_button.get_global_rect().get_center())
			await idle()
			await shot("27-postcard")
			a.toggle()
			a.cards.saved.clear()
			a.cards.path = ""
			a.toggle()
			await idle()
			click(a.cards.jump.get_global_rect().get_center())
			await idle()
			check(a.moment_index==1 and a.cards.icon==3 and a.cards.loved and a.details.get("date")=="2028-02-29 09:03:00" and a.details.get("memo")=="배달 가는 길","reopen favourite and edits")
			check(FileAccess.get_sha256(raw)==hash_before,"original pixels intact")
			a.toggle()
	var card = a.cards
	card.sync({})
	card.saved[card.id_key("old")] = [true,4]
	check(card.attach("old",{}).sticker==4 and card.attach("other",{}).is_empty(),"legacy server decorations never applied to another picture")
	card.sync({"stars":["old",27]})
	check(card.listed.keys()==["old"] and card.attach("old",{}).is_empty(),"new server takes priority")
	card.sync({"stars":[]})
	check(card.listed.is_empty(),"account reset")
	var s = g.site
	var car = s.rigs[0]
	g.players[0].position = car.to_global(Vector3(car.spec[0]*.5+.5,.08,0))
	await frames(2)
	g.act(0,"ride")
	check(g.seat[0],"drive")
	car.speed = 18.
	for i in 60: cam.follow(g,DT)
	check(cam.speed_pull>2. and cam.fov>56.,"speed zoom")
	key(KEY_F12,true)
	check(not f.active,"moving driver keeps control")
	car.speed = -4.
	for i in 60: cam.follow(g,DT)
	check(cam.reverse_view>.94,"trailer visible in reverse")
	g.life.preferences.shake = 0
	car.speed = .0
	cam.follow(g,DT)
	check(cam.recoil<.01,"reduced motion")
	await end("viewfinder, steering, album edits, personal favourites, original and obstruction")
