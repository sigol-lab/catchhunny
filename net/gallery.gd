extends RefCounted
## Private account album. Nothing is read from the old local album.
## Download only the open shot and the one selected for the home frame.
var g
var a
var epoch := 0
var current := ""
var display_id := ""
var saved := {}
var original: Image
var version := 0
var remove_button: Button
var until := 0
var used := 0
var ready := false
var jobs := 0

func setup(game,album):
	g = game
	a = album
	a.export_button.text = "PNG 내보내기"
	remove_button = g.btn(a.screen,"사진 삭제",305,583,150,remove_one)
	remove_button.tooltip_text = "내 계정의 온라인 사진을 지워요. 내보낸 파일은 그대로 남아요."
	remove_button.disabled = true

func query(params: Dictionary) -> Dictionary:
	var mark := epoch
	params.p_token = g.cloud.token
	jobs += 1
	var response: Dictionary = await g.cloud.query("album",params)
	jobs -= 1
	if mark!=epoch:
		return {"error":"cancelled"}
	return response

func reset():
	epoch += 1
	a.wall.reset()
	a.finder.close()
	a.cards.listed.clear()
	a.cards.next = 0
	g.binds.reset()
	g.wardrobe.dismiss()
	g.outfits.reset(g)
	ready = false
	display_id = ""
	used = 0
	current = ""
	saved = {}
	original = null
	a.file_list.clear()
	a.screen.hide()
	a.busy = false
	a.cancel_local()
	a.moment_index = 0
	a.caption.text = ""
	a.notice.text = ""
	a.notice_until = 0
	a.enabled = false
	a.frame_style = 0
	a.auto_button.disabled = false
	a.style_button.disabled = false
	a.auto_button.text = "자동  OFF"
	a.style_button.text = "프레임   ·   "+a.THEMES[0]
	version = 0
	a.was_finished = false
	until = 0
	remove_button.text = "사진 삭제"
	remove_button.disabled = true
	g.home.display(null)

func activate():
	reset()
	var mark := epoch
	if not await refresh() or mark!=epoch:
		return
	if display_id and DisplayServer.get_name()!="headless":
		var old := display_id
		var picture := await fetch(old)
		if picture.has("source") and mark==epoch and old==display_id:
			var framed: Image = await a.render_frame(picture.source,a.cards.attach(old,picture.info))
			if mark==epoch and old==display_id:
				g.home.display(framed)

func refresh() -> bool:
	var response := await query({"p_action":"index"})
	if response.has("error"):
		return false
	g.outfits.load_index(g,response)
	if not g.binds.loaded:
		g.binds.restore(response.get("controls",{}))
	a.cards.sync(response)
	a.file_list = PackedStringArray(response.ids)
	a.enabled = response.automatic
	a.frame_style = int(response.theme)
	a.auto_button.text = "자동  ON" if a.enabled else "자동  OFF"
	a.style_button.text = "프레임   ·   "+a.THEMES[a.frame_style]
	display_id = str(response.picture) if response.picture is String else ""
	used = int(response.used)
	ready = true
	return true

func options():
	var mark := epoch
	a.auto_button.disabled = true
	a.style_button.disabled = true
	var d := await query({"p_action":"options","p_info":{"theme":a.frame_style,"automatic":a.enabled}})
	if d.has("error") and mark==epoch:
		a.caption.text = "설정을 저장하지 못했어요. 연결을 확인해 주세요."
		await refresh()
	if mark!=epoch: return
	a.auto_button.disabled = false
	a.style_button.disabled = false

static func encode_photo(image: Image) -> PackedByteArray:
	var data := image.duplicate() as Image
	# Keep the native viewport up to 2560x1440. Bound the network payload
	# for high-DPI displays without mutating the in-memory source.
	var scale := minf(1.0,minf(2560.0/image.get_width(),1440.0/image.get_height()))
	if scale<1.0:
		data.resize(maxi(1,roundi(image.get_width()*scale)),maxi(1,roundi(image.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
	data.convert(Image.FORMAT_RGB8)
	var packed := data.save_webp_to_buffer(true,0.954)
	if packed.size()>2097152:
		packed = data.save_webp_to_buffer(true,0.85)
	return packed

func upload(image: Image,record: Dictionary):
	var mark := epoch
	# Encoding a high-resolution photo must not stall the physics host.
	var worker := Thread.new()
	var packed := PackedByteArray()
	if worker.start(encode_photo.bind(image))==OK:
		a.worker = worker
		while worker.is_alive():
			await g.get_tree().process_frame
		packed = worker.wait_to_finish()
	else:
		packed = encode_photo(image)
	if mark!=epoch:
		return
	if packed.is_empty() or packed.size()>2097152:
		a.busy = false
		a.announce("사진을 압축하지 못했어요. 해상도를 낮춰 다시 촬영해 주세요.")
		return
	var p := {"p_action":"capture","p_id":g.cloud.request_id(),"p_info":record,"p_image":Marshalls.raw_to_base64(packed)}
	var result := await query(p)
	if mark==epoch and result.get("error")=="network":
		result = await query(p)
	if mark!=epoch:
		return
	a.busy = false
	if result.has("error"):
		a.announce("온라인 앨범이 가득 찼어요. 사진을 내보내고 정리해 주세요." if result.error=="space" else "사진을 저장하지 못했어요. 네트워크를 확인해 주세요.")
	else:
		a.announce("내 온라인 앨범에 저장했어요!")

func fetch(id: String) -> Dictionary:
	var result := await query({"p_action":"fetch","p_id":id})
	if result.has("error"):
		return result
	var data := Marshalls.base64_to_raw(result.image)
	var photo := Image.new()
	if data.size()>2097152 or photo.load_webp_from_buffer(data)!=OK or photo.is_empty():
		return {"error":"image"}
	return {"source":photo,"info":result.info,"version":int(result.version)}

func open():
	if a.busy:
		return
	a.busy = true
	a.slide.texture = null
	a.blank_fields()
	remove_button.disabled = true
	a.caption.text = "내 온라인 앨범을 불러오고 있어요…"
	var mark := epoch
	var loaded := await refresh()
	if mark!=epoch:
		return
	a.busy = false
	if not loaded:
		a.caption.text = "앨범에 연결하지 못했어요. 잠시 뒤 다시 열어 주세요."
		return
	a.moment_index = 0
	await show_one(0)

func show_one(step: int):
	a.slide.texture = null
	a.blank_fields()
	remove_button.disabled = true
	remove_button.text = "사진 삭제"
	until = 0
	current = ""
	saved = {}
	original = null
	if a.file_list.is_empty():
		a.caption.text = "첫 사진을 남겨 보세요    ·    "+g.binds.label("photo")
		a.load_details()
		return
	var mark := epoch
	a.moment_index = posmod(a.moment_index+step,a.file_list.size())
	var id: String = a.file_list[a.moment_index]
	a.busy = true
	a.caption.text = "사진을 불러오고 있어요…"
	var result := await fetch(id)
	if mark!=epoch:
		return
	if not result.has("source"):
		a.busy = false
		a.caption.text = "사진을 불러올 수 없어요. 잠시 후 다시 열어 주세요."
		return
	current = id
	saved = a.cards.attach(id,result.info)
	original = result.source
	version = result.version
	var frame: Image = await a.render_frame(original,saved)
	if mark!=epoch:
		return
	a.busy = false
	if not frame or frame.is_empty():
		a.caption.text = "프레임을 그릴 수 없어요."
		return
	a.slide.texture = ImageTexture.create_from_image(frame)
	remove_button.disabled = false
	a.load_details()
	a.caption.text += "    ·    %.1f / 64 MiB"%(used/1048576.0)

func edit(data: Dictionary) -> bool:
	var mark := epoch
	var d := await query({"p_action":"edit","p_id":current,"p_info":data,"p_version":version})
	if mark!=epoch or d.has("error"):
		return false
	version = int(d.version)
	saved = data
	return true

func choose():
	if not current or a.busy or not a.slide.texture:
		return
	a.busy = true
	var mark := epoch
	var result := await query({"p_action":"display","p_id":current})
	if mark!=epoch: return
	a.busy = false
	if result.has("error"):
		a.caption.text = "액자 사진을 변경하지 못했어요."
		return
	display_id = current
	g.home.display(a.slide.texture.get_image())
	a.caption.text = "내 계정의 집 액자에 걸었어요."

func remove_one():
	if a.editing() or not current:
		return
	if Time.get_ticks_msec()>=until:
		until = Time.get_ticks_msec()+3500
		remove_button.text = "정말 삭제?"
		a.caption.text = "한 번 더 누르면 이 사진과 메모를 영구 삭제해요."
		return
	a.busy = true
	var mark := epoch
	var d := await query({"p_action":"remove","p_id":current,"p_version":version})
	if mark!=epoch: return
	a.busy = false
	if d.has("error"):
		a.caption.text = "사진이 변경됐거나 서버에 연결되지 않았어요. 다시 열어 주세요."
		return
	if current==display_id:
		g.home.display(null)
	if a.wall.state.get("own")==current:
		a.wall.reset()
		a.wall.invalidate()
	await open()

func export_photo():
	if a.editing() or not original or not current or not a.slide.texture:
		return
	var folder: String = a.folder.path_join("exports")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		a.caption.text = "내보내기 폴더를 만들지 못했어요."
		return
	# Only an explicit export writes files. No previous export is replaced.
	var stem := folder.path_join("CatchHunny_"+current.left(8)+"_"+str(Time.get_ticks_usec()))
	if not a.save_images(original,a.slide.texture.get_image(),saved,stem):
		a.caption.text = "사진을 내보내지 못했어요."
		return
	a.caption.text = "원본, 액자 PNG와 촬영 기록을 내보냈어요."
	OS.shell_open(ProjectSettings.globalize_path(folder))
