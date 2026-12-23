extends Node

const INK := Color("513844")
const CREAM := Color("fff5da")
const GREEN := Color("276b63")
var folder := "user://albums"
var busy := false
var worker: Thread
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
var enabled := true
const Play = preload("res://jobs/playful.gd")
const THEMES := ["햇살","꽃길","별밤"]
var frame_style := 0
var style_button: Button
var auto_button: Button
var next_duo := 0
var last_duo := 0

func setup(g) -> void:
	font = g.font
	panel_buttons = g.panel(19,648,265,58)
	g.btn(panel_buttons,"촬영  P",9,6,105,manual)
	button_album = g.btn(panel_buttons,"추억 앨범  J",122,6,132,toggle)
	notice = g.label_at(g.ui,"",306,663,18,"ffffff")
	notice.add_theme_color_override("font_outline_color",INK)
	notice.add_theme_constant_override("outline_size",7)
	panel_buttons.hide()
	screen = g.panel(220,38,840,644)
	screen.hide()
	g.label_at(screen,"우리의 추억",26,19,26)
	g.btn(screen,"저장 폴더",447,15,127,open_folder)
	g.btn(screen,"닫기",706,15,105,toggle)
	style_button = g.btn(screen,"프레임   ·   햇살",245,15,189,cycle_theme)
	auto_button = g.btn(screen,"자동  ON",581,15,118,toggle_auto)
	slide = TextureRect.new()
	slide.position = Vector2(35,73)
	slide.size = Vector2(770,493)
	slide.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.add_child(slide)
	caption = g.label_at(screen,"",205,588,17)
	g.btn(screen,"이전 사진",28,579,135,advance.bind(1))
	g.btn(screen,"다음 사진",676,579,135,advance.bind(-1))
	g.btn(screen,"집 액자에 걸기",482,579,176,set_picture)
	if not g.test and not "--capture" in g.args:
		load_preferences()
	if not g.test and not "--capture" in g.args and FileAccess.file_exists("user://picture.txt"):
		var chosen := FileAccess.get_file_as_string("user://picture.txt")
		if chosen.begins_with(folder+"/") and chosen.ends_with("_frame.png") and not chosen.contains(".."):
			g.home.image_path = chosen

func load_preferences():
	var cfg := ConfigFile.new()
	var path := folder.path_join("preferences.cfg")
	if FileAccess.file_exists(path) and cfg.load(path)==OK:
		var value = cfg.get_value("album","automatic",true)
		if value is bool:
			enabled = value
		value = cfg.get_value("album","frame",0)
		if value is int and value>=0 and value<THEMES.size():
			frame_style = value
	auto_button.text = "자동  ON" if enabled else "자동  OFF"
	style_button.text = "프레임   ·   "+THEMES[frame_style]

func remember():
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
	caption.text = "둘의 동작과 완료 순간을 찍어요" if enabled else "P를 누를 때만 찍어요"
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
	if file_list.is_empty() or not slide.texture:
		return
	var g = get_parent()
	var chosen := file_list[moment_index]
	var file := FileAccess.open("user://picture.txt",FileAccess.WRITE)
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
	DirAccess.make_dir_recursive_absolute(folder)
	OS.shell_open(ProjectSettings.globalize_path(folder))

func toggle() -> void:
	var g = get_parent()
	g.cam.release_cursor()
	g.board.hide()
	g.ledger.hide()
	screen.visible = not screen.visible
	if screen.visible:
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

func advance(step: int) -> void:
	if file_list.is_empty():
		slide.texture = null
		caption.text = "첫 사진을 P로 남겨 보세요"
		return
	moment_index = posmod(moment_index+step,file_list.size())
	var path := file_list[moment_index]
	var image := Image.load_from_file(path)
	if not image or image.is_empty():
		slide.texture = null
		caption.text = "사진을 읽을 수 없어요"
		return
	slide.texture = ImageTexture.create_from_image(image)
	caption.text = "%d / %d      ·      %s"%[moment_index+1,file_list.size(),path.get_base_dir().get_file()]

func manual() -> void:
	var g = get_parent()
	if not g.hand_available():
		return
	capture("우리 둘의 하루")

func announce(msg: String) -> void:
	notice.text = msg
	notice_until = Time.get_ticks_msec()+3200

func react(g) -> void:
	panel_buttons.visible = g.hud.visible and not screen.visible and not g.ledger.visible and not g.board.visible
	notice.visible = panel_buttons.visible and Time.get_ticks_msec()<notice_until
	if not g.hud.visible:
		screen.hide()
		return
	var now := Time.get_ticks_msec()
	var unit = g.current(g.my)
	var shared := moment(unit)
	if enabled and g.hand_available() and not g.test and not "--capture" in g.args:
		if unit.finished and not was_finished:
			capture(g.Wallet.JOBS[unit.job]+" 완료!")
		elif not shared.is_empty():
			capture(shared)
		elif now>next_auto and (g.hit[0]>previous_hit[0] or g.hit[1]>previous_hit[1]):
			next_auto = Time.get_ticks_msec()+30000
			capture("오늘도 우당탕!")
	was_finished = unit.finished
	previous_hit = g.hit.duplicate()

func capture(title: String) -> void:
	if busy or DisplayServer.get_name()=="headless":
		return
	busy = true
	var g = get_parent()
	g.sound.cue("snap",-22.0)
	var now := Time.get_datetime_string_from_system(false,true)
	var day := now.left(10)
	var path := folder.path_join(day)
	var clock := now.substr(11).replace(":","")
	var filename := clock+"_"+str(Time.get_ticks_usec())+"_"+Crypto.new().generate_random_bytes(3).hex_encode()
	var stem := path.path_join(filename)
	var slot: int = g.my
	var theme := frame_style
	var place: String = g.Wallet.JOBS[g.current(slot).job]
	var unix_time := Time.get_unix_time_from_system()
	var zone := Time.get_time_zone_from_system()
	await get_tree().process_frame
	g.ui.hide()
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	g.ui.show()
	if not picture or picture.is_empty() or DirAccess.make_dir_recursive_absolute(path)!=OK:
		busy = false
		announce("저장 공간과 권한을 확인해 주세요")
		return
	var target := SubViewport.new()
	target.disable_3d = true
	target.size = Vector2i(1536,1056)
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(target)
	var design := PhotoFrame.new()
	design.texture = ImageTexture.create_from_image(picture)
	design.when = day.replace("-",".")
	design.style = theme
	design.desc = title
	design.font = font
	target.add_child(design)
	await RenderingServer.frame_post_draw
	var decorated := target.get_texture().get_image()
	target.queue_free()
	var record := {"date":now,"unix":unix_time,"offset_minutes":zone.bias,"camera":slot+1,
		"job":place,"title":title,"frame":THEMES[theme]}
	var files := [stem+"_original.png",stem+"_frame.png",stem+".json"]
	if not decorated or decorated.is_empty():
		busy = false
		announce("사진 프레임을 만들지 못했어요")
		return
	worker = Thread.new()
	if worker.start(save_images.bind(picture,decorated,record,files))!=OK:
		busy = false
		announce("사진 저장을 시작하지 못했어요")
		return
	while worker.is_alive():
		await get_tree().process_frame
	var saved = worker.wait_to_finish()
	busy = false
	announce("추억 앨범에 저장했어요!" if saved else "사진 저장 공간을 확인해 주세요")

func _exit_tree() -> void:
	if worker and worker.is_started():
		worker.wait_to_finish()

func save_images(original: Image, framed: Image, data: Dictionary, files: Array) -> bool:
	if original.save_png(files[0])!=OK or framed.save_png(files[1])!=OK:
		return false
	var f := FileAccess.open(files[2],FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true

class PhotoFrame:
	extends Node2D
	var texture: Texture2D
	var when: String
	var style := 0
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
		draw_string(font,Vector2(70,945),desc,HORIZONTAL_ALIGNMENT_LEFT,1050,48,ink)
		draw_string(font,Vector2(74,1007),"C A T C H    H U N N Y",HORIZONTAL_ALIGNMENT_LEFT,640,26,stamp)
		draw_string(font,Vector2(1045,978),when,HORIZONTAL_ALIGNMENT_RIGHT,410,49,ink)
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
