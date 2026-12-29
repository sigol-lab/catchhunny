extends "res://net/session.gd"
const Room = preload("res://net/session.gd")
var cam := preload("res://camera_rig.gd").new()
var ui := CanvasLayer.new()
var town_editor := preload("res://village/editor.gd").new()
var planner := preload("res://home/planner.gd").new()
var home_button: Button
var closing := false
var account := preload("res://net/account.gd").new()
var minimap := preload("res://map.gd").new()
var day_badge := preload("res://village/day_badge.gd").new()
var timer_hint: Label
var sound := preload("res://audio.gd").new()
var album := preload("res://album.gd").new()
var font := SystemFont.new()
var foyer := preload("res://village/foyer.gd").new()
var menu: Panel
var hud: Panel
var drawer: Panel
const Hints = preload("res://jobs/hints.gd")
var book_button: Button
var panel_hold := 0.0
var mouse_hand := false
var key_hand := false
var binds := preload("res://controls.gd").new()
var wardrobe := preload("res://home/wardrobe.gd").new()
var compact := false
var ledger: Panel
var board: Panel
var dashboard := preload("res://jobs/dashboard.gd").new()
var gestures := preload("res://jobs/gestures.gd").new()
var motor_desk := preload("res://village/motor_desk.gd").new()
var arcade := preload("res://village/arcade.gd").new()
var dialogue := preload("res://village/dialogue.gd").new()
var task_button: Button
var guide := preload("res://village/guide.gd").new()
var rank_line: Label
var project_view: Panel
var road_hud := preload("res://village/driving_hud.gd").new()
var waybill := preload("res://village/waybill.gd").new()
var keys_label: Label
var rows: Label
var book_total: Label
var book_page: Label
var ledger_cells := []
var cash: Label
var hint: Label
var info: Label
var ip: LineEdit
var tags := []
var code_field: LineEdit
var host_button: Button
var paste_button: Button
var join_button: Button
var retry_code := ""
var manual_button: Button
var manual: Panel
var manual_note: Label
var waiting_ui: Panel
var awaiting_scene := false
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
var step_index := 0
var since_action := 0.0
var work_test := "--scenario=work" in args
var move_test := "--scenario=move20" in args or "--scenario=ivy" in args or "--scenario=hill" in args
var pilot
var trades_test := "--scenario=trades" in args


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
	b.add_theme_color_override("font_disabled_color",Color("776761"))
	var locked := StyleBoxFlat.new()
	locked.bg_color = Color("e7dfcc")
	locked.set_corner_radius_all(11)
	b.add_theme_stylebox_override("disabled",locked)
	for key in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("21635d" if key == "normal" else "93412a" if key=="pressed" else "ae512f")
		style.border_width_bottom = 1 if key=="pressed" else 3
		style.border_color = style.bg_color.darkened(.14)
		style.set_corner_radius_all(11)
		b.add_theme_stylebox_override(key,style)
	b.pressed.connect(sound.cue.bind("click",-25.0))
	b.pressed.connect(fn)
	base.add_child(b)
	return b

func open_practice(id:=Job.VILLAGE,layout:=0):
	if closing or (not solo and (started or (cloud and cloud.finishing))): return
	if solo and album.busy:
		album.announce("사진을 저장한 뒤 장소를 바꿔 주세요")
		return
	closing = true
	sound.stop_all()
	get_tree().set_meta("practice_job",id)
	get_tree().set_meta("practice_layout",layout)
	get_tree().call_deferred("reload_current_scene")

func _ready() -> void:
	if get_tree().has_meta("practice_job") or "--solo" in args:
		solo = preload("res://net/solo.gd").new()
		book.memory_only = true
		album.folder = "user://practice_albums"
		album.enabled = false
	elif duo_practice:
		book.memory_only = true
		album.folder = "user://duo_albums"
		album.picture_path = "user://duo_picture.txt"
		album.enabled = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().auto_accept_quit = false
	font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	add_child(sound)
	sound.setup()
	add_child(ui)
	add_child(cam)
	cam.menu_pose()
	create_game(false)
	setup_work()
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
	joined.connect(connected_crew)
	waiting_again.connect(show_again)
	left.connect(show_menu)
	book_changed.connect(refresh_book)
	build_menu()
	room_ui = panel(869,657,471,58)
	room_ui.scale = Vector2.ONE*0.84
	task_button = btn(room_ui,"마을 지도  M",12,6,151,dialogue.task)
	room_status = label_at(room_ui,"",180,17,16,"24645e")
	leave = btn(room_ui,"방 나가기",331,6,128,leave_button)
	room_ui.hide()
	hud = panel(16,12,1,1)
	hud.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_badge.setup(self)
	guide.setup(self)
	hud.hide()
	hint = label_at(hud,"",0,0,15,"fff4d2")
	keys_label = label_at(hud,"",0,0,15,"fffdf5")
	for line in [hint,keys_label]:
		var bg := StyleBoxFlat.new()
		bg.set_corner_radius_all(13)
		bg.bg_color = Color("152d34bd" if line==keys_label else "22413bd9")
		bg.set_content_margin_all(9)
		bg.content_margin_left = 17
		bg.content_margin_right = 17
		line.add_theme_stylebox_override("normal",bg)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.hide()
	drawer = panel(400,657,539,58)
	drawer.scale = Vector2.ONE*0.84
	drawer.hide()
	cash = label_at(drawer,"",17,17,17,"17635b")
	book_button = btn(drawer,"가계부  I",164,7,112,toggle_book)
	book_button.size.y = 44
	book_button.add_theme_font_size_override("font_size",15)
	for i in 2:
		var tag := label_at(ui,"",0,0,17,"fffaf1")
		tag.add_theme_color_override("font_outline_color",Color(DARK))
		tag.add_theme_constant_override("outline_size",5)
		tag.add_theme_color_override("font_color",Color(COATS[i]).lightened(0.49))
		tags.append(tag)
	ledger = panel(260,112,760,566)
	ledger.hide()
	preload("res://village/stationery.gd").attach(ledger,0)
	label_at(ledger,"우리 집 가계부",28,19,29)
	btn(ledger,"닫기",640,20,92,toggle_book)
	btn(ledger,"재건",526,20,101,func(): project_view.visible = not project_view.visible)
	book_total = label_at(ledger,"",298,28,20,"19695e")
	rank_line = label_at(ledger,"",29,56,14,"286c61")
	rank_line.mouse_filter = Control.MOUSE_FILTER_PASS
	book_page = label_at(ledger,"",277,367,15,"895639")
	var heads := ["거래 시각  ·  한국","담당","내역","증감","잔액"]
	var cols := [28,209,277,520,632]
	var widths := [176,60,238,91,98]
	for i in heads.size():
		var h := label_at(ledger,heads[i],cols[i],83,15,"855636")
		h.size.x = widths[i]
		if i>2:
			h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for j in 7:
		var cells := []
		for i in 5:
			var cell := label_at(ledger,"",cols[i],118+32*j,15 if i==0 else 16,"493c39")
			cell.size.x = widths[i]
			if i>2:
				cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cells.append(cell)
		ledger_cells.append(cells)
	rows = label_at(ledger,"",62,132,16,"765849")
	var welcome := StyleBoxFlat.new()
	welcome.bg_color = Color("fffaed")
	welcome.set_corner_radius_all(14)
	welcome.set_content_margin_all(12)
	rows.add_theme_stylebox_override("normal",welcome)
	btn(ledger,"최근",29,355,90,change_page.bind(-1))
	btn(ledger,"이전",130,355,90,change_page.bind(1))
	label_at(ledger,"공동 상점    ·    구매 즉시 두 사람에게 적용",28,420,19)
	for i in 3:
		btn(ledger,Wallet.ITEMS[i]+"  "+str(Wallet.COST[i]),28+237*i,471,228,buy.bind(i))
	home_button = btn(drawer,"집 꾸미기  B",385,7,141,open_design)
	home_button.size.y = 44
	home_button.add_theme_font_size_override("font_size",15)
	home_button.hide()
	dialogue.setup(self)
	waybill.setup(self)
	road_hud.setup(self)
	minimap.setup(self)
	timer_hint = label_at(room_ui,"",192,5,16,"24645e")
	room_status.position.y = 27
	room_status.add_theme_font_size_override("font_size",13)
	if not solo and not duo_practice and not test and not "--tour" in args and not "--capture" in args and (DisplayServer.get_name()!="headless" or "--test-accounts" in args):
		cloud = preload("res://net/cloud.gd").new()
		add_child(cloud)
	add_child(album)
	album.setup(self)
	planner.setup(self)
	town_editor.setup(self)
	motor_desk.setup(self)
	village.reply.connect(travel_notice)
	arcade.setup(self)
	gestures.setup(self)
	dashboard.setup(self)
	wardrobe.setup(self)
	life.setup(self)
	binds.setup(self)
	round_started.connect(show_work)
	home.prepare(self)
	preload("res://village/paint_start.gd").prepare(self)
	if solo:
		solo.setup(self)
		return
	if cloud:
		cloud.setup(self)
		account.setup(self,cloud)
		for panel_node in [account.box,menu]:
			foyer.practice(panel_node)
	if "--capture" in args:
		book.path = "res://.tests/demo_%d.json"%OS.get_process_id()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview.png")
		online = true
		quality = "시점 미리보기"
		enter()
		cam.follow(self,1.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/game.png")
		album.folder = "res://.tests/album"
		await album.capture("우리 둘의 하루")
		for j in [1,2,3,4,5,7,8,9,10,11,6]:
			configure_work(j,false)
			for frame in 4:
				await get_tree().physics_frame
			cam.follow(self,1)
			if moving_job() and absf(loads[0].position.y-route.start_map[0].y)<0.35:
				push_error("Missing sofa after changing jobs")
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://.tests/job%d.png"%j)
		book.record(1,-1,Job.BIG_MOVE)
		refresh_book()
		planner.open()
		planner.choose(0)
		planner.dye(5)
		planner.pointer = Vector2(655,522)
		planner.turn(1)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/layout.png")
		planner.clear_selection()
		planner.show_lots()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/expand.png")
		planner.purchase()
		book.record(0,-1,Job.BIG_WASH)
		planner.show_lots()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/grow.png")
		planner.purchase()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/both.png")
		planner.close()
		players[0].position = Vector3(-7.13,0.03,-4.03)
		players[1].position = Vector3(-8.68,0.03,-3.92)
		cam.start_view()
		cam.follow(self,1)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/living.png")
		home.issue(0,"night")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/night.png")
		var folder := album.folder.path_join(Time.get_date_string_from_system())
		var files := DirAccess.get_files_at(folder)
		files.sort()
		files.reverse()
		for picture in files:
			if picture.ends_with("_frame.png"):
				home.space.photo(folder.path_join(picture))
				break
		for i in 2:
			players[i].position = Vector3(-9.17+SIDES[i]*0.94,0.03,-5.37)
			home.sit(i)
		await get_tree().physics_frame
		await get_tree().physics_frame
		cam.start_view()
		cam.follow(self,1)
		ui.hide()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/couple.png")
		ui.show()
		dialogue.task()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.tests/visit.png")
		close_game()
	if test and "--host" in args:
		connecting(true,"" if "--internet" in args else "127.0.0.1")
	if test and "--guest" in args:
		connecting(false,FileAccess.get_file_as_string(test_path))

func travel_notice(message: String,_ok: bool):
	if not town_editor.active and not motor_desk.menu.visible:
		album.announce(message)
		if street_plot and message.contains("현장 입구"):
			visit.mark_exit(self)

func open_design():
	if board.visible or (arcade.menu.visible or motor_desk.menu.visible) or gestures.menu.visible or dashboard.menu.visible:
		return
	if job==Job.HOME:
		planner.open()
	elif current(my).on_road(my) and current(my)==self:
		town_editor.open()

func toggle_map(village_map:=false):
	if board.visible or ledger.visible or album.screen.visible:
		return
	if moving_job() or field_job() or street_plot:
		cam.release_cursor()
		minimap.wide = village_map
		if minimap.town_map() and not minimap.enlarged:
			minimap.atlas.open_for(self)
		minimap.enlarged = not minimap.enlarged
		mouse_hand = false

func talk_here() -> bool:
	if life.haul.busy(my): return life.intercept("grab")
	if life.outings.active(my): return life.intercept("grab")
	if life.rigging.armed(my) or life.at_kitchen(): return life.intercept("grab")
	return (in_village(my) and (motor_desk.open() or dialogue.talk() or arcade.open())) or life.intercept("grab")

func show_work() -> void:
	if life.journal and life.journal.visible: life.journal.close()
	if binds.visible():
		binds.close()
	key_hand = false
	if visit.arriving or visit.homeward:
		if not roster.second or current(my)==self:
			panel_hold = 0.0
		return
	mouse_hand = false
	panel_hold = 0.0
	planner.close()
	town_editor.close()
	motor_desk.close()
	arcade.reset()
	gestures.close()
	dashboard.close()
	album.screen.hide()
	dialogue.reset()
	ledger.hide()
	if not (visit.arriving or visit.homeward):
		cam.center()
	cam.fresh = true
	minimap.enlarged = false

var last_keys := ""
var last_bound := {}

func work_ui() -> void:
	var unit: Room = current(my)
	dialogue.update()
	task_button.text = "초대 도착" if votes[1-my]>=0 else ("의뢰 관리  Esc" if roster.busy(self) else "마을 지도  "+binds.label("map") if unit.job==Job.VILLAGE else "마을로  Esc")
	home_button.visible = not compact and (unit.job==Job.HOME or (unit==self and unit.on_road(my)))
	home_button.text = ("마을 꾸미기  " if unit.on_road(my) else "집 꾸미기  ")+binds.label("build")
	var raw := Hints.controls(unit,my)
	if raw!=last_keys or (not raw.is_empty() and binds.bound!=last_bound):
		last_keys = raw
		last_bound = binds.bound.duplicate()
		keys_label.text = binds.describe(raw)

func move_hint() -> String:
	var unit: Room = current(my)
	var title := ("언덕집 이사" if unit.job==Job.HILL_MOVE else "담쟁이집 이사" if unit.job==Job.IVY_MOVE else "새집으로 이사")+"     %02d / %d"%[unit.work_done,unit.moving_count()]
	if unit.seat[my] or (unit.grabbing[my]<0 and unit.near_truck(my)):
		var seat_name := "운전석" if unit.driver==my else ("조수석" if unit.seat[my] else "중고 트럭")
		return "%s      •     %s    적재 %d/4    %s"%[title,seat_name,unit.packed_count(),"벨트 잠김" if unit.straps_on else "벨트 풀림"]
	var i: int = unit.grabbing[my] if unit.grabbing[my]>=0 else unit.nearest(my)
	if i>=0:
		return "%s      •     %02d  %s   %d kg"%[title,i+1,Catalog.DATA[i][0],Catalog.DATA[i][1]]
	return title

func work_hint() -> String:
	var unit: Room = current(my)
	if unit.site:
		return unit.site.info(my)
	if unit.job==Job.HOME:
		return "우리 집   ·   "+("무드등 켜짐" if home.layout.night else "자동 조명")
	if unit.moving_job():
		return move_hint()
	if unit.job==Job.BIG_WASH:
		var state := "출고 대기" if unit.van_complete() else ("세차 중" if unit.in_pad() else "입고 대기")
		var tools := "물 %d%%    %s"%[ceili(unit.water_level[my]*100),TOOLS[unit.nozzle[my]]]
		return "%d/%d   %s     •    %s   %d/24      •    %s"%[unit.fleet_index+1,unit.van_count(),FLEET[unit.van_style()],state,unit.work_done-unit.fleet_index*unit.spots.size(),tools]
	if unit.job==Job.BIG_CLEAN:
		var thing: String = "  •   "+WASTE[int(unit.held[my])%3] if unit.held[my]>=0 else ""
		return "축제 뒤 대청소     •     분리수거 %02d/%d    얼룩 %02d/%d"%[unit.binned,unit.scrap_count(),unit.swept,unit.spill_count()]+thing
	if unit.job==Job.WASH:
		var mode := "거품" if unit.foam_mode[my] else "맑은 물"
		var tip := "가까운 진흙에 F를 꾹 눌러요" if unit.foam_mode[my] else "하얀 거품을 F로 헹궈요"
		if unit.aiming[my]<0:
			tip = "다른 쪽으로 이동하거나 E로 분사를 바꿔요"
		return "%d / %d    세차    •    %s    %s"%[unit.work_done,unit.spots.size(),mode,tip]
	if unit.job==Job.CLEAN:
		var item: int = unit.held[my]
		var tip := "물건 옆에서 F로 집으세요"
		if item>=0:
			tip = ("초록 종이통" if item%2==0 else "파란 캔 수거함")+" 앞에서 F로 넣거나 E로 던져요"
		return "%d / %d    분리수거    •    %s"%[unit.work_done,unit.items.size(),tip]
	return ""

func style_input(field: LineEdit) -> void:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(11)
	style.set_border_width_all(2)
	style.border_color = Color("dfccab")
	style.bg_color = Color("fffdf7")
	style.content_margin_left = 14
	style.content_margin_right = 12
	field.add_theme_stylebox_override("normal",style)
	var active := style.duplicate() as StyleBoxFlat
	active.border_color = Color(TEAL)
	field.add_theme_stylebox_override("focus",active)
	field.add_theme_color_override("font_color",Color(DARK))
	field.add_theme_color_override("font_placeholder_color",Color("846c5d"))
	field.add_theme_color_override("caret_color",Color(TEAL))
	field.add_theme_font_override("font",font)

func build_menu() -> void:
	foyer.setup(self)
	menu = panel(51,56,498,608 if not duo_practice else 506)
	if duo_practice: menu.position.y = 107
	foyer.header(menu,1,"둘이서 연습   ·   저장 안 함" if duo_practice else "온라인   /   꿀바람 마을")
	label_at(menu,"같이 연습할까요?" if duo_practice else "친구와 마을 열기",30,78,31)
	label_at(menu,"두 분 모두 DuoTest로 열어 주세요." if duo_practice else "방을 만든 사람이 친구에게 코드를 보내 주세요.",32,134,16,"705343")
	host_button = foyer.action(btn(menu,"방 만들기     ·     1P   "+CREW[0],32,177,434,host_game),0,52,18)
	foyer.rule(menu,252)
	label_at(menu,"초대받았어요",32,270,17,"534339")
	code_field = LineEdit.new()
	style_input(code_field)
	code_field.placeholder_text = "DUO- 로 시작하는 연습용 코드" if duo_practice else "초대 코드"
	code_field.max_length = 64
	code_field.position = Vector2(32,304)
	code_field.size = Vector2(313,46)
	code_field.add_theme_font_override("font",font)
	code_field.add_theme_font_size_override("font_size",16)
	code_field.text_submitted.connect(func(_s): join_game())
	code_field.text_changed.connect(func(_s): clear_retry(false))
	menu.add_child(code_field)
	paste_button = foyer.action(btn(menu,"붙여넣기",355,304,111,paste_code),1)
	join_button = foyer.action(btn(menu,"참가하기     ·     2P   "+CREW[1],32,363,434,join_game),2,51,18)
	info = label_at(menu,DUO_NOTE if duo_practice else "두 사람의 마을과 가계부는 온라인에 저장돼요.",32,431,14,"815236")
	info.size = Vector2(434,69)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	manual_button = foyer.action(btn(menu,"직접 연결",344,260,122,show_direct),1,36,14)
	manual = panel(51,127,498,462)
	manual.hide()
	foyer.header(manual,4,"친구 초대   /   직접 연결")
	label_at(manual,"직접 연결 설정",30,82,29)
	label_at(manual,"자동 연결이 어려울 때 쓸 수 있어요. 다른 집이라면\n방장 쪽 UDP 27561을 전달한 뒤 공인 IPv4를,\n같은 집이라면 내부 IP를 입력하세요.",31,142,16)
	ip = LineEdit.new()
	style_input(ip)
	ip.position = Vector2(31,239)
	ip.size = Vector2(436,46)
	ip.placeholder_text = "IPv4"
	manual.add_child(ip)
	manual_note = label_at(manual,"초대 코드에 주소가 포함돼요.\n함께할 사람에게만 보내세요.",31,303,16,"99492f")
	foyer.action(btn(manual,"돌아가기",31,383,130,func(): manual.hide(); menu.show()),1)
	foyer.action(btn(manual,"직접 연결 방 만들기",173,383,294,host_direct))
	waiting_ui = panel(51,124,531,472)
	waiting_ui.hide()
	foyer.header(waiting_ui,2,"둘이서 연습   ·   저장 안 함" if duo_practice else "온라인   /   초대장")
	wait_title = label_at(waiting_ui,"둘만의 방을 준비하고 있어요",30,87,26)
	wait_text = label_at(waiting_ui,"",32,148,17,"785743")
	wait_text.size = Vector2(468,75)
	wait_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	code_label = label_at(waiting_ui,"",32,229,19,"15685e")
	code_label.size = Vector2(467,64)
	code_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	copy_button = foyer.action(btn(waiting_ui,"초대 코드 복사",32,302,467,copy_code),0,50,18)
	foyer.rule(waiting_ui,376)
	foyer.action(btn(waiting_ui,"처음으로",32,394,146,func(): leave_room()),1)
	label_at(waiting_ui,"코드는 함께할 사람에게만 보내세요.",218,404,15,"805648")
	preload("res://village/arrival.gd").new().setup(self)

func clear_retry(clear: bool):
	retry_code = ""
	code_field.secret = false
	if clear: code_field.clear()
	join_button.text = "참가하기     ·     2P   "+CREW[1]

func paste_code() -> void:
	clear_retry(false)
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
	if cloud and (not cloud.token or cloud.finishing):
		return
	code_field.release_focus()
	retry_code = "" if host else text
	if host: code_field.clear()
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
	wardrobe.dismiss()
	motor_desk.close()
	arcade.reset()
	gestures.close()
	dashboard.close()
	town_editor.close()
	planner.close()
	cam.release_cursor()
	hud.hide()
	ledger.hide()
	dialogue.reset()
	room_ui.hide()
	drawer.hide()
	waiting_ui.show()
	show_invite()
	wait_title.text = "잠깐, 친구의 연결이 끊겼어요"
	wait_text.text = "같은 코드를 쓰면 하던 곳에서 다시 시작해요."

# 2P initially has a small placeholder room. Keep its prompts, grabs and
# seating input out of sight until an accepted world frame is available.
func connected_crew() -> void:
	if my==0 or solo or not target.is_empty():
		enter()
		return
	awaiting_scene = true
	hud.hide()
	menu.hide()
	manual.hide()
	if account.box: account.box.hide()
	waiting_ui.show()
	wait_title.text = "친구와 연결됐어요"
	wait_text.text = "두 사람이 있는 곳을 불러오고 있어요."
	copy_button.hide()
	code_label.text = ""

func enter() -> void:
	awaiting_scene = false
	if account.box:
		account.box.hide()
	panel_hold = 0.0
	menu.hide()
	manual.hide()
	waiting_ui.hide()
	hud.show()
	room_ui.hide()
	cam.start_view()
	page = 0
	refresh_book()

func show_menu(reason: String) -> void:
	life.end()
	wardrobe.dismiss()
	awaiting_scene = false
	key_hand = false
	if binds.visible():
		binds.close()
	motor_desk.close()
	arcade.reset()
	gestures.close()
	dashboard.close()
	town_editor.close()
	planner.close()
	if reason=="lost" and not retry_code.is_empty() and code_field.text.strip_edges()==retry_code:
		code_field.secret = true
		join_button.text = "같은 코드로 다시 참가"
	else:
		clear_retry(reason in ["","session","mode","different","code"])
	var messages := {
		"mode":"두 분 모두 DuoTest로 열고 연습용 코드를 붙여 넣으세요." if duo_practice else "연습 방 초대는 DuoTest로 열어 주세요.",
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
	dialogue.reset()
	room_ui.hide()
	drawer.hide()
	manual.hide()
	waiting_ui.hide()
	menu.show()
	cam.menu_pose()
	info.text = messages.get(reason,DUO_NOTE if duo_practice else "두 사람의 마을과 가계부는 온라인에 저장돼요.")
	if cloud:
		info.text = cloud.NOTES.get(reason,messages.get(reason,account.welcome()))
		if reason=="session":
			cloud.token = ""
			cloud.handle = ""
			if album.remote:
				album.remote.reset()
			account.vault("clear")
			account.show_login(reason)
		if cloud.finishing:
			menu.hide()


func leave_button() -> void:
	if Time.get_ticks_msec() < leave_until:
		leave_until = 0
		if solo:
			close_game()
		else:
			leave_room()
	else:
		leave_until = Time.get_ticks_msec()+3000

func change_page(d: int) -> void:
	page = clampi(page+d,0,maxi(0,ceili(book.data.rows.size()/7.0)-1))
	refresh_book()

func toggle_book() -> void:
	if board.visible or (arcade.menu.visible or motor_desk.menu.visible) or gestures.menu.visible or dashboard.menu.visible:
		return
	album.screen.hide()
	cam.release_cursor()
	if project_view: project_view.hide()
	ledger.visible = not ledger.visible
	page = 0
	refresh_book()

func refresh_book() -> void:
	planner.refresh()
	cash.text = "%d 코인" % book.data.cash
	rows.text = "아직 거래가 없어요. 첫 배송은 기본 360 코인에 빠른 완료 보너스가 있어요." if book.data.rows.is_empty() else ""
	rows.visible = book.data.rows.is_empty()
	var record = book.standings()
	rank_line.text = record.summary()
	rank_line.tooltip_text = record.details()
	if not project_view:
		project_view = Panel.new()
		ledger.add_child(project_view)
		project_view.position = Vector2(18,80)
		project_view.size = Vector2(724,184)
		project_view.hide()
		label_at(project_view,"",24,23,20,"ffefcd")
	project_view.get_child(0).text = "출동 창고 재건    ·    다음 의뢰와 담당 주민\n\n"+record.report()
	book_total.text = "공용   %d 코인"%book.data.cash
	var count: int = book.data.rows.size()
	book_page.text = "%d / %d 쪽     ·     거래 %d건"%[page+1,maxi(1,ceili(count/7.0)),count]
	if syncing and my==1:
		book_page.text += "     불러오는 중"
	elif cloud and cloud.pending_money():
		book_page.text += "     서버 확인 중"
	for j in 7:
		var k := page*7+j
		var cells: Array = ledger_cells[j]
		for cell in cells:
			cell.visible = k<count
		if k>=count:
			continue
		var r: Array = book.data.rows[k]
		var who := int(r[1])
		cells[0].text = r[0]
		cells[1].text = CREW[who] if who in [0,1] else "공동"
		cells[1].add_theme_color_override("font_color",Color("245997" if who==0 else "a25416"))
		cells[2].text = r[2]
		fit_toolbar(cells[2],235,16)
		cells[3].text = "%+d"%r[3]
		cells[3].add_theme_color_override("font_color",Color("167061" if r[3]>0 else "b44129"))
		cells[4].text = "%d"%r[4]
		fit_toolbar(cells[4],98,16)
		cells[4].size.x = 98
	for child in ledger.get_children():
		if child is Button and child.position.y>450:
			var id := roundi((child.position.x-28)/237)
			child.disabled = id in book.data.owned or book.data.cash < Wallet.COST[id]
			child.text = Wallet.ITEMS[id]+("  ✓" if id in book.data.owned else "  %d 코인"%Wallet.COST[id])

func buy(id: int) -> void:
	request("buy"+str(id))

func hand_available() -> bool:
	return hud and hud.visible and not album.finder.active and not life.journal.visible and not (solo and solo.chooser and solo.chooser.visible) and not (wardrobe.visible() or binds.visible() or planner.active or town_editor.active or gestures.menu.visible or dashboard.menu.visible or (arcade.menu.visible or motor_desk.menu.visible) or album.screen.visible or board.visible or ledger.visible or waiting_ui.visible or (minimap.enlarged and minimap.town_map()))

func _unhandled_input(e: InputEvent) -> void:
	# Only the 3D view receives a press. Releases are handled globally, even
	# over controls, so closing a photo or a shop cannot start spraying.
	if not (e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and e.pressed):
		return
	if not hand_available() or (minimap.visible and minimap.get_global_rect().has_point(e.position)):
		return
	get_viewport().set_input_as_handled()
	if e.button_index==MOUSE_BUTTON_RIGHT:
		life.team.pointer.press(self,e.position,0)
		return
	if e.ctrl_pressed and current(my).moving_job() and not current(my).on_road(my):
		request("offhand")
		return
	if talk_here():
		return
	if life.team.pointer.press(self,e.position,1): return
	mouse_hand = true
	request("grab")

func _input(e: InputEvent) -> void:
	if online and life.bound and life.extended:
		if e is InputEventMouseMotion: life.team.pointer.drag(e)
		if e is InputEventMouseButton and not e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			life.team.pointer.release(self,1 if e.button_index==MOUSE_BUTTON_LEFT else 0,hand_available())
	if album and album.finder and album.finder.active:
		album.finder.input(e)
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(life.radio) and life.radio.capture(e):
		get_viewport().set_input_as_handled()
		return
	if life.voyage.editor.open:
		life.voyage.editor.input(e)
		return
	if life.studio.editor.open:
		life.studio.editor.input(e)
		return
	if life.annex.editor.open:
		life.annex.editor.input(e)
		return
	if life.journal.visible:
		if life.journal.prompt.visible:
			if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
				life.journal.end_text()
				get_viewport().set_input_as_handled()
			return
		if e is InputEventKey:
			if life.journal.text_key(e):
				get_viewport().set_input_as_handled()
				return
			if life.journal.query.has_focus(): return
			life.journal.key(e)
			get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_MIDDLE and hand_available() and not minimap.enlarged:
		if cam.elevated and not e.shift_pressed:
			cam.control(e)
		else:
			life.point_at(e.position,e.shift_pressed)
		get_viewport().set_input_as_handled()
		return
	if wardrobe.visible():
		if e is InputEventKey:
			wardrobe.key(e)
			get_viewport().set_input_as_handled()
		return
	if binds.visible():
		if e is InputEventKey:
			binds.key(e)
			get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and not e.pressed:
		if binds.action(e)=="use":
			key_hand = false
		if binds.action(e)=="ride":
			dashboard.end()
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		mouse_hand = false
	if town_editor.active:
		town_editor.input(e)
		return
	if planner.active:
		planner.input(e)
		return
	if hud and hud.visible and not ledger.visible and not board.visible and not gestures.menu.visible and not dashboard.menu.visible and not (arcade.menu.visible or motor_desk.menu.visible) and not album.screen.visible and not (minimap.enlarged and minimap.town_map()):
		if not e is InputEventKey:
			if not solo or not solo.chooser.visible: cam.control(e)
		if e is InputEventMouseMotion and not cam.looking and not cam.free_look and e.position.y>646:
			panel_hold = maxf(panel_hold,3.2)

func close_game() -> void:
	if closing:
		return
	closing = true
	if cloud:
		if started:
			leave_room()
		while cloud.finishing or (album.remote and (album.busy or album.remote.jobs)):
			await get_tree().process_frame
		if not closing:
			return
	else:
		life.checkpoint()
		shifts.save_current(self)
		calendar.flush(self)
	sound.stop_all()
	link.close()
	await get_tree().create_timer(0.16).timeout
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		close_game()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and cam:
		if online and life.bound: life.team.pointer.cancel(self)
		mouse_hand = false
		key_hand = false
		sprinting[my] = false
		dashboard.held = false
		town_editor.painting = false
		cam.release_cursor()

func _unhandled_key_input(e: InputEvent) -> void:
	if life.journal.visible: return
	if not e is InputEventKey:
		return
	if wardrobe.visible():
		wardrobe.key(e)
		return
	if binds.visible():
		binds.key(e)
		return
	var code := binds.code(e)
	var cmd := binds.action(e)
	if e.pressed and not e.echo and code==KEY_ESCAPE and waiting_ui.visible:
		leave_room()
		return
	if not e.pressed:
		if cmd=="ride":
			dashboard.end()
		elif cmd=="use":
			key_hand = false
		return
	if e.echo or not hud.visible:
		return
	# Honour earlier F8 bindings. Ctrl+F8 always toggles the local counter.
	if code==KEY_F8 and not e.alt_pressed and not e.meta_pressed and (cmd.is_empty() or e.ctrl_pressed):
		day_badge.toggle_fps()
		get_viewport().set_input_as_handled()
		return
	if solo and solo.key(self,code,e.shift_pressed):
		get_viewport().set_input_as_handled()
		return
	if dashboard.menu.visible:
		if code==KEY_ESCAPE or cmd=="ride":
			dashboard.close()
		return
	if gestures.menu.visible:
		if code==KEY_ESCAPE or cmd=="pose":
			gestures.close()
		return
	if arcade.menu.visible or motor_desk.menu.visible:
		if code==KEY_ESCAPE:
			motor_desk.close()
			arcade.close()
		return
	if board.visible:
		if code==KEY_ESCAPE:
			dialogue.cancel()
		elif code in [KEY_ENTER,KEY_KP_ENTER]:
			dialogue.accept()
		return
	if minimap.enlarged and (code==KEY_ESCAPE or cmd in ["map","town"]):
		minimap.enlarged = false
		return
	if album.screen.visible:
		if code==KEY_ESCAPE or cmd=="album":
			album.toggle()
		return
	if e.ctrl_pressed and code==KEY_B and job==Job.HOME and life.extended and hand_available():
		life.studio.editor.begin(self)
		return
	if e.ctrl_pressed or e.alt_pressed or e.meta_pressed:
		return
	if code==KEY_F1 and e.shift_pressed:
		guide.cycle()
		return
	if code==KEY_F1:
		binds.open()
		return
	if cmd=="sound":
		album.announce(sound.cycle())
		return
	if cmd=="album":
		album.toggle()
		return
	if cmd=="photo":
		if e.shift_pressed: album.finder.open()
		else: album.manual()
		return
	if cmd=="book" or (ledger.visible and code==KEY_ESCAPE):
		toggle_book()
		return
	if ledger.visible:
		return
	if cmd=="notebook":
		life.journal.open()
		return
	match cmd:
		"wardrobe": wardrobe.open()
		"pose": gestures.open()
		"build": open_design()
		"route":
			if roster.count(self)==2:
				waybill.cycle()
		"map","town": toggle_map(cmd=="town")
		_:
			if minimap.enlarged and minimap.town_map():
				return
			if life.outings.active(my) and (code==KEY_ESCAPE or cmd in ["jump","ride"]):
				life.intercept("escape")
				return
			if code==KEY_ESCAPE and life.rigging.mode[my]:
				life.rigging.choose(0)
				return
			if code==KEY_ESCAPE and (job!=Job.VILLAGE or roster.busy(self)):
				dialogue.task()
				return
			match cmd:
				"view","center": cam.control(e,cmd)
				"recover":
					if life.intercept("recover"): return
					if moving_job() or site or parked_town:
						request("recover")
				"use":
					if not talk_here() and hand_available():
						key_hand = true
						request("grab")
				"ride":
					if life.intercept("ride"): return
					if not dashboard.begin():
						request("ride")
				"strap":
					if not life.intercept("strap"): request(cmd)
				"pet","liftpet","punch","pull","jump":
					if not life.intercept(cmd): request(cmd)

func _physics_process(dt: float) -> void:
	if closing:
		return
	# Remote presentation can land between two simulation ticks. Reattach
	# to the physical floor before reading new inputs or any room messages.
	if my==1 and not solo and online and life.bound and life.starlight:
		if life.barge.feed.showing_between_ticks: life.barge.after_render()
		if life.carriage.feed.showing_between_ticks: life.carriage.after_render()
	if not solo: link.poll()
	if not solo and rtt>=0 and Time.get_ticks_msec()-ping_at>4500:
		fresh_reading()
		quality = "연결 확인 중"
	if awaiting_scene and online:
		if not target.is_empty():
			enter()
		elif Time.get_ticks_msec()-last_frame>5500:
			wait_text.text = "첫 화면을 기다리고 있어요.\n연결이 끊기면 같은 코드로 다시 들어올 수 있어요."
	if (not online or (my!=0 and not solo)) and not previous_positions.is_empty():
		clear_actors()
	dashboard.advance(dt)
	if test:
		smoke(dt)
	if not hud.visible and not planner.active and not town_editor.active and not life.studio.editor.open and not life.annex.editor.open and not life.voyage.editor.open:
		return
	if town_editor.active or planner.active or life.studio.editor.open or life.annex.editor.open or life.voyage.editor.open:
		cam.release_cursor()
		key_hand = false
		sprinting[my] = false
		motion[my] = Vector2.ZERO
		acting[my] = false
	elif not test:
		var ready := hand_available()
		if not ready:
			mouse_hand = false
			key_hand = false
		acting[my] = ready and (mouse_hand or key_hand)
		sprinting[my] = ready and binds.held("sprint")
		var stick := binds.stick() if ready else Vector2.ZERO
		var unit: Room = current(my)
		var fixed: bool = life.outings.directed(my) or unit.seat[my] or (life.starlight and (life.barge.sitting(my) or life.carriage.driving(my))) or (unit.field_job() and unit.site.fixed_view(my))
		motion[my] = cam.movement(stick,fixed)
		cam.walk_mouse(ready and not fixed and not stick.is_zero_approx() and not Input.is_key_pressed(KEY_ALT) and not minimap.enlarged and get_window().has_focus())
	if online:
		if my == 0 or solo:
			sample_actors(current(my))
		simulate(dt)
		for actor in previous_positions:
			if is_instance_valid(actor) and actor.is_inside_tree() and actor.global_position.distance_squared_to(previous_positions[actor])>4.0:
				actor.reset_physics_interpolation()

# Only host physics bodies use engine interpolation. Guest playback and camera
# transforms are already evaluated per frame. Release overrides on room change.
var previous_positions := {}
var tracked := [null,null,null,null,null,null]

func clear_actors():
	for actor in previous_positions:
		if is_instance_valid(actor):
			actor.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	previous_positions.clear()
	tracked.fill(null)

func sample_actors(unit: Room):
	if tracked.size()>6: tracked.resize(6)
	tracked[0] = unit.players[0]
	tracked[1] = unit.players[1]
	tracked[2] = unit.truck
	tracked[3] = unit.sofa
	for pn in 2:
		tracked[4+pn] = unit.mounted_body(pn) if unit.seat[pn] else null
	var ferry = life.voyage.ferry
	if ferry.moving: ferry.include_crossing(tracked)
	if life.bound and life.starlight: include_rolling_floors()
	for actor in previous_positions.keys():
		if not is_instance_valid(actor):
			previous_positions.erase(actor)
		elif actor not in tracked:
			actor.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
			previous_positions.erase(actor)
	for actor in tracked:
		if is_instance_valid(actor) and actor.is_inside_tree():
			if not previous_positions.has(actor):
				actor.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
				actor.reset_physics_interpolation()
			previous_positions[actor] = actor.global_position

# A host character is interpolated by the renderer. Its floor, locomotive
# and any independently parented freight must use the same fractional tick.
# Never turn this on for the guest's already-smoothed frame playback.
func include_rolling_floors():
	var boat = life.barge
	var coach = life.carriage
	var art = life.rail.art
	var ship: bool = boat.boat!=null and is_instance_valid(boat.deck)
	var train: bool = coach.active() and (life.rail.running or is_instance_valid(coach.cabin.shell))
	if art and art.train: tracked.append(art.train.n)
	if not ship and not train: return
	if ship: tracked.append(boat.deck)
	if train: tracked.append(coach.deck)
	for k in life.haul.units:
		var item: RigidBody3D = life.haul.body(k)
		if not item or not item.is_inside_tree(): continue
		var carrier: int = life.haul.units[k].rig
		if (carrier==62 and ship) or (carrier==63 and train):
			tracked.append(item)
		elif carrier<0 and ((ship and boat.deck.contains(item.global_position,.22,3.22)) or (train and coach.deck.contains(item.global_position,.22,3.22))):
			tracked.append(item)

func button_names(text: String) -> String:
	return binds.describe(text.replace("F를","좌클릭을").replace("F로","좌클릭으로"))

func prompt() -> String:
	var unit: Room = current(my)
	if calendar.failed or save_error or (roster.second and roster.second.save_error) or (my==0 and not book.writable) or shifts.problem:
		return "저장 오류  ·  온라인 저장 연결을 확인하세요"
	if not solo and my==1 and Time.get_ticks_msec()-last_frame > 950:
		return "상대의 신호를 기다리고 있어요…"
	if street():
		var pet_hint: String = street().pets.hint(street(),my)
		if not pet_hint.is_empty():
			return pet_hint
	if unit.parked_town and unit.on_road(my):
		if unit.parked_town.vehicle(my):
			return unit.parked_town.info(my)
		if not unit.seat[my]:
			var local: String = unit.parked_town.tally(my)
			if not unit.finished or unit.parked_town.close_to_counter(my) or unit.parked_town.hand[my]>=0:
				return local
	if unit.finished:
		var bonus := Atlas.bonus(unit.job,unit.elapsed)
		var total := "%s 완료!   +%d 코인"%[Wallet.JOBS[unit.job],Atlas.payment(unit.job,unit.elapsed)]
		if bonus:
			total += "  (빠른 완료 +%d)"%bonus
		if solo and not unit.street_plot and Atlas.NEW_TRADES.has(unit.job):
			return total+"    ·    F5로 다음 연습을 골라요"
		# The result replaces the tool strip. A worker on a ladder or
		# suspended platform still has to get down before walking away.
		if unit.field_job() and unit.site:
			if unit.site.code=="window" and unit.site.aboard[my]:
				return total+("    ·    승강대가 내려오고 있어요" if unit.site.cable.max()>=.21 else "    ·    E  승강대에서 내리기")
			if unit.site.code=="repair" and unit.site.climber[my]>=0:
				return total+"    ·    E  사다리에서 내리기"
		if unit.job==Job.REMODEL:
			return total+"    ·    떠나기 전에도 Q로 색을 바꿔 다시 칠할 수 있어요"
		return total+("    ·    각자 마을길로 나가세요" if unit.street_plot else "    ·    Esc로 함께 마을로 돌아가요")
	if unit.visit.waiting_for>=0:
		return "작업 완료    ·    정산 중"
	if unit.job!=Job.MOVE:
		return work_hint()
	if unit.parked:
		if unit.seat[my]:
			return "주차 완료!    •    E로 내려서 트럭 양쪽에 서세요"
		if unit.belted:
			return "두 사람이 모두 내리면 고정 벨트가 풀려요"
		if not unit.carried[my]:
			return "F로 소파를 다시 잡고 트럭 뒤 주황색 러그로 옮겨요"
		if not unit.carried[1-my]:
			return "상대가 반대쪽을 잡을 때까지 기다려요"
		var offset := RUG-unit.sofa.position
		if absf(offset.x)<1.1 and absf(offset.z)<0.95:
			return "러그 위예요!  둘 다 멈추고 F로 살짝 내려놓으세요"
		var stick := Vector2(offset.x,offset.z).rotated(0 if cam.elevated else cam.yaw)
		var direction := ("D" if stick.x>0 else "A") if absf(stick.x)>absf(stick.y) else ("W" if stick.y<0 else "S")
		return "함께 %s 방향으로    •    주황색 러그까지 %.1f m"%[direction,stick.length()]
	if unit.seat[my]:
		if my != unit.driver:
			return "조수석    •    정차 후 E로 내려요"
		return "W 가속   S 후진   A/D 조향   Space 경적   •   초록 깃발 사이에 정차하세요" if unit.belted else "정차 후 E로 내려서 먼저 소파를 실어 주세요"
	if unit.belted:
		return "고정 완료!    •    트럭 옆에서 E로 탑승하세요. 먼저 탄 사람이 운전해요"
	if not unit.truck.visible:
		return "소파 양끝의 노란 점을 잡고 물건을 옮겨요    ·    트럭 도착 전"
	if unit.carried[my]:
		if not unit.carried[1-my]:
			return "반대쪽 사람이 F로 잡을 때까지 기다려요"
		var dz := Space.local(unit,unit.truck,unit.sofa.position).z-1.05
		if absf(dz)<0.65:
			return "지금!   이동을 멈추고 둘 다 F로 내려놓으세요"
		var toward := unit.truck.global_position - unit.sofa.global_position + unit.truck.basis.z*1.05
		var relative := Vector2(toward.x,toward.z).rotated(0 if cam.elevated else cam.yaw)
		var key := ("D" if relative.x>0 else "A") if absf(relative.x)>absf(relative.y) else ("W" if relative.y<0 else "S")
		return "함께 %s로 트럭 양옆을 따라 걸어요    •    적재함 중심까지 %.1f m"%[key,Vector2(toward.x,toward.z).length()]
	return "소파 양끝의 노란 점 옆에서 각자 F를 눌러요    •    첫 배송  360 코인"

func fit_toolbar(label: Label,available: int,base: int):
	# Long equipment names, a selected lens and a ledger balance can all
	# change during play. Measure only when text or available space changes.
	if label.get_meta("measured","")==label.text and label.get_meta("limit",0)==available:
		return
	label.set_meta("measured",label.text)
	label.set_meta("limit",available)
	var font := label.get_theme_font("font")
	var size := base
	while size>12 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>available:
		size -= 1
	label.add_theme_font_size_override("font_size",size)
	label.clip_text = font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>available
	if label.clip_text:
		label.size.x = available
		label.tooltip_text = label.text
	else:
		label.tooltip_text = ""
		label.reset_size()

func field_ui(dt: float) -> void:
	var unit: Room = current(my)
	panel_hold = maxf(0,panel_hold-dt)
	var menus := life.journal.visible or wardrobe.visible() or binds.visible() or ledger.visible or board.visible or album.screen.visible or minimap.enlarged or planner.active or town_editor.active
	menus = menus or gestures.menu.visible or dashboard.menu.visible or motor_desk.menu.visible or arcade.menu.visible
	var interrupted: bool = calendar.failed or save_error or shifts.problem or (my==0 and not book.writable) or (not solo and my==1 and Time.get_ticks_msec()-last_frame>950)
	var open := panel_hold>0 or votes!=[-1,-1] or Time.get_ticks_msec()<leave_until
	compact = not open
	room_ui.visible = open and not menus
	drawer.visible = room_ui.visible
	road_hud.clear_toolbar(drawer.visible)
	book_button.visible = drawer.visible
	home_button.visible = drawer.visible and (unit.job==Job.HOME or (unit==self and unit.on_road(my)))
	album.panel_buttons.visible = drawer.visible
	day_badge.refresh()
	day_badge.visible = not menus
	if open:
		fit_toolbar(cash,145,17)
	var ypos := 586 if open else 643
	keys_label.visible = not menus and not keys_label.text.is_empty() and not interrupted and not unit.finished
	if keys_label.visible:
		strip(keys_label,ypos)
		ypos -= 47
	hint.visible = not menus and (interrupted or unit.finished or unit.visit.waiting_for>=0)
	if hint.visible:
		hint.text = button_names(prompt())
		strip(hint,ypos)

func strip(line: Label,ypos: int):
	fit_toolbar(line,738,15)
	line.size.x = 765 if line.clip_text else line.get_minimum_size().x
	line.position = Vector2(roundf(624-line.size.x*0.5),ypos)

func _process(dt: float) -> void:
	life.hud(dt)
	if wardrobe.visible(): wardrobe.step(dt)
	if my == 1 and not solo:
		view.render(self,dt)
	animate(dt)
	if my==1 and not solo and online and life.voyage.ferry.moving: life.voyage.ferry.render_remote()
	if my==1 and not solo and online and life.bound and life.starlight:
		life.barge.after_render(true)
		life.carriage.after_render(true)
	if album.finder.active and (not hud.visible or not online): album.finder.close()
	album.react(self)
	move_visuals(my)
	minimap.update_map(dt)
	waybill.update()
	guide.refresh(self,dt)
	road_hud.refresh(dt)
	var unit: Room = current(my)
	sound.hear(unit)
	planner.update(dt)
	town_editor.update(dt)
	if (town_editor.active or planner.active or life.studio.editor.open or life.annex.editor.open or life.voyage.editor.open) and votes[1-my]>=0:
		life.studio.editor.close()
		life.annex.editor.close()
		life.voyage.editor.close()
		town_editor.close()
		planner.close()
	if job==Job.HOME:
		home.space.sightline(players[my].position)
		if not hud.visible: life.studio.cutaway()
	if not hud.visible:
		drawer.hide()
		for tag in tags:
			tag.hide()
		return
	gestures.update()
	dashboard.update()
	motor_desk.update(dt)
	work_ui()
	field_ui(dt)
	timer_hint.text = ("%d건 진행 중"%roster.count(self) if roster.busy(self) else "마을 산책") if unit.job==Job.VILLAGE else "우리 집" if unit.job==Job.HOME else "%02d분 %02d초"%[int(unit.elapsed)/60,int(unit.elapsed)%60]
	room_status.text = "2인 연습 · 임시" if duo_practice else quality
	leave.text = "정말 나가기?" if Time.get_ticks_msec()<leave_until else ("연습 종료" if solo or duo_practice else "방 나가기")
	cam.follow(unit,dt)
	if album.finder.active: album.finder.follow(unit,dt)
	if unit.job==Job.HOME:
		home.space.see_inside(cam,unit.players)
		life.studio.cutaway()
	elif unit.parked_town and unit.on_road(my):
		unit.parked_town.sightline(cam,dt)
	elif unit.site:
		unit.site.sightline(cam,dt)
	elif (unit.moving_job() or unit.job==Job.BIG_CLEAN) and unit.route:
		unit.route.sightline(cam)
	update_partner_tag(unit)

func update_partner_tag(unit: Room):
	var can_see := online and hand_available() and not minimap.enlarged
	for i in 2:
		tags[i].visible = i!=my and can_see and not unit.seat[i] and not unit.playtime.passenger(i) and unit.players[i].position.distance_squared_to(unit.players[my].position)<1600 and not cam.is_position_behind(unit.players[i].global_position)
		tags[i].text = CREW[i]
		if not tags[i].visible:
			continue
		tags[i].position = cam.unproject_position(unit.players[i].global_position+Vector3.UP*2.17)-Vector2(tags[i].size.x*0.5,12)

func smoke(dt: float) -> void:
	test_age += dt
	var split := "--scenario=split" in args
	var limit := 252 if split else 174 if "--deliver" in args else 100
	# Keep the original budget through payment. A split crew may still be
	# walking back from the rug when it expires. Allow the final walk its
	# own phase watchdog, only after the pilot checked the exact payout.
	if split and pilot and pilot.completed and pilot.phase in [41,16]:
		limit += 33
	if test_age>limit:
		print("FAIL phase ",pilot.phase if pilot else test_phase," ",sofa.position, " truck ",truck.position," cash ",book.data.cash," revision ",home.layout.rev)
		get_tree().quit(1)
		return
	if not online and test_phase != 10 and not (pilot and pilot.phase==16):
		return
	test_clock += dt
	if "--scenario=parallel" in args:
		if not pilot:
			pilot = load("res://tests/live_parallel.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC concurrent contracts")
			get_tree().quit(0)
		return
	if "--scenario=split" in args:
		if not pilot:
			pilot = load("res://tests/live_split.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC separate travel and equipment runs")
			get_tree().quit(0)
		return
	if "--scenario=gate" in args:
		if not pilot:
			pilot = load("res://tests/live_gate.gd").new()
		if pilot.step(self,my,dt,request):
			get_tree().quit(0)
		return
	if "--scenario=return" in args:
		if not pilot:
			pilot = load("res://tests/live_return.gd").new()
		if pilot.step(self,my,dt,request):
			get_tree().quit(0)
		return
	if "--scenario=walk" in args:
		if not pilot:
			pilot = load("res://tests/live_walk.gd").new()
		if pilot.step(self,my,dt,request):
			get_tree().quit(0)
		return
	if "--scenario=drive" in args:
		if not pilot:
			pilot = load("res://tests/live_delivery.gd" if "--deliver" in args else "res://tests/live_drive.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC village depot, cooperative road trip and physical work site")
			get_tree().quit(0)
		return
	if "--scenario=unload" in args:
		if not pilot:
			pilot = load("res://tests/live_unload.gd").new()
		if pilot.step(self,my,dt,request):
			get_tree().quit(0)
		return
	if "--scenario=contacts" in args:
		if not pilot:
			pilot = load("res://tests/live_contacts.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC traffic, pedestrian shove, pet carry, sudden crossing and restart")
			get_tree().quit(0)
		return
	if "--scenario=roll" in args or "--scenario=rescue" in args:
		if not pilot:
			pilot = load("res://tests/live_roll.gd").new("--scenario=rescue" in args)
		if pilot.step(self,my,dt,request):
			print("PASS 2PC bucket rescue, wheels down, guest exits" if pilot.assist else "PASS 2PC host strikes cart, unrestrained boxes spill, guest rights vehicle and both exit")
			get_tree().quit(0)
		return
	if "--scenario=bed" in args:
		if not pilot:
			pilot = load("res://tests/live_bed.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC passenger straps, braking, unloaded boxes and second box retrieved")
			get_tree().quit(0)
		return
	if "--scenario=crest" in args:
		if not pilot:
			pilot = load("res://tests/live_crest.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC guest jumps rural crest with host, lands and dismounts")
			get_tree().quit(0)
		return
	if "--scenario=rural" in args:
		if not pilot:
			pilot = load("res://tests/live_rural.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC rural guest reserve, map pin, two seats, terrain and cargo")
			get_tree().quit(0)
		return
	if "--scenario=pool" in args:
		if not pilot:
			pilot = load("res://tests/live_pool.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC simultaneous desk orders, one ledger, guest excavator and host ladder")
			get_tree().quit(0)
		return
	if "--scenario=deck" in args:
		if not pilot:
			pilot = load("res://tests/live_deck.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC rear hook, rolling onto tray, lock, travel, gravity release and exit")
			get_tree().quit(0)
		return
	if "--scenario=winch" in args:
		if not pilot:
			pilot = load("res://tests/live_winch.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC rear cable, guest winch, neutral car, joint drive, manual release and exit")
			get_tree().quit(0)
		return
	if "--scenario=roof" in args:
		if not pilot:
			pilot = load("res://tests/live_roof.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC two unseated workers, 140 to 70 to zero kg and spring recovery")
			get_tree().quit(0)
		return
	if "--scenario=lift" in args:
		if not pilot:
			pilot = load("res://tests/live_lift.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC guest lifts occupied car, reverses, sets down and unlocks driver")
			get_tree().quit(0)
		return
	if "--scenario=platform" in args or "--scenario=platform_guest" in args:
		if not pilot:
			pilot = load("res://tests/live_platform.gd").new()
			pilot.who = int("--scenario=platform_guest" in args)
		if pilot.step(self,my,dt,request):
			print("PASS 2PC jump onto deck, hydraulic rise and extension, jump off and retract")
			get_tree().quit(0)
		return
	if "--scenario=machines" in args:
		if not pilot:
			pilot = load("res://tests/live_machines.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC guest pilot, synchronized dash, passenger extension, lamp contact, interlock and seat swap")
			get_tree().quit(0)
		return
	if "--scenario=village" in args:
		if not pilot:
			pilot = load("res://tests/live_village.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC resident, guest town purchases and 3 games, high five, on-site acceptance and cancellation")
			get_tree().quit(0)
		return
	if "--scenario=sprayer" in args:
		if not pilot:
			pilot = load("res://tests/live_sprayer.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC held spray, brush, duplicated guest switches and stop")
			get_tree().quit(0)
		return
	if "--scenario=home" in args:
		if not pilot:
			pilot = load("res://tests/live_home.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC building, guest payment, stale edit, lamp, return, shared expansion and new placement")
			get_tree().quit(0)
		return
	if "--scenario=inn" in args:
		if not pilot:
			pilot = load("res://tests/live_inn.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC break walls, clean debris, resume the inn and share paint tools")
			get_tree().quit(0)
		return
	if "--scenario=garage" in args:
		if not pilot:
			pilot = load("res://tests/live_garage.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC unbolt, carry and throw, sprayer, two votes, restored passenger grip")
			get_tree().quit(0)
		return
	if trades_test:
		if not pilot:
			pilot = load("res://tests/live_jobs.gd").new()
		if pilot.step(self,my,dt,request):
			print("PASS 2PC 3-van job, spray, votes, glass break, throw and two saved jobs resumed")
			get_tree().quit(0)
		return
	if move_test:
		if not moving_job() or (my==1 and target.is_empty()):
			return
		if not pilot:
			pilot = load("res://tests/pilot.gd").new()
			if job==Job.HILL_MOVE:
				pilot.first_driver = 1
				pilot.test_shoulder = true
		if pilot.step(self,my,dt,request):
			print("PASS 2PC 20-item contract, first complete delivery ",work_done," elapsed ",elapsed)
			get_tree().quit(0)
		return
	if work_test:
		work_smoke(dt)
		return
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
			if parked:
				request("ride")
				test_clock = 0
				test_phase = 81
		81:
			if not belted and test_clock > 0.46+my*0.22:
				request("grab")
				test_phase = 82
		82:
			if carried[0] and carried[1] and sofa.position.y>1.59:
				motion[my] = Vector2.DOWN
				test_phase = 83
		83:
			if players[my].position.z>RUG.z-0.12:
				motion[my] = Vector2.ZERO
				test_clock = 0
				test_phase = 84
		84:
			if test_clock>0.46+0.25*my:
				request("grab")
				test_phase = 85
		85:
			if finished and book.data.cash>=240:
				request("buy"+str(my))
				test_phase = 9
		9:
			if book.data.cash==240 and book.data.rows.size()==3:
				test_clock = 0
				test_phase = 10
		10:
			if test_clock > 0.8-my*0.4:
				if my==0:
					var saved = Wallet.new()
					saved.path = book.path
					saved.load_book()
					if saved.data.cash != 240 or saved.record(0,0) or saved.record(1,1):
						get_tree().quit(1)
						return
				print("PASS 2PC delivery and ledger ",book.data)
				get_tree().quit(0)

func work_smoke(dt: float) -> void:
	since_action += dt
	var p := players[my].position
	var pos := Vector2(p.x,p.z)
	if my==0 and Engine.get_physics_frames()%120==0:
		print("test ",test_phase," job ",job, " done ",work_done," p ",pos," focus ",aiming," carry ",held," cash ",book.data.cash)
	match test_phase:
		0:
			if test_clock>0.3:
				request("vote1")
				test_phase = 1
		1:
			if job==Job.WASH:
				test_phase = 2
				test_clock = 0
		2:
			var stops := [2.6,-1.1,-4.96,-1.1,2.6]
			var goal := Vector2(SIDES[my]*2.55,stops[step_index%5])
			motion[my] = (goal-pos).limit_length()
			acting[my] = true
			if aiming[my]>=0:
				motion[my] = Vector2.ZERO
				test_clock = 0
			elif test_clock>0.18 and since_action>0.49:
				request("ride")
				since_action = 0
			if test_clock>1.8 or (test_clock>0.95 and goal.distance_to(pos)<0.25):
				step_index += 1
				test_clock = 0
			if finished and book.data.cash==375:
				acting[my] = false
				motion[my] = Vector2.ZERO
				test_phase = 3
				test_clock = 0
		3:
			if test_clock>0.8:
				request("vote2")
				test_phase = 4
		4:
			if job==Job.CLEAN:
				test_phase = 5
		5:
			motion[my] = Vector2.ZERO
			var aim := Vector2.ZERO
			var pickup: bool = held[my]==-1
			if pickup:
				var shortest := 1e6
				for j in items.size():
					if disposed[j] or j in held:
						continue
					var coord := Vector2(items[j].position.x,items[j].position.z)
					var distance := pos.distance_to(coord)
					if distance<shortest:
						aim = coord
						shortest = distance
				if shortest==1e6:
					aim = pos
			else:
				var bin_pos: Vector3 = BIN_POSITIONS[held[my]%2]
				aim = Vector2(bin_pos.x,bin_pos.z)
			if aim.distance_to(pos)> (1.02 if pickup else 4.35):
				motion[my] = (aim-pos).limit_length()
			elif since_action>0.46:
				request("grab" if pickup else "ride")
				since_action = 0
			if finished and book.data.cash==775:
				test_clock = 0
				test_phase = 10
		10:
			if test_clock>0.85-my*0.42:
				print("PASS 2PC wash and clean, earned ",book.data.cash)
				get_tree().quit(0)
