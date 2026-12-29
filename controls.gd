extends RefCounted
## Gameplay follows physical keys, including when the Windows IME changes.
## The server keeps only per-account overrides. Mouse gestures stay available.
const SECTIONS := ["이동과 시점","상호작용과 작업","지도와 메뉴"]
const COLUMNS := [
	["forward","backward","left","right","sprint","jump","view","center"],
	["use","ride","strap","punch","pull","pet","liftpet","pose"],
	["map","town","route","build","book","recover","photo","album","sound","wardrobe","notebook"]]
const DEFAULT := {
	"forward":KEY_W,"backward":KEY_S,"left":KEY_A,"right":KEY_D,"sprint":KEY_SHIFT,
	"jump":KEY_SPACE,"view":KEY_V,"center":KEY_HOME,
	"use":KEY_E,"ride":KEY_F,"strap":KEY_Q,"punch":KEY_G,"pull":KEY_H,
	"pet":KEY_Z,"liftpet":KEY_C,"pose":KEY_X,
	"map":KEY_M,"town":KEY_TAB,"route":KEY_T,"build":KEY_B,"book":KEY_I,
	"recover":KEY_R,"photo":KEY_F12,"album":KEY_P,"sound":KEY_F10,"wardrobe":KEY_O,"notebook":KEY_N}
const TITLES := {
	"forward":"앞으로 · 가속","backward":"뒤로 · 후진","left":"왼쪽","right":"오른쪽",
	"sprint":"달리기 · 가속","jump":"점프 · 경적","view":"시점 전환","center":"시점 복귀",
	"use":"대화 · 집기 · 사용","ride":"승하차 · 꾹 차량 관리","strap":"특수 장비 · 고정",
	"punch":"주먹 · 보조 도구","pull":"상대 잡아당기기","pet":"쓰다듬기","liftpet":"안기 · 내려놓기",
	"pose":"몸짓과 장난","map":"현재 지도","town":"마을 전체 지도","route":"의뢰 길 안내 전환",
	"build":"집 · 마을 꾸미기","book":"가계부와 상점","recover":"구조 요청","photo":"사진 촬영",
	"album":"추억 앨범","sound":"소리 조절","wardrobe":"옷장","notebook":"마을 수첩"}
# Command tokens used in the existing job descriptions. Replace in a single
# pass so exchanging two keys never rewrites the same label twice.
const TOKENS := {"W":"forward","S":"backward","A":"left","D":"right",
	"E":"ride","G":"punch","H":"pull","K":"pet","L":"liftpet","Q":"strap",
	"Space":"jump","X":"pose","R":"recover","U":"build","B":"book","P":"photo",
	"J":"album","N":"map","Tab":"town","T":"route","V":"view","C":"center","M":"sound"}
const SPECIAL := {KEY_SPACE:"Space",KEY_TAB:"Tab",KEY_SHIFT:"Shift",KEY_HOME:"Home",KEY_END:"End",
	KEY_UP:"↑",KEY_DOWN:"↓",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_PAGEUP:"PgUp",KEY_PAGEDOWN:"PgDn",
	KEY_MINUS:"-",KEY_EQUAL:"=",KEY_BRACKETLEFT:"[",KEY_BRACKETRIGHT:"]",KEY_COMMA:",",KEY_PERIOD:".",KEY_SLASH:"/"}
var g
var bound := DEFAULT.duplicate()
var draft := {}
var buttons := {}
var targeting := ""
var saving := false
var overlay: ColorRect
var notice: Label
var shortcut: Button
var confirm: Button
var matcher := RegEx.new()
var loaded := false

func _init():
	matcher.compile("(?<![A-Za-z0-9_])(WASD|Space|Tab|[WASDEFGHKLQXRUBPJNTVCM])(?![A-Za-z0-9_])")

static func code(e: InputEventKey) -> int:
	return e.physical_keycode if e.physical_keycode else e.keycode

static func allowed(key: int) -> bool:
	return (key>=KEY_A and key<=KEY_Z) or (key>=KEY_0 and key<=KEY_9) or (key>=KEY_F2 and key<=KEY_F12) or SPECIAL.has(key)

static func key_name(key: int) -> String:
	return SPECIAL[key] if SPECIAL.has(key) else OS.get_keycode_string(key)

func label(action: String) -> String:
	return key_name(bound[action])

func action(e: InputEventKey) -> String:
	var k = bound.find_key(code(e))
	return "" if k==null else k

func edit_action(e: InputEventKey) -> String:
	if e.ctrl_pressed and code(e)==KEY_Z:
		return "undo"
	if code(e)==KEY_ESCAPE:
		return "close"
	if code(e)==KEY_DELETE:
		return "store"
	return action(e)

func held(which: String) -> bool:
	return Input.is_physical_key_pressed(bound[which])

func stick() -> Vector2:
	return Vector2(int(held("right"))-int(held("left")),int(held("backward"))-int(held("forward"))).limit_length()

func movement_names() -> String:
	return label("forward")+label("left")+label("backward")+label("right")

func describe(text: String) -> String:
	var result := ""
	var pos := 0
	for hit in matcher.search_all(text):
		result += text.substr(pos,hit.get_start()-pos)
		var word: String = hit.get_string()
		if word=="F":
			result += "좌클릭"
		elif word=="WASD":
			result += movement_names()
		else:
			result += label(TOKENS[word])
		pos = hit.get_end()
	return result+text.substr(pos)

func setup(game):
	g = game
	shortcut = g.btn(g.album.panel_buttons,"키 설정  F1",334,6,99,open)
	shortcut.add_theme_font_size_override("font_size",15)
	shortcut.size.y = 44
	overlay = ColorRect.new()
	overlay.color = Color("122a368f")
	overlay.size = Vector2(1280,720)
	g.ui.add_child(overlay)
	var panel = g.panel(107,43,1066,634)
	panel.reparent(overlay,false)
	g.label_at(panel,"키보드 설정",32,19,28,"23564f")
	g.label_at(panel,"바꿀 키를 클릭한 뒤 새 키를 누르세요. 이미 쓰는 키는 서로 바뀌어요.",215,29,16,"7e644b")
	g.btn(panel,"닫기   Esc",902,15,132,close)
	for col in 3:
		var left := 32+343*col
		g.label_at(panel,SECTIONS[col],left,80,19,"ac5037")
		for j in COLUMNS[col].size():
			var name: String = COLUMNS[col][j]
			var top: int = 118+(36 if col==2 else 40)*j
			g.label_at(panel,TITLES[name],left,top+5,16,"4c4140")
			var b = g.btn(panel,"",left+202,top,111,capture.bind(name))
			b.size.y = 35
			b.add_theme_font_size_override("font_size",16)
			buttons[name] = b
	g.label_at(panel,"우클릭  둘러보기     휠  확대     휠 클릭  복귀",32,478,15,"79604f")
	g.label_at(panel,"좌클릭  집기 · 분사 · 작업      꾹  연속 사용",375,478,15,"79604f")
	g.label_at(panel,"F8  FPS 표시 · 숨기기     F8을 다른 동작에 쓰고 있다면 Ctrl + F8",32,501,14,"256259")
	var rule := ColorRect.new()
	rule.color = Color("e5d6c1")
	rule.position = Vector2(32,524)
	rule.size = Vector2(1002,2)
	panel.add_child(rule)
	notice = g.label_at(panel,"",32,553,16,"77624d")
	notice.size = Vector2(660,60)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.btn(panel,"기본값 복원",734,551,142,defaults)
	confirm = g.btn(panel,"적용",891,551,143,apply)
	overlay.hide()
	update_labels()

func visible() -> bool:
	return overlay and overlay.visible

func open():
	if saving or not g.hand_available() or g.minimap.enlarged:
		return
	g.cam.release_cursor()
	g.mouse_hand = false
	g.key_hand = false
	g.dashboard.held = false
	g.motion[g.my] = Vector2.ZERO
	g.acting[g.my] = false
	g.sprinting[g.my] = false
	targeting = ""
	draft = bound.duplicate()
	overlay.move_to_front()
	overlay.show()
	if g.solo or g.duo_practice:
		refresh("연습 중에만 적용됩니다. F2~F5는 싱글 테스트 전용입니다." if g.solo else "이 PC의 이번 연습에만 적용돼요.")
	else:
		refresh("변경한 키는 내 계정에만 적용돼요.  F1, Esc, Enter는 고정입니다.")

func close():
	if saving:
		return
	targeting = ""
	draft.clear()
	overlay.hide()
	g.panel_hold = 0.0

func refresh(note: String):
	notice.text = note
	for name in buttons:
		var b: Button = buttons[name]
		b.text = "입력 대기" if name==targeting else key_name(draft[name])
		var style := b.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		style.bg_color = Color("b75132" if name==targeting else ("226b64" if draft[name]!=DEFAULT[name] else "e9dfcb"))
		b.add_theme_color_override("font_color",Color.WHITE if name==targeting or draft[name]!=DEFAULT[name] else Color("314842"))
		b.add_theme_color_override("font_hover_color",Color.WHITE)
		b.add_theme_stylebox_override("normal",style)
	confirm.disabled = saving or not targeting.is_empty()

func defaults():
	if saving:
		return
	targeting = ""
	draft = DEFAULT.duplicate()
	refresh("기본 키 배치로 돌렸어요. 적용을 누르면 저장돼요.")

func capture(name: String):
	if saving:
		return
	targeting = name
	refresh(TITLES[name]+"에 쓸 키를 눌러 주세요. Esc로 취소할 수 있어요.")

func key(e: InputEventKey):
	if saving or not e.pressed or e.echo:
		return
	var k := code(e)
	if k==KEY_ESCAPE:
		if targeting.is_empty():
			close()
		else:
			targeting = ""
			refresh("입력을 취소했어요.")
		return
	if targeting.is_empty():
		if k==KEY_F1:
			close()
		elif k in [KEY_ENTER,KEY_KP_ENTER]:
			apply()
		return
	if g.solo and k in [KEY_F2,KEY_F3,KEY_F4,KEY_F5]:
		refresh("F2~F5는 싱글 테스트 전용입니다.")
		return
	if not allowed(k) or e.ctrl_pressed or e.meta_pressed or e.alt_pressed:
		refresh("문자, 숫자, 방향키, Shift, Space, Tab, Home, End, F2~F12 중 하나를 눌러 주세요.")
		return
	var previous = draft.find_key(k)
	var text: String = TITLES[targeting]+"   →   "+key_name(k)
	if previous!=null and previous!=targeting:
		draft[previous] = draft[targeting]
		text += "     ·     "+TITLES[previous]+"   →   "+key_name(draft[previous])
	draft[targeting] = k
	targeting = ""
	refresh(text)

func overrides(mapping: Dictionary) -> Dictionary:
	var values := {}
	for name in DEFAULT:
		if mapping[name]!=DEFAULT[name]:
			values[name] = mapping[name]
	return values

func restore(values: Variant) -> bool:
	if not values is Dictionary:
		return false
	var next := DEFAULT.duplicate()
	var seen := {}
	for name in DEFAULT:
		var value = values.get(name,DEFAULT[name])
		# Upgrade a pre-wardrobe or pre-notebook layout without stealing O or N.
		if name in ["wardrobe","notebook"] and not values.has(name) and seen.has(value):
			for fallback in range(KEY_A,KEY_Z+1):
				if not seen.has(fallback) and not values.values().has(fallback) and (name=="notebook" or fallback!=KEY_N):
					value = fallback
					break
		if not (value is int or value is float) or value<0 or value>0xffffff or value!=int(value) or not allowed(int(value)) or seen.has(int(value)):
			return false
		seen[int(value)] = true
		next[name] = int(value)
	bound = next
	loaded = true
	update_labels()
	return true

func reset():
	saving = false
	if visible():
		close()
	bound = DEFAULT.duplicate()
	loaded = false
	update_labels()

func apply():
	if saving or not targeting.is_empty() or not visible():
		return
	var values := overrides(draft)
	var remote = g.album.remote
	if remote:
		saving = true
		refresh("내 계정에 저장하고 있어요…")
		var epoch: int = remote.epoch
		var stored := values.duplicate()
		if g.outfits.version==g.outfits.SESSION:
			stored.erase("wardrobe")
		var result: Dictionary = await remote.query({"p_action":"controls","p_info":stored})
		if remote.epoch!=epoch:
			return
		saving = false
		if not result.get("ok",false):
			refresh("저장하지 못했어요. 연결을 확인한 뒤 다시 적용해 주세요.")
			return
	restore(values)
	close()
	if remote and g.outfits.version==g.outfits.SESSION and values.has("wardrobe"):
		g.album.announce("옷장 키는 이번 접속에만 적용돼요.")
	else:
		g.album.announce("키보드 설정을 적용했어요.")

func update_labels():
	if not g or not g.album.button_album:
		return
	g.album.button_capture.text = "촬영  "+label("photo")
	g.album.button_album.text = "앨범  "+label("album")
	g.book_button.text = "가계부  "+label("book")
	if g.wardrobe.shortcut: g.wardrobe.shortcut.text = "옷장  "+label("wardrobe")
	if is_instance_valid(g.life.journal) and g.life.journal.fallback:
		g.life.journal.fallback.text = "수첩  "+label("notebook")
	for b in [g.album.button_capture,g.album.button_album,g.life.journal.fallback if is_instance_valid(g.life.journal) else null,g.wardrobe.shortcut]:
		if not is_instance_valid(b): continue
		b.clip_text = true
		b.tooltip_text = b.text
		var measure: Font = b.get_theme_font("font")
		var sz := 15
		while sz>11 and measure.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>b.size.x-12.: sz -= 1
		b.add_theme_font_size_override("font_size",sz)
	if g.hud.visible and g.started:
		g.work_ui()
