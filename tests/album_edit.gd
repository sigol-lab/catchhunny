extends "res://tests/click.gd"
## A photograph from the 0.18 format, with a title but no 'memo' or
## 'captured_at'. Exercise the viewport key, fields and save button.
const NOTE := "두 번째 봄, 강아지와 차 타고!"
const ORIGINAL := "2024-12-31 20:06:37"
var gpu := DisplayServer.get_name()!="headless"

func type_into(field: LineEdit,value: String):
	click(field.get_global_rect().get_center())
	check(field.has_focus(),"focus "+field.placeholder_text)
	field.select_all()
	if value.is_empty():
		key(KEY_BACKSPACE)
	for letter in value:
		var e := InputEventKey.new()
		e.pressed = true
		e.unicode = letter.unicode_at(0)
		root.push_input(e,true)
		e.pressed = false
		root.push_input(e,true)
	check(field.text==value,"typed input "+field.text+" vs "+value)

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	var session := "res://.tests/old_album_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var a = g.album
	g.book.path = session+".json"
	g.started = true
	g.online = true
	a.enabled = false
	a.folder = session
	g.enter()
	g.configure_work(g.Job.VILLAGE,false)
	g.calendar.restore(0.0)
	g.cam.follow(g,1)
	g._process(0.04)
	var dir := session.path_join(ORIGINAL.left(10))
	DirAccess.make_dir_recursive_absolute(dir)
	var stem := dir.path_join("200637_1890_sample")
	var image := Image.create(160,90,false,Image.FORMAT_RGB8)
	image.fill(Color("493ead"))
	var data := {"date":ORIGINAL,"unix":1735643197,"offset_minutes":540,"camera":2,
		"job":"꿀바람 마을","title":"오늘도 고생했어","frame":"별밤"}
	check(a.save_images(image,image,data,stem),"0.18 photo pair")
	var digest := FileAccess.get_md5(stem+"_original.png")
	await frames(3)
	key(KEY_M)
	await frames(2)
	check(g.minimap.enlarged,"map open")
	key(KEY_P)
	while a.loading_local: await process_frame
	await frames(2)
	check(a.screen.visible and not g.minimap.enlarged and a.file_list.size()==1,"open from map")
	check(a.memo_field.text==data.title and a.time_field.text=="20:06:37","0.18 values")
	var clock := g.calendar.seconds
	type_into(a.date_field,"2028-02-29")
	type_into(a.time_field,"21:04")
	type_into(a.memo_field,NOTE)
	await process_frame
	check(a.draft.visible and a.draft.desc==NOTE and not g.mouse_hand,"typing edits preview only")
	click(a.undo_button.get_global_rect().get_center())
	check(not a.draft.visible and a.memo_field.text==data.title,"undo legacy")
	var old_frame: Texture2D
	if gpu:
		a.toggle()
		while a.loading_local: await process_frame
		g.home.image_path = stem+"_frame.png"
		g.configure_work(g.Job.HOME,false)
		var house = g.home.space
		old_frame = house.frame_image
		check(old_frame!=null and house.pictures.size()>=1,"initial wall frame")
		a.toggle()
		while a.loading_local: await process_frame
		await process_frame
	type_into(a.date_field,"2028-02-29")
	type_into(a.time_field,"21:04")
	type_into(a.memo_field,NOTE)
	if gpu:
		click(a.save_button.get_global_rect().get_center())
		await process_frame
		while a.busy:
			await process_frame
		check(g.home.space.frame_image!=old_frame,"replace wall frame texture")
		for frame in g.home.space.pictures.values():
			check(frame.texture==g.home.space.frame_image and frame.visible,"each installed frame refreshes")
		check(a.details.date=="2028-02-29 21:04:00" and a.details.memo==NOTE,"saved values")
		check(a.details.unix==Time.get_unix_time_from_datetime_string("2028-02-29T12:04:00"),"convert wall time with original UTC offset")
		check(a.details.captured_at==ORIGINAL and a.details.captured_unix==data.unix and a.details.title==data.title,"keep immutable event, original date and instant")
		check(a.details.camera==2 and a.details.frame=="별밤" and a.details.job==data.job,"keep camera, theme and job")
		click(a.restore_button.get_global_rect().get_center())
		check(a.memo_field.text==NOTE and a.date_field.text==ORIGINAL.left(10),"restore date only")
		type_into(a.memo_field,"")
		await a.save_edit()
		check(a.details.date==ORIGINAL and a.details.memo=="" and a.details.captured_at==ORIGINAL,"blank note and original timestamp")
		check(not g.mouse_hand and FileAccess.get_md5(stem+"_original.png")==digest,"no grab, same original")
	else:
		a.load_details()
	a.toggle()
	while a.loading_local: await process_frame
	check(g.calendar.seconds==clock,"album never sets game time")
	var raw := stem+"_original.png"
	check(DirAccess.rename_absolute(raw,raw+".missing")==OK,"simulate missing original")
	a.toggle()
	while a.loading_local: await process_frame
	check(a.screen.visible and a.slide.texture and a.save_button.disabled and not a.date_field.editable,"orphan frame still viewable")
	check(DirAccess.rename_absolute(raw+".missing",raw)==OK,"restore fixture")
	g.started = false
	g.online = false
	if not errors:
		print("PASS 0.18 photo, keyboard and field clicks, date, time, Korean memo, wall frame, missing original, rendered=",gpu)
	quit(mini(1,errors))
