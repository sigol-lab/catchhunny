extends RefCounted
## Shared entry screens. A detached menu never consumes input over the world.
const Graphics = preload("res://village/lettering.gd")
var word: TextureRect
var banners := []
var papers := []
var game
var last := -1
var slide: Tween

func setup(g):
	game = g
	if g.solo: return
	word = TextureRect.new()
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.position = Vector2(608,16)
	word.size = Vector2(614,163)
	word.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	word.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if DisplayServer.get_name()!="headless":
		word.texture = Graphics.title()
	word.hide()
	g.ui.add_child(word)

func register(panel: Panel):
	if not word: return
	papers.append(panel)
	panel.visibility_changed.connect(sync)
	sync()

func sync():
	if not is_instance_valid(word): return
	var screen := -1
	for i in papers.size():
		if is_instance_valid(papers[i]) and papers[i].visible: screen = i
	word.visible = screen>=0
	if screen==last: return
	last = screen
	for b in banners: b.disabled = game.account.busy
	if slide and slide.is_valid():
		slide.kill()
	for b in papers:
		if is_instance_valid(b): b.modulate.a = 1.
	if screen<0 or not game.is_inside_tree() or DisplayServer.get_name()=="headless": return
	if game.life.preferences and game.life.preferences.shake==0: return
	var active: Panel = papers[screen]
	active.modulate.a = .78
	slide = active.create_tween()
	slide.tween_property(active,"modulate:a",1.,.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func tile(c: String,r: int) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(c)
	bg.set_corner_radius_all(r)
	return bg

static func emblem(parent: Control,k: int,x: int,y: int,w:=34):
	var icon := TextureRect.new()
	icon.position = Vector2(x,y)
	icon.size = Vector2(w,w)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name()!="headless": icon.texture = Graphics.emblem(k)
	parent.add_child(icon)

static func rule(parent: Control,y: int):
	var bar := HSeparator.new()
	bar.position = Vector2(32,y)
	bar.size = Vector2(parent.size.x-64,1)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var thread := StyleBoxLine.new()
	thread.color = Color("e7cfaa")
	thread.thickness = 1
	bar.add_theme_stylebox_override("separator",thread)
	parent.add_child(bar)

static func sheet(panel: Panel):
	var paper := tile("fffaeffd",25)
	paper.set_border_width_all(2)
	paper.border_color = Color("fff7dc")
	paper.border_width_bottom = 5
	paper.shadow_color = Color("39291d40")
	paper.shadow_size = 18
	paper.shadow_offset = Vector2(0,6)
	panel.add_theme_stylebox_override("panel",paper)
	for i in 3:
		var stripe := Panel.new()
		stripe.position = Vector2(34+24*i,1)
		stripe.size = Vector2(22,6)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stripe.add_theme_stylebox_override("panel",tile(["dc6c50","ebb74e","2e877f"][i],2))
		panel.add_child(stripe)

func header(panel: Panel,k: int,name: String,h:=true):
	register(panel)
	sheet(panel)
	emblem(panel,k,29,20)
	game.label_at(panel,name,72,27,15,"1f6d65")
	var ver: Label = game.label_at(panel,"v"+str(ProjectSettings.get_setting("application/config/version")),panel.size.x-124,25,14,"916137")
	ver.size.x = 92
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if h: rule(panel,63)

static func action(b: Button,kind:=0,h:=46,size:=16) -> Button:
	var palette: Array = [
		["1f6c62","277f70","184a44","fff9e7","1a534b"],
		["f6e9d2","ecd7b6","e4c79e","674436","e7d4b6"],
		["ffd46c","ffde89","edb958","4e3628","dda44d"],
		["e1f0eb","cee7dd","b3d8ca","185b56","c9e2d7"],
		["ce6040","da7653","b0462a","fffbee","b14a2d"]
	][kind]
	b.size.y = h
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size",size)
	for i in 3:
		var stone := tile(palette[i],13)
		stone.border_color = Color(palette[4])
		stone.border_width_bottom = 1 if i==2 else 3
		b.add_theme_stylebox_override(["normal","hover","pressed"][i],stone)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,Color(palette[3]))
	var outline := tile("00000000",13)
	outline.set_border_width_all(2)
	outline.border_color = Color("b86838" if kind!=0 else "ffc55e")
	b.add_theme_stylebox_override("focus",outline)
	return b

func practice(panel: Panel):
	rule(panel,510)
	var solo: Button = action(game.btn(panel,"싱글 연습하기     ·     온라인 저장 안 함",32,531,434,game.open_practice),3,47,16)
	solo.name = "Practice"
	emblem(solo,2,14,6,32)
	solo.disabled = game.account.busy
	banners.append(solo)

func lock(on: bool):
	for button in banners: button.disabled = on
