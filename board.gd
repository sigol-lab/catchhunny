extends ColorRect

var pages: Array
var page := 0
var picks := [0, 1]
var ready_flags := [false, false]
var briefing := false
var font := SystemFont.new()
const INK := "40332f"

func _ready() -> void:
	font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR"])
	pages = JSON.parse_string(FileAccess.get_file_as_string("res://data/boards.json"))
	refresh()
	if "--test" in OS.get_cmdline_user_args():
		var ok := pages.size() == 26
		test_key(KEY_SPACE)
		test_key(KEY_ENTER)
		ok = ok and not briefing
		test_key(KEY_LEFT)
		test_key(KEY_ENTER)
		ok = ok and briefing
		test_key(KEY_R)
		ok = ok and not briefing and page == 1
		for i in pages.size():
			reset_page(1)
		print("Board test: ", ok and page == 1)
		get_tree().quit(0 if ok and page == 1 else 1)

func test_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	_input(event)

func label_at(parent: Control, title: String, x: int, y: int, w: int, size: int, tint := INK) -> void:
	var l := Label.new()
	l.text = title
	l.position = Vector2(x, y)
	l.size.x = w
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(tint))
	parent.add_child(l)

func refresh() -> void:
	for node in get_children():
		remove_child(node)
		node.queue_free()
	label_at(self, "Catch hunny", 60, 35, 600, 48)
	label_at(self, "우리 동네 심부름센터    /    의뢰 %02d · %02d" % [page+1, pages.size()], 795, 62, 460, 21)
	label_at(self, "출발 준비 끝!   ·   " + pages[page][picks[0]].gear if briefing else "오늘은 무슨 일을 해 볼까?", 60, 118, 1180, 29)
	for i in 3:
		var c: Dictionary = pages[page][i]
		var card := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color("fffdf6")
		style.set_corner_radius_all(28)
		style.set_border_width_all(4)
		style.border_color = Color("efb249" if i in picks else "eadcc6")
		card.add_theme_stylebox_override("panel", style)
		card.position = Vector2(60+i*394, 190)
		card.size = Vector2(372, 352)
		add_child(card)
		label_at(card, c.site + "   /   %d 코인" % int(c.pay), 24, 24, 330, 19, "805534")
		label_at(card, c.job, 24, 67, 330, 27)
		label_at(card, c.task, 24, 128, 320, 21)
		label_at(card, "변수   " + c.twist, 24, 219, 325, 17)
		label_at(card, "장비   " + c.gear, 24, 252, 325, 17)
		for player in 2:
			if picks[player] == i:
				label_at(card, ("1P  " if player == 0 else "2P  ") + ("준비!" if ready_flags[player] else "선택"), 24+player*165, 296, 155, 22, "a84322" if player == 0 else "285a79")
	label_at(self, "1P   A · D   +   Space                 2P   ← · →   +   Enter", 64, 585, 1150, 22)
	label_at(self, "같은 의뢰에 둘 다 준비하면 장비를 확인해요.       R  다음 묶음      Esc  다시 선택", 64, 634, 1170, 19)

func reset_page(step: int) -> void:
	page = (page + step) % pages.size()
	ready_flags = [false, false]
	briefing = false
	refresh()

func act(player: int, step: int) -> void:
	if briefing:
		return
	if step == 0:
		ready_flags[player] = not ready_flags[player]
	else:
		picks[player] = posmod(picks[player] + step, 3)
		ready_flags[player] = false
	briefing = ready_flags.all(func(v): return v) and picks[0] == picks[1]
	refresh()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_A: act(0, -1)
			KEY_D: act(0, 1)
			KEY_SPACE: act(0, 0)
			KEY_LEFT: act(1, -1)
			KEY_RIGHT: act(1, 1)
			KEY_ENTER: act(1, 0)
			KEY_R: reset_page(1)
			KEY_ESCAPE: reset_page(0)
	elif event is InputEventJoypadButton and event.pressed:
		var p := Input.get_connected_joypads().find(event.device)
		if p < 0 or p > 1:
			return
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT: act(p, -1)
			JOY_BUTTON_DPAD_RIGHT: act(p, 1)
			JOY_BUTTON_A: act(p, 0)
			JOY_BUTTON_B: reset_page(0)
			JOY_BUTTON_Y: reset_page(1)
