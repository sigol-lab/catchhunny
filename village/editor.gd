extends RefCounted
## A separate camera on each PC. Only a final placement goes to the host.
const L = preload("res://village/layout.gd")
const C = L.C
const T = L.Town
const Ctrl = preload("res://village/controller.gd")
const Locator = preload("res://village/locator.gd")
const STEPS := [0.25,0.5,1.0,2.0]
var g
var active := false
var palette: Panel
var header: Panel
var action: Panel
var region: Panel
var current: Label
var wallet: Label
var tip: Label
var details: Label
var status: Label
var categories := []
var entries := []
var swatches := []
var locator := Locator.new()
var store: Button
var night: Button
var snap: Button
var recycle: Button
var group_id := 0
var focus := Vector3.ZERO
var bearing := 0.0
var zoom := 18.0
var step := 1
var cursor := Vector2(750,375)
var selection := []
var sample: Node3D
var lines: Node3D
var edges := []
var deadline := 0
var stamp := 0
var price := 0
var can_place := false
var painting := false
var painted := Vector2.INF
var last_drop := 0
var reason := ""
var intent := ""
var grid_on := true

func btn(base: Node,s: String,x: int,y: int,w: int,fn: Callable,h:=37,size:=15) -> Button:
	var button: Button = g.btn(base,s,x,y,w,fn)
	button.add_theme_font_size_override("font_size",size)
	button.size.y = h
	return button

func setup(game):
	g = game
	palette = g.panel(16,14,310,692)
	g.label_at(palette,"마을 꾸미기",20,14,24)
	wallet = g.label_at(palette,"",20,53,16,"246956")
	for i in 12:
		var a := btn(palette,C.GROUPS[i],17+140*(i%2),87+37*(i/2),135,choose_group.bind(i),32,15)
		categories.append(a)
	for i in 8:
		var a := btn(palette,"",17,322+i*41,275,choose.bind(i),36,16)
		entries.append(a)
	current = g.label_at(palette,"",19,659,14,"945936")
	header = g.panel(342,14,922,64)
	status = g.label_at(header,"",21,18,18)
	night = btn(header,"저녁",429,12,103,send.bind("town/night","night"),40)
	snap = btn(header,"간격",540,12,125,change_snap,40)
	btn(header,"눈금  V",675,12,99,grid,40)
	btn(header,"완료  U",783,12,121,close,40)
	action = g.panel(342,592,922,114)
	tip = g.label_at(action,"",18,13,17,"236d60")
	details = g.label_at(action,"",18,42,14,"8b523b")
	for i in C.COLORS.size():
		var color := Color(C.COLORS[i] if i else "f6edd5")
		var a := btn(action,"원" if i==0 else "",17+i*37,73,31,dye.bind(i),31,14)
		a.add_theme_color_override("font_color",Color("4d3a34") if i==0 or i==8 else Color.WHITE)
		var style: StyleBoxFlat = a.get_theme_stylebox("normal").duplicate()
		style.bg_color = color
		style.border_color = Color("d8bc96")
		style.set_border_width_all(1)
		style.set_corner_radius_all(14)
		a.add_theme_stylebox_override("normal",style)
		a.tooltip_text = C.NAMES[i]
		swatches.append(a)
	btn(action,"회전  E",404,67,104,turn.bind(6),37)
	store = btn(action,"보관  Del",516,67,112,put_away,37)
	recycle = btn(action,"되돌리기",636,67,122,send.bind("town/undo","undo"),37)
	btn(action,"취소  Esc",767,67,135,clear,37)
	region = g.panel(1056,92,208,177)
	locator.setup(self,region)
	g.village.reply.connect(result)
	g.village.changed.connect(refresh)
	show_editor(false)

func show_editor(flag: bool):
	for n in [palette,header,action,region]:
		n.visible = flag

func open():
	if active or not g.street() or not g.on_road(g.my) or not g.online:
		return
	if g.seat[g.my] or g.street().seated[g.my]>=0 or g.street().hand[g.my]>=0 or g.street().pushing[g.my]>=0:
		g.album.announce("차에서 내리고 손을 비운 뒤에 꾸밀 수 있어요")
		return
	active = true
	g.minimap.enlarged = false
	g.ledger.hide()
	g.album.screen.hide()
	g.hud.hide()
	g.room_ui.hide()
	g.mouse_hand = false
	g.cam.release_cursor()
	g.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	g.cam.keep_aspect = Camera3D.KEEP_HEIGHT
	zoom = 18
	bearing = 0
	focus = g.players[g.my].position+g.street().datum
	focus.y = 0
	stamp = 0
	deadline = 0
	selection = []
	cursor = Vector2(775,365)
	show_editor(true)
	make_grid()
	move_camera()
	refresh()
	update(0)

func close():
	if not active:
		return
	active = false
	show_editor(false)
	discard()
	if is_instance_valid(lines):
		lines.queue_free()
	lines = null
	g.hud.visible = g.online
	g.room_ui.visible = g.online
	g.panel_hold = 4
	g.cam.start_view()

func discard():
	if is_instance_valid(sample):
		sample.free()
	sample = null
	edges.clear()
	selection = []
	painting = false
	can_place = false
	painted = Vector2.INF

func clear():
	if deadline:
		return
	discard()
	refresh()

func choose_group(i: int):
	if deadline:
		return
	group_id = i
	clear()

func choose(j: int):
	if deadline:
		return
	var k := group_id*8+j
	select([0,k,0,0,0,0,1,0])

func select(row: Array):
	discard()
	selection = row.duplicate()
	model()
	refresh()

func model():
	if is_instance_valid(sample):
		sample.free()
	edges.clear()
	sample = g.group(g.street().scenery)
	var art = g.street().art
	var kind: int = selection[L.KIND]
	var color := C.color(kind,selection[L.DYE])
	art.add(art.model(kind,selection[L.DYE]))
	if kind==43:
		art.base.origin = Vector3.UP*2.819
		art.swings()
	elif kind==47:
		art.cabriolet(color)
	elif kind in [84,88]:
		art.base.origin = Vector3(0,5.49,2.535) if kind==84 else Vector3(0,1.7,0.167)
		art.fan(color,kind==84)
	art.compile(sample)
	art.hearth(sample,Transform3D.IDENTITY,kind)
	var e := L.extent(selection)
	for side in [-1,1]:
		edges.append(g.box(sample,Vector3((e.x+0.052)*side,0.109,0),Vector3(0.089,0.054,e.y*2+0.188),"36db8b",0))
		edges.append(g.box(sample,Vector3(0,0.109,(e.y+0.052)*side),Vector3(e.x*2+0.188,0.054,0.089),"36db8b",0))
	for side in [-1,1]:
		edges.append(g.box(sample,Vector3(0.143*side,0.102,e.y+0.299),Vector3(0.105,0.055,0.406),"36db8b",0))
		edges[-1].rotation.y = -side*0.781

func dye(i: int):
	if selection and not deadline:
		selection[L.DYE] = i
		model()
		refresh()

func turn(n: int):
	if selection and not deadline:
		selection[L.ANGLE] = posmod(selection[L.ANGLE]+n,24)
	elif not selection:
		bearing += signi(n)*PI/4
		move_camera()

func grid():
	grid_on = not grid_on
	lines.visible = grid_on

func make_grid():
	lines = g.group(g.street().scenery)
	var builder := ImmediateMesh.new()
	builder.surface_begin(Mesh.PRIMITIVE_LINES)
	for j in range(-32,33):
		for i in 2:
			var p := Vector3(j,0.052,-32)
			var d := Vector3(j,0.052,32)
			builder.surface_add_vertex(p if not i else Vector3(p.z,p.y,p.x))
			builder.surface_add_vertex(d if not i else Vector3(d.z,d.y,d.x))
	builder.surface_end()
	var raster := MeshInstance3D.new()
	raster.mesh = builder
	raster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color("e9ffd552")
	raster.material_override = mat
	lines.add_child(raster)
	lines.visible = grid_on

func change_snap():
	step = (step+1)%STEPS.size()
	refresh()

func refresh():
	if not active:
		return
	var layout: Dictionary = g.village.layout
	var rows: Array = layout.rows
	var used := 0
	for row in rows:
		if row[L.OUT]:
			used += 1
	wallet.text = "공용  %d 코인     ·    %d / %d"%[g.book.data.cash,rows.size(),L.LIMIT]
	current.text = "마을에 %d개   ·   보관 중 %d개"%[used,rows.size()-used]
	for i in categories.size():
		categories[i].get_theme_stylebox("normal").bg_color = Color("c45b38" if i==group_id else "2d6e63")
	for i in 8:
		var kind := group_id*8+i
		var stock := L.count(rows,kind)
		var cost: int = C.DATA[kind][C.PRICE]
		var value := "보관 %d"%stock.y if stock.y>0 else ("선물 %d"%stock.x if stock.x else ("무료" if cost==0 else "%d 코인"%cost))
		entries[i].text = "%s    ·    %s"%[C.DATA[kind][0],value]
		entries[i].get_theme_stylebox("normal").bg_color = Color("c45b38" if selection and selection[L.KIND]==kind else "4a696d")
	for i in swatches.size():
		var chosen: bool = not selection.is_empty() and i==selection[L.DYE]
		var st: StyleBoxFlat = swatches[i].get_theme_stylebox("normal")
		st.border_color = Color("594535" if chosen else "d8bc96")
		st.set_border_width_all(3 if chosen else 1)
		swatches[i].text = "원" if i==0 else "✓" if chosen else ""
	night.text = "자동 조명" if layout.night else "노을 조명"
	snap.text = "간격  %s m"%STEPS[step]
	store.disabled = selection.is_empty() or not selection[L.ID]
	price = L.price(rows,selection[L.KIND]) if selection and not selection[L.ID] else 0
	if selection:
		var k: int = selection[L.KIND]
		var what: String = "자리 옮기기" if selection[L.ID] else "무료" if price==0 else "%d 코인"%price
		status.text = "%s   ·   %s   ·   %s"%[C.DATA[k][C.NAME],C.NAMES[selection[L.DYE]],what]
	else:
		status.text = T.district(focus)+"   ·   거리 설계"
	stamp = 0

func move_camera():
	focus.x = clampf(focus.x,-T.LIMIT.x,T.LIMIT.x)
	focus.z = clampf(focus.z,-T.LIMIT.y,T.LIMIT.y)
	focus.y = T.Roads.Coast.Country.elevation(Vector2(focus.x,focus.z))
	g.cam.size = zoom
	var axis := Basis(Vector3.UP,bearing)
	var pivot: Vector3 = focus-axis.x*(zoom*0.221)-g.street().datum
	g.cam.position = pivot+axis*Vector3(0,35+zoom*0.68,22+zoom*0.427)
	g.cam.look_at(pivot)
	var unit := maxf(1.0,roundf(zoom/31.0))
	var centre := Vector2(focus.x,focus.z).snappedf(unit)
	var plane := T.Roads.Coast.Country.ground_pose(centre,0.,unit)
	lines.transform = Transform3D(plane.basis.scaled_local(Vector3(unit,1,unit)),plane.origin)
	locator.queue_redraw()
	if not selection:
		status.text = T.district(focus)+"   ·   거리 설계"

func on_canvas() -> bool:
	return cursor.x>330 and cursor.y>86 and cursor.y<585 and not region.get_global_rect().has_point(cursor)

func floor_point() -> Vector2:
	var p: Vector3 = g.cam.project_ray_origin(cursor)
	var d: Vector3 = g.cam.project_ray_normal(cursor)
	var q: Vector2 = g.street().map_point(p+d*(0.05-p.y)/d.y)
	if T.Roads.Coast.Country.inner(q):
		return q
	# Intersect the cursor with the curved ground, not roofs or tree crowns.
	var a := 0.
	var b := maxf(0.,(.05-p.y)/d.y)
	for k in 16:
		var mid := (a+b)*.5
		var pt := p+d*mid
		q = g.street().map_point(pt)
		if pt.y>T.Roads.Coast.Country.elevation(q)+.05:
			a = mid
		else:
			b = mid
	return q

func ghost():
	if not selection:
		reason = ""
		can_place = false
		return
	var amount: float = STEPS[step]
	if selection[L.KIND]==24 and not selection[L.ID] and selection[L.ANGLE]%6==0:
		amount = 2.0
	var pos := floor_point().snappedf(amount) if on_canvas() else Vector2(focus.x,focus.z).snappedf(amount)
	selection[L.X] = roundi(pos.x*4)
	selection[L.Z] = roundi(pos.y*4)
	sample.transform = L.pose(selection).translated(Vector3.UP*0.016)
	reason = g.village.index.problem(selection,g.street())
	if g.book.data.cash<price:
		reason = "공용 잔액이 부족해요"
	can_place = reason.is_empty()
	var tint: String = "23e382" if can_place else "ec4835"
	for n in edges:
		n.material_override = g.paint(tint)

func pick():
	var eye: Vector3 = g.cam.project_ray_origin(cursor)
	var ray: Vector3 = g.cam.project_ray_normal(cursor)
	var q := PhysicsRayQueryParameters3D.create(eye,eye+ray*400.0,1)
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(q)
	var found := []
	if hit and hit.collider.has_meta("plots") and not Input.is_key_pressed(KEY_SHIFT):
		var ids: Array = hit.collider.get_meta("plots")
		if hit.shape>=0 and hit.shape<ids.size():
			found = L.find(g.village.layout.rows,ids[hit.shape])
	if not found:
		if Input.is_key_pressed(KEY_SHIFT):
			found = g.village.index.pick(floor_point(),1)
			if not found:
				found = g.village.index.pick(floor_point(),0)
		else:
			found = g.village.index.pick(floor_point())
	if found:
		group_id = found[L.KIND]/8
		select(found)

func place():
	if deadline:
		return
	if not selection:
		pick()
		return
	ghost()
	if not can_place:
		result(reason,false)
		return
	painted = L.point(selection)
	last_drop = Time.get_ticks_msec()
	send(Ctrl.key(selection,price),"move" if selection[L.ID] else "add")

func put_away():
	if selection and selection[L.ID]:
		send(Ctrl.key(selection,0,true),"store")

func send(key: String,kind: String):
	if not active or deadline:
		return
	intent = kind
	deadline = Time.get_ticks_msec()+4000
	g.request(key)

func result(note: String,ok: bool):
	if not active:
		return
	deadline = 0
	if ok and intent in ["move","store","undo"]:
		discard()
	refresh()
	tip.text = note
	tip.add_theme_color_override("font_color",Color("227c68" if ok else "a94634"))
	stamp = Time.get_ticks_msec()+1700
	intent = ""

func update(dt: float):
	if not active:
		return
	var now := Time.get_ticks_msec()
	if deadline and now>deadline:
		result("답장이 늦어요. 위치를 확인해 주세요",false)
	var stick: Vector2 = g.binds.stick()
	var dir := Vector3(stick.x,0,stick.y)
	if not dir.is_zero_approx():
		focus += dir.normalized().rotated(Vector3.UP,bearing)*dt*zoom*(1.46 if Input.is_key_pressed(KEY_SHIFT) else 0.651)
		move_camera()
	ghost()
	if painting and selection and on_canvas() and now-last_drop>92 and painted!=L.point(selection) and can_place:
		place()
	if now>stamp:
		tip.add_theme_color_override("font_color",Color("227466" if not reason else "a94634"))
		tip.text = "설치한 시설을 누르면 이동 · 보관할 수 있어요" if not selection else (reason if reason else "클릭으로 확정    ·    Shift + "+g.binds.label("use")+"  15° 회전")
		if selection and selection[L.KIND]==24 and can_place and not selection[L.ID]:
			tip.text = "길을 따라 좌클릭을 누르고 움직여 보세요"
	if selection:
		details.text = "%s 이동    휠 확대    %s / %s 회전    우클릭 취소    Ctrl + Z 되돌리기    %d°"%[g.binds.movement_names(),g.binds.label("strap"),g.binds.label("use"),selection[L.ANGLE]*15]
	else:
		details.text = "%s 이동    휠 확대    %s / %s 시점    Shift + 클릭 바닥    %s 내 위치    작은 지도 클릭으로 이동"%[g.binds.movement_names(),g.binds.label("strap"),g.binds.label("use"),g.binds.label("center")]

func input(e: InputEvent):
	if e is InputEventMouse:
		cursor = e.position
	if e is InputEventKey and e.pressed and not e.echo:
		match g.binds.edit_action(e):
			"build": close()
			"close":
				if selection:
					clear()
				else:
					close()
			"use": turn(1 if e.shift_pressed else 6)
			"strap": turn(-1 if e.shift_pressed else -6)
			"store": put_away()
			"view": grid()
			"undo": send("town/undo","undo")
			"center":
				focus = g.players[g.my].position+g.street().datum
				focus.y = 0
				move_camera()
			_: return
		g.get_viewport().set_input_as_handled()
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			painting = false
		if not e.pressed or not on_canvas():
			return
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				painting = not selection.is_empty() and selection[L.KIND]==24 and not selection[L.ID]
				place()
			MOUSE_BUTTON_RIGHT:
				clear()
			MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP:
				var before := floor_point()
				zoom = clampf(zoom*(1.168 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else 0.856),6.0,117)
				move_camera()
				focus += T.point(before-floor_point())
				move_camera()
		g.get_viewport().set_input_as_handled()
