extends RefCounted
## Captures keep their original pixels. Only the seasonal paper, stamp,
## sticker and personal star change. The wall never receives these fields.
const L = preload("res://village/layout.gd")
const Country = preload("res://village/backroads.gd")
const PINS := ["없음","하트","발바닥","꿀벌","별"]
const SEASONS := ["겨울","봄","여름","가을"]
var album
var saved := {}
var path := ""
var local_only := false
var next := 0
var icon := 0
var loved := false
var star: Button
var sticker: Button
var jump: Button
var listed := {}

func setup(g,a):
	album = a
	star = g.btn(a.screen,"☆ 찜하기",715,400,120,heart)
	sticker = g.btn(a.screen,"스티커",843,400,137,cycle)
	jump = g.btn(a.screen,"★  다음 즐겨찾기",715,441,265,next_favourite)
	for b in [star,sticker,jump]:
		b.size.y = 36
		b.add_theme_font_size_override("font_size",15)
		b.disabled = true
	a.button_capture.tooltip_text = "Shift + 촬영 키로 구도를 잡고 스티커를 고를 수 있어요."

func read_index():
	var g = album.get_parent()
	var target := "" if g.test or "--capture" in g.args else str(album.folder).path_join("cards.cfg")
	if album.remote: target = "" if not local_only or g.test else "user://postcard-pins.cfg"
	if path==target: return
	path = target
	saved.clear()
	if path.is_empty(): return
	var cfg := ConfigFile.new()
	if cfg.load(path)==OK and cfg.get_value("cards","marks",null) is Dictionary:
		saved = cfg.get_value("cards","marks")

func sync(info: Dictionary):
	local_only = not info.has("stars")
	listed.clear()
	if info.get("stars") is Array:
		for id in info.stars:
			if id is String: listed[id] = true
	read_index()

func id_key(id: String) -> String:
	return id.sha256_text()

func attach(id: String,data: Dictionary) -> Dictionary:
	if not local_only: return data
	var change = saved.get(id_key(id))
	if change is Array and change.size()==2:
		data = data.duplicate(true)
		data.favorite = change[0]==true
		data.sticker = decode(change[1])
	return data

func remember(id: String,data: Dictionary) -> bool:
	if album.remote and not local_only:
		if data.get("favorite")==true: listed[id] = true
		else: listed.erase(id)
		return true
	read_index()
	var pair := [data.get("favorite",false)==true,decode(data.get("sticker"))]
	var key := id_key(id)
	if not album.remote and not pair[0]:
		saved.erase(key)
	else: saved[key] = pair
	if path.is_empty(): return true
	var cfg := ConfigFile.new()
	cfg.set_value("cards","marks",saved)
	return cfg.save(path)==OK

static func decode(value) -> int:
	return clampi(int(value),0,PINS.size()-1) if value is int or value is float else 0

func enable(on: bool):
	if not star: return
	star.disabled = not on
	sticker.disabled = not on
	jump.disabled = not on

func load_card(info: Dictionary):
	read_index()
	loved = info.get("favorite")==true
	icon = decode(info.get("sticker"))
	update()

func update():
	star.text = "★ 찜 해제" if loved else "☆ 찜하기"
	sticker.text = "스티커  "+PINS[icon]
	var scope := "이 PC에서만" if local_only else "앨범에"
	star.tooltip_text = "즐겨찾기를 "+scope+" 저장해요"
	sticker.tooltip_text = "눌러서 바꾸고 수정 저장을 누르면 "+scope+" 적용해요"

func changed() -> bool:
	return not album.details.is_empty() and (icon!=decode(album.details.get("sticker")) or loved!=(album.details.get("favorite")==true))

func heart():
	if star.disabled or album.editing(): return
	loved = not loved
	update()
	await album.save_edit()
	if not album.busy and not album.details.is_empty() and loved!=(album.details.get("favorite")==true):
		loved = not loved
		update()

func cycle():
	if sticker.disabled or album.busy: return
	icon = (icon+1)%PINS.size()
	update()
	album.preview_edit("")

func next_sticker():
	next = (next+1)%PINS.size()

func sticker_name() -> String:
	return "스티커 "+PINS[next]

func next_favourite():
	if jump.disabled or album.editing(): return
	var ids: PackedStringArray = album.file_list
	for gap in range(1,ids.size()+1):
		var id: String = ids[(album.moment_index+gap)%ids.size()]
		var state = saved.get(id_key(id))
		var yes: bool = listed.has(id) if album.remote and not local_only else (state is Array and state.size()==2 and state[0]==true)
		if yes:
			album.advance(gap)
			return
	album.caption.text = "☆ 찜하기로 소중한 사진을 골라 주세요"

static func location(g,unit,job: String) -> String:
	var p: int = g.my
	if unit.job==g.Job.HOME: return "우리 집"
	var s = unit.street()
	if not s or not unit.on_road(p): return job.left(22)
	var here: Vector2 = s.map_point(s.here(p))
	var place := ""
	var best := 57.
	for row in g.village.layout.rows:
		if row[L.OUT] or row[L.KIND]<32: continue
		var dist := here.distance_squared_to(L.point(row))
		if dist<best:
			best = dist
			place = str(L.C.DATA[row[L.KIND]][0])
	if place: return place
	for spot in g.album.LOOKOUTS:
		if here.distance_squared_to(spot[1])<729.: return str(spot[0]).left(22)
	if not Country.inner(here): return Country.district(here)
	if here.length_squared()<484.: return "마을 광장"
	return "마을 산책길"

func capture(data: Dictionary,g,unit):
	data.location = location(g,unit,data.job)
	data.season = g.calendar.season()
	data.sticker = next if album.finder.active else 0
	data.favorite = false

static func apply(frame,data: Dictionary,icon0: int):
	var q = data.get("season",-1)
	frame.quarter = clampi(int(q),-1,3) if q is int or q is float else -1
	frame.place = str(data.get("location","")).strip_edges().replace("\n"," ").left(22)
	frame.pin = icon0
