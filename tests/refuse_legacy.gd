extends SceneTree
## Run only with tests/migration20.py against a disposable 1.2 project.
const Game = preload("res://yard.gd")
const Service = preload("res://net/service.gd")
var g := Game.new()

func _initialize():
	call_deferred("start")

func fail(note: String):
	printerr("FAIL legacy ",note)
	quit(1)

func start():
	var args := OS.get_cmdline_user_args()
	if "--old-client" not in args or not Service.URL.begins_with("http://127.0.0.1:") or ProjectSettings.get_setting("application/config/version")!="1.2.0":
		fail("needs local 1.2 fixture")
		return
	root.add_child(g)
	var acc = g.account
	acc.ident.text = OS.get_environment("CH_TEST_HANDLE")
	acc.secret.text = OS.get_environment("CH_TEST_PASSWORD")
	OS.unset_environment("CH_TEST_PASSWORD")
	await acc.submit()
	if not g.menu.visible or acc.box.visible or g.cloud.token.length()!=64:
		fail("account")
		return
	var host := "--host" in args
	var ticket := OS.get_environment("CH_TEST_INVITE")
	if host:
		g.invitation_ready.connect(func():
			var f := FileAccess.open(ticket,FileAccess.WRITE)
			f.store_string(g.room_code)
			f.close())
		g.connecting(true,"127.0.0.1")
	else:
		g.code_field.text = FileAccess.get_file_as_string(ticket)
		g.join_game()
	if not g.started:
		fail("not started")
		return
	var until := Time.get_ticks_msec()+35000
	while g.started or not g.menu.visible:
		if g.online or g.cloud.town or g.cloud.lease or Time.get_ticks_msec()>until:
			fail("entered, held lease, or timed out")
			return
		await process_frame
	if g.online or g.cloud.town or g.cloud.lease or g.cloud.queue or (host and g.info.text!=g.cloud.NOTES["version"]):
		fail("unexpected title or write "+g.info.text)
		return
	await acc.sign_out()
	print("PASS obsolete pair stayed out")
	print("PASS cloud client clean shutdown")
	quit()
