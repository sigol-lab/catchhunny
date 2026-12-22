extends "res://play.gd"

const PORT := 27561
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
var my := 0
var guest := 0
var started := false
var online := false
var target := []
var last_move := 0
var page := 0
var last_action := 0
var args := OS.get_cmdline_user_args()
var test := "--smoke" in args
var test_phase := 0
var test_clock := 0.0
var test_age := 0.0
var port := PORT
var host_ips := ""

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
		port = 27562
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
	menu = panel(55,108,464,490)
	label_at(menu,"CATCH   /   HUNNY     •     01    빵집 이사",32,28,16,"a3542e")
	label_at(menu,"Catch hunny",30,65,49)
	label_at(menu,"소파 양쪽을 잡고, 함께 트럭까지!",32,147,20)
	btn(menu,"우리 집 열기    ·    1P",32,204,400,host_game)
	label_at(menu,"같은 네트워크에서 방을 연 PC의 IPv4 주소",32,279,16)
	ip = LineEdit.new()
	ip.position = Vector2(32,317)
	ip.size = Vector2(242,46)
	ip.placeholder_text = "192.168.0.12"
	ip.add_theme_font_size_override("font_size",18)
	menu.add_child(ip)
	btn(menu,"접속   ·   2P",285,317,147,join_game)
	info = label_at(menu,"각자 PC 한 대와 키보드가 필요해요.",32,394,16,"7b553d")
	ip.text_submitted.connect(func(_s): join_game())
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
	multiplayer.peer_connected.connect(connected)
	multiplayer.peer_disconnected.connect(disconnected)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(lost)
	if "--capture" in args:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview.png")
		get_tree().quit()
	if "--host" in args:
		host_game()
	if "--guest" in args:
		ip.text = "127.0.0.1"
		join_game()

func host_game() -> void:
	if started:
		return
	var peer := ENetMultiplayerPeer.new()
	if test:
		peer.set_bind_ip("127.0.0.1")
	var status := peer.create_server(port,1)
	if test: print('Host ',error_string(status))
	if status != OK:
		info.text = "방을 열지 못했어요. 중복 실행을 확인하세요."
		return
	multiplayer.multiplayer_peer = peer
	host_ips = local_ip()
	book.load_book()
	decorate()
	sofa.freeze = false
	started = true
	enter()

func enter() -> void:
	menu.hide()
	hud.show()
	cam.size = 18
	cam.position = Vector3(0,15,14)
	refresh_book()

func join_game() -> void:
	if started:
		return
	var addr := ip.text.strip_edges()
	if not addr.is_valid_ip_address():
		info.text = "방을 연 PC의 IP를 입력해 주세요."
		return
	var peer := ENetMultiplayerPeer.new()
	var status := peer.create_client(addr,port)
	if test: print('Guest ',error_string(status))
	if status != OK:
		failed()
		return
	sofa.freeze = true
	my = 1
	started = true
	multiplayer.multiplayer_peer = peer
	info.text = "연결하는 중…"
	ip.release_focus()

func connected(id: int) -> void:
	if my == 0:
		guest = id
		online = true
		sync_book()
	else:
		online = true
		enter()

func failed() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	my = 0
	started = false
	info.text = "연결 실패. IP와 방 상태를 확인해 주세요."

func disconnected(id: int) -> void:
	if my == 0 and guest == id:
		online = false
		guest = 0
		motion[1] = Vector2.ZERO
		carried[1] = 0
		pulling = [false,false]
		speed = 0

func lost() -> void:
	online = false
	target = []
	hud.hide()
	ledger.hide()
	menu.show()
	failed()
	info.text = "호스트 연결이 끊겼어요. 다시 접속할 수 있어요."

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

func sync_book() -> void:
	decorate()
	refresh_book()
	if guest:
		receive_book.rpc_id(guest,book.data)

@rpc("authority","call_remote","reliable")
func receive_book(data: Dictionary) -> void:
	book.data = data
	page = 0
	decorate()
	refresh_book()

func request(key: String) -> void:
	if my == 0:
		decide(0,key)
	elif online:
		command.rpc_id(1,key)

func decide(i: int,key: String) -> void:
	if key in ["buy0","buy1","buy2"]:
		var id := int(key.right(1))
		if book.record(i,id):
			sync_book()
		elif not book.writable or (id not in book.data.owned and book.data.cash >= Wallet.COST[id]):
			save_error = true
	else:
		act(i,key)

@rpc("any_peer","call_remote","reliable")
func command(key: String) -> void:
	if my != 0 or multiplayer.get_remote_sender_id()!=guest:
		return
	var now := Time.get_ticks_msec()
	if now-last_action >= 50:
		decide(1,key)
		last_action = now

@rpc("any_peer","call_remote","unreliable_ordered",1)
func steer(dir: Vector2) -> void:
	if my == 0 and multiplayer.get_remote_sender_id()==guest and dir.is_finite():
		motion[1] = dir.limit_length()
		last_move = Time.get_ticks_msec()

@rpc("authority","call_remote","unreliable_ordered",2)
func snapshot(s: Array) -> void:
	target = s
	carried = s[4]
	seat = s[5]
	driver = s[6]
	belted = s[7]
	finished = s[8]
	speed = s[9]
	motion[0] = s[10]
	hit = s[11]
	punch = s[12]
	pulling = s[13]
	save_error = s[14]

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo or not hud.visible:
		return
	if e.keycode == KEY_B or (ledger.visible and e.keycode == KEY_ESCAPE):
		toggle_book()
	elif not ledger.visible:
		var keys := {KEY_F:"grab",KEY_G:"punch",KEY_H:"pull",KEY_E:"ride",KEY_SPACE:"jump",KEY_R:"reset"}
		if keys.has(e.keycode):
			request(keys[e.keycode])

func _physics_process(dt: float) -> void:
	if test:
		smoke(dt)
	if not hud.visible:
		return
	if not test:
		motion[my] = Vector2.ZERO if ledger.visible else Vector2(
			int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
			int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).limit_length()
	if my == 0:
		if Time.get_ticks_msec()-last_move>350:
			motion[1] = Vector2.ZERO
		tick(dt)
		if online and Engine.get_physics_frames()%2 == 0:
			snapshot.rpc_id(guest,[players[0].transform,players[1].transform,truck.transform,sofa.transform,
				carried,seat,driver,belted,finished,speed,motion[0],hit,punch,pulling,save_error])
	elif online:
		steer.rpc_id(1,motion[1])

func local_ip() -> String:
	var ips := []
	for addr in IP.get_local_addresses():
		if addr.begins_with("192.168.") or addr.begins_with("10.") or addr.begins_with("172."):
			ips.append(addr)
	return "  /  ".join(ips.slice(0,3))

func prompt() -> String:
	if save_error or not book.writable:
		return "가계부 저장 오류  ·  호스트의 저장 폴더를 확인하세요"
	if not online:
		return "2P를 기다리는 중    •    내 IP   "+host_ips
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
	if test_age>23:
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
