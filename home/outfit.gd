extends RefCounted
## One fitted look per person. Persist only stable, bounded item and swatch
## numbers. Ready-made combinations are expanded before crossing the wire.
const Library = preload("res://village/collection.gd")
const CLOTH = preload("res://jobs/cloth.gdshader")
const COAT := 0
const BOOT := 1
const HAT := 2
const FRAME := 3
const BAG := 4
const BASE := 10
const SET := 5
const CATEGORIES := ["옷","신발","모자","안경","가방","코디"]
const SLOT := ["coat","boot","hat","frame","bag"]
const COUNTS := [12,8,12,8,8,12]
const FIRST := [1,1,2,1,2]
const STOCK := ["기본 작업복","기본 신발","커플 베레모","벗기","기본 가방"]
const COLORS := ["","fbf2db","efbd74","ed873d","d94948","ed86a3","a687da",
	"427cce","72c7e3","39a68c","7eaa4b","945a3e","303249"]
const NAMES := ["원래 색","우유","꿀","살구","체리","장미","라일락","파랑","하늘","민트","연두","밤","먹색"]
const PLAIN := [0,0,0,0,0, 0,0,0,0,0,0]
const SET_NAMES := ["꿀벌 소풍","주말 농장","빗길 산책","꼬마 선장","동네 빵집","별빛 산책",
	"야구장 가는 날","꽃 나들이","숲속 탐험","출동 준비","첫눈","딸기 우유"]
const SETS := [
	[1,2,11,1,2, 0,11,0,0,0,0],
	[2,1,4,0,3, 0,4,0,0,0,0],
	[3,3,5,0,7, 2,0,2,0,0,0],
	[4,1,10,0,6, 0,7,0,0,0,0],
	[5,7,7,1,7, 0,0,0,0,0,0],
	[6,6,2,6,5, 0,6,6,2,0,0],
	[7,1,3,2,1, 0,0,4,0,0,0],
	[8,4,8,3,4, 0,0,0,0,0,0],
	[9,2,6,7,3, 0,0,0,0,0,0],
	[10,2,9,4,0, 0,12,0,0,0,0],
	[11,5,2,5,5, 0,0,4,0,0,0],
	[1,5,8,0,4, 5,5,5,0,0,0],
]
static var catalog := {}
static var materials := {}

static func read(value: Variant) -> Array:
	if not value is Array or value.size()!=PLAIN.size(): return []
	var result := []
	for i in value.size():
		var n = value[i]
		if not (n is float or n is int) or not is_finite(n) or n<0 or n>=(COUNTS[i] if i<5 else COLORS.size()) or n!=int(n):
			return []
		result.append(int(n))
	return result

static func key(slot: int,item: int) -> String:
	return "wear_%s_%02d"%[SLOT[slot],item]

static func info(slot: int,item: int) -> Dictionary:
	if catalog.is_empty():
		var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/outfits/catalog.json"))
		if not manifest is Dictionary: return {}
		for spec in manifest.models:
			catalog[spec.key] = spec
	return catalog.get(key(slot,item),{})

static func title(slot: int,item: int) -> String:
	if slot==SET: return SET_NAMES[item]
	if item==0: return STOCK[slot]
	if item<FIRST[slot]: return "벗기"
	return info(slot,item).get("label","")

static func tinted(slot: int,item: int) -> bool:
	if slot==HAT or slot==FRAME: return item>=FIRST[slot]
	return slot!=BAG or item!=1

static func ink(g,p: int,look: Array,slot: int) -> String:
	var color: int = look[BASE if slot==BASE else slot+5]
	if color: return COLORS[color]
	if slot==BASE: return g.COATS[p]
	var item: int = look[slot]
	if item>=FIRST[slot]: return info(slot,item).get("ink","ffffff")
	return g.COATS[p] if slot==COAT else g.TRIMS[p]

static func trim(color: String) -> String:
	return Color(color).darkened(.32).to_html(false)

static func fabric(color: String) -> ShaderMaterial:
	if not materials.has(color):
		var mat := ShaderMaterial.new()
		mat.shader = CLOTH
		mat.set_shader_parameter("dye",Color(color))
		materials[color] = mat
	return materials[color]

static func paint(g,parts: Array,color: String):
	var mat = g.paint(color)
	for part in parts:
		part.material_override = mat

static func show_parts(parts: Array,show: bool):
	for part in parts:
		part.visible = show

# Names and colours are always looked up locally, never supplied by a peer.
static func model(slot: int,item: int) -> ArrayMesh:
	return Library.shape("outfits",key(slot,item)) if item>=FIRST[slot] else null

static func fit(g,d: Dictionary,p: int,look: Array) -> bool:
	var spec := read(look)
	if spec.is_empty(): return false
	d.cap.visible = spec[HAT]==0 and 2 in g.book.data.owned
	if d.look==spec: return true
	var rig = d.rig
	var hood := ink(g,p,spec,BASE)
	var suit := ink(g,p,spec,COAT)
	var shoe := ink(g,p,spec,BOOT)
	var bag := ink(g,p,spec,BAG)
	var anchors := [[rig.torso],rig.ankles,[d.head],[d.head],[rig.torso]]
	var custom := []
	for slot in SLOT.size():
		var mesh := model(slot,spec[slot])
		custom.append(mesh!=null)
		if mesh and not d.pieces.has(slot):
			d.pieces[slot] = []
			for parent in anchors[slot]:
				var piece := MeshInstance3D.new()
				piece.name = "Outfit_"+SLOT[slot]
				# A tiny wire shadow can look like a second pair of eyes.
				if slot==FRAME: piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				parent.add_child(piece)
				d.pieces[slot].append(piece)
		for node in d.pieces.get(slot,[]):
			node.visible = mesh!=null
			if mesh:
				node.mesh = mesh
				node.material_override = fabric(ink(g,p,spec,slot))
	paint(g,d.hood,hood)
	paint(g,d.pads,trim(hood) if spec[BASE] else g.TRIMS[p])
	show_parts(d.shirt,not custom[COAT])
	d.suit.material_override = g.paint(suit)
	d.pocket.material_override = g.paint(trim(suit) if spec[5] else g.TRIMS[p])
	var sleeve := suit
	var cuff := trim(suit) if spec[COAT] or spec[5] else String(g.TRIMS[p])
	match spec[COAT]:
		1: cuff = "653c33"
		2,5,7: sleeve = "fff0cc"
		4,6,8: cuff = "fff0cc"
		9,10: sleeve = "40586a"
	paint(g,rig.sleeves,sleeve)
	paint(g,rig.cuffs,cuff)
	paint(g,rig.thighs,("324f67" if spec[COAT] in [3,5,6,7,9,10,11] else "fff0cc" if spec[COAT]==8 else suit))
	paint(g,rig.shins,("fff1d0" if spec[BOOT] in [1,4,6] else trim(shoe)) if spec[BOOT] else shoe)
	show_parts(d.boots,not custom[BOOT])
	show_parts(rig.toe_caps,not custom[BOOT])
	paint(g,d.boots,shoe)
	paint(g,rig.toe_caps+rig.heels,trim(shoe) if spec[6] else g.SOLES[p])
	show_parts(d.bag,spec[BAG]!=1 and not custom[BAG])
	show_parts(d.flap,spec[BAG]!=1 and not custom[BAG])
	paint(g,d.bag,bag)
	# Taller crowns have ear openings. A chef's toque fully covers the ears.
	for ear in d.ears:
		ear.visible = not (custom[HAT] and spec[HAT] in [6,7,9,10])
		ear.position.y = .402 if custom[HAT] and spec[HAT] in [2,3,4,5] else .32
	preload("res://home/uniforms.gd").pin(g,d,spec)
	d.look = spec
	rig.finish.costume(d)
	return true
