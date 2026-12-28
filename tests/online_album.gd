extends SceneTree
## Live GPU + disposable account, isolated from a player's Credential Manager entry.
const Game = preload("res://yard.gd")
var g := Game.new()
var issues := 0
var a
var acc

func _initialize():
	call_deferred("start")

func check(ok: bool,what: String) -> bool:
	if not ok:
		printerr("FAIL ",what)
		issues += 1
	return ok

func wait_done():
	var mark := Time.get_ticks_msec()
	while a.busy or a.remote.jobs>0 or acc.busy:
		await process_frame
		if Time.get_ticks_msec()-mark>34000:
			check(false,"album timeout")
			break
	for i in 4:
		await RenderingServer.frame_post_draw

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	acc = g.account
	a = g.album
	if not "--test-accounts" in g.args or not acc.box or not a.remote:
		quit(1)
		return
	acc.secure = true
	acc.remember.visible = true
	acc.remember.button_pressed = true
	acc.vault("clear")
	if not check(acc.vault("read")=="-","empty test credential"):
		quit(1)
		return
	await wait_done()
	root.get_texture().get_image().save_png("res://.tests/view20_login.png")
	acc.swap()
	acc.ident.text = OS.get_environment("CH_TEST_HANDLE")
	acc.secret.text = OS.get_environment("CH_TEST_PASSWORD")
	acc.again.text = acc.secret.text
	OS.unset_environment("CH_TEST_PASSWORD")
	await acc.submit()
	await wait_done()
	if not check(g.cloud.token.length()==64 and acc.vault("read")==g.cloud.token and a.remote.ready,"sign-up, Windows credential and new gallery "+acc.note.text):
		acc.vault("clear")
		quit(1)
		return
	print("PASS sign-up, protected token and private gallery")
	a.folder = "res://.tests/neversaved_%d"%OS.get_process_id()
	g.book.path = a.folder+".json"
	g.online = true
	g.enter()
	g.configure_work(g.Job.VILLAGE,false)
	g.cam.follow(g,1)
	g._process(0.04)
	a.cycle_theme()
	await wait_done()
	check(not a.enabled,"new account explicit photos only")
	a.toggle_auto()
	await wait_done()
	check(a.enabled,"opt in")
	a.toggle_auto()
	await wait_done()
	await a.capture("우리 둘의 하루")
	await wait_done()
	if not check("저장했어요" in a.notice.text,"photo upload "+a.notice.text):
		acc.vault("clear")
		quit(1)
		return
	a.toggle()
	await wait_done()
	if not check(a.file_list.size()==1 and a.details.get("frame")=="꽃길","reading capture "+a.caption.text):
		acc.vault("clear")
		quit(1)
		return
	var stamp = a.details.captured_at
	var memory = a.file_list[0]
	var initial: Dictionary = await a.remote.query({"p_action":"fetch","p_id":memory})
	var proof: String = str(initial.get("image","")).sha256_text()
	check(initial.has("image") and not a.cards.local_only and not a.cards.loved,"fresh server photo, no local marker needed")
	await a.cards.heart()
	await wait_done()
	check(a.cards.loved and a.cards.listed.has(memory) and not a.cards.local_only,"instant private favourite")
	a.cards.cycle()
	var decoration: int = a.cards.icon
	check(decoration>0,"pick sticker after capture")
	a.date_field.text = "2026-02-14"
	a.time_field.text = "11:22:33"
	a.memo_field.text = "작은 트럭으로 시작한 우리 둘의 동네"
	a.preview_edit("")
	await a.save_edit()
	await wait_done()
	a.set_picture()
	await wait_done()
	check(a.details.get("date")=="2026-02-14 11:22:33","stored stamp")
	check(g.home.online_photo!=null and a.remote.display_id==memory,"picture selected")
	root.get_texture().get_image().save_png("res://.tests/view20_memories.png")
	a.toggle()
	g.online = false
	g.cloud.handle = ""
	g.cloud.token = ""
	a.remote.reset()
	a.cards.saved.clear()
	a.cards.loved = false
	a.cards.icon = 0
	check(a.cards.listed.is_empty() and a.file_list.is_empty(),"no stale index before restoring")
	await acc.restore()
	await wait_done()
	check(g.cloud.handle!="" and acc.remember.button_pressed,"restored session")
	check(g.home.online_photo!=null and not a.enabled and a.frame_style==1,"restored frame and prefs")
	a.toggle()
	await wait_done()
	check(a.details.get("captured_at")==stamp and a.details.get("date")=="2026-02-14 11:22:33" and a.details.get("memo")=="작은 트럭으로 시작한 우리 둘의 동네","restore timestamp and memo")
	check(a.cards.loved and a.cards.icon==decoration and a.cards.listed.has(memory) and not a.cards.local_only,"favourite, sticker and index restored from server")
	var after: Dictionary = await a.remote.query({"p_action":"fetch","p_id":memory})
	check(str(after.get("image","")).sha256_text()==proof and after.get("info",{}).get("favorite")==true and after.get("info",{}).get("sticker")==decoration,"photo bytes intact through online edits")
	check(not DirAccess.dir_exists_absolute(a.folder) and not FileAccess.file_exists(g.book.path),"no local writes")
	var wrong: Dictionary = await g.cloud.query("album",{"p_token":g.cloud.key(),"p_action":"fetch","p_id":memory})
	check(wrong.get("error")=="session","private photo")
	var stale: Dictionary = await a.remote.query({"p_action":"edit","p_info":a.details,"p_id":memory,"p_version":1})
	check(stale.get("error")=="changed","out-of-date edit rejected")
	a.remote.remove_one()
	await a.remote.remove_one()
	await wait_done()
	check(a.file_list.is_empty() and not g.home.online_photo,"explicit photo deletion")
	await acc.sign_out()
	await wait_done()
	check(acc.vault("read")=="-","signed-out credential cleared")
	g.sound.stop_all()
	for frame in 10: await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	if not issues:
		print("PASS online GPU capture, favourite, sticker, original bytes, date, time, Korean note, private original, frame, Windows re-login, conflicts, delete, logout and no local save")
	quit(int(issues!=0))
