extends "res://net/session.gd"
var cam := Camera3D.new()
var ui := CanvasLayer.new()
var font := SystemFont.new()
var menu: Panel
var hud: Panel
var ledger: Panel
var rows: Label
var cash: Label
var hint: Label
var info: Label
var ip: LineEdit
var tags := []
var code_field: LineEdit
var host_button: Button
var paste_button: Button
var join_button: Button
var manual_button: Button
var manual: Panel
var manual_note: Label
var waiting_ui: Panel
var wait_title: Label
var wait_text: Label
var code_label: Label
var copy_button: Button
var room_ui: Panel
var room_status: Label
var leave: Button
var leave_until := 0
var page := 0
var test_path := OS.get_environment("CH_TEST_INVITE")
var args := OS.get_cmdline_user_args()
var test := "--smoke" in args
var test_phase := 0
var test_clock := 0.0
var test_age := 0.0


func panel(x: int,y: int,w: int,h: int) -> Panel:
	var box_ui := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("fffaedfa")
	style.set_corner_radius_all(19)
	style.shadow_color = Color("51322432")
	style.shadow_size = 8
	box_ui.add_theme_stylebox_override("panel",style)
	box_ui.position = Vector2(x,y)
	box_ui.size = Vector2(w,h)
	ui.add_child(box_ui)
	return box_ui

func label_at(base: Node, s: String, x: int, y: int, size: int, color := DARK) -> Label:
	var l := Label.new()
	l.text = s
	l.position = Vector2(x,y)
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	base.add_child(l)
	return l

func btn(base: Node, s: String, x: int,y: int,w: int, fn: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.size = Vector2(w,45)
	b.position = Vector2(x,y)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",17)
	for key in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("226b64" if key == "normal" else "bd5834")
		style.set_corner_radius_all(11)
		b.add_theme_stylebox_override(key,style)
	b.pressed.connect(fn)
	base.add_child(b)
	return b

func _ready() -> void:
	font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	add_child(ui)
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 19
	cam.position = Vector3(-4,14,12.4)
	cam.rotation_degrees.x = -46
	create_game(false)
	if test:
		book.path = "user://test_"+str(OS.get_process_id())+".json"

		players[0].position = players[1].position+Vector3.RIGHT
		act(0,"pull")
		var ok: bool = pulling[0]
		act(1,"jump")
		ok = ok and not pulling[0] and impulses[1].y > 0
		act(0,"punch")
		if not ok or hit[1] <= 0 or impulses[1].x >= 0:
			get_tree().quit(1)
			return
		reset_yard()
		print("PASS pull, escape, punch")
	sofa.freeze = true
	init_link()
	invitation_ready.connect(show_invite)
	joined.connect(enter)
	waiting_again.connect(show_again)
	left.connect(show_menu)
	book_changed.connect(refresh_book)
	build_menu()
	room_ui = panel(965,648,295,58)
	room_status = label_at(room_ui,"",18,17,16,"24645e")
	leave = btn(room_ui,"방 나가기",155,6,128,leave_button)
	room_ui.hide()
	hud = panel(20,18,1240,82)
	hud.hide()
	hint = label_at(hud,"",22,11,20)
	label_at(hud,"WASD  이동·운전     F  잡기/놓기     E  탑승/하차     G  펀치     H  머리채     Space  점프     R  재시작",22,48,15,"725749")
	cash = label_at(hud,"",940,25,20,"17635b")
	btn(hud,"가계부  B",1101,18,120,toggle_book)
	for i in 2:
		var tag := label_at(ui,"",0,0,17,"fffaf1")
		tag.add_theme_color_override("font_outline_color",Color(DARK))
		tag.add_theme_constant_override("outline_size",6)
		tags.append(tag)
	ledger = panel(260,112,760,566)
	ledger.hide()
	label_at(ledger,"우리 집 가계부",28,19,29)
	btn(ledger,"닫기",640,20,92,toggle_book)
	label_at(ledger,"호스트 날짜·시간                 담당            내역                      수입/지출         잔액",30,91,16,"965333")
	rows = label_at(ledger,"",30,126,17)
	rows.add_theme_constant_override("line_spacing",10)
	btn(ledger,"최근",29,355,90,change_page.bind(-1))
	btn(ledger,"이전",130,355,90,change_page.bind(1))
	label_at(ledger,"공동 상점    ·    구매 즉시 두 사람에게 적용",28,420,19)
	for i in 3:
		btn(ledger,Wallet.ITEMS[i]+"  "+str(Wallet.COST[i]),28+237*i,471,228,buy.bind(i))
	if "--capture" in args:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview.png")
		get_tree().quit()
	if test and "--host" in args:
		connecting(true,"" if "--internet" in args else "127.0.0.1")
	if test and "--guest" in args:
		connecting(false,FileAccess.get_file_as_string(test_path))

func build_menu() -> void:
	menu = panel(50,68,498,584)
	label_at(menu,"CATCH   /   HUNNY      •      01    빵집 이사",32,29,16,"a3542e")
	label_at(menu,"Catch hunny",28,60,52)
	label_at(menu,"둘이 드는 소파 하나, 같이 꾸미는 우리 집.",32,148,19)
	host_button = btn(menu,"온라인 방 만들기     ·     1P",32,203,434,host_game)
	label_at(menu,"초대받았다면",32,279,17,"765240")
	code_field = LineEdit.new()
	code_field.placeholder_text = "초대 코드 붙여넣기"
	code_field.max_length = 64
	code_field.position = Vector2(32,313)
	code_field.size = Vector2(434,46)
	code_field.add_theme_font_override("font",font)
	code_field.add_theme_font_size_override("font_size",16)
	code_field.text_submitted.connect(func(_s): join_game())
	menu.add_child(code_field)
	paste_button = btn(menu,"붙여넣기",32,372,130,paste_code)
	join_button = btn(menu,"참가하기     ·     2P",174,372,292,join_game)
	info = label_at(menu,"방을 만든 사람의 PC에 가계부가 저장돼요.",32,445,16,"7b553d")
	info.size.x = 440
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	manual_button = btn(menu,"직접 연결 설정",32,509,178,show_direct)
	label_at(menu,"온라인 2인   /   v0.3",302,521,15,"946849")
	manual = panel(50,130,498,446)
	manual.hide()
	label_at(manual,"직접 연결  ·  선택 사항",30,29,27)
	label_at(manual,"자동 연결이 안 될 때만 사용하세요.\n다른 집이라면 호스트 쪽 UDP 27561을 전달한 뒤\n공인 IPv4를 입력하세요. 같은 집은 내부 IP면 돼요.",30,91,17)
	ip = LineEdit.new()
	ip.position = Vector2(30,204)
	ip.size = Vector2(436,44)
	ip.placeholder_text = "IPv4"
	manual.add_child(ip)
	manual_note = label_at(manual,"직접 연결 초대 코드에는 주소가 포함돼요.\n함께할 사람에게만 보내세요.",30,266,16,"9f4b31")
	btn(manual,"돌아가기",30,357,135,func(): manual.hide(); menu.show())
	btn(manual,"직접 연결 방 만들기",178,357,288,host_direct)
	waiting_ui = panel(50,141,534,437)
	waiting_ui.hide()
	label_at(waiting_ui,"CATCH   /   HUNNY       •       ONLINE",30,32,15,"a3542e")
	wait_title = label_at(waiting_ui,"둘만의 방을 준비하고 있어요",28,80,27)
	wait_text = label_at(waiting_ui,"",31,149,17,"785743")
	code_label = label_at(waiting_ui,"",31,223,19,"15685e")
	copy_button = btn(waiting_ui,"초대 코드 복사",30,286,465,copy_code)
	btn(waiting_ui,"처음으로",30,362,137,func(): leave_room())
	label_at(waiting_ui,"코드는 함께할 사람에게만 보내세요",225,375,14,"805648")

func paste_code() -> void:
	code_field.text = DisplayServer.clipboard_get().strip_edges().left(64)
	code_field.grab_focus()
	code_field.caret_column = code_field.text.length()

func show_direct() -> void:
	menu.hide()
	manual.show()
	if ip.text.is_empty():
		for addr in IP.get_local_addresses():
			if addr.begins_with("192.168.") or addr.begins_with("10."):
				ip.text = addr
				break

func host_direct() -> void:
	if not ip.text.strip_edges().is_valid_ip_address() or ip.text.contains(":"):
		manual_note.text = "올바른 IPv4 주소를 입력하세요."
		return
	connecting(true,ip.text.strip_edges())

func host_game() -> void:
	connecting(true,"")

func join_game() -> void:
	var text := code_field.text.strip_edges()
	if text.is_empty():
		info.text = "상대가 보내 준 코드를 먼저 붙여넣어 주세요."
		code_field.grab_focus()
		return
	connecting(false,text)

func connecting(host: bool, text: String) -> void:
	code_field.release_focus()
	ip.release_focus()
	menu.hide()
	manual.hide()
	waiting_ui.show()
	wait_title.text = "두 사람의 방을 만들고 있어요" if host else "초대장을 확인하고 있어요"
	wait_text.text = "연결에 잠시 시간이 걸릴 수 있어요."
	copy_button.hide()
	code_label.text = ""
	open_room(host,text)

func show_invite() -> void:
	wait_title.text = "같이할 사람을 초대하세요"
	wait_text.text = "상대가 초대 코드를 붙여넣으면 바로 시작해요.\n이 화면을 닫으면 방도 사라져요."
	copy_button.text = "초대 코드 복사"
	code_label.text = room_code
	copy_button.show()
	if test and not test_path.is_empty():
		var f := FileAccess.open(test_path,FileAccess.WRITE)
		f.store_string(room_code)
		f.close()

func copy_code() -> void:
	DisplayServer.clipboard_set(room_code)
	copy_button.text = "복사했어요!  상대에게 보내 주세요"

func show_again() -> void:
	hud.hide()
	ledger.hide()
	room_ui.hide()
	waiting_ui.show()
	show_invite()
	wait_title.text = "잠깐, 친구의 연결이 끊겼어요"
	wait_text.text = "같은 코드를 쓰면 하던 곳에서 다시 시작해요."

func enter() -> void:
	menu.hide()
	manual.hide()
	waiting_ui.hide()
	hud.show()
	room_ui.show()
	cam.size = 18
	cam.position = Vector3(0,15,14)
	page = 0
	refresh_book()

func show_menu(reason: String) -> void:
	var messages := {
		"code":"초대 코드가 맞지 않아요. 복사한 코드를 확인하세요.",
		"version":"서로 같은 버전의 게임을 사용해 주세요.",
		"full":"이미 두 명이 함께하고 있는 방이에요.",
		"lost":"연결이 끊겼어요. 같은 코드로 다시 참가할 수 있어요.",
		"address":"직접 연결 주소가 올바르지 않아요.",
		"runtime":"실행 파일이 빠졌어요. ZIP 전체를 다시 풀어 주세요.",
		"helper":"연결 도우미를 실행할 수 없어요. 실행 폴더를 확인하세요.",
		"relay":"온라인 방 생성 실패. 잠시 뒤 다시 시도하거나 직접 연결을 사용하세요.",
		"offline":"방이 닫혔거나 연결되지 않아요. 호스트에게 새 코드를 요청하세요.",
		"port":"UDP 27561 사용 중입니다. 기존 방을 닫은 뒤 다시 시도하세요.",
		"region":"지원하지 않는 중계 지역이에요. 직접 연결도 가능해요.",
		"packet":"연결 데이터 오류. 같은 버전으로 다시 실행해 주세요."}
	if test and reason and test_phase < 10:
		print("FAIL connection: ",reason)
		get_tree().quit(1)
	hud.hide()
	ledger.hide()
	room_ui.hide()
	manual.hide()
	waiting_ui.hide()
	menu.show()
	cam.size = 19
	cam.position = Vector3(-4,14,12.4)
	info.text = messages.get(reason,"방을 만든 사람의 PC에 가계부가 저장돼요.")

func leave_button() -> void:
	if Time.get_ticks_msec() < leave_until:
		leave_until = 0
		leave_room()
	else:
		leave_until = Time.get_ticks_msec()+3000

func change_page(d: int) -> void:
	page = clampi(page+d,0,maxi(0,ceili(book.data.rows.size()/7.0)-1))
	refresh_book()

func toggle_book() -> void:
	ledger.visible = not ledger.visible
	page = 0
	refresh_book()

func refresh_book() -> void:
	cash.text = "%d 꿀" % book.data.cash
	rows.text = "아직 거래가 없어요. 첫 배송은 360꿀!" if book.data.rows.is_empty() else ""
	for r in book.data.rows.slice(page*7,page*7+7):
		rows.text += "%s       %dP       %-16s        %+d          %d\n" % [r[0],r[1]+1,r[2],r[3],r[4]]
	for child in ledger.get_children():
		if child is Button and child.position.y>450:
			var id := roundi((child.position.x-28)/237)
			child.disabled = id in book.data.owned or book.data.cash < Wallet.COST[id]
			child.text = Wallet.ITEMS[id]+("  ✓" if id in book.data.owned else "  %d꿀"%Wallet.COST[id])

func buy(id: int) -> void:
	request("buy"+str(id))

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and e.keycode==KEY_ESCAPE and waiting_ui.visible:
		leave_room()
		return
	if not e.pressed or e.echo or not hud.visible:
		return
	if e.keycode == KEY_B or (ledger.visible and e.keycode == KEY_ESCAPE):
		toggle_book()
	elif not ledger.visible:
		var keys := {KEY_F:"grab",KEY_G:"punch",KEY_H:"pull",KEY_E:"ride",KEY_SPACE:"jump",KEY_R:"reset"}
		if keys.has(e.keycode):
			request(keys[e.keycode])

func _physics_process(dt: float) -> void:
	link.poll()
	if test:
		smoke(dt)
	if not hud.visible:
		return
	if not test:
		motion[my] = Vector2.ZERO if ledger.visible else Vector2(
			int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
			int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).limit_length()
	if online:
		simulate(dt)

func prompt() -> String:
	if save_error or not book.writable:
		return "가계부 저장 오류  ·  호스트의 저장 폴더를 확인하세요"
	if my==1 and Time.get_ticks_msec()-last_frame > 950:
		return "상대의 신호를 기다리고 있어요…"
	if finished:
		return "빵집 도착!   +360꿀    •    B로 쇼핑하거나 R로 한 번 더 배송해요"
	if seat[my]:
		if my != driver:
			return "조수석    •    정차 후 E로 내려요"
		return "운전석    •    W 가속   S 후진   A/D 조향    |    초록 깃발 사이에 정차하세요" if belted else "정차 후 E로 내려서 먼저 소파를 실어 주세요"
	if belted:
		return "고정 완료!    •    트럭 옆에서 E로 탑승하세요. 먼저 탄 사람이 운전해요"
	if carried[my]:
		if not carried[1-my]:
			return "반대쪽 사람이 F로 잡을 때까지 기다려요"
		var dz := truck.to_local(sofa.position).z-1.05
		if absf(dz)<0.65:
			return "지금!   이동을 멈추고 둘 다 F로 내려놓으세요"
		var toward := truck.global_position - sofa.global_position + truck.basis.z*1.05
		var key := ("D" if toward.x>0 else "A") if absf(toward.x)>absf(toward.z) else ("W" if toward.z<0 else "S")
		return "함께 %s로 트럭 양옆을 따라 걸어요    •    적재함 중심까지 %.1f m"%[key,Vector2(toward.x,toward.z).length()]
	return "소파 양끝의 노란 점 옆에서 각자 F를 눌러요    •    첫 배송  360꿀"

func _process(dt: float) -> void:
	if my == 1 and target.size():
		var nodes := [players[0],players[1],truck,sofa]
		for i in 4:
			nodes[i].transform = nodes[i].transform.interpolate_with(target[i],1-exp(-24*dt))
	animate(dt)
	if not hud.visible:
		for tag in tags:
			tag.hide()
		return
	hint.text = prompt()
	room_status.text = quality
	leave.text = "정말 나가기?" if Time.get_ticks_msec()<leave_until else "방 나가기"
	var focus := players[my].position
	if seat[my]:
		focus = truck.position - truck.basis.z*2
	elif not belted:
		focus = focus.lerp(sofa.position,0.32) + Vector3(0,0,-1.55)
	cam.position = cam.position.lerp(focus+Vector3(0,15,14),1-exp(-6*dt))
	for i in 2:
		tags[i].visible = not ledger.visible and (i == my or online)
		tags[i].text = str(i+1)+"P"+("  나" if i==my else "")
		tags[i].position = cam.unproject_position(players[i].position+Vector3.UP*2.17)-Vector2(16,12)

func smoke(dt: float) -> void:
	test_age += dt
	if test_age>65:
		print("FAIL phase ",test_phase," ",sofa.position, " truck ",truck.position," wallet ",book.data)
		get_tree().quit(1)
		return
	if not online and test_phase < 10:
		return
	test_clock += dt
	if my == 0 and Engine.get_physics_frames()%45 == 0:
		print(test_phase," ",players[0].position," ",players[1].position," sofa ",sofa.position," ",carried," truck ",truck.position," belts ",belted)
	match test_phase:
		0:
			if test_clock>0.7+my*1.2:
				request("grab")
				test_phase = 1
		1:
			if carried[0] and carried[1] and sofa.position.y>1.58:
				motion[my] = Vector2.UP
				test_phase = 2
		2:
			if players[my].position.z < -1.8:
				motion[my] = Vector2.ZERO
				test_clock = 0
				test_phase = 3
		3:
			if test_clock>0.6+my*0.6:
				request("grab")
				test_phase = 4
		4:
			if belted:
				test_clock = 0
				test_phase = 5
		5:
			if test_clock>0.2+my*0.4:
				request("ride")
				test_phase = 6
		6:
			if seat[0] and seat[1]:
				if driver == my:
					motion[my] = Vector2.UP
				test_phase = 7
		7:
			if truck.position.z < -18.5:
				motion[my] = Vector2.ZERO
				test_phase = 8
		8:
			if finished and book.data.cash>=240:
				request("buy"+str(my))
				test_phase = 9
		9:
			if book.data.cash==150 and book.data.rows.size()==3:
				test_clock = 0
				test_phase = 10
		10:
			if test_clock > 0.8-my*0.4:
				if my==0:
					var saved = Wallet.new()
					saved.path = book.path
					saved.load_book()
					if saved.data.cash != 150 or saved.record(0,0) or saved.record(1,2):
						get_tree().quit(1)
						return
				print("PASS 2PC delivery and ledger ",book.data)
				get_tree().quit(0)
