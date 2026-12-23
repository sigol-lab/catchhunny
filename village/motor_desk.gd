extends RefCounted
## Local selector only. The host verifies each quote and pad version in village.gd.
const Fleet = preload("res://village/fleet.gd")
const Field = preload("res://jobs/field.gd")
const Rig = preload("res://jobs/rig.gd")
const ORDER := [3,4,5,6,13,14,15,16,17,18,19,20,21,22,23,24,0,1,2,7,8,9,10,11]
var g
var menu: Panel
var view: SubViewport
var camera: Camera3D
var catalog := {}
var bays := []
var price: Button
var balance: Label
var model_name: Label
var feature: Label
var status: Label
var showroom: Field
var pick := Rig.LADDER
var bay := 0
var pending := 0
var pose_time := 0.0
var stamp := ""
var shown_version := -1
var shown_bill := -1
var note_until := 0

func setup(game):
	g = game
	menu = g.panel(92,56,1096,608)
	menu.hide()
	g.label_at(menu,"딜러 토크",27,19,26)
	g.label_at(menu,"공동 차고    /    둘이 함께 쓰는 차 24종",185,29,15,"6c5849")
	balance = g.label_at(menu,"",700,23,19,"206e64")
	g.btn(menu,"닫기   Esc",932,19,138,close).size.y = 40
	g.label_at(menu,"어떤 차가 필요하세요?  한 대씩 둘러보세요.",28,77,18,"87563b")
	for n in ORDER.size():
		var k: int = ORDER[n]
		var b: Button = g.btn(menu,"",27+(n%4)*154,114+(n/4)*70,146,select.bind(k))
		b.size.y = 62
		b.add_theme_font_size_override("font_size",15)
		catalog[k] = b
	g.label_at(menu,"한 번 구입하면 두 사람 모두 꺼낼 수 있어요.",29,545,16,"226b64")
	g.label_at(menu,"실습은 옆집 바퀴에게, 의뢰용 무료 대여는 출동 창고에서 할 수 있어요.",29,571,14,"795d47")
	var card := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("dfeddd")
	style.set_corner_radius_all(17)
	card.add_theme_stylebox_override("panel",style)
	card.position = Vector2(659,78)
	card.size = Vector2(410,268)
	menu.add_child(card)
	setup_view(card)
	model_name = g.label_at(menu,"",665,358,23)
	feature = g.label_at(menu,"",665,395,16,"226b64")
	for i in 2:
		var pad: Button = g.btn(menu,"",661+207*i,433,198,select_bay.bind(i))
		pad.add_theme_font_size_override("font_size",15)
		bays.append(pad)
	status = g.label_at(menu,"",664,492,15,"835c41")
	price = g.btn(menu,"",661,534,406,submit)
	price.size.y = 49
	g.village.reply.connect(answer)

func setup_view(card: Panel):
	view = SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(820,536)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	card.add_child(view)
	var screen := TextureRect.new()
	screen.texture = view.get_texture()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.size = card.size
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(screen)
	camera = Camera3D.new()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	var air := Environment.new()
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("fff7e7")
	air.ambient_light_energy = 0.64
	camera.environment = air
	for i in 2:
		var light := DirectionalLight3D.new()
		view.add_child(light)
		light.rotation = Vector3(-0.91 if i==0 else -0.5,0.76 if i==0 else -2.34,0)
		light.light_energy = 0.96 if i==0 else 0.54

func clear_display():
	if showroom:
		view.remove_child(showroom)
		showroom.queue_free()
		showroom = null

func shadow_at(p: Vector3,size: Vector3):
	var foot := showroom.orb(showroom,p,size,"abcab6")
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("b8cfc3")
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foot.material_override = ink

func display():
	clear_display()
	if DisplayServer.get_name()=="headless":
		return
	showroom = Field.new()
	showroom.game = g
	showroom.code = "display"
	view.add_child(showroom)
	showroom.add_child(showroom.ground)
	showroom.add_child(showroom.land)
	var r := showroom.spawn(pick,Vector3.ZERO,0.0)
	r.mode_light.hide()
	shadow_at(Vector3.DOWN*0.005,Vector3(r.spec[0]*1.18,0.022,r.spec[1]*1.16))
	if pick==Rig.TRACTOR:
		shadow_at(Vector3.BACK*3.89,Vector3(2.34,0.021,3.97))
	pose_time = 0.0
	var size := maxf(3.17,r.spec[1]*0.86+0.54)
	match pick:
		Rig.CRANE: size = 8.05
		Rig.DIGGER: size = 6.26
		Rig.TRACTOR,Rig.LOGGER: size = 6.71
		Rig.AUGER: size = 7.46
		Rig.LADDER,Rig.FIRE: size = 6.96
		Rig.FORK: size = 4.83
	camera.size = size
	show_angle()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func show_angle():
	var target := Vector3(0,camera.size*0.267,0)
	match pick:
		Rig.DIGGER: target.z = -1.42
		Rig.TRACTOR,Rig.CRANE: target.z = 1.29
		Rig.LOGGER,Rig.AUGER: target.z = 0.75
		Rig.FORK: target.z = -0.58
	var angle := 1.02+0.593*sin(pose_time*0.52)
	camera.position = target+Vector3(sin(angle)*12,5.33,-cos(angle)*12)
	camera.look_at(target)
	var r: Rig = showroom.rigs[0]
	var cycle := 0.5-0.5*cos(pose_time*1.63)
	match pick:
		Rig.FORK:
			r.height = 0.24+cycle*1.86
			r.tilt = cycle*0.146
		Rig.DIGGER:
			r.reach = 3.92-0.9*cycle
			r.height = 1.54-0.775*cycle
			r.tilt = 0.674*cycle
		Rig.CRANE: r.height = 1.21+cycle*1.62
		Rig.SKYLIFT: r.height = 0.284+cycle*1.89
		Rig.LADDER: r.height = 0.053+cycle*0.47
		Rig.LOADER: r.height = 0.472+cycle*1.145
		Rig.TIPPER: r.height = cycle*0.493
		Rig.MIXER: r.beam.rotation.z = pose_time
		Rig.FIRE: r.height = 0.18+cycle*0.116
		Rig.LOGGER: r.height = 2.05-0.791*cycle
		Rig.AUGER: r.height = 1.203-cycle
		Rig.REFUSE: r.height = 0.77*cycle
	r.update_gear()

func open() -> bool:
	if not g.street() or not g.street().near_desk(g.my):
		return false
	g.cam.release_cursor()
	g.mouse_hand = false
	g.minimap.enlarged = false
	g.motion[g.my] = Vector2.ZERO
	g.acting[g.my] = false
	bay = g.my
	menu.show()
	select(g.street().rigs[Fleet.FIRST+bay].kind)
	return true

func close():
	if not menu:
		return
	menu.hide()
	pending = 0
	note_until = 0
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	clear_display()

func select_bay(n: int):
	if pending:
		return
	bay = n
	note_until = 0
	refresh()

func select(k: int):
	if pending:
		return
	pick = k
	note_until = 0
	display()
	refresh()

func paint(b: Button,chosen: bool,owned: bool):
	var style: StyleBoxFlat = b.get_theme_stylebox("normal")
	style.bg_color = Color("b64928" if chosen else "216b60" if owned else "f2e6ce")
	b.add_theme_color_override("font_color",Color.WHITE if chosen or owned else Color("573c31"))

func refresh():
	balance.text = "공용   %s 코인"%g.book.data.cash
	for id in catalog:
		var cost: int = g.street().quote(id)
		var b: Button = catalog[id]
		b.text = Rig.NAMES[id]+"\n"+("%d 코인"%cost if cost else "보유")
		paint(b,id==pick,not cost)
	for i in 2:
		var id: int = g.street().rigs[Fleet.FIRST+i].kind
		var text: String = ("A칸" if i==0 else "B칸")+"  ·  "+Rig.NAMES[id]
		bays[i].text = text
		paint(bays[i],i==bay,true)
	model_name.text = Rig.NAMES[pick]
	feature.text = Fleet.TITLE[pick]
	var bill: int = g.street().quote(pick)
	var pad := "A칸" if bay==0 else "B칸"
	var enough: bool = g.book.data.cash>=bill
	price.text = pad+"에 꺼내기    ·    무료" if not bill else "%d 코인으로 구입하고 "%bill+pad+"에 꺼내기"
	price.disabled = not enough or pending>0
	if pending:
		price.text = "차고 확인 중"
	if not note_until:
		status.text = "기존 차량은 보관하고 선택한 차를 꺼내요." if enough else "공용 코인이 부족해요"
		status.add_theme_color_override("font_color",Color("835c41"))
	shown_bill = bill
	shown_version = g.street().revisions[bay]
	stamp = signature()

func signature() -> String:
	return str([g.book.data.cash,g.street().purchases,g.street().revisions,pending,note_until])

func submit():
	if pending or price.disabled or not menu.visible:
		return
	if shown_version!=g.street().revisions[bay] or shown_bill!=g.street().quote(pick):
		refresh()
		status.text = "차량이나 가격이 바뀌었어요. 한 번 더 확인해 주세요."
		return
	pending = Time.get_ticks_msec()+3500
	refresh()
	g.request("garage/%d/%d/%d/%d/%d"%[g.round_id,bay,pick,g.street().quote(pick),g.street().revisions[bay]])

func answer(note: String,ok: bool):
	if not menu.visible or not pending:
		return
	pending = 0
	note_until = Time.get_ticks_msec()+3700
	status.text = note
	status.add_theme_color_override("font_color",Color("206b58" if ok else "aa4129"))
	refresh()

func update(dt: float):
	if not menu.visible:
		return
	if not g.online or not g.street() or not g.street().near_desk(g.my) or g.votes[1-g.my]>=0:
		close()
		return
	if showroom:
		pose_time += dt
		show_angle()
	var now := Time.get_ticks_msec()
	if now>=note_until:
		note_until = 0
	if pending and now>pending:
		answer("차고와 가계부를 다시 확인해 주세요",false)
	if stamp!=signature():
		refresh()
