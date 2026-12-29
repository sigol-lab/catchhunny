extends "res://tests/commons_steps.gd"

func check_record(action: int):
	old_changes()
	var entries: Array = c.book().log
	check(not entries.is_empty() and entries[0][2]==action,"entry "+str([action,entries.slice(0,2)]))

func old_changes():
	c.checkpoint_now()
	var rev0: int = c.rev()
	c.checkpoint_now()
	check(rev0==c.rev(),"idempotent checkpoint")

func ready_photo(photo):
	for i in 55:
		if photo.fresh: break
		await frames()
	check(photo.fresh and not photo.save_button.disabled and photo.old and photo.after,"two postcard renders")
	if errors: return
	check(photo.old.get_size()==Vector2i(1536,864) and photo.after.get_size()==photo.old.get_size(),"same camera")
	check(photo.old.get_data()!=photo.after.get_data(),"installed artwork vs. empty site")

func postcard():
	var album := g.album
	check(not album.remote,"practice album only")
	album.folder = "res://.tests/chronicle/%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	history.all_entries()
	await frames(5)
	await shot("40_log")
	var rev0: int = c.rev()
	if DisplayServer.get_name()=="headless":
		history.compare(0)
		check(not journal.drawing and c.rev()==rev0,"no hidden screenshot")
		journal.close()
		return
	history.compare(0)
	await frames(1)
	journal.close_drawing()
	await frames(4)
	check(not journal.drawing and not DirAccess.dir_exists_absolute(album.folder),"back while drawing")
	click(journal.rows[1][4].get_global_rect().get_center())
	await frames(3)
	check(journal.drawing!=null,"click compare")
	if errors: return
	var photo = journal.drawing
	await ready_photo(photo)
	if errors: return
	await shot("40_before")
	key(KEY_RIGHT)
	await frames()
	check(photo.meter.value==513.,"keyboard split")
	key(KEY_LEFT)
	key(KEY_SPACE)
	await ready_photo(photo)
	if errors: return
	check(photo.angle==1,"first storefront")
	photo.meter.value = 344.
	await frames(4)
	await shot("40_before_close")
	click(photo.change.get_global_rect().get_center())
	await ready_photo(photo)
	if errors: return
	check(photo.angle==2,"second storefront")
	check(not DirAccess.dir_exists_absolute(album.folder),"no auto capture")
	photo.meter.value = 545.
	click(photo.save_button.get_global_rect().get_center())
	photo.print_pair()
	for _i in 244:
		await frames()
		if not photo.printing and not album.busy: break
	check(not album.busy and not photo.printing and c.rev()==rev0,"manual print isolated")
	if not DirAccess.dir_exists_absolute(album.folder):
		check(false,"album folder missing")
		return
	var days := DirAccess.get_directories_at(album.folder)
	check(days.size()==1,"single print")
	var directory: String = album.folder.path_join(days[0])
	var files := DirAccess.get_files_at(directory)
	var counter := 0
	for file in files:
		if file.ends_with("_original.png"):
			var img := Image.load_from_file(directory.path_join(file))
			check(img and img.get_size()==photo.Frame,"raw picture")
			check(img.get_pixel(140,400).is_equal_approx(photo.old.get_pixel(140,400)),"left printed")
			check(img.get_pixel(1011,380).is_equal_approx(photo.after.get_pixel(1011,380)),"right printed")
			counter += 1
		if file.ends_with("_frame.png"):
			check(Image.load_from_file(directory.path_join(file)).get_size()==Vector2i(1536,1056),"framed picture")
			counter += 1
	check(counter==2,"one framed pair "+str(files))
	print("CHECK local album ",directory," files ",files.size())
	key(KEY_ESCAPE)
	await frames(4)
	check(journal.visible and not journal.drawing,"return to story")
	journal.close()

func start():
	await begin()
	if errors: return await end("")
	var doc: Dictionary = c.next_doc()
	doc.plots[0] = c.choices[0]
	for k in 2:
		doc.shops[k] = [C.COMPLETE,3+k,3,1,1,1,1,5,1,3,7,1]
		c.entry(doc,C.BUILT,k,2)
	check(c.save(0,doc),"post-opening state")
	c.ready()
	await visit(0,0,C.CENTER)
	var saved: Dictionary = g.book.data.duplicate(true)
	var full: Dictionary = g.book.data
	if not full.has("plot"): full.plot = g.home.Layout.initial()
	full.plot.rev += 1
	check_record(C.HOUSE)
	full.plot.rev += 1
	check_record(C.HOUSE)
	check(c.book().log.size()==3,"merged nearby edits")
	full = g.book.data
	if not full.has("village"): full.village = {"last":0,"rev":0,"night":false,"rows":[]}
	full.village.rev += 1
	check_record(C.CHANGE)
	full = g.book.data
	if not full.has("garage"): full.garage = history.Fleet.INITIAL.duplicate()
	var before: int = full.garage[0]
	full.garage[0] = before^(1<<3)
	if before&(1<<3):
		old_changes()
		full.garage[0] = before
	check_record(C.FLEET)
	var copy: Dictionary = c.book().duplicate(true)
	for i in 125:
		c.entry(copy,i%17,i%6,i%2,i%3,i%2)
		var name0: Array = history.entry_name(copy.log[0])
		check(not name0[0].is_empty() and not name0[1].is_empty(),"event label "+str(i))
	check(copy.log.size()==C.LIMIT and C.check(copy),"rolling history bounded")
	var shadow: Dictionary = g.book.data.duplicate(true)
	check(saved.life.commons.log.size()==2,"no shared older snapshot edits")
	var reloaded = preload("res://wallet.gd").new()
	check(reloaded.restore(JSON.parse_string(JSON.stringify(shadow))) and reloaded.data.life.commons.log==shadow.life.commons.log,"wallet round trip")
	if not errors: await postcard()
	await end("4.0 town journal, last 96 entries, idle coalescing, restoration and manual comparison")
