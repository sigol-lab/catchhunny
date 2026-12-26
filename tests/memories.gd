extends SceneTree
## The same scripted poses verify timing on headless builds and, with a GPU,
## the three complete PNG pairs and their local dates in an isolated album.
const Game = preload("res://yard.gd")
var g := Game.new()
var shots := "res://.tests/memory_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
var failures := 0
var gpu := DisplayServer.get_name()!="headless"

func check(ok: bool,why: String):
	if not ok:
		failures += 1
		print("FAIL ",why)

func _initialize():
	call_deferred("run")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = shots+".json"
	g.album.folder = shots
	g.online = true
	g.enter()
	g.configure_work(41,false)
	var a = g.album
	for invalid in [["2027-02-29","09:00"],["1900-02-29","12:00"],["2004-04-31","14:12"],["2026-11-01","24:12"],["2026-01-01","13:68"],["2099-10-31","01:02:60"],["2022-0--10","04:58"],["abcdefghij","10:28"]]:
		check(a.timestamp(invalid[0],invalid[1]).is_empty(),"reject invalid "+str(invalid))
	check(a.timestamp("2000-02-29","15:22")=="2000-02-29 15:22:00","century leap date")
	check(a.timestamp("2028-02-29","23:59:59")=="2028-02-29 23:59:59","seconds")

	a.frame_style = 0
	a.enabled = true
	a.toggle()
	while a.loading_local: await process_frame
	check(a.file_list.is_empty(),"fresh empty album")
	a.toggle_auto()
	a.cycle_theme()
	a.frame_style = 0
	a.enabled = true
	a.load_preferences()
	check(not a.enabled and a.frame_style==1,"saved local choice")
	a.toggle()
	while a.loading_local: await process_frame
	g.players[0].position = Vector3(-2.74,0.05,6.9)
	g.players[1].position = Vector3(-1.23,0.05,6.9)
	g.players[0].rotation.y = 1.57
	g.players[1].rotation.y = -1.57
	g.cam.fov = 46
	g.cam.position = Vector3(-2.71,1.986,2.71)
	g.cam.look_at(Vector3(-1.975,1.215,6.91))
	g.decide(0,"pose/14")
	for i in 48:
		await physics_frame
		g.tick(1.0/60)
		a.react(g)
	check(not a.busy and a.next_duo==0,"no capture after disabling auto")
	g.decide(0,"pose/0")
	a.react(g)
	a.toggle_auto()
	a.frame_style = 0
	for i in 3:
		a.next_duo = 0
		var action: int = [14,13,16][i]
		g.decide(0,"pose/%d"%action)
		for frame in (48 if i==0 else 69):
			await physics_frame
			g.tick(1.0/60)
			g.animate(1.0/60)
			a.react(g)
			if frame==34:
				check(a.next_duo==0,"no early shutter")
		check(a.next_duo>Time.get_ticks_msec(),"one shot for active pose")
		check(a.moment(g).is_empty(),"no repeat for held pose")
		while a.busy:
			await process_frame
		if gpu:
			a.toggle()
			while a.loading_local: await process_frame
			check(a.file_list.size()==i+1,"automatic photo count for "+str(i))
			if a.file_list.size()==i+1:
				var stem: String = a.file_list[0].trim_suffix("_frame.png")
				var data = JSON.parse_string(FileAccess.get_file_as_string(stem+".json"))
				check(data.frame==a.THEMES[i] and data.job=="꿀바람 마을" and data.date.left(10)==stem.get_base_dir().get_file(),"frame and local date")
				var frame_file := Image.load_from_file(stem+"_frame.png")
				check(frame_file.get_size()==Vector2i(1536,1056) and FileAccess.file_exists(stem+"_original.png"),"both images saved")
				frame_file.save_png("res://.tests/memory%d.png"%i)
				var digest := FileAccess.get_md5(stem+"_original.png")
				var old := FileAccess.get_md5(stem+"_frame.png")
				var note := "따치와 뭉치의 첫 드라이브" if not i else "예쁜 해 질 녘에 같이 하던 우리 마을 대청소 오늘도 즐거웠다 드라이브!"
				a.date_field.text = "2023-02-29"
				await a.save_edit()
				check(FileAccess.get_md5(stem+"_frame.png")==old and not a.busy,"invalid edit leaves frame alone")
				a.date_field.text = "2028-02-29"
				a.time_field.text = "21:04:17"
				a.memo_field.text = note
				a.preview_edit(note)
				check(a.draft.visible and a.draft.desc==note and a.draft.when.ends_with("21:04:17"),"live edit preview")
				a.advance(1)
				a.toggle()
				while a.loading_local: await process_frame
				check(a.screen.visible and a.moment_index==0 and a.memo_field.text==note,"protect unsaved draft")
				await a.save_edit()
				check(not a.busy and FileAccess.get_md5(stem+"_original.png")==digest,"photo is immutable")
				check(FileAccess.get_md5(stem+"_frame.png")!=old,"frame refreshed")
				a.toggle()
				while a.loading_local: await process_frame
				a.toggle()
				while a.loading_local: await process_frame
				check(a.details.date=="2028-02-29 21:04:17" and a.details.captured_at==data.date and a.details.memo==note and a.details.frame==data.frame,"edit survives reopen")
				check(a.memo_field.text==note and a.time_field.text=="21:04:17","entry text")
				a.reset_stamp()
				check(a.date_field.text==data.date.left(10) and a.time_field.text==data.date.right(8) and a.memo_field.text==note,"reset editable timestamp")
				a.memo_field.text = "discard"
				a.load_details()
				check(a.memo_field.text==note,"revert unsaved changes")
				if i==0:
					a.react(g)
					g.field_ui(0.0)
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://.tests/album_edit.png")

			a.toggle()
			while a.loading_local: await process_frame
		a.cycle_theme()
		g.decide(0,"pose/0")
		a.react(g)
		await physics_frame
	for id in [15,17,18,19]:
		g.playtime.kind = [id,id]
		g.playtime.time = [1.2,1.2]
		a.last_duo = 0
		check(a.moment(g).is_empty(),"recent couple action suppresses duplicates")
		a.last_duo = 0
		a.next_duo = 0
		check(not a.moment(g).is_empty(),"paired moment "+str(id))
	g.playtime.reset()
	g.online = false
	g.started = false
	if not failures:
		print("PASS seven duo triggers, photo cooldown, preference reload and three styles, rendered=",gpu)
	quit(int(failures>0))
