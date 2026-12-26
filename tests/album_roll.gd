extends "res://tests/click.gd"
## Actual game captures in a new practice folder. Never sign in, replace
## a player's photograph or change the active picture in their house.
var a
var count := 100
var headers := {}
var blocking := PackedInt64Array()
var ready := PackedInt64Array()
var first_memory := 0

func settle():
	var stamp := Time.get_ticks_msec()
	while a.busy or a.loading_local:
		if Time.get_ticks_msec()-stamp>8400:
			check(false,"album wait")
			return
		await process_frame

func capture_batch():
	var serial := 0
	for i in count:
		if i%10==0: key(KEY_F2)
		g.cam.yaw = float(i)*TAU/count
		g.cam.fresh = true
		a.frame_style = i%3
		await RenderingServer.frame_post_draw
		key(KEY_F12)
		check(a.busy,"manual key "+str(i))
		key(KEY_F12)
		if errors: return
		await settle()
		serial += 1
		check(not a.busy and g.ui.visible and a.notice.text.contains("저장했어요"),"one capture "+str(i)+" "+a.notice.text)
		if i==9: first_memory = OS.get_static_memory_usage()
		if serial%20==0:
			print("captured ",serial," mem MB ",snappedf(OS.get_static_memory_usage()/1048576.,.01)," orphans ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		if errors: return
	check(OS.get_static_memory_usage()<=first_memory*1.10,"bounded photo memory")

func browse():
	var ids := {}
	var cameras := [0,0]
	var themes := [0,0,0]
	var first := ""
	var original := ""
	var note := "해안도로 둘이서 한 바퀴"
	for i in count:
		var now := Time.get_ticks_usec()
		if i==0: key(KEY_P)
		else: a.advance(1)
		blocking.append(Time.get_ticks_usec()-now)
		await settle()
		ready.append(Time.get_ticks_usec()-now)
		check(a.screen.visible and a.file_list.size()==count and a.moment_index==i,"paging "+str([i,a.moment_index,a.file_list.size()]))
		if errors: return
		var file: String = a.file_list[i]
		var stem := file.trim_suffix("_frame.png")
		check(file.begins_with(a.folder+"/") and not ids.has(file),"distinct file")
		ids[file] = true
		check(a.slide.texture and a.slide.texture.get_size()==Vector2(1536,1056) and not a.details.is_empty(),"frame + metadata")
		if errors: return
		var saved = JSON.parse_string(FileAccess.get_file_as_string(stem+".json"))
		check(saved==a.details and FileAccess.file_exists(stem+"_original.png"),"matching metadata")
		check(saved.date==saved.captured_at and saved.unix==saved.captured_unix and saved.title==saved.memo,"initial metadata")
		cameras[int(saved.camera)-1] += 1
		themes[a.THEMES.find(saved.frame)] += 1
		if i==4:
			first = file
			original = FileAccess.get_md5(stem+"_original.png")
			a.memo_field.text = note
			a.date_field.text = "2028-02-29"
			a.time_field.text = "21:04"
			a.preview_edit("")
			check(a.draft.visible,"draft")
			a.advance(1)
			check(a.moment_index==i,"draft protects index")
			await a.save_edit()
			check(a.details.memo==note and a.details.date=="2028-02-29 21:04:00" and a.details.captured_at==saved.captured_at,"saved date and memo")
		if errors: return
		await process_frame
	check(ids.size()==count and cameras[0]>0 and cameras[1]>0 and themes.min()>0,"both cameras, three frames")
	print("photos ",ids.size()," cameras ",cameras," styles ",themes)
	key(KEY_P)
	key(KEY_P)
	await settle()
	for i in 4: a.advance(1)
	await settle()
	check(a.file_list[a.moment_index]==first and a.details.memo==note and not a.has_draft(),"after reopening")
	check(FileAccess.get_md5(first.trim_suffix("_frame.png")+"_original.png")==original,"immutable original")
	# An outstanding page must not be applied after close and reopen.
	a.advance(1)
	check(a.loading_local and a.save_button.disabled,"edit locked on pending read")
	key(KEY_P)
	check(not a.screen.visible and not a.loading_local,"cancel read")
	key(KEY_P)
	for k in 11: a.advance(-1)
	await settle()
	var expected: int = posmod(-11,count)
	check(a.screen.visible and a.moment_index==expected and not a.loading_local,"only newest page request")
	var file: String = a.file_list[expected]
	check(a.details==JSON.parse_string(FileAccess.get_file_as_string(file.trim_suffix("_frame.png")+".json")),"matching details after cancel")
	key(KEY_P)
	for data in [blocking,ready]:
		data.sort()
		print("page ","input" if data==blocking else "ready"," us median/p95/worst ",data[count/2],"/",data[count*95/100],"/",data[-1])

func start():
	if DisplayServer.get_name()=="headless": quit(1); return
	if "--short" in OS.get_cmdline_user_args(): count = 15
	set_meta("practice_job",40)
	root.add_child(g)
	a = g.album
	if not g.solo or g.cloud or a.remote or g.link.active:
		print("FAIL practice only")
		quit(1)
		return
	a.folder = "res://.tests/photos_%s_%s"%[OS.get_process_id(),Time.get_ticks_usec()]
	print("album ",a.folder)
	a.enabled = false
	for k in 10: await process_frame
	await capture_batch()
	if not errors: await browse()
	g.sound.stop_all()
	for k in 10: await process_frame
	if not errors: print("PASS ",count," captures, same-frame duplicates, browse all, edit, reopen and original preserved")
	quit(int(errors>0))
