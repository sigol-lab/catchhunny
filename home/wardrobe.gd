extends RefCounted
## Draft and live clothes are separate. Only the confirmation button updates
## the character in town, and online only after an account acknowledgement.
const O = preload("res://home/outfit.gd")
const Fitting = preload("res://home/fitting.gd")
const Art = preload("res://home/wardrobe_art.gd")
const TABS := [O.SET,O.COAT,O.BOOT,O.HAT,O.FRAME,O.BAG]
const INK := "26463e"
const GREEN := "166960"
const MUTED := "765f49"
const PAPER := "fffaf0"
var g
var shortcut: Button
var shade: ColorRect
var board: Panel
var mirror: Panel
var booth: Fitting
var portrait: TextureRect
var walking: Button
var heading: Label
var base_caption: Label
var item_caption: Label
var status: Label
var summary: Label
var apply_button: Button
var atlas: ImageTexture
var tabs := []
var cards := []
var base_colors := []
var dyes := []
var part := O.SET
var draft := []
var person := -1
var epoch := 0
var busy := false
var past := []
var undo_button: Button
var match_button: Button
var dirty := false
var edited_before_index := false
var message := ""

func setup(game):
	g = game
	shortcut = g.btn(g.drawer,"옷장  O",286,7,90,open)
	shortcut.size.y = 44
	shortcut.add_theme_font_size_override("font_size",15)

func visible() -> bool:
	return shade!=null and shade.visible

static func style(bg: String,rad:=14,border:="",width:=0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.set_corner_radius_all(rad)
	s.corner_detail = 12
	if width:
		s.set_border_width_all(width)
		s.border_color = Color(border)
	return s

func caption(base: Control,value: String,x: int,y: int,w: int,size: int,col:=INK,center:=false) -> Label:
	var l: Label = g.label_at(base,value,x,y,size,col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(w,size*1.61)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func art(base: Control,kind: int,rect: Rect2) -> Control:
	var a := Art.new()
	a.kind = kind
	a.position = rect.position
	a.size = rect.size
	base.add_child(a)
	return a

func action(base: Control,title: String,rect: Rect2,fn: Callable,size:=16) -> Button:
	var b: Button = g.btn(base,title,int(rect.position.x),int(rect.position.y),int(rect.size.x),fn)
	b.size = rect.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",size)
	return b

func paint_button(b: Button,active:=false,bg:="f2e9d8"):
	b.add_theme_stylebox_override("normal",style(GREEN if active else bg,13))
	b.add_theme_stylebox_override("hover",style("207c6d" if active else "f8d298",13))
	b.add_theme_stylebox_override("pressed",style("14584f" if active else "f3bf74",13))
	for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,Color("fffdf1" if active else INK))

func swatches(parent: Panel,x: int,y: int,step: int,edge: int,body: bool) -> Array:
	var options := []
	for i in O.COLORS.size():
		var b := action(parent,"",Rect2(x+i*step,y,edge,edge),choose_color.bind(body,i))
		b.tooltip_text = ("캐릭터  " if body else "")+O.NAMES[i]
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		for key in ["hover","pressed"]:
			b.add_theme_stylebox_override(key,style("f7c885",edge/2))
		var disk = art(b,Art.Kind.SWATCH,Rect2(0,0,edge,edge))
		disk.original = i==0
		options.append(b)
	return options

func build():
	shade = ColorRect.new()
	shade.color = Color("112b32ae")
	shade.size = Vector2(1280,720)
	shade.z_index = 76
	shade.name = "Wardrobe"
	g.ui.add_child(shade)
	board = g.panel(94,26,1092,668)
	board.reparent(shade,false)
	var frame := style(PAPER,29,"fffdf5",3)
	frame.shadow_color = Color("102e3463")
	frame.shadow_offset = Vector2(0,7)
	frame.shadow_size = 21
	board.add_theme_stylebox_override("panel",frame)
	mirror = Panel.new()
	mirror.position = Vector2(17,17)
	mirror.size = Vector2(426,565)
	board.add_child(mirror)
	art(mirror,Art.Kind.MIRROR,Rect2(Vector2.ZERO,mirror.size))
	heading = caption(mirror,"",68,13,266,27,"1b524c")
	caption(mirror,"드래그로 회전  ·  휠로 확대",232,24,180,13,"47766b",true)
	booth = Fitting.new()
	shade.add_child(booth)
	booth.setup()
	# Leave the heading and instructions outside the zoomed image.
	var window := Control.new()
	window.position = Vector2(28,54)
	window.size = Vector2(370,357)
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mirror.add_child(window)
	portrait = TextureRect.new()
	portrait.position = Vector2(0,-13)
	portrait.size = Vector2(370,370)
	portrait.texture = booth.get_texture()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.mouse_default_cursor_shape = Control.CURSOR_DRAG
	portrait.gui_input.connect(drag)
	window.add_child(portrait)
	for side in [-1,1]:
		var b := action(mirror,"",Rect2(18 if side<0 else 366,213,42,52),booth.rotate_view.bind(side*.5*PI))
		paint_button(b,false,"fffcf0da")
		art(b,Art.Kind.LEFT if side<0 else Art.Kind.RIGHT,Rect2(Vector2.ZERO,b.size))
		b.tooltip_text = "왼쪽으로 돌리기" if side<0 else "오른쪽으로 돌리기"
	walking = action(mirror,"걸어 보기",Rect2(81,418,125,37),walk,15)
	paint_button(walking,false,"fff9ea")
	paint_button(action(mirror,"정면으로",Rect2(218,418,125,37),front,15),false,"fff9ea")
	base_caption = caption(mirror,"",20,477,385,16)
	base_colors = swatches(mirror,19,511,30,29,true)
	var image := Image.load_from_file("res://assets/outfits/cards.webp")
	if image and image.get_size()==Vector2i(1920,1120):
		image.generate_mipmaps()
		atlas = ImageTexture.create_from_image(image)
	for j in TABS.size():
		var tab := action(board,O.CATEGORIES[TABS[j]],Rect2(464+102*j,21,96,48),choose_tab.bind(TABS[j]),17)
		tab.tooltip_text = O.CATEGORIES[TABS[j]]+"    "+str(j+1)
		tabs.append(tab)
	for i in 12:
		var b := action(board,"",Rect2(0,0,144,126),choose.bind(i))
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_child(icon)
		var mark = art(b,Art.Kind.CHECK,Rect2(115,6,23,23))
		var empty = art(b,Art.Kind.EMPTY,Rect2(34,9,76,76))
		var name := caption(b,"",3,96,138,15,INK,true)
		cards.append({"button":b,"icon":icon,"name":name,"tick":mark,"empty":empty})
	item_caption = caption(board,"",466,493,596,17,GREEN)
	summary = caption(board,"",466,529,598,15,MUTED)
	dyes = swatches(board,466,530,47,39,false)
	match_button = action(board,"",Rect2(909,487,161,39),match_partner,15)
	paint_button(match_button,false,"f8debf")
	match_button.tooltip_text = "캐릭터 색상은 그대로 두고 짝꿍의 옷과 소품을 입어 봐요."
	var line := ColorRect.new()
	line.color = Color("e8dec9")
	line.position = Vector2(21,597)
	line.size = Vector2(1049,2)
	board.add_child(line)
	paint_button(action(board,"기본 차림",Rect2(22,611,120,42),reset_look,15))
	paint_button(action(board,"섞어 입기",Rect2(151,611,120,42),shuffle,15))
	undo_button = action(board,"되돌리기",Rect2(280,611,110,42),undo,15)
	paint_button(undo_button)
	undo_button.tooltip_text = "이전 선택으로   Ctrl+Z"
	status = caption(board,"",403,612,365,14,MUTED,true)
	status.size.y = 41
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paint_button(action(board,"취소  Esc",Rect2(780,611,122,42),close))
	apply_button = action(board,"입기  Enter",Rect2(912,607,156,50),apply,18)
	paint_button(apply_button,true)
	shade.hide()

func drag(e: InputEvent):
	if busy: return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			booth.tracking = e.pressed
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			booth.change_zoom(1.18 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.18)
	elif e is InputEventMouseMotion and booth.tracking and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		booth.rotate_view(e.relative.x*.015)

func open():
	if visible() or not g.hand_available() or g.minimap.enlarged or g.closing or not g.online or g.album.busy: return
	if g.outfits.saving:
		g.album.announce("의상을 저장하고 있어요.")
		return
	if not shade: build()
	g.cam.release_cursor()
	g.mouse_hand = false
	g.key_hand = false
	g.dashboard.held = false
	g.motion[g.my] = Vector2.ZERO
	g.acting[g.my] = false
	g.sprinting[g.my] = false
	g.panel_hold = 0.
	person = g.my
	epoch += 1
	dirty = false
	edited_before_index = false
	busy = false
	draft = g.outfits.worn[person].duplicate()
	past.clear()
	heading.text = g.CREW[person]+"의 옷장"
	mirror.add_theme_stylebox_override("panel",style("d4ece4" if not person else "fae8be",19))
	if g.solo and g.solo.banner: g.solo.banner.get_parent().hide()
	booth.use_doll(g,person)
	walking.text = "걸어 보기"
	shade.move_to_front()
	shade.show()
	choose_tab(O.SET)
	retry_index()

# If the sign-in read timed out, retry on explicit open/confirm. Never
# spin in step(), overlap a pending account request, or send a draft before
# the owner has seen that there is already a saved look.
func retry_index():
	var remote = g.album.remote
	if g.solo or not remote or g.outfits.version!=g.outfits.LOADING or remote.jobs>0: return
	var mark := epoch
	var ok: bool = await remote.refresh()
	if epoch!=mark or not visible(): return
	if not ok:
		refresh("연결이 끊겼어요. 입기를 누르면 다시 불러와요.")
		return
	if not dirty: draft = g.outfits.worn[person].duplicate()
	refresh()

func close():
	if not visible() or busy: return
	dismiss()

func dismiss():
	if not visible(): return
	epoch += 1
	busy = false
	shade.hide()
	booth.shut()
	if g.solo and g.solo.banner: g.solo.banner.get_parent().show()
	g.panel_hold = 0.
	draft.clear()
	past.clear()

func step(dt: float):
	if not visible(): return
	if not g.online or not g.hud.visible or g.my!=person or g.closing:
		dismiss()
		return
	if not dirty and not busy and draft!=g.outfits.worn[person]:
		draft = g.outfits.worn[person].duplicate()
		refresh()
	if not busy and message.is_empty():
		status.text = advice()
	booth.pose(dt)

func walk():
	if busy: return
	booth.walking = not booth.walking
	walking.text = "멈추기" if booth.walking else "걸어 보기"

func front():
	if busy: return
	booth.yaw = 0.
	booth.zoom = 1.

func remember():
	if not dirty and not g.solo and g.album.remote and g.outfits.version==g.outfits.LOADING:
		edited_before_index = true
	past.append(draft.duplicate())
	if past.size()>32: past.pop_front()
	dirty = true

func undo():
	if busy or past.is_empty(): return
	draft = past.pop_back()
	refresh()

func reset_look():
	if busy or draft==O.PLAIN: return
	remember()
	draft = O.PLAIN.duplicate()
	front()
	refresh()

func match_partner():
	if busy or not visible(): return
	var other: Array = g.outfits.worn[1-person]
	if other.slice(0,10)==draft.slice(0,10):
		refresh("이미 같은 옷을 입고 있어요.")
		return
	remember()
	draft = other.slice(0,10)+[draft[O.BASE]]
	front()
	refresh(g.CREW[1-person]+"와 같은 옷을 입어 봤어요.")

func shuffle():
	if busy: return
	remember()
	# A private RNG avoids changing the world's traffic or reward sequence.
	var rng := RandomNumberGenerator.new()
	for slot in 5:
		draft[slot] = rng.randi_range(1 if slot==O.COAT else 0,O.COUNTS[slot]-1)
		draft[slot+5] = rng.randi_range(1,O.COLORS.size()-1) if O.tinted(slot,draft[slot]) and rng.randf()<.5 else 0
	choose_tab(O.SET)
	front()

func choose_tab(slot: int):
	if busy: return
	part = slot
	booth.look_at_part(part)
	for j in tabs.size(): paint_button(tabs[j],TABS[j]==part)
	var h := 126 if O.COUNTS[part]==12 else 193
	for i in cards.size():
		var cell: Dictionary = cards[i]
		var b: Button = cell.button
		b.visible = i<O.COUNTS[part]
		if not b.visible: continue
		b.size.y = h
		b.position = Vector2(464+(i%4)*154,86+(i/4)*(h+8))
		cell.name.position.y = h-33
		cell.name.text = O.title(part,i)
		b.tooltip_text = ""
		var empty: bool = part!=O.SET and i>0 and i<O.FIRST[part]
		empty = empty or (part==O.FRAME and not i)
		if part==O.HAT and i==0:
			cell.name.text = "커플 베레모" if 2 in g.book.data.owned else "상점 연동"
			b.tooltip_text = "가계부의 공동 상점에서 산 커플 빨간 베레모를 써요."
		cell.empty.visible = empty
		cell.empty.position = Vector2(34,(h-30)*.5-38)
		cell.icon.visible = not empty and atlas!=null
		if cell.icon.visible:
			var clip := AtlasTexture.new()
			clip.atlas = atlas
			clip.region = Rect2(160*i,160*(part+person if part==O.SET else part),160,160)
			clip.filter_clip = true
			cell.icon.texture = clip
			cell.icon.position = Vector2(12,6)
			cell.icon.size = Vector2(120,h-37)
	refresh()

func choose(id: int):
	if busy or not visible() or id<0 or id>=O.COUNTS[part]: return
	if part==O.SET:
		# Changing clothes keeps the selected mascot colour.
		var combined: Array = O.SETS[id].slice(0,O.BASE)+[draft[O.BASE]]
		if draft==combined: return
		remember()
		draft = combined
	else:
		if id==draft[part]: return
		remember()
		draft[part] = id
		draft[part+5] = 0
	refresh()

func choose_color(body: bool,index: int):
	if busy or not visible() or index<0 or index>=O.COLORS.size(): return
	if not body and (part==O.SET or not O.tinted(part,draft[part])): return
	var target := O.BASE if body else part+5
	if draft[target]==index: return
	remember()
	draft[target] = index
	refresh()

func dye_row(row: Array,slot: int,index: int):
	var original := draft.duplicate()
	original[index] = 0
	for i in row.size():
		var disk = row[i].get_child(0)
		disk.selected = i==draft[index]
		disk.ink = Color(O.COLORS[i] if i else O.ink(g,person,original,slot))
		disk.queue_redraw()

func advice() -> String:
	if g.solo: return "싱글 연습 중에만 유지돼요."
	if not g.album.remote or g.outfits.version==g.outfits.SESSION: return "이번 접속에만 적용돼요."
	if g.outfits.version==g.outfits.LOADING:
		return "옷차림을 불러오는 중이에요." if g.album.remote.jobs>0 else "입기를 눌러 옷차림을 다시 불러오세요."
	if g.outfits.version<0: return "옷차림을 불러오지 못했어요."
	return "내 계정에 저장돼요. 코인은 들지 않아요."

func selection() -> int:
	if part!=O.SET: return draft[part]
	for i in O.SETS.size():
		if draft.slice(0,10)==O.SETS[i].slice(0,10): return i
	return -1

func refresh(note:=""):
	if not visible(): return
	O.fit(g,booth.mannequin,person,draft)
	match_button.visible = part==O.SET
	match_button.text = g.CREW[1-person]+"와 맞춰 입기"
	var index := selection()
	for i in O.COUNTS[part]:
		var cell: Dictionary = cards[i]
		var b: Button = cell.button
		var yes: bool = i==index
		cell.tick.visible = yes
		cell.name.add_theme_color_override("font_color",Color(GREEN if yes else "4d4940"))
		b.add_theme_stylebox_override("normal",style("def2e6" if yes else "f7eedf",16,GREEN if yes else "efe4d2",3 if yes else 1))
		b.add_theme_stylebox_override("hover",style("e1f5eb" if yes else "fff0cf",16,GREEN if yes else "eca961",3 if yes else 2))
		b.add_theme_stylebox_override("pressed",style("f6d69e",16,GREEN,2))
	base_caption.text = "캐릭터 색상    ·    "+O.NAMES[draft[O.BASE]]
	dye_row(base_colors,O.BASE,O.BASE)
	var dye := part!=O.SET and O.tinted(part,draft[part])
	for b in dyes: b.visible = dye
	summary.visible = not dye
	if part==O.SET:
		item_caption.text = "지금 입은 옷" if index<0 else O.SET_NAMES[index]
		var items := PackedStringArray()
		for j in 5:
			if j>=2 and not O.tinted(j,draft[j]) and not (j==O.HAT and draft[j]==0 and 2 in g.book.data.owned): continue
			items.append(O.title(j,draft[j]))
		summary.text = "  ·  ".join(items)
	elif dye:
		item_caption.text = O.title(part,index)+" 색상    ·    "+O.NAMES[draft[part+5]]
		dye_row(dyes,part,part+5)
	else:
		item_caption.text = O.CATEGORIES[part]
		summary.text = "공동 상점에서 커플 베레모를 사면 자동으로 써요." if part==O.HAT and index==0 else "착용하지 않아요. 다른 아이템을 고르면 색상도 바꿀 수 있어요."
	undo_button.disabled = past.is_empty() or busy
	apply_button.disabled = busy
	apply_button.text = "저장 중…" if busy else "입기  Enter"
	message = note
	status.text = note if note else advice()

func apply():
	if busy or not visible(): return
	if g.album.remote and not g.solo and g.outfits.version==g.outfits.LOADING:
		refresh()
		retry_index()
		return
	if draft==g.outfits.worn[person]:
		close()
		return
	if edited_before_index and g.outfits.version>=0 and g.outfits.worn[person]!=O.PLAIN:
		edited_before_index = false
		refresh("저장된 옷차림이 있어요. 다시 입으면 덮어써요.")
		return
	busy = true
	refresh("옷을 갈아입고 있어요.")
	var mark := epoch
	var result: String = await g.outfits.equip(g,person,draft)
	if mark!=epoch: return
	busy = false
	match result:
		"practice","session","ok":
			close()
			g.album.announce("옷차림을 저장했어요." if result=="ok" else "옷을 갈아입었어요.")
		"conflict":
			refresh("다른 곳에서 바뀌었어요. 다시 입으면 덮어써요.")
		"unavailable":
			refresh("계정 정보를 확인한 뒤 다시 입어 주세요.")
		"cancelled":
			dismiss()
		_:
			refresh("저장되지 않았어요. 연결을 확인하고 다시 입어 주세요.")

func key(e: InputEventKey):
	if not e.pressed or e.echo or busy: return
	var code: int = g.binds.code(e)
	if e.ctrl_pressed and code==KEY_Z:
		undo()
	elif code==KEY_ESCAPE or g.binds.action(e)=="wardrobe":
		close()
	elif code in [KEY_ENTER,KEY_KP_ENTER]:
		apply()
	elif code==KEY_TAB:
		choose_tab(TABS[posmod(TABS.find(part)+(-1 if e.shift_pressed else 1),TABS.size())])
	elif code>=KEY_1 and code<=KEY_6:
		choose_tab(TABS[code-KEY_1])
	elif code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		var d: int = {KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-4,KEY_DOWN:4}[code]
		var i := selection()
		choose(posmod(i+d,O.COUNTS[part]) if i>=0 else 0)
