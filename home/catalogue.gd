extends RefCounted
## The shelf and detail card share one offline render of every item.
## Even with 288 pieces, hovering creates no 3D objects or render passes.
const L = preload("res://home/layout.gd")
const TILE := 112
const FILE := "res://assets/living/previews.webp"
static var sheet: ImageTexture
static var cache := {}
var fees := []
var pop: Panel
var title: Label
var kind: Label
var measure: Label
var extra: Label
var card: TextureRect
var row := -1

static func icon(k: int) -> AtlasTexture:
	if cache.has(k): return cache[k]
	if not sheet:
		if not FileAccess.file_exists(FILE): return null
		var image := Image.load_from_file(FILE)
		if not image or image.get_size()!=Vector2i(TILE*12,TILE*10): return null
		image.generate_mipmaps()
		sheet = ImageTexture.create_from_image(image)
	var crop := AtlasTexture.new()
	crop.atlas = sheet
	crop.region = Rect2(k%12*TILE,k/12*TILE,TILE,TILE)
	crop.filter_clip = true
	cache[k] = crop
	return crop

func setup(g,panel: Panel,buttons: Array):
	for j in buttons.size():
		var b: Button = buttons[j]
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.expand_icon = true
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_theme_constant_override("h_separation",8)
		b.add_theme_constant_override("icon_max_width",26)
		b.add_theme_color_override("font_hover_color",Color("ffffff"))
		b.add_theme_color_override("font_pressed_color",Color("ffffff"))
		var fee: Label = g.label_at(b,"",182,0,14)
		fee.size = Vector2(79,30)
		fee.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fee.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		fee.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fees.append(fee)
		b.mouse_entered.connect(show_card.bind(j))
		b.mouse_exited.connect(leave.bind(j))
	pop = g.panel(0,0,221,246)
	pop.reparent(panel,false)
	pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pop.hide()
	var swatch := Panel.new()
	swatch.position = Vector2(10,10)
	swatch.size = Vector2(201,130)
	pop.add_child(swatch)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("efe4d3")
	style.set_corner_radius_all(13)
	swatch.add_theme_stylebox_override("panel",style)
	card = TextureRect.new()
	card.position = Vector2(50,15)
	card.size = Vector2(120,120)
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pop.add_child(card)
	title = g.label_at(pop,"",15,148,18)
	measure = g.label_at(pop,"",15,179,14,"1c6862")
	extra = g.label_at(pop,"",15,207,13,"805b48")
	kind = g.label_at(pop,"",20,17,13,"926047")
	for c in pop.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visibility_changed.connect(dismiss)

func bind_item(b: Button,j: int,k: int,price: String,on: bool,stock: bool):
	b.icon = icon(k)
	b.text = L.title(k)
	b.set_meta("kind",k)
	b.set_meta("selected",on)
	b.set_meta("stock",stock)
	fees[j].text = price
	ink(b,j,row==j)
	if row==j: show_card(j)

func ink(b: Button,j: int,hover: bool):
	var tone := "fffaf0" if hover or b.get_meta("selected",false) else ("1a735d" if b.get_meta("stock",false) else "855039")
	fees[j].add_theme_color_override("font_color",Color(tone))

func dismiss():
	if row>=0: leave(row)
	pop.hide()

func leave(j: int):
	if row==j:
		row = -1
		pop.hide()
	ink(fees[j].get_parent(),j,false)

func show_card(j: int):
	var b: Button = fees[j].get_parent()
	if not b.is_visible_in_tree() or not b.has_meta("kind") or not b.icon: return
	if row!=j and row>=0: leave(row)
	row = j
	var k: int = b.get_meta("kind")
	var d := L.extent(k)
	ink(b,j,true)
	card.texture = b.icon
	title.text = L.title(k)
	kind.text = "%03d"%(k+1)
	measure.text = "%.2f × %.2f m    높이 %.2f m"%[d.x,d.z,d.y]
	extra.text = "바닥에 겹쳐 놓기" if k in [24,45,108] else "기본 마감  ·  "+str(L.price(k))+" 코인"
	if L.small(k): extra.text = "테이블 위에 놓을 수 있어요"
	elif k in L.SEATS: extra.text = "혼자 앉는 자리" if k in L.SINGLE else "나란히 앉는 두 자리"
	elif k in L.LAMPS: extra.text = "저녁에 불이 켜져요"
	elif k in L.TOPS: extra.text = "상판에 소품을 놓을 수 있어요"
	pop.position = Vector2(319,clampf(201+32*j-106.,88.,350.))
	pop.show()
