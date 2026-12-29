extends "res://tests/starlight_cinema.gd"
## Hold a real album write open across the remote vote. A second picture
## may only be created for the same consented generation. No shared album.
const OUT := "res://.tests/starlight/gallery/"
var a
func finish_write():
	for i in 360:
		if not a.busy and not a.loading_local: break
		await frames(1)
	check(not a.busy and not a.loading_local,"idle album")

func count_files() -> int:
	if not a.screen.visible: key(KEY_P)
	await finish_write()
	var n: int = a.file_list.size()
	if a.screen.visible: key(KEY_P)
	await frames(4)
	return n

func project():
	var id: int = c.generation
	switch(0)
	c.request("show/"+str(id))
	await frames(26)
	check(c.art.displayed==2 and c.mode==1,"resident film")
	g.ui.hide()
	var eye: Vector3 = c.area.to_global(c.world(c.spot(),3.82)+Vector3(.44,0,13.43))
	var screen: Vector3 = c.area.to_global(c.world(c.spot(),.0)+c.SetArt.SCREEN)
	g.cam.global_position = eye
	g.cam.look_at(screen)
	g.cam.reset_physics_interpolation()
	for n in 3: await RenderingServer.frame_post_draw
	if id==1: check(root.get_texture().get_image().save_png(OUT+"drive-in.png")==OK,"cinema image")
	g.ui.show()
	await frames(1110)
	check(c.mode==2 and not a.busy and not c.vote,"no automatic photo")
	c.request("ticket/"+str(id))
	await frames(4)
	check(c.vote==1 and not c.tickets and not a.busy,"one side only")
	# The partner's final action is already in transit as 1P hits F12.
	key(KEY_F12)
	check(a.busy,"F12 before second confirmation")
	var received := "life/%d/cinema/ticket/%d"%[g.life.last_request[1]+1,id]
	g.life.command(1,received)
	check(c.tickets==3 and c.vote==3,"second confirmation")
	g.life.command(1,received)

func start():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	await town()
	g.solo.assist = false
	c = g.life.cinema
	a = g.album
	a.folder = OUT+"drivein_"+str(Time.get_ticks_usec())
	a.picture_path = a.folder+"/local_frame.txt"
	check(not a.remote and not g.cloud and not g.link.active,"no stored account")
	g.calendar.restore(1952.)
	place(0,c.entry()+Vector2(1.36,0))
	place(1,c.at(c.SetArt.HANDLE)+Vector2(-1.04,0))
	await frames(37)
	for i in 2:
		for p in 2:
			switch(p)
			click()
			await frames(3)
	check(c.restored() and c.art and not a.file_list,"cinema restored")
	if errors: return await end("")
	await project()
	await finish_write()
	await frames(26)
	await finish_write()
	var first0 := await count_files()
	print("Local pictures ",first0," proof ",c.proof_id," votes ",c.vote," generation ",c.generation)
	check(first0==2 and c.proof_id==c.generation,"one photo plus a unique ticket")
	if errors: return await end("")
	var tickets0 := 0
	for path in a.file_list:
		var raw: Image = a.read_local(path.trim_suffix("_frame.png")+"_original.png")
		if raw and raw.get_size()==Vector2i(960,595):
			tickets0 += 1
			raw.save_png(OUT+"admission.png")
	check(tickets0==1,"one ticket")
	c.request("clear/"+str(c.generation))
	await frames(8)
	await project()
	c.peer_left(1)
	await finish_write()
	await frames(24)
	var final0 := await count_files()
	check(final0==3 and not c.mode and not c.vote and c.proof_id!=c.generation,"cancel pending ticket on disconnection, keep requested F12")
	await end("4.5 real album, one vote, F12 during second vote, idempotent ticket, withdrawal before processing")
