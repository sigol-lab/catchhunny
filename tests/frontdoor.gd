extends "res://tests/road.gd"
## Display and input only. Credential manager, remote login and production
## data are never used, even when this test is run in a graphics process.
func start():
	if not "--test-accounts" in OS.get_cmdline_user_args() or "--tour" in OS.get_cmdline_user_args():
		quit(1)
		return
	g.book.memory_only = true
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.album.enabled = false
	var a = g.account
	check(a.box.visible and not a.secure and g.cloud.token=="" and not g.link.active,"isolated unsigned entrance")
	a.remember.visible = true
	await frames(8)
	await shot("30-login")
	click(a.change.global_position+Vector2(29,20))
	check(a.create and a.again.visible and a.again.secret and a.secret.secret,"click to first visit")
	a.ident.text = "달빛꿀벌"
	a.secret.text = "abcdefgh"
	a.again.text = "zzz"
	await shot("30-registration")
	click(a.change.global_position+Vector2(29,20))
	check(not a.again.visible and a.secret.text.is_empty() and a.again.text.is_empty() and not a.create,"secrets cleared on tab change")
	a.box.hide()
	g.menu.show()
	g.info.text = "달빛꿀벌 님   ·   두 사람의 마을이 온라인에 저장돼요."
	await frames(2)
	await shot("30-room")
	click(g.join_button.global_position+Vector2(18,19))
	check(g.code_field.has_focus() and not g.link.active and g.info.text.contains("코드"),"empty code, no connection")
	g.code_field.release_focus()
	g.info.text = ""
	g.retry_code = "TEST-LOCAL-ONLY"
	g.code_field.text = g.retry_code
	g.show_menu("lost")
	check(g.code_field.secret and g.join_button.text.contains("다시") and not g.link.active,"private retry offer without automatic connection")
	g.account.sign_out()
	check(g.retry_code=="" and g.code_field.text=="" and not g.code_field.secret,"no invitation left for the next account")
	g.account.box.hide()
	g.menu.hide()
	g.waiting_ui.show()
	g.awaiting_scene = true
	g.wait_title.text = "친구와 연결됐어요"
	g.wait_text.text = "두 사람이 있는 곳을 불러오고 있어요."
	g.copy_button.hide()
	await frames(4)
	await shot("30-wait")
	g.awaiting_scene = false
	check(not g.link.active and not g.online and g.cloud.token=="","never left the test")
	await end("local title, online form, register/cancel, credentials cleared, room focus and wait")
