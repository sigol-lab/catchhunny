extends Node

const INK := Color("513844")
const CREAM := Color("fff5da")
const GREEN := Color("276b63")
var folder := "user://albums"
var picture_path := "user://picture.txt"
var busy := false
const PHOTO_FILTER := "user://capture_filter.cfg"
const LOOKOUTS = preload("res://village/coast.gd").STOPS + preload("res://village/backroads.gd").STOPS
var triggers := 7
var filters: MenuButton
const Cards = preload("res://village/postcards.gd")
var cards := Cards.new()
const Finder = preload("res://village/viewfinder.gd")
var finder: Finder

static func date_spot(a: Vector2,b: Vector2) -> String:
	if a.distance_squared_to(b)>16: return ""
	for place in LOOKOUTS:
		if a.distance_squared_to(place[1])<=625 and b.distance_squared_to(place[1])<=625:
			return place[0]
	return ""

func date_title(unit,title: String) -> String:
	var town = unit.street()
	if not town: return title
	var place := date_spot(town.map_point(town.here(0)),town.map_point(town.here(1)))
	return title if place.is_empty() else place+" · "+get_parent().calendar.date_text()+" · "+title

func toggle_filter(index: int):
	triggers ^= 1<<index
	filters.get_popup().set_item_checked(index,bool(triggers&(1<<index)))
	var cfg := ConfigFile.new()
	cfg.set_value("photo","mask",triggers)
	if cfg.save(PHOTO_FILTER)!=OK: caption.text = "이 PC의 촬영 필터 저장 실패"

var remote
var wall := preload("res://net/photo_wall.gd").new()
var export_button: Button
var worker: Thread
# PNG decompression runs off the rendering thread. Keep only the most
# recent page request. Capture and edit have a separate writer.
var reader: Thread
var loading_local := false
var wanted := ""
var selection := 0
var file_list := PackedStringArray()
var moment_index := 0
var slide: TextureRect
var screen: Panel
var caption: Label
var font: SystemFont
var notice: Label
var notice_until := 0
var panel_buttons: Panel
var next_auto := 0
var previous_hit := [0.0,0.0]
var was_finished := false
var button_album: Button
var button_capture: Button
var enabled := false
const Play = preload("res://jobs/playful.gd")
const THEMES := ["햇살","꽃길","별밤"]
var frame_style := 0
var style_button: Button
var auto_button: Button
var next_duo := 0
var last_duo := 0
var details := {}
var date_field: LineEdit
var time_field: LineEdit
var memo_field: LineEdit
var save_button: Button
var undo_button: Button
var restore_button: Button
var draft: PhotoFrame

func setup(g) -> void:
	font = g.font
	panel_buttons = g.panel(16,657,442,58)
	panel_buttons.scale = Vector2.ONE*0.84
	button_capture = g.btn(panel_buttons,"촬영  F12",9,6,106,manual)
	button_album = g.btn(panel_buttons,"앨범  P",123,6,98,toggle)
	button_capture.size.y = 44
	button_album.size.y = 44
	notice = g.label_at(g.ui,"",255,618,16,"ffffff")
	notice.add_theme_color_override("font_outline_color",INK)
	notice.add_theme_constant_override("outline_size",7)
	panel_buttons.hide()
	screen = g.panel(135,34,1010,652)
	screen.hide()
	g.label_at(screen,"우리의 추억",26,19,26)
	export_button = g.btn(screen,"저장 폴더",713,15,144,open_folder)
	g.btn(screen,"닫기",870,15,112,toggle)
	style_button = g.btn(screen,"프레임   ·   햇살",358,15,192,cycle_theme)
	auto_button = g.btn(screen,"자동  OFF",562,15,138,toggle_auto)
	auto_button.tooltip_text = "자동 촬영 · 의뢰 완료, 둘이 함께하는 동작, 충격으로 휘청일 때\n끄면 직접 찍은 사진만 남아요."
	filters = MenuButton.new()
	filters.text = "필터 ▾"
	filters.position = Vector2(216,15)
	filters.size = Vector2(128,44)
	filters.add_theme_font_override("font",font)
	filters.add_theme_color_override("font_color",INK)
	screen.add_child(filters)
	var cfg := ConfigFile.new()
	if cfg.load(PHOTO_FILTER)==OK:
		var mask = cfg.get_value("photo","mask",7)
		if mask is int: triggers = mask&7
	var popup := filters.get_popup()
	popup.add_theme_font_override("font",font)
	popup.hide_on_checkable_item_selection = false
	for label in ["의뢰 완료","커플 동작 · 데이트","충격"]:
		var index := popup.item_count
		popup.add_check_item(label,index)
		popup.set_item_checked(index,bool(triggers&(1<<index)))
	popup.id_pressed.connect(toggle_filter)
	slide = TextureRect.new()
	slide.position = Vector2(24,82)
	slide.size = Vector2(664,457)
	slide.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.add_child(slide)
	draft = PhotoFrame.new()
	draft.position = slide.position
	draft.scale = Vector2.ONE*slide.size.x/1536
	draft.font = font
	draft.hide()
	screen.add_child(draft)
	g.label_at(screen,"촬영 기록",715,86,21,"276b63")
	restore_button = g.btn(screen,"촬영 당시로",852,74,128,reset_stamp)
	restore_button.tooltip_text = "촬영 당시 날짜와 시간을 불러옵니다. 메모는 유지해요."
	g.label_at(screen,"날짜   ·   연-월-일",715,138,15)
	date_field = entry(g,164,"2026-01-01",10)
	g.label_at(screen,"시간   ·   시:분:초",715,225,15)
	time_field = entry(g,251,"09:30:00",8)
	g.label_at(screen,"메모   ·   최대 40자",715,312,15)
	memo_field = entry(g,338,"이 순간을 기억할 한마디",40)
	cards.setup(g,self)
	finder = Finder.new()
	finder.setup(g)
	undo_button = g.btn(screen,"변경 취소",715,484,106,load_details)
	save_button = g.btn(screen,"수정 저장",833,484,146,save_edit)
	caption = g.label_at(screen,"",28,547,16,"276b63")
	g.btn(screen,"이전 사진",27,583,127,advance.bind(1))
	g.btn(screen,"다음 사진",165,583,127,advance.bind(-1))
	g.btn(screen,"내 액자에 걸기",490,583,194,set_picture)
	wall.setup(g,self)
	if g.cloud:
		remote = preload("res://net/gallery.gd").new()
		remote.setup(g,self)
		return
	if not g.test and not "--capture" in g.args:
		load_preferences()
	if not g.test and not "--capture" in g.args and FileAccess.file_exists(picture_path):
		var chosen := FileAccess.get_file_as_string(picture_path)
		if chosen.begins_with(folder+"/") and chosen.ends_with("_frame.png") and not chosen.contains(".."):
			g.home.image_path = chosen

func entry(g,y: int,placeholder: String,limit: int) -> LineEdit:
	var field := LineEdit.new()
	g.style_input(field)
	field.placeholder_text = placeholder
	field.position = Vector2(713,y)
	field.size = Vector2(268,43)
	field.max_length = limit
	field.add_theme_font_size_override("font_size",17)
	field.text_changed.connect(preview_edit)
	field.text_submitted.connect(func(_s): field.release_focus())
	screen.add_child(field)
	return field

func allow_edits(on: bool):
	cards.enable(on)
	for field in [date_field,time_field,memo_field]:
		field.editable = on
	restore_button.disabled = not on
	undo_button.disabled = not on
	save_button.disabled = not on

func has_draft() -> bool:
	if details.is_empty():
		return false
	return cards.changed() or date_field.text!=details.date.left(10) or time_field.text!=details.date.substr(11,8) or memo_field.text!=str(details.get("memo",details.get("title",""))).left(40)

func editing() -> bool:
	if busy:
		return true
	if screen.visible and has_draft():
		caption.text = "수정 중인 사진이에요. ‘수정 저장’ 또는 ‘변경 취소’를 먼저 눌러 주세요."
		return true
	return false

func reset_stamp():
	if busy or details.is_empty():
		return
	var initial := str(details.get("captured_at",details.date))
	date_field.text = initial.left(10)
	time_field.text = initial.substr(11,8)
	preview_edit("")

func preview_edit(_text: String):
	wall.cancel()
	if details.is_empty() or busy or file_list.is_empty():
		return
	if not has_draft():
		draft.hide()
		caption.text = "%d / %d   ·   %s"%[moment_index+1,file_list.size(),str(details.get("job",""))]
		return
	var stamp := timestamp(date_field.text.strip_edges(),time_field.text.strip_edges())
	if stamp.is_empty():
		caption.text = "날짜와 시간을 확인해 주세요.   예) 2026-01-01   14:30"
		return
	if not draft.texture:
		var stem := file_list[moment_index].trim_suffix("_frame.png")
		var original: Image = remote.original if remote else Image.load_from_file(stem+"_original.png")
		if not original or original.is_empty():
			caption.text = "원본 사진을 열 수 없어요"
			return
		draft.texture = ImageTexture.create_from_image(original)
	draft.when = display_stamp(stamp)
	draft.style = maxi(0,THEMES.find(details.get("frame","")))
	draft.desc = memo_field.text.strip_edges()
	Cards.apply(draft,details,cards.icon)
	draft.show()
	draft.queue_redraw()
	caption.text = "미리보기   ·   저장 전"

static func display_stamp(stamp: String) -> String:
	return stamp.left(10).replace("-",".")+"   "+stamp.substr(11,8)

func blank_fields():
	wall.cancel()
	caption.tooltip_text = ""
	draft.hide()
	draft.texture = null
	details.clear()
	allow_edits(false)
	for field in [date_field,time_field,memo_field]:
		field.text = ""

func load_details():
	if busy or loading_local:
		return
	blank_fields()
	if file_list.is_empty() or not slide.texture:
		return
	if remote:
		if remote.saved.is_empty():
			return
		details = remote.saved.duplicate(true)
	else:
		var stem := file_list[moment_index].trim_suffix("_frame.png")
		var path := stem+".json"
		if not FileAccess.file_exists(path) or not FileAccess.file_exists(stem+"_original.png"):
			caption.text = "원본 또는 촬영 기록을 찾을 수 없어 보기만 가능해요"
			return
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path))!=OK or not json.data is Dictionary or not json.data.get("date") is String:
			caption.text = "촬영 기록을 읽을 수 없어요"
			return
		details = json.data
	cards.load_card(details)
	date_field.text = details.date.left(10)
	time_field.text = details.date.substr(11,8)
	memo_field.text = str(details.get("memo",details.get("title","")))
	caption.text = "%d / %d   ·   %s"%[moment_index+1,file_list.size(),str(details.get("job",""))]
	allow_edits(true)

static func timestamp(date: String,clock: String) -> String:
	for ch in date.replace("-","")+clock.replace(":",""):
		if ch<"0" or ch>"9":
			return ""
	if date.length()!=10 or date[4]!="-" or date[7]!="-" or clock.length() not in [5,8] or clock[2]!=":" or (clock.length()==8 and clock[5]!=":"):
		return ""
	if clock.length()==5:
		clock += ":00"
	if date.count("-")!=2 or clock.count(":")!=2:
		return ""
	var year := int(date.left(4))
	var month := int(date.substr(5,2))
	var day := int(date.right(2))
	if year<1 or month<1 or month>12 or day<1 or day>31 or int(clock.left(2))>23 or int(clock.substr(3,2))>59 or int(clock.right(2))>59:
		return ""
	var raw := date+" "+clock
	# Reject invalid dates before calling Time (including Feb 29 in a non-leap year).
	var leap := year%4==0 and (year%100!=0 or year%400==0)
	if day>[31,29 if leap else 28,31,30,31,30,31,31,30,31,30,31][month-1]:
		return ""
	return raw

func save_edit():
	if busy or details.is_empty() or file_list.is_empty():
		return
	var stamp := timestamp(date_field.text.strip_edges(),time_field.text.strip_edges())
	if stamp.is_empty():
		caption.text = "날짜와 시간을 확인해 주세요.   예) 2026-01-01   14:30"
		return
	var path := file_list[moment_index]
	var stem := path.trim_suffix("_frame.png")
	if not remote and not FileAccess.file_exists(stem+"_original.png"):
		caption.text = "원본 사진이 없어요"
		return
	var original: Image = remote.original if remote else Image.load_from_file(stem+"_original.png")
	if not original or original.is_empty():
		caption.text = "원본 사진을 열 수 없어요"
		return
	var data := details.duplicate(true)
	data.captured_at = data.get("captured_at",data.date)
	data.captured_unix = data.get("captured_unix",data.get("unix",0))
	data.date = stamp
	data.unix = Time.get_unix_time_from_datetime_string(stamp)-int(data.get("offset_minutes",0))*60
	data.memo = memo_field.text.strip_edges()
	data.favorite = cards.loved
	data.sticker = cards.icon
	busy = true
	allow_edits(false)
	caption.text = "프레임을 다시 만들고 있어요…"
	var account: int = remote.epoch if remote else -1
	var decorated := await render_frame(original,data)
	if remote and account!=remote.epoch: return
	var ok := false
	if decorated and not decorated.is_empty() and remote:
		ok = await remote.edit(data)
		if account!=remote.epoch: return
	elif decorated and not decorated.is_empty():
		worker = Thread.new()
		if worker.start(store_pair.bind(stem,decorated,data))==OK:
			while worker.is_alive():
				await get_tree().process_frame
			ok = worker.wait_to_finish()
	busy = false
	allow_edits(true)
	if not ok:
		caption.text = "저장하지 못했어요. 연결을 확인하고 앨범을 다시 열어 주세요."
		return
	var g = get_parent()
	var indexed := cards.remember(path,data)
	if remote and remote.display_id==path:
		g.home.display(decorated)
	elif g.home.space and g.home.image_path==path:
		g.home.space.photo(path)
	slide.texture = ImageTexture.create_from_image(decorated)
	load_details()
	caption.text = "저장했어요   ·   "+stamp if indexed else "사진을 저장했지만 이 기기의 즐겨찾기 색인을 갱신하지 못했어요."

# The path stays fixed so an existing home frame keeps pointing at this photo.
# Stage both files, restoring the old pair on a failed rename.
static func store_pair(stem: String,decorated: Image,data: Dictionary) -> bool:
	var paths := [stem+".json",stem+"_frame.png"]
	var tmp := stem+"_"+str(Time.get_ticks_usec())
	var fresh := [tmp+".json.tmp",tmp+".png.tmp"]
	if decorated.save_png(fresh[1])!=OK:
		return false
	var f := FileAccess.open(fresh[0],FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.flush()
	var ok := f!=null and f.get_error()==OK
	if f:
		f.close()
	var backed := []
	var replaced := []
	for i in 2:
		if ok and FileAccess.file_exists(paths[i]):
			ok = DirAccess.rename_absolute(paths[i],fresh[i]+".old")==OK
			if ok:
				backed.append(i)
	for i in 2:
		if ok:
			ok = DirAccess.rename_absolute(fresh[i],paths[i])==OK
			if ok:
				replaced.append(i)
	if not ok:
		for i in replaced:
			DirAccess.remove_absolute(paths[i])
		for i in backed:
			DirAccess.rename_absolute(fresh[i]+".old",paths[i])
	else:
		for i in backed:
			DirAccess.remove_absolute(fresh[i]+".old")
	for p in fresh:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	return ok

func load_preferences():
	var cfg := ConfigFile.new()
	var path := folder.path_join("preferences.cfg")
	if FileAccess.file_exists(path) and cfg.load(path)==OK:
		var value = cfg.get_value("album","automatic",false)
		if value is bool:
			enabled = value
		value = cfg.get_value("album","frame",0)
		if value is int and value>=0 and value<THEMES.size():
			frame_style = value
	auto_button.text = "자동  ON" if enabled else "자동  OFF"
	style_button.text = "프레임   ·   "+THEMES[frame_style]

func remember():
	if remote:
		remote.options()
		return
	var cfg := ConfigFile.new()
	cfg.set_value("album","automatic",enabled)
	cfg.set_value("album","frame",frame_style)
	if DirAccess.make_dir_recursive_absolute(folder)!=OK or cfg.save(folder.path_join("preferences.cfg"))!=OK:
		caption.text = "설정을 저장할 수 없어요"

func cycle_theme():
	frame_style = (frame_style+1)%THEMES.size()
	style_button.text = "프레임   ·   "+THEMES[frame_style]
	caption.text = "다음 촬영부터 "+THEMES[frame_style]+" 프레임"
	remember()

func toggle_auto():
	enabled = not enabled
	auto_button.text = "자동  ON" if enabled else "자동  OFF"
	caption.text = "의뢰 완료, 둘의 동작, 충격을 받는 순간을 찍어요" if enabled else get_parent().binds.label("photo")+" 키를 누를 때만 찍어요"
	remember()

func moment(g) -> String:
	var kind: int = g.playtime.kind[0]
	if kind not in Play.PAIR or kind!=g.playtime.kind[1]:
		last_duo = 0
		return ""
	if last_duo==kind:
		return ""
	# Time the shutter to hand contact; walking poses can stay active.
	var peak := 0.754 if kind==Play.Act.FIVE else 1.11
	if g.playtime.time[0]<peak:
		return ""
	last_duo = kind
	if Time.get_ticks_msec()<next_duo or not enabled or not get_parent().hand_available() or busy:
		return ""
	next_duo = Time.get_ticks_msec()+45000
	return ["꼭 안아 주던 날","우리 둘의 하이파이브","오늘도 고생했어","둘만의 춤","손잡고 한 걸음","오늘은 내가 업어 줄게","내 품에 쏙"][Play.PAIR.find(kind)]

func set_picture() -> void:
	if loading_local or editing() or file_list.is_empty() or not slide.texture:
		return
	var g = get_parent()
	if remote:
		remote.choose()
		return
	var chosen := file_list[moment_index]
	var file := FileAccess.open(picture_path,FileAccess.WRITE)
	if not file:
		caption.text = "설정 저장 실패"
		return
	file.store_string(chosen)
	file.close()
	g.home.image_path = chosen
	if g.home.space:
		g.home.space.photo(chosen)
	caption.text = "내 PC의 액자에 걸었어요"

func open_folder() -> void:
	if remote:
		remote.export_photo()
		return
	DirAccess.make_dir_recursive_absolute(folder)
	OS.shell_open(ProjectSettings.globalize_path(folder))

func toggle() -> void:
	if editing():
		return
	wall.cancel()
	var g = get_parent()
	g.cam.release_cursor()
	g.board.hide()
	g.ledger.hide()
	g.minimap.enlarged = false
	screen.visible = not screen.visible
	if not screen.visible and not remote:
		cancel_local()
	if screen.visible:
		if remote:
			remote.open()
			return
		file_list.clear()
		var days := DirAccess.get_directories_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()
		for day in days:
			for picture in DirAccess.get_files_at(folder.path_join(day)):
				if picture.ends_with("_frame.png"):
					file_list.append(folder.path_join(day).path_join(picture))
		file_list.sort()
		file_list.reverse()
		moment_index = 0
		advance(0)

func cancel_local():
	selection += 1
	wanted = ""
	loading_local = false
	slide.texture = null
	slide.modulate = Color.WHITE
	blank_fields()

static func read_local(path: String) -> Image:
	if not FileAccess.file_exists(path): return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty(): return null
	var image := Image.new()
	return image if image.load_png_from_buffer(bytes)==OK else null

func read_latest():
	if reader: return
	while loading_local:
		var mark := selection
		var path := wanted
		var picture: Image
		reader = Thread.new()
		if reader.start(read_local.bind(path))==OK:
			while reader.is_alive():
				await get_tree().process_frame
			picture = reader.wait_to_finish()
		else:
			picture = read_local(path)
		reader = null
		if mark!=selection: continue
		if not screen.visible or remote or file_list.is_empty() or file_list[moment_index]!=path:
			cancel_local()
			return
		loading_local = false
		wanted = ""
		slide.modulate = Color.WHITE
		if not picture or picture.is_empty():
			slide.texture = null
			caption.text = "사진을 읽을 수 없어요"
			return
		slide.texture = ImageTexture.create_from_image(picture)
		load_details()

func advance(step: int) -> void:
	if editing():
		return
	if remote:
		remote.show_one(step)
		return
	if file_list.is_empty():
		cancel_local()
		caption.text = "첫 사진을 남겨 보세요    ·    "+get_parent().binds.label("photo")
		return
	moment_index = posmod(moment_index+step,file_list.size())
	selection += 1
	wanted = file_list[moment_index]
	loading_local = true
	blank_fields()
	slide.modulate = Color(1,1,1,.45)
	caption.text = "%d / %d   ·   사진을 불러오고 있어요"%[moment_index+1,file_list.size()]
	read_latest()

func manual() -> void:
	var g = get_parent()
	if not g.hand_available():
		return
	capture("우리 둘의 하루")

func announce(msg: String) -> void:
	notice.text = msg
	notice_until = Time.get_ticks_msec()+3200

func react(g) -> void:
	wall.tick()
	panel_buttons.visible = g.hud.visible and not screen.visible and not g.ledger.visible and not g.board.visible
	notice.visible = panel_buttons.visible and Time.get_ticks_msec()<notice_until
	if not g.hud.visible:
		if loading_local: cancel_local()
		screen.hide()
		return
	if remote and remote.until and remote.until<=Time.get_ticks_msec():
		remote.until = 0
		remote.remove_button.text = "사진 삭제"
	var now := Time.get_ticks_msec()
	var unit = g.current(g.my)
	var shared := moment(unit)
	if enabled and g.hand_available() and not g.test and not "--capture" in g.args:
		if triggers&1 and unit.finished and not was_finished:
			capture(g.Wallet.JOBS[unit.job]+" 완료!")
		elif triggers&2 and not shared.is_empty():
			capture(date_title(unit,shared))
		elif triggers&4 and now>next_auto and (g.hit[0]>previous_hit[0] or g.hit[1]>previous_hit[1]):
			next_auto = Time.get_ticks_msec()+30000
			capture("오늘도 우당탕!")
	was_finished = unit.finished
	previous_hit = g.hit.duplicate()

func capture(title: String,strip: Image=null) -> void:
	if busy or DisplayServer.get_name()=="headless":
		return
	busy = true
	var g = get_parent()
	g.sound.cue("snap",-22.0)
	var now := Time.get_datetime_string_from_system(false,true)
	var day := now.left(10)
	var path := folder.path_join(day)
	var clock := now.substr(11).replace(":","")
	var filename := clock+"_%016d_"%Time.get_ticks_usec()+Crypto.new().generate_random_bytes(3).hex_encode()
	var stem := path.path_join(filename)
	var slot: int = g.my
	var theme := frame_style
	var place: String = g.Wallet.JOBS[g.current(slot).job]
	var save_info := {"job":place}
	cards.capture(save_info,g,g.current(slot))
	var unix_time := Time.get_unix_time_from_system()
	var zone := Time.get_time_zone_from_system()
	var account: int = remote.epoch if remote else -1
	var picture := strip
	if not picture:
		await get_tree().process_frame
		if remote and account!=remote.epoch: return
		var restore_ui: bool = g.ui.visible
		var finder_mark: int = finder.mark
		var old_mask: int = g.cam.cull_mask
		g.cam.cull_mask = old_mask & ~Finder.GUIDES
		g.ui.hide()
		await RenderingServer.frame_post_draw
		if finder.mark==finder_mark:
			g.cam.cull_mask = old_mask
			g.ui.visible = restore_ui
		if remote and account!=remote.epoch: return
		picture = get_viewport().get_texture().get_image()
	if not picture or picture.is_empty() or (not remote and DirAccess.make_dir_recursive_absolute(path)!=OK):
		busy = false
		announce("저장 공간과 권한을 확인해 주세요")
		return
	var record := {"date":now,"unix":unix_time,"offset_minutes":zone.bias,"camera":slot+1,
		"captured_at":now,"captured_unix":unix_time,
		"job":place,"title":title,"memo":title,"frame":THEMES[theme]}
	record.merge(save_info)
	if remote:
		await remote.upload(picture,record)
		return
	var decorated := await render_frame(picture,record)

	if not decorated or decorated.is_empty():
		busy = false
		announce("사진 프레임을 만들지 못했어요")
		return
	worker = Thread.new()
	if worker.start(save_images.bind(picture,decorated,record,stem))!=OK:
		busy = false
		announce("사진 저장을 시작하지 못했어요")
		return
	while worker.is_alive():
		await get_tree().process_frame
	var saved = worker.wait_to_finish()
	busy = false
	announce("추억 앨범에 저장했어요!" if saved else "사진 저장 공간을 확인해 주세요")

func render_frame(picture: Image,data: Dictionary) -> Image:
	var target := SubViewport.new()
	target.disable_3d = true
	target.size = Vector2i(1536,1056)
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(target)
	var design := PhotoFrame.new()
	design.texture = ImageTexture.create_from_image(picture)
	design.when = display_stamp(data.date)
	design.style = maxi(0,THEMES.find(data.get("frame","")))
	design.desc = data.get("memo",data.get("title",""))
	design.font = font
	Cards.apply(design,data,Cards.decode(data.get("sticker")))
	target.add_child(design)
	await RenderingServer.frame_post_draw
	var decorated := target.get_texture().get_image()
	target.queue_free()
	return decorated

func _exit_tree() -> void:
	if reader and reader.is_started(): reader.wait_to_finish()
	if worker and worker.is_started():
		worker.wait_to_finish()

func save_images(original: Image, framed: Image, data: Dictionary, stem: String) -> bool:
	return original.save_png(stem+"_original.png")==OK and store_pair(stem,framed,data)

class PhotoFrame:
	extends Node2D
	var texture: Texture2D
	var when: String
	var style := 0
	var quarter := -1
	var pin := 0
	var place := ""
	var desc: String
	var font: Font

	func heart(center: Vector2, s: float, color: Color) -> void:
		var points := PackedVector2Array()
		for i in 80:
			var t := TAU*i/80
			points.append(center+s*Vector2(16*pow(sin(t),3),-13*cos(t)+5*cos(2*t)+2*cos(3*t)+cos(4*t)))
		draw_colored_polygon(points,color)

	func bee(at: Vector2, angle: float) -> void:
		draw_set_transform(at,angle)
		for side in [-1,1]:
			draw_circle(Vector2(side*12,-19),17,Color("d5f3fb"))
			draw_arc(Vector2(side*12,-19),17,0,TAU,32,INK,3,true)
		draw_set_transform(at,angle,Vector2(1.39,1))
		draw_circle(Vector2.ZERO,25,INK)
		draw_circle(Vector2.ZERO,22,Color("ffc048"))
		draw_line(Vector2(-7,-20),Vector2(-7,20),INK,5,true)
		draw_line(Vector2(1,-21),Vector2(1,21),INK,5,true)
		draw_circle(Vector2(12,-3),3,INK)
		draw_set_transform(Vector2.ZERO,0)

	func star(p: Vector2,scale_size: float,tint: Color):
		var points := PackedVector2Array()
		for j in 8:
			var length := scale_size if j%2==0 else scale_size*0.32
			points.append(p+Vector2(cos(PI*j/4)*0.84,sin(PI*j/4))*length)
		draw_colored_polygon(points,tint)

	func flower(p: Vector2,r: float):
		for j in 5:
			draw_circle(p+Vector2.from_angle(j*TAU/5-PI/2)*r*0.71,r*0.54,Color("ed928f"),true,-1,true)
		draw_circle(p,r*0.471,Color("ffe89c"),true,-1,true)

	func _draw() -> void:
		var paper: Color = [CREAM,Color("ffede9"),Color("293756")][style]
		var ink := INK if style<2 else CREAM
		var stamp := GREEN if style==0 else Color("9a4260") if style==1 else Color("99dbd7")
		draw_rect(Rect2(0,0,1536,1056),paper)
		var slot := Rect2(48,48,1440,810)
		draw_rect(slot.grow(5),ink)
		var src := texture.get_size()
		var scale_fit := minf(src.x/slot.size.x,src.y/slot.size.y)
		var region := Rect2((src-slot.size*scale_fit)*0.5,slot.size*scale_fit)
		draw_texture_rect_region(texture,slot,region)
		var size := 46
		while size>26 and font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>815:
			size -= 1
		if font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>815:
			var split := ceili(desc.length()*0.5)
			draw_string(font,Vector2(70,910),desc.left(split),HORIZONTAL_ALIGNMENT_LEFT,815,size,ink)
			draw_string(font,Vector2(70,947),desc.substr(split),HORIZONTAL_ALIGNMENT_LEFT,815,size,ink)
		else:
			draw_string(font,Vector2(70,939),desc,HORIZONTAL_ALIGNMENT_LEFT,815,size,ink)
		draw_string(font,Vector2(74,1007),"C A T C H    H U N N Y",HORIZONTAL_ALIGNMENT_LEFT,640,26,stamp)
		draw_string(font,Vector2(1075,942),when.left(10),HORIZONTAL_ALIGNMENT_RIGHT,382,46,ink)
		draw_string(font,Vector2(1075,999),when.right(8),HORIZONTAL_ALIGNMENT_RIGHT,382,34,stamp)
		for i in 15:
			draw_circle(Vector2(536+25*i,996+sin(i*0.52)*12),3.4,Color("eaa046"))
		match style:
			0:
				bee(Vector2(948,978),-0.21)
				bee(Vector2(1441,59),0.35)
				heart(Vector2(1008,934),1.48,Color("e96856"))
				heart(Vector2(63,61),2.15,Color("f38561"))
			1:
				flower(Vector2(67,59),31)
				flower(Vector2(132,49),19)
				flower(Vector2(1456,849),31)
				flower(Vector2(1490,800),19)
				flower(Vector2(977,977),26)
				heart(Vector2(1039,949),1.57,Color("d7567b"))
			2:
				for p in [Vector2(68,72),Vector2(1424,63),Vector2(1482,115),Vector2(976,981),Vector2(1034,939)]:
					star(p,31,Color("ffce6f"))
					star(p+Vector2(31,-32),14,CREAM)
				for i in 27:
					var x := 57+i*53
					star(Vector2(x,19+4*sin(i*1.83)),5+(i%3)*1.83,Color("b6e8e6"))

		if quarter>=0:
			var tint := Color(["7faac9","ef8396","368877","cd7841"][quarter])
			for x in [27.,1509.]:
				for y in range(128,818,62):
					match quarter:
						0:
							for a in 3:
								var v := Vector2.from_angle(a*PI/3.)*10.
								draw_line(Vector2(x,y)-v,Vector2(x,y)+v,tint,3.,true)
						1: flower(Vector2(x,y),8.)
						2: draw_arc(Vector2(x,y),9.,-.72,PI+.72,24,tint,3.,true)
						3:
							var leaf := PackedVector2Array()
							for step in 14:
								var a := float(step)*PI/7.
								leaf.append(Vector2(x,y)+Vector2(6.*sin(a),11.*cos(a)).rotated(.57))
							draw_colored_polygon(leaf,tint)
			if not place.is_empty():
				var message: String = Cards.SEASONS[quarter]+"   /   "+place
				var width := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x+74.
				var slip := StyleBoxFlat.new()
				slip.bg_color = Color("fff9ed")
				slip.set_corner_radius_all(19)
				slip.border_color = tint
				slip.set_border_width_all(4)
				draw_style_box(slip,Rect2(87,771,width,59))
				draw_circle(Vector2(113,800),7.5,tint)
				draw_string(font,Vector2(137,811),message,HORIZONTAL_ALIGNMENT_LEFT,width-62,28,INK)
		if pin>0:
			var anchor := Vector2(1385.,187.)
			draw_circle(anchor+Vector2(1,6),65.,Color(.11,.032,.08,.29))
			draw_circle(anchor,65.,Color("fff9ed"))
			draw_arc(anchor,58.,0.,TAU,48,Color("f0bc62"),3.5,true)
			match pin:
				1: heart(anchor+Vector2(0,4),2.46,Color("f25365"))
				2:
					draw_circle(anchor+Vector2(0,14),23.,INK)
					for k in 4:
						var angle := (k-1.5)*.64
						draw_circle(anchor+Vector2(sin(angle)*37.,-cos(angle)*36.),10.,INK)
				3: bee(anchor+Vector2(0,5),-.45)
				4: star(anchor,44.,Color("fdbc28"))
