extends "res://tests/road.gd"
const Month = preload("res://home/month_card.gd")
const Wall = preload("res://net/photo_wall.gd")
const Gallery = preload("res://net/gallery.gd")

func start():
	await town(6)
	var a = g.album
	var wall = a.wall
	a.folder = "res://.tests/road20/album19_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var created := DirAccess.dir_exists_absolute(a.folder)
	check(not created and not a.enabled,"manual capture default")
	var square := Image.create(420,340,false,Image.FORMAT_RGB8)
	square.fill(Color("adcfbf"))
	var encoded := Marshalls.raw_to_base64(Gallery.encode_photo(square))
	var decoded := Wall.decode(encoded)
	check(decoded!=null and decoded.get_size()==square.get_size(),"decode bounded photo")
	check(Wall.decode("")==null and Wall.decode(Marshalls.raw_to_base64("RIFF".to_ascii_buffer()))==null,"reject incomplete input")
	var bad := Marshalls.base64_to_raw(encoded)
	bad.encode_u16(26,8000)
	check(Wall.decode(Marshalls.raw_to_base64(bad))==null,"dimension cap")
	check(Month.page(2000,2)==Vector2i(2,29) and Month.page(2100,2).y==28,"century rules")
	check(Month.page(2028,2)==Vector2i(2,29) and Month.page(2026,12).x==2,"weekday")
	check(not wall.eligible() and not wall.pin_button.visible,"practice has no room")
	g.players[0].position = Vector3(-1.08,.1,8.58)
	g.players[1].position = Vector3(.56,.1,8.53)
	await frames(10)
	g.home.space.sightline(g.players[0].position)
	wall.snapshots[0] = ImageTexture.create_from_image(decoded)
	wall.hang(0)
	check(is_instance_valid(wall.frames[0]),"local frame shape")
	if DisplayServer.get_name()!="headless":
		var at := Vector3(-1.36,1.,6.55)
		g.cam.global_position = at+Vector3(4.4,1.56,5.12)
		g.cam.look_at(at)
		g.cam.reset_physics_interpolation()
		await a.capture("우리 집에 놀러 온 날")
		check(DirAccess.dir_exists_absolute(a.folder),"manual capture")
		key(KEY_P)
		while a.loading_local: await process_frame
		check(a.details.get("memo")=="우리 집에 놀러 온 날","one photo")
		a.date_field.text = "2028-02-29"
		a.time_field.text = "17:27:48"
		a.preview_edit("")
		await a.save_edit()
		var dir: String = a.folder.path_join("exports")
		click(wall.month_button.get_global_rect().get_center())
		await process_frame
		while a.busy: await process_frame
		await frames(2)
		check(wall.preview.visible and not DirAccess.dir_exists_absolute(dir),"preview does not write")
		await shot("calendar19")
		click(wall.preview.get_global_rect().get_center())
		check(not wall.preview.visible and not wall.rendered,"cancel")
		await wall.calendar()
		await wall.calendar()
		check(not wall.preview.visible and FileAccess.file_exists(wall.last_export),"explicit print")
		if FileAccess.file_exists(wall.last_export):
			var png := Image.load_from_file(wall.last_export)
			check(png.get_size()==Month.SIZE,"print size")
			png.save_png("res://.tests/road20/postcard19.png")
		var raw := Image.load_from_file(a.file_list[0].trim_suffix("_frame.png")+"_original.png")
		wall.snapshots[1] = ImageTexture.create_from_image(raw)
		wall.hang(1)
		check(a.file_list.size()==1 and a.details.get("date")=="2028-02-29 17:27:48","do not insert second image")
		key(KEY_P)
		var point: Vector3 = g.home.space.welcome.global_position+Vector3.UP*1.026
		await shot("frames19",point,point+Vector3(.12,.22,1.89))
	wall.reset()
	await frames(2)
	check(wall.frames==[null,null] and wall.snapshots==[null,null],"no photo on signout")
	await end("month card leap dates, WebP bounds, local only, clean teardown and explicit export rendered="+str(DisplayServer.get_name()!="headless"))
