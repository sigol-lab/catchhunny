extends "res://valley/chapter.gd"
## Persistent changes always use Chapter.save. Models, in-flight grabs and
## temporary seat assignments are intentionally room-only.
const L = preload("res://village/layout.gd")
const Visitor = preload("res://village/resident.gd")
var footprints := []
var wake := 0.
var observed := -1

func available() -> bool:
	return game.life.starlight and game.life.extended

func begin():
	footprints.clear()
	observed = -1
	wake = 0.

func mount(s):
	super.mount(s)
	footprints.clear()
	observed = -1
	wake = 0.

func stop():
	footprints.clear()
	super.stop()

func resume():
	observed = -1
	wake = 0.

func reserved(at: Vector2,half: Vector2,yaw: float) -> bool:
	for r in footprints:
		if L.intersects(at,half,yaw,r[0],r[1],.0): return true
	return false

func clear_plot(at: Vector2,half: Vector2,extra:=true) -> bool:
	for tile in game.village.layout.rows:
		if tile[L.OUT] and L.intersects(at,half,0.,L.point(tile),L.extent(tile),L.yaw(tile)): return false
	if extra:
		for b in game.village.index.fixed:
			if L.intersects(at,half,0.,b[0],b[1],.0): return false
		if game.life.commons.reserved(at,half,0.) or game.life.routes.reserved(at,half,0.): return false
	return not game.life.star_reserved(at,half,0.)

func choose_plot(points: Array,half: Vector2) -> int:
	for i in points.size():
		if clear_plot(points[i],half):
			footprints.append([points[i],half])
			return i
	return -1

func world(at: Vector2,y:=.0) -> Vector3:
	return point(at,Ground.elevation(at)+y)

func visitor(n: Node3D,at: Vector3,label: String,kind: String,coat: int,mark:=true) -> Node3D:
	var staff := Visitor.new()
	n.add_child(staff)
	staff.create(game.street(),-1,[label,"",Vector2.ZERO,coat,kind,[]])
	staff.position = at
	if mark:
		var symbol = game.street().sign_at(staff,Vector3(0,2.37,0),"!","ffce53",.012)
		symbol.visibility_range_end = 36.
		symbol.outline_size = 12
		symbol.outline_modulate = Color("603c25")
	return staff

func route_card(ui,id: String,label: String,detail: String,pos: Vector2):
	ui.card(id,label,detail,"길 표시" if pos.is_finite() else "",ui.route.bind(pos,label) if pos.is_finite() else Callable())

func perform(token: String,close:=true):
	if close: game.life.journal.close()
	request(token)

func resident(p: int,at: Vector2,range0:=2.65) -> bool:
	return roads() and available() and vacant(p) and near(p,at,range0)

func changed_event(p: int,doc: Dictionary,verb: String,item: int,memo: String,pay: int) -> bool:
	if not save(p,doc,verb,item,memo,pay): return false
	game.life.broadcast(memo+("   +%d 코인"%pay if pay>0 else "   %d 코인"%pay))
	return true

static func safe_name(v: Variant,max_chars:=14) -> bool:
	if not v is String or v.is_empty() or v.length()>max_chars or v!=v.strip_edges(): return false
	for i in v.length():
		var c: int = v.unicode_at(i)
		if c<32 or c==127 or c==91 or c==93: return false
	return true

static func encoding(s: String) -> String:
	return s.to_utf8_buffer().hex_encode()

static func decoded(hex: String,limit:=14) -> String:
	if hex.length()>limit*8 or hex.length()%2!=0 or not hex.is_valid_hex_number(false): return ""
	var raw: PackedByteArray = hex.hex_decode()
	var s := raw.get_string_from_utf8()
	return s if s.to_utf8_buffer()==raw and safe_name(s,limit) else ""

static func pose_of(n: Node3D) -> Array:
	var v := n.position
	return [roundi(v.x*100),roundi(v.y*100),roundi(v.z*100),roundi(n.rotation.x*1000),roundi(n.rotation.y*1000),roundi(n.rotation.z*1000)]

static func pose_valid(v) -> bool:
	return row_ok(v,[[-228000,228000],[-600,39600],[-150000,150000],[-3142,3142],[-3142,3142],[-3142,3142]])

static func pose_xyz(v: Array) -> Vector3:
	return Vector3(v[0],v[1],v[2])*.01

static func pose_angles(v: Array) -> Vector3:
	return Vector3(v[3],v[4],v[5])*.001

func shipped(k: int) -> bool:
	return game.life.haul.pinned(k) or game.life.rigging.tied(0,200+k)
