extends SceneTree
## Four fresh Windows installations on one disposable local RPC server.
## Old clients edit the memo between a new client's edit and a clean login.
const Game = preload("res://yard.gd")
var g := Game.new()
var a
var acc
var errors := 0
var phase := ""

func _initialize():
	call_deferred("run")

func check(value: bool,condition: String) -> bool:
	if not value:
		printerr("FAIL album migration ",phase," ",condition)
		errors += 1
	return value

func settled():
	var deadline := Time.get_ticks_msec()+44000
	while a.busy or a.remote.jobs>0 or acc.busy:
		await process_frame
		if Time.get_ticks_msec()>deadline:
			check(false,"waiting for response")
			break
	for k in 5: await RenderingServer.frame_post_draw

func exercise():
	if phase=="legacy-shot": acc.swap()
	acc.ident.text = OS.get_environment("CH_TEST_HANDLE")
	acc.secret.text = OS.get_environment("CH_TEST_PASSWORD")
	acc.again.text = acc.secret.text
	OS.unset_environment("CH_TEST_PASSWORD")
	await acc.submit()
	await settled()
	if not check(g.cloud.token.length()==64 and a.remote.ready,"private session ready"): return
	g.online = true
	g.enter()
	g.configure_work(g.Job.VILLAGE,false)
	g.cam.follow(g,1)
	g._process(.035)
	await settled()
	if phase=="legacy-shot":
		await a.capture("우리 마을 첫 사진")
		await settled()
	a.toggle()
	await settled()
	if not check(a.file_list.size()==1 and not a.details.is_empty(),"one photo in album"): return
	var photo: String = a.file_list[0]
	if phase=="new-sticker":
		check(not a.cards.loved and a.cards.icon==0 and not a.cards.local_only,"legacy defaults")
		await a.cards.heart()
		await settled()
		a.cards.cycle()
		a.cards.cycle()
		a.memo_field.text = "소풍 가는 날"
		a.date_field.text = "2028-02-29"
		a.time_field.text = "17:46:51"
		a.preview_edit("")
		await a.save_edit()
		await settled()
		check(a.cards.loved and a.cards.icon==2 and a.cards.listed.has(photo),"new sticker and star")
	elif phase=="legacy-edit":
		check(a.details.get("date")=="2028-02-29 17:46:51" and a.details.get("memo")=="소풍 가는 날","old client reads new edit")
		a.memo_field.text = "우산을 놓고 왔어"
		a.preview_edit("")
		await a.save_edit()
		await settled()
		check(a.details.get("memo")=="우산을 놓고 왔어","old client writes memo")
	elif phase=="new-read":
		check(a.cards.loved and a.cards.icon==2 and not a.cards.local_only and a.cards.listed.has(photo),"new fields survive old client")
		check(a.details.get("memo")=="우산을 놓고 왔어" and a.details.get("date")=="2028-02-29 17:46:51","both edits on clean machine")
	a.toggle()
	g.online = false
	await acc.sign_out()
	await settled()
	check(g.cloud.token.is_empty(),"signed out")

func run():
	var args := OS.get_cmdline_user_args()
	phase = OS.get_environment("CH_ALBUM_PHASE")
	var service = load("res://net/service.gd")
	if not "--test-accounts" in args or not service.URL.begins_with("http://127.0.0.1:") or not phase in ["legacy-shot","legacy-edit","new-sticker","new-read"]:
		quit(2)
		return
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	a = g.album
	acc = g.account
	if check(not acc.secure and a.remote!=null,"local test credentials only"):
		await settled()
		await exercise()
	g.sound.stop_all()
	for tick in 4: await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	if not errors: print("PASS album migration ",phase)
	quit(int(errors>0))
