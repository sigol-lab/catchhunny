extends Control
## No automatic album entry. A pair of isolated, identically lit Godot
## cameras reconstruct the original block and the actual installed plan.
## Only an explicit Save sends the combined print through Album.capture.
const C = preload("res://valley/commons_plan.gd")
const Art = preload("res://valley/commons_art.gd")
const Origin := Vector2(161,88)
const Size := Vector2(958,539)
const Frame := Vector2i(1536,864)
var game
var district: int
var meter: HSlider
var mask: Control
var bar: ColorRect
var left: TextureRect
var right: TextureRect
var old: Image
var after: Image
var save_button: Button
var info: Label
var note: Label
var close_button: Button
var current_view: SubViewport
var version := 0
var leaving := false
var exposing := false
var fresh := false
var angle := 0
var change: Button
var printing := false
var doc: Dictionary

func rect(parent: Control,at: Vector2,size0: Vector2,c: String) -> ColorRect:
	var out := ColorRect.new()
	out.color = Color(c)
	out.position = at
	out.size = size0
	parent.add_child(out)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out

func plate(parent: Control,at: Vector2) -> TextureRect:
	var out := TextureRect.new()
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_SCALE
	parent.add_child(out)
	out.size = Size
	out.position = at
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out

func open(g,n: int):
	game = g
	district = n
	position = Vector2.ZERO
	size = Vector2(1280,720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rect(self,Vector2.ZERO,size,"13242dc9")
	var ui = game.life.journal
	ui.block(Rect2(134,22,1012,674),"fcf5e7",22,self)
	ui.note(self,"골목 전후 사진",163,37,221,25,"224f4d")
	note = ui.note(self,C.DISTRICTS[n],375,43,422,18,"71564b")
	change = g.btn(self,"가까이",780,35,133,cycle)
	save_button = g.btn(self,"앨범에 저장",922,35,178,print_pair)
	close_button = g.btn(self,"×",1106,35,32,dismiss)
	for b in [change,save_button,close_button]:
		b.size.y = 37
		b.add_theme_font_size_override("font_size",16)
	rect(self,Origin,Size,"ccbeae")
	right = plate(self,Origin)
	mask = Control.new()
	add_child(mask)
	mask.position = Origin
	mask.clip_contents = true
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left = plate(mask,Vector2.ZERO)
	bar = rect(self,Origin,Vector2(3,Size.y),"fff9ea")
	for side in 2:
		var x := 179. if side==0 else 992.
		ui.block(Rect2(x,105,109,34),"364344cc",13,self)
		var label = ui.note(self,"처음" if side==0 else "지금",int(x),108,109,17,"fff7e3")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meter = HSlider.new()
	add_child(meter)
	meter.position = Vector2(161,631)
	meter.size = Vector2(958,25)
	meter.min_value = 0
	meter.max_value = 1000
	meter.step = 1.
	meter.value = 500
	meter.value_changed.connect(set_split)
	set_split(500.)
	info = ui.note(self,"골목을 불러오고 있어요",164,660,911,14,"684e3d")
	rebuild()

func cycle():
	if not fresh or printing: return
	angle = (angle+1)%3
	change.text = ["왼쪽 매장","오른쪽 매장","골목 전체"][angle]
	rebuild()

func set_split(t: float):
	var w := roundf(Size.x*t/1000.)
	mask.size = Vector2(w,Size.y)
	bar.position = Origin+Vector2(w-1.,0.)
	bar.visible = w>.5 and w<Size.x

func shortcut(e: InputEventKey):
	if not e.pressed: return
	match game.binds.code(e):
		KEY_ESCAPE: dismiss()
		KEY_LEFT: meter.value -= 13.
		KEY_RIGHT: meter.value += 13.
		KEY_SPACE: if not e.echo: cycle()

func dismiss():
	if not is_instance_valid(game) or not is_inside_tree(): return
	version += 1
	var ui = game.life.journal
	if ui.drawing==self: ui.close_drawing()
	else: cancel_capture()

func cancel_capture():
	# Let the active render or album write unwind before freeing the
	# object owning its continuation. Never wait on it from the UI.
	hide()
	leaving = true
	version += 1
	if not printing and not exposing: queue_free()

func refresh():
	if not game.street() or not game.life.bound or not game.online: dismiss()

func _exit_tree():
	version += 1

func valid_stage(v: int) -> bool:
	return version==v and is_inside_tree() and not is_queued_for_deletion() and game.online and game.street()!=null

func rebuild():
	version += 1
	var seq := version
	fresh = false
	change.disabled = true
	save_button.disabled = true
	doc = game.life.commons.book().duplicate(true)
	info.text = "같은 자리에서 골목을 다시 그리는 중이에요."
	exposing = true
	var baseline := C.blank()
	old = await expose(baseline,false,seq)
	if not valid_stage(seq) or not old:
		exposing = false
		if leaving: queue_free()
		return
	after = await expose(doc,true,seq)
	exposing = false
	if not valid_stage(seq) or not after:
		if leaving: queue_free()
		return
	left.texture = ImageTexture.create_from_image(old)
	right.texture = ImageTexture.create_from_image(after)
	change.disabled = false
	fresh = true
	refresh_access()

func refresh_access():
	if not is_inside_tree(): return
	save_button.disabled = not fresh or printing or game.album.busy
	info.text = "아래 손잡이로 복구 전과 지금을 비교해요. 처음 모습은 빈 건물 도면을 재현했어요.  ← →  ·  Esc"

func expose(data: Dictionary,now: bool,seq: int) -> Image:
	var v := SubViewport.new()
	current_view = v
	v.size = Frame
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	v.msaa_3d = Viewport.MSAA_2X
	v.gui_disable_input = true
	add_child(v)
	var world := Node3D.new()
	world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v.add_child(world)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("cedde2")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("fef3dc")
	sky.ambient_light_energy = .419
	sky.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	sun.shadow_enabled = true
	sun.light_energy = .316
	sun.light_color = Color("fff3d5")
	sun.rotation_degrees = Vector3(-46.81,-23.,.0)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.environment = sky
	cam.fov = 31.4
	cam.near = .351
	cam.far = 170.
	var target := Vector3(.0,1.57,.43)
	var place := Vector3(3.46,17.496,37.78)
	if angle>0:
		target = C.DOORS[angle-1]+Vector3.UP*2.061
		place = target+Vector3((1. if angle==1 else -1.)*3.719,5.774,17.861)
	cam.position = place
	cam.look_at(target)
	game.box(world,Vector3(0,-.371,0),Vector3(190.,.7,174.),"82a36f",.035)
	for j in 34:
		var side := 1. if j%2 else -1.
		var at := Vector3((j-17)*2.64,.337,-25.1-6.19*sin(j*37.257))
		var ink: String = ["5f9167","689758","8caf66","417966","718a4e"][j%5]
		game.cylinder(world,at+Vector3.UP*1.55,.212,4.283,"704738")
		game.ball(world,at+Vector3(0.,3.+j%4,0.),Vector3(5.65,6.36,5.75),ink,16)
		game.ball(world,at+Vector3(side*1.416,2.397+j%4,1.03),Vector3(3.616,4.37,3.929),ink)
	game.box(world,Vector3(0,-.01,19.),Vector3(145.,.032,8.272),"777c88")
	for i in range(-9,10): game.box(world,Vector3(i*4.183,.026,19.),Vector3(2.741,.021,.087),"e2d9bb")
	var portal := Art.new().street(game,game.group(world),district,C.unlocked(data,district) if now else district==0)
	portal.hide()
	await get_tree().process_frame
	if not valid_stage(seq): return null
	for j in 2:
		var id := district*2+j
		var n: Node3D = game.group(world,C.DOORS[j])
		Art.new().create(game,n,id,data.shops[id],false)
		if data.shops[id][C.FLAGS]==C.COMPLETE:
			var actor := Art.Resident.new()
			n.add_child(actor)
			actor.create(game.street(),-1,[C.PEOPLE[id],C.ROLES[id],Vector2.ZERO,C.HUES[id],C.TYPES[id]])
			actor.position = Vector3(.0,.139,4.231)
			actor.pose(id+2.,2.)
		await get_tree().process_frame
		if not valid_stage(seq): return null
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not valid_stage(seq): return null
	var picture := v.get_texture().get_image()
	v.queue_free()
	current_view = null
	if picture and not picture.is_empty(): return picture
	info.text = "사진을 불러오지 못했어요. 잠시 뒤 다시 열어 주세요."
	return null

func print_pair():
	if not fresh or printing or game.album.busy: return
	printing = true
	save_button.disabled = true
	var w := roundi(Frame.x*meter.value/1000.)
	var picture: Image = after.duplicate()
	if w>0: picture.blit_rect(old,Rect2i(0,0,w,Frame.y),Vector2i.ZERO)
	if w>3 and w<Frame.x-3: picture.fill_rect(Rect2i(w-2,0,5,Frame.y),Color("fff4db"))
	var msg: String = C.DISTRICTS[district]+"  ·  처음과 지금"
	# This follows the same local/cloud isolation and photo quotas as
	# the normal shutter. No extra write is made to the shared wallet.
	await game.album.capture(msg,picture)
	if not is_inside_tree() or is_queued_for_deletion(): return
	printing = false
	if leaving:
		queue_free()
		return
	if game.album.busy:
		await get_tree().create_timer(.23).timeout
		if not is_inside_tree(): return
	refresh_access()
