extends RefCounted
## Game accounts are unrelated to the database administrator or a PC login.
var g
var cloud
var box: Panel
var ident: LineEdit
var secret: LineEdit
var again: LineEdit
var remember: CheckBox
var send: Button
var change: Button
var heading: Label
var note: Label
var logout: Button
var create := false
var busy := false
var secure := false

func field(text: String,y: int,hidden: bool) -> LineEdit:
	var f := LineEdit.new()
	g.style_input(f)
	f.placeholder_text = text
	f.position = Vector2(33,y)
	f.size = Vector2(432,48)
	f.secret = hidden
	f.max_length = 72 if hidden else 20
	f.add_theme_font_size_override("font_size",16)
	box.add_child(f)
	return f

func setup(game,service):
	g = game
	cloud = service
	box = g.panel(51,56,498,608)
	g.foyer.header(box,0,"온라인   /   꿀바람 마을")
	heading = g.label_at(box,"",31,77,31)
	g.label_at(box,"같이 온 두 사람이 꾸민 마을에서 이어서 놀아요.",33,132,16,"705343")
	ident = field("게임 아이디   ·   한글, 영문, 숫자, 밑줄",170,false)
	secret = field("비밀번호   ·   8자 이상",229,true)
	again = field("비밀번호 한 번 더",288,true)
	ident.text_submitted.connect(func(_s): secret.grab_focus())
	secret.text_submitted.connect(func(_s):
		if create:
			again.grab_focus()
		else:
			submit())
	again.text_submitted.connect(func(_s): submit())
	remember = CheckBox.new()
	remember.text = "이 PC에서 로그인 유지  ·  30일"
	remember.position = Vector2(29,345)
	remember.size = Vector2(426,32)
	remember.add_theme_font_override("font",g.font)
	remember.add_theme_font_size_override("font_size",16)
	for style in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		remember.add_theme_color_override(style,Color("25635d"))
	box.add_child(remember)
	note = g.label_at(box,"",33,377,14,"815236")
	note.size = Vector2(431,67)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	send = g.foyer.action(g.btn(box,"로그인",33,439,242,submit),0,51,18)
	change = g.foyer.action(g.btn(box,"처음 등록",287,439,178,swap),1,51,16)
	logout = g.foyer.action(g.btn(g.menu,"로그아웃",337,79,129,sign_out),1,42,15)
	g.menu.hide()
	secure = OS.get_name()=="Windows" and FileAccess.file_exists("res://runtime/python.exe") and not "--test-accounts" in g.args
	remember.visible = secure
	show_login()
	if secure:
		restore()

func vault(action: String) -> String:
	# Plaintext is never passed in the process command line or a file.
	if not secure:
		return "-"
	var cmd := ProjectSettings.globalize_path("res://runtime/python.exe")
	var argv := ["-I","-B",ProjectSettings.globalize_path("res://net/vault.py")]
	if "--test-accounts" in g.args:
		argv.append("--isolated-test")
	var pipe := OS.execute_with_pipe(cmd,argv,true)
	if not pipe.has("stdio"):
		return "-"
	var io: FileAccess = pipe.stdio
	io.store_line(action)
	io.flush()
	var data := io.get_line().strip_edges()
	io.close()
	return data

func lock(on: bool):
	busy = on
	g.foyer.lock(on)
	send.disabled = on
	change.disabled = on
	remember.disabled = on
	send.text = "잠시만요…" if on else ("계정 만들기" if create else "로그인")
	ident.editable = not on
	secret.editable = not on
	again.editable = not on
	logout.disabled = on

func show_login(reason:=""):
	g.menu.hide()
	box.show()
	lock(false)
	create = false
	redraw()
	if reason:
		note.text = cloud.NOTES.get(reason,reason)

func redraw():
	heading.text = "새 계정 만들기" if create else "우리 동네로 돌아가기"
	change.text = "로그인으로" if create else "처음 등록"
	send.text = "계정 만들기" if create else "로그인"
	note.text = "다른 곳에서 쓰지 않는 비밀번호로 만들어 주세요.\n비밀번호 찾기는 지원하지 않으니 안전하게 보관해 주세요." if create else "처음이라면 각자 게임 전용 계정을 만들어 주세요.\n새로 촬영한 사진은 내 계정의 온라인 앨범에 저장돼요."
	again.visible = create
	secret.text = ""
	again.text = ""
	if box.visible: ident.grab_focus()
	remember.position.y = 342 if create else 292
	note.position.y = 379 if create else 350

func swap():
	if not busy:
		create = not create
		redraw()

func restore():
	var t := vault("read")
	if t.length()!=64 or not t.is_valid_hex_number(false):
		return
	lock(true)
	note.text = "저장한 로그인을 확인하고 있어요."
	var d: Dictionary = await cloud.query("session",{"p_token":t,"p_logout":false})
	if d.has("error"):
		if d.error=="session":
			vault("clear")
		show_login(d.error)
		return
	remember.button_pressed = true
	show_account(t,d.handle)

func show_account(t: String,handle: String):
	cloud.token = t
	cloud.handle = handle
	lock(false)
	secret.text = ""
	again.text = ""
	box.hide()
	g.menu.show()
	g.info.text = welcome()
	if g.album.remote:
		g.album.remote.activate()

func welcome() -> String:
	return "%s 님   ·   두 사람의 마을이 온라인에 저장돼요."%cloud.handle

func submit():
	if busy or not box.visible:
		return
	if create and secret.text!=again.text:
		note.text = "비밀번호가 서로 달라요. 다시 한 번 확인해 주세요."
		return
	var name0 := ident.text.strip_edges()
	if name0.length()<3 or secret.text.length()<8 or secret.text.to_utf8_buffer().size()>72:
		note.text = "아이디는 3~20자, 비밀번호는 8자 이상으로 정해 주세요.\n비밀번호는 한글 24자 또는 영문 72자까지 가능해요."
		return
	lock(true)
	note.text = "계정을 확인하고 있어요."
	var d: Dictionary = await cloud.query("account",{"p_handle":name0,"p_password":secret.text,"p_create":create})
	lock(false)
	if d.has("error"):
		note.text = cloud.NOTES.get(d.error,"계정을 확인할 수 없어요.")
		return
	show_account(d.token,d.handle)
	if remember.button_pressed:
		if vault("save "+d.token)!="ok":
			g.info.text = "로그인했어요. 이 PC에는 로그인을 유지하지 못했어요."
	elif secure:
		vault("clear")

func sign_out():
	if busy or cloud.finishing or g.started:
		return
	if g.album.remote and (g.album.busy or g.album.remote.jobs):
		g.info.text = "앨범을 동기화하고 있어요. 잠시 뒤 로그아웃해 주세요."
		return
	lock(true)
	var t: String = cloud.token
	if secure:
		vault("clear")
	cloud.token = ""
	cloud.handle = ""
	if g.album.remote:
		g.album.remote.reset()
	ident.text = ""
	g.clear_retry(true)
	remember.button_pressed = false
	show_login()
	if t:
		await cloud.query("session",{"p_token":t,"p_logout":true})
