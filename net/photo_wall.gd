extends RefCounted
## Two opt-in snapshots on the town sign. There is no image or account ID
## on the peer channel. A ping merely invalidates a short-lived room cache.
const Month = preload("res://home/month_card.gd")
const Chapter = preload("res://village/chapter.gd")
var g
var a
var pin_button: Button
var month_button: Button
var preview: TextureRect
var rendered: Image
var last_export := ""
var snapshots := [null,null]
var frames := [null,null]
var state := {}
var busy := false
var generation := 0
var ask_id := ""
var ask_end := 0
var next := 0
var retry := 0
var seen := [-1,-1]

func setup(game,album):
	g = game
	a = album
	month_button = g.btn(a.screen,"사진 달력",849,583,134,calendar)
	month_button.tooltip_text = "이 사진의 날짜로 달력을 미리 보고 내 PC에 PNG로 저장해요."
	preview = TextureRect.new()
	preview.position = a.slide.position
	preview.size = a.slide.size
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.mouse_filter = Control.MOUSE_FILTER_STOP
	preview.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not a.busy:
			cancel()
			a.load_details())
	preview.hide()
	a.screen.add_child(preview)
	pin_button = g.btn(a.screen,"둘이 전시",703,583,134,confirm)
	pin_button.tooltip_text = "우리 마을의 집 앞 간판에 사진 한 장을 걸어요. 사진의 메모와 날짜는 공유하지 않아요."
	pin_button.hide()

func cancel():
	ask_end = 0
	ask_id = ""
	rendered = null
	if preview:
		preview.hide()
		preview.texture = null
		month_button.text = "사진 달력"
		button_text()

func clear_photo(i: int):
	if is_instance_valid(frames[i]):
		frames[i].hide()
		frames[i].queue_free()
	frames[i] = null
	snapshots[i] = null
	seen[i] = -1

func reset():
	generation += 1
	cancel()
	for i in 2: clear_photo(i)
	next = 0
	retry = 0
	state = {}
	busy = false
	if pin_button: pin_button.hide()

func button_text():
	if not pin_button: return
	if busy: pin_button.text = "확인 중…"
	elif ask_end: pin_button.text = "한 번 더"
	elif state.get("own") is String: pin_button.text = "전시 내리기"
	else: pin_button.text = "둘이 전시"

func eligible() -> bool:
	return a.remote!=null and g.online and not g.solo and not g.closing and g.life.bound and g.life.edition>=19 and a.remote.ready

func tick():
	if not eligible():
		if not state.is_empty() or busy: reset()
		return
	var now := Time.get_ticks_msec()
	if ask_end and ask_end<now:
		ask_end = 0
		button_text()
	var home: bool = g.job==g.Job.HOME and is_instance_valid(g.home.space)
	var view: bool = home and g.home.space.welcome.visible
	if not a.screen.visible and not view: return
	if view:
		for i in 2:
			if snapshots[i] and not is_instance_valid(frames[i]): hang(i)
	if not busy and now>=next and now>=retry and a.remote.jobs==0 and not a.busy: refresh()
	if a.screen.visible:
		pin_button.visible = not state.is_empty()
		pin_button.disabled = busy or a.busy or (not state.get("own") is String and a.remote.current.is_empty())

func confirm():
	if not eligible() or a.editing() or state.is_empty() or busy or not a.screen.visible: return
	var id: String = "" if state.get("own") is String else a.remote.current
	if id.is_empty() and not state.get("own") is String: return
	var now := Time.get_ticks_msec()
	if ask_end<=now or ask_id!=id:
		cancel()
		ask_id = id
		ask_end = now+6000
		a.caption.text = "한 번 더 누르면 마을에서 내 사진이 내려가요." if id.is_empty() else "사진만 상대에게 보여요. 메모와 날짜는 빠져요. 한 번 더 눌러 전시하세요."
		button_text()
		return
	ask_end = 0
	await refresh(true,id)

func refresh(mutate:=false,id:=""):
	if not eligible() or busy: return
	busy = true
	button_text()
	var mark := generation
	var params := {"p_action":"board"}
	if mutate:
		if state.is_empty():
			busy = false
			return
		params = {"p_action":"print","p_version":int(state.mine_v),"p_info":{"room":state.room}}
		if not id.is_empty(): params.p_id = id
	var info: Dictionary = await a.remote.query(params)
	if generation!=mark: return
	if not eligible():
		reset()
		return
	if not good(info):
		reset()
		next = Time.get_ticks_msec()+6000
		if mutate: a.caption.text = "전시 상태를 확인하지 못했어요. 다시 열어 확인해 주세요."
		return
	if info.room!=state.get("room") or info.left!=state.get("left"):
		for i in 2: clear_photo(i)
	state = info
	if mutate:
		if a.screen.visible:
			a.caption.text = "간판에서 내렸어요." if id.is_empty() else "집 앞의 나무 간판에 함께 볼 사진을 걸었어요."
		invalidate()
	for i in 2:
		var own: bool = (i==0)==info.left
		var v := int(info.mine_v if own else info.peer_v)
		var has_image: bool = info.own is String if own else info.peer
		if not has_image:
			clear_photo(i)
			continue
		if seen[i]==v and snapshots[i]: continue
		clear_photo(i)
		var source: Image
		if own and a.remote.original and info.own==a.remote.current:
			source = a.remote.original
		else:
			var data: Dictionary = await a.remote.query({"p_action":"viewprint","p_version":v,"p_info":{"room":info.room,"mine":own}})
			if generation!=mark: return
			if not eligible():
				reset()
				return
			if data.get("version")==v and data.get("image") is String:
				source = decode(data.image)
		if source and not source.is_empty():
			var small := source.duplicate() as Image
			var ratio := minf(1.,minf(512./small.get_width(),340./small.get_height()))
			if ratio<1.:
				small.resize(maxi(1,roundi(small.get_width()*ratio)),maxi(1,roundi(small.get_height()*ratio)),Image.INTERPOLATE_BILINEAR)
			small.generate_mipmaps()
			snapshots[i] = ImageTexture.create_from_image(small)
			seen[i] = v
			hang(i)
	busy = false
	retry = Time.get_ticks_msec()+1400
	next = Time.get_ticks_msec()+(7500 if info.peer or info.own is String else 30000)
	button_text()

func invalidate():
	next = 0
	if eligible(): g.life.ask("diary/wall")

static func good(info: Dictionary) -> bool:
	return info.get("room") is String and info.room.length()==36 and info.get("left") is bool and info.get("peer") is bool and info.has("own") and (info.own==null or (info.own is String and info.own.length()==36)) and Chapter.number(info.get("mine_v"),0,2147483647) and Chapter.number(info.get("peer_v"),0,2147483647)

# Game exports use single-frame WebP. Check the container and dimensions
# before allocating a texture for a shared picture.
static func decode(encoded: String) -> Image:
	if encoded.length()>2796210: return null
	var b := Marshalls.base64_to_raw(encoded)
	if b.size()<30 or b.size()>2097152 or b.decode_u32(4)+8!=b.size(): return null
	var w: int
	var h: int
	if b.slice(12,16)=="VP8 ".to_ascii_buffer():
		w = b.decode_u16(26)&16383
		h = b.decode_u16(28)&16383
	elif b.slice(12,16)=="VP8L".to_ascii_buffer():
		w = 1+(b.decode_u32(21)&16383)
		h = 1+((b.decode_u32(21)>>14)&16383)
	else:
		return null
	if w<=0 or h<=0 or w>2560 or h>1440: return null
	var image := Image.new()
	if image.load_webp_from_buffer(b)!=OK or image.get_width()!=w or image.get_height()!=h: return null
	return image

func hang(i: int):
	if not snapshots[i] or g.job!=g.Job.HOME or not is_instance_valid(g.home.space): return
	if is_instance_valid(frames[i]): frames[i].queue_free()
	var frame := Node3D.new()
	g.home.space.welcome.add_child(frame)
	frame.position = Vector3((i-.5)*1.085,.661,.104)
	frame.rotation.z = .019 if i==0 else -.023
	frames[i] = frame
	g.box(frame,Vector3.ZERO,Vector3(1.021,.764,.07),"714936",.025)
	g.box(frame,Vector3(0,0,.033),Vector3(.982,.715,.039),"fff3d7",.016)
	var sprite := Sprite3D.new()
	frame.add_child(sprite)
	sprite.texture = snapshots[i]
	sprite.position = Vector3(0,.026,.056)
	sprite.pixel_size = minf(.921/sprite.texture.get_width(),.567/sprite.texture.get_height())
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	g.ball(frame,Vector3(0,.339,.081),Vector3.ONE*.071,"d17b57" if i==0 else "388487")

func calendar():
	if a.editing() or a.loading_local: return
	if rendered:
		await save_card()
		return
	if a.details.is_empty() or not a.slide.texture or a.file_list.is_empty(): return
	var stamp: String = a.details.get("date","")
	if a.timestamp(stamp.left(10),stamp.substr(11,8)).is_empty(): return
	var source: Image = a.remote.original if a.remote else Image.load_from_file(a.file_list[a.moment_index].trim_suffix("_frame.png")+"_original.png")
	if not source or source.is_empty():
		a.caption.text = "달력을 만들 원본이 없어요."
		return
	cancel()
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.size = Month.SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	a.add_child(viewport)
	var sheet := Month.new()
	sheet.font = a.font
	sheet.photo = ImageTexture.create_from_image(source)
	sheet.when = stamp
	sheet.memo = str(a.details.get("memo","")).left(40)
	sheet.place = str(a.details.get("job","")).left(35)
	sheet.palette = maxi(0,a.THEMES.find(a.details.get("frame","")))
	viewport.add_child(sheet)
	a.busy = true
	var marker := generation
	await RenderingServer.frame_post_draw
	var result := viewport.get_texture().get_image()
	viewport.queue_free()
	a.busy = false
	if marker!=generation or not result or not a.screen.visible: return
	rendered = result
	preview.texture = ImageTexture.create_from_image(rendered)
	preview.show()
	month_button.text = "달력 저장"
	a.caption.text = "‘달력 저장’을 누르면 이 PC에 PNG로 남아요. 사진을 누르면 미리 보기를 닫아요."

func save_card():
	var folder: String = a.folder.path_join("exports")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		a.caption.text = "내보내기 폴더를 만들 수 없어요."
		return
	var date: String = a.details.date.left(10)
	var name := folder.path_join("Calendar_"+date+"_"+str(Time.get_ticks_usec())+".png")
	if FileAccess.file_exists(name): return
	var image := rendered
	var worker := Thread.new()
	var result := FAILED
	a.busy = true
	var marker := generation
	if worker.start(image.save_png.bind(name))==OK:
		a.worker = worker
		while worker.is_alive(): await g.get_tree().process_frame
		result = worker.wait_to_finish()
	else: result = image.save_png(name)
	a.busy = false
	if marker!=generation: return
	cancel()
	if result==OK:
		last_export = name
		a.caption.text = "달력 PNG를 저장했어요. 위치는 여기에 마우스를 올려 확인하세요."
		a.caption.tooltip_text = ProjectSettings.globalize_path(name)
	else:
		a.caption.text = "달력을 저장하지 못했어요. 저장 공간을 확인해 주세요."
