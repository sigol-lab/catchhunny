extends "res://tests/starlight_market.gd"
const OUTPUT := "res://.tests/starlight/gallery/"
var a
func photo(tag: String,eye:=Vector3.INF,look:=Vector3.INF):
	if eye.is_finite():
		g.cam.global_position = c.deck.to_global(eye)
		g.cam.look_at(c.deck.to_global(look),c.deck.global_basis.y)
		g.cam.reset_physics_interpolation()
	for n in 4: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT+tag+".png")==OK,"render "+tag)

func wait_for_album():
	for i in 400:
		if not a.loading_local and not a.busy and not j.prints.doing: break
		await process_frame
	check(not a.loading_local and not a.busy and not j.prints.doing,"album worker")
func start():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	await prepare_trip()
	await loaded_history()
	if errors: return await end("")
	a = g.album
	a.folder = OUTPUT+"isolated_"+str(Time.get_ticks_usec())
	a.picture_path = a.folder+"/test_picture.txt"
	check(not a.remote and not g.cloud and not a.busy,"local only")
	g.calendar.restore(2400.*30.+1220.)
	click()
	await run_for(106)
	check(j.running() and j.sheet().mode==0 and j.sheet().day==30,"service")
	g.ui.hide()
	g.animate(.016)
	c.cabin.animate(rail,.016,false,Vector3.ZERO)
	await photo("station",Vector3(15.184,7.761,22.42),Vector3(.0,1.52,4.77))
	await photo("saloon",Vector3(.875,1.59,-5.348),Vector3(-.29,1.211,1.891))
	j.prints.pose(g)
	g.cam.follow(g,.016)
	await run_for(15)
	g.cam.follow(g,.016)
	g.cam.reset_physics_interpolation()
	await photo("window")
	print("Window ",c.deck.to_local(g.cam.global_position)," players ",c.local_pos(0)," and ",c.local_pos(1))
	check(not a.busy and not a.file_list,"no auto photo")
	g.ui.show()
	key(KEY_F12)
	await wait_for_album()
	# The same car on the embankment, high viaduct and riverside.
	g.ui.hide()
	for sample in [[469.,"upland"],[1116.,"valley"],[1962.,"river"]]:
		rail.meters = sample[0]
		c.deck.jump(c.pose())
		for p in 2: c.fix_seat(p,true)
		await run_for(132)
		c.cabin.animate(rail,.016,false,Vector3.ZERO)
		await photo(sample[1],Vector3(-19.182,6.841,16.027),Vector3(.0,1.542,4.78))
	g.ui.show()
	await final_curve()
	g.cam.follow(g,.016)
	await run_for(4)
	j.prints.choose(g)
	await wait_for_album()
	g._process(.016)
	j.prints.album_button(g)
	check(a.screen.visible and a.file_list.size()==1 and not j.prints.button.disabled,"manual original "+str([a.file_list,a.caption.text]))
	if errors: return await end("")
	var path: String = a.file_list[0].trim_suffix("_frame.png")+"_original.png"
	var checksum: String = FileAccess.get_md5(path)
	j.prints.button.pressed.emit()
	await wait_for_album()
	check(a.file_list.size()==1 and j.prints.selected!="","first tap only confirms")
	await photo("confirm")
	j.prints.button.pressed.emit()
	await wait_for_album()
	check(not j.prints.choosing and not a.screen.visible and not a.busy,"composed "+a.caption.text)
	a.toggle()
	await wait_for_album()
	check(a.file_list.size()==2 and FileAccess.get_md5(path)==checksum,"untouched original")
	if errors: return await end("")
	var next: String = a.file_list[0]
	var pic: Image = a.read_local(next.trim_suffix("_frame.png")+"_original.png")
	check(pic and pic.get_size()==Vector2i(1536,864),"ticket resolution")
	if pic: pic.save_png(OUTPUT+"ticket.png")
	a.set_picture()
	check(g.home.image_path==next and FileAccess.get_file_as_string(a.picture_path)==next,"album in home")
	await photo("album")
	a.toggle()
	g.ui.hide()
	await repeat_mode(2)
	await run_for(52)
	await photo("market",Vector3(.2,1.46,.65),Vector3(.15,1.199,4.25))
	await photo("galley",Vector3(.817,1.53,-2.1),Vector3(.0,.97,-5.65))
	await end("5.0 F12 window, double confirmed local composition, unchanged original, framed at home, 1536x864")
