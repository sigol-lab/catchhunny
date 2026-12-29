extends RefCounted
## The cursor comes from the same plan row as the built structure. The
## room owner rechecks the new pose against the live truck, people and lot.
const K = preload("res://valley/build_kit.gd")
const L = preload("res://home/layout.gd")
const S = preload("res://valley/shape.gd")
const VIEW := Rect2(348,94,932,557)
const LABELS := ["너비","깊이","높이"]
const MOSS := "21635d"
const RED := "aa4329"
var game
var panel: Panel
var header: Panel
var footer: Panel
var select_group: Button
var chooser: Panel
var heading: Label
var status: Label
var info: Label
var select_slot: Button
var apply_slot: Button
var rotate_button: Button
var swatch_name: Label
var step_button: Button
var page_buttons := []
var levels := []
var samples := []
var numbers := []
var downs := []
var ups := []
var codes := []
var open := false
var launched := 0
var floor_k := 0
var group := 0
var selected := []
var slot := 0
var pointer := Vector2(-1,-1)
var pressed := false
var pan := Vector2.ZERO
var zoom := 32.7
var orbit := 0
var inclined := true
var snap := 5
var cursor: Node3D
var guide: Node3D
var grid: Node3D
var sides := []
var response := .0
var confirm := ""
var reason := ""
var check_again := 0.
var last_point := Vector2.INF
var pending_rev := -1
var timeout := .0
var repeated := false
var recall := -1
var visible_stamp := -1
var lock_item := -1
var select_version := -1

func btn(parent,s: String,x: int,y: int,w: int,h: int,call0: Callable,size:=14) -> Button:
	var b: Button = game.btn(parent,s,x,y,w,call0)
	b.size.y = h
	b.add_theme_font_size_override("font_size",size)
	b.clip_text = true
	b.size = Vector2(w,h)
	return b

func make():
	panel = game.panel(14,14,323,692)
	header = game.panel(349,14,916,72)
	footer = game.panel(349,656,916,50)
	game.label_at(panel,"우리 집 건축",18,12,23)
	game.label_at(panel,"SHARED    /    160",176,20,14,MOSS)
	for j in 4: levels.append(btn(panel,"지하" if j==0 else K.FLOORS[j],16+j*74,55,69,34,layer.bind(j-1),13))
	btn(panel,"◀",16,102,41,35,category.bind(-1))
	select_group = btn(panel,"",64,102,194,35,groups)
	btn(panel,"▶",265,102,41,35,category.bind(1))
	for j in 10: page_buttons.append(btn(panel,"",16+j%2*148,149+int(j/2)*39,142,34,pick.bind(j),13))
	game.label_at(panel,"치수    /    cm",18,353,14,MOSS)
	step_button = btn(panel,"",174,346,132,31,set_snap)
	for j in 3:
		var x := 16+j*99
		var tag = game.label_at(panel,LABELS[j],x+29,381,13)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.size = Vector2(34,20)
		downs.append(btn(panel,"−",x,407,25,30,resize.bind(K.W+j,-1)))
		var number = game.label_at(panel,"",x+26,411,14)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.size = Vector2(40,21)
		numbers.append(number)
		ups.append(btn(panel,"+",x+67,407,25,30,resize.bind(K.W+j,1)))
	btn(panel,"− 5°",16,447,69,33,rotate_by.bind(-1))
	rotate_button = btn(panel,"",92,447,139,33,rotate_by.bind(18))
	btn(panel,"+ 5°",238,447,68,33,rotate_by.bind(1))
	swatch_name = game.label_at(panel,"",17,491,14,MOSS)
	for j in K.COLORS.size():
		var b := btn(panel,"",16+27*j,520,23,25,tint.bind(j))
		b.tooltip_text = K.PAINTS[j]
		samples.append(b)
		for state in ["normal","hover","pressed"]:
			var style := StyleBoxFlat.new()
			style.set_corner_radius_all(8)
			style.bg_color = Color(K.COLORS[j] if j else "ded8cc")
			style.border_color = Color("e07d36" if state!="normal" else "3c3e3d")
			b.add_theme_stylebox_override(state,style)
	game.label_at(panel,"공유 설계도",18,561,14,MOSS)
	select_slot = btn(panel,"",115,553,191,35,slot_change)
	btn(panel,"여기에 저장",16,598,142,36,remember.bind("save"))
	apply_slot = btn(panel,"불러오기",164,598,142,36,remember.bind("load"))
	btn(panel,"되돌리기",16,646,142,33,undo)
	btn(panel,"나가기   Esc",164,646,142,33,close)
	heading = game.label_at(header,"",19,9,19)
	status = game.label_at(header,"",19,39,14,"705247")
	btn(header,"선택 해제",563,16,104,39,deselect)
	btn(header,"시점 전환",675,16,105,39,orbit_view)
	btn(header,"전체 보기",788,16,111,39,reset)
	info = game.label_at(footer,"",18,13,15)
	chooser = Panel.new()
	chooser.size = Vector2(312,196)
	chooser.position = Vector2(6,144)
	var style0 := StyleBoxFlat.new()
	style0.bg_color = Color("fff9eefa")
	style0.set_corner_radius_all(8)
	chooser.add_theme_stylebox_override("panel",style0)
	panel.add_child(chooser)
	for j in K.CHAPTERS.size():
		codes.append(btn(chooser,K.CHAPTERS[j],10+j%4*74,4+int(j/4)*48,70,42,group_to.bind(j),12))
	chooser.hide()

func begin(g):
	if open or not g.life.extended or g.job!=g.Job.HOME or g.seat[g.my] or g.home.seated[g.my]>=0 or g.life.studio.busy(g.my): return
	game = g
	if not is_instance_valid(panel): make()
	launched = g.my
	g.life.journal.close()
	g.cam.release_cursor()
	g.sprinting[g.my] = false
	g.motion[g.my] = Vector2.ZERO
	g.acting[g.my] = false
	g.mouse_hand = false
	g.key_hand = false
	g.dashboard.end()
	g.hud.hide()
	g.room_ui.hide()
	g.home.space.decorating = true
	g.home.space.see_inside(g.cam,g.players)
	open = true
	pressed = false
	confirm = ""
	pending_rev = -1
	deselect()
	floor_k = 0
	pointer = Vector2(-1,-1)
	for n in [panel,header,footer]:
		n.show()
		n.move_to_front()
	chooser.hide()
	g.life.studio.rebuild()
	g.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	reset()
	message("왼쪽에서 자재를 고르세요. 이미 놓은 부품은 우클릭으로 골라요.")

func close():
	if not open: return
	open = false
	for n in [panel,header,footer]: n.hide()
	for n in [cursor,guide,grid]: S.drop(n)
	sides.clear()
	selected = []
	game.cam.start_view()
	game.hud.visible = game.online
	game.room_ui.visible = game.online
	if is_instance_valid(game.home.space):
		game.home.space.decorating = false
		game.life.studio.hidden_level = 9
		if game.job==game.Job.HOME:
			game.home.space.sightline(game.players[game.my].position)
			game.life.studio.cutaway()

func reset():
	var land := L.land(game.home.layout.wings)
	pan = land.get_center()
	zoom = maxf(land.size.y*1.386,land.size.x*.868)
	orbit = 0
	inclined = true
	draw_grid()
	view()
	refresh()

func draw_grid():
	S.drop(grid)
	grid = game.group(game.home.space)
	var land := L.land(game.home.layout.wings)
	visible_stamp = int(game.home.layout.wings)
	for j in [0,1]:
		for q in int(land.size[j])+1:
			var x := land.position[j]+q
			var mid := land.get_center()
			mid[j] = x
			var border: bool = q==0 or q==land.size[j]
			var width := .051 if border else .014
			var sz := Vector3(width,.014,land.size.y) if j==0 else Vector3(land.size.x,.014,width)
			game.box(grid,Vector3(mid.x,.006,mid.y),sz,"ffda82" if border else "e8e7c9",.003)
	game.batch_props(grid)

func view():
	var cam: Camera3D = game.cam
	var y := K.floor_y(floor_k)
	grid.position.y = y+.153
	var yaw := orbit*PI*.5
	var goal := Vector3(pan.x,y,pan.y)+Vector3(-.231*zoom,0,-.021*zoom).rotated(Vector3.UP,yaw)
	cam.size = zoom
	cam.position = goal+Vector3(0,37.,20.3 if inclined else .153).rotated(Vector3.UP,yaw)
	cam.look_at(goal,Vector3.UP)
	cam.reset_physics_interpolation()
	check_again = 0.

func orbit_view():
	inclined = not inclined
	if inclined: orbit = (orbit+1)%4
	view()

func layer(v: int):
	floor_k = clampi(v,-1,2)
	if selected:
		selected[K.FLOOR] = floor_k
		if K.locks(selected[K.MODEL],floor_k): selected[K.TURN] = 18*int(selected[K.TURN]/18)
	redraw()
	view()
	refresh()

func category(inc: int):
	group_to(posmod(group+inc,K.CHAPTERS.size()))

func groups():
	chooser.visible = not chooser.visible
	if chooser.visible:
		for j in codes.size(): codes[j].disabled = j==group

func group_to(v: int):
	group = v
	chooser.hide()
	refresh()

func slot_change():
	slot = (slot+1)%3
	confirm = ""
	refresh()

func remember(op: String):
	var d: Dictionary = game.life.studio.plan()
	var token := "%s/%d/%d"%[op,d.v,slot]
	if op=="save" and d.rows.is_empty():
		message("먼저 자재를 한 개 이상 놓아 주세요.")
		return
	if not d.plans[slot].is_empty() and confirm!=token:
		confirm = token
		message("한 번 더 누르면 "+("지금 집에 이 설계도를 적용해요." if op=="load" else "이 칸의 도면을 덮어써요."))
		return
	confirm = ""
	deselect()
	game.life.studio.request(token)

func undo():
	deselect()
	game.life.studio.request("undo/%d"%game.life.studio.rev())

func set_snap():
	snap = {1:5,5:10,10:25,25:1}[snap]
	refresh()

func pick(j: int):
	selected = K.row(group*10+j,Vector2.ZERO,floor_k)
	select_version = game.life.studio.rev()
	redraw()
	refresh()

func deselect():
	selected = []
	lock_item = -1
	repeated = false
	confirm = ""
	S.drop(cursor)
	S.drop(guide)
	sides.clear()
	refresh()

func rotate_by(amount: int):
	if selected.is_empty(): return
	if K.locks(selected[K.MODEL],floor_k): amount = signi(amount)*18
	selected[K.TURN] = posmod(selected[K.TURN]+amount,72)
	refresh()

func resize(field: int,direction: int):
	if selected.is_empty(): return
	var lohi := K.variable(selected[K.MODEL],field)
	selected[field] = clampi(selected[field]+direction*snap,lohi.x,lohi.y)
	redraw()
	refresh()

func tint(j: int):
	if selected.is_empty(): return
	selected[K.TONE] = j
	redraw()
	refresh()

func message(s: String):
	status.text = s
	status.add_theme_color_override("font_color",Color("835034"))
	response = 3.3

func refresh():
	if not open: return
	var project: Dictionary = game.life.studio.plan()
	var any := not selected.is_empty()
	var k := int(selected[K.MODEL]) if any else -1
	var t := int(selected[K.TONE]) if any else -1
	heading.text = "%s   /   %s     ·     %d / %d"%[K.FLOORS[floor_k+1],(K.model(selected)+("   옮기기" if selected[K.ID] else "")) if any else "선택과 배치",project.rows.size(),K.MAX]
	info.text = "좌클릭 배치    ·    우클릭 선택    ·    R 회전    ·    Shift 연속    ·    Delete 철거    ·    휠 확대    ·    휠 드래그 이동    ·    Tab 층"
	for j in 4: levels[j].disabled = j==floor_k+1
	select_group.text = "%02d   %s   ▾"%[group+1,K.CHAPTERS[group]]
	for j in 10:
		page_buttons[j].text = K.KIT[group*10+j][0]
		page_buttons[j].disabled = k==group*10+j and not selected[K.ID]
	step_button.text = "간격    %d cm"%snap
	for j in 3:
		var dims := K.variable(k,K.W+j) if any else Vector2i.ZERO
		var value := int(selected[K.W+j]) if any else 0
		numbers[j].text = str(value) if any else "–"
		downs[j].disabled = value<=dims.x
		ups[j].disabled = value>=dims.y
	rotate_button.text = "%d°    +90°   R"%(selected[K.TURN]*5) if any else "회전    R"
	swatch_name.text = "표면 색상     /    "+(K.PAINTS[t] if any else "자재를 고르세요")
	for j in samples.size():
		for state in ["normal","hover","pressed"]:
			samples[j].get_theme_stylebox(state).set_border_width_all(3 if j==t else 1 if state=="hover" else 0)
		samples[j].text = "×" if not j else ""
	select_slot.text = "%d   %s   ·   %d개   ▶"%[slot+1,K.SLOTS[slot],project.plans[slot].size()]
	apply_slot.disabled = project.plans[slot].is_empty()
	check_again = .0
	if pending_rev>=0 and project.v>pending_rev:
		pending_rev = -1
		if not repeated and any: deselect()

func point(screen: Vector2) -> Vector2:
	var cam: Camera3D = game.cam
	var ray := cam.project_ray_normal(screen)
	var eye := cam.project_ray_origin(screen)
	if absf(ray.y)<.001: return Vector2.INF
	return K.axis(eye+ray*((K.floor_y(floor_k)-eye.y)/ray.y))

func redraw():
	S.drop(cursor)
	S.drop(guide)
	sides.clear()
	if selected.is_empty(): return
	var item: Dictionary = game.life.studio.add_model(selected,true)
	cursor = item.root
	cursor.hide()
	guide = game.group(game.home.space)
	var size := K.span(selected)
	for a in [-1.,1.]:
		sides.append(game.box(guide,Vector3(a*size.x*.5,.22,0),Vector3(.059,.035,size.z+.07),"38765d",.011))
		sides.append(game.box(guide,Vector3(0,.22,a*size.z*.5),Vector3(size.x+.07,.035,.059),"38765d",.011))
		game.box(guide,Vector3(a*.09,.224,size.z*.5+.17),Vector3(.065,.033,.296),"ffd145").rotation.y = -a*.647
	guide.hide()

func find_at(pos: Vector2) -> Array:
	var hit := []
	var score := -5.
	for r in game.life.studio.rows():
		if r[K.FLOOR]!=floor_k or not K.contact(r,pos,.117): continue
		var k: int = r[K.MODEL]
		var rank := (3. if K.wall(k) else .0 if K.deck(k) else 1. if k in K.MARKS or k in K.SKY else 2.)
		rank -= K.at(r).distance_to(pos)*.042
		if score<rank:
			score = rank
			hit = r
	return hit

func choose(pos: Vector2):
	var found := find_at(pos)
	if found.is_empty():
		deselect()
		if floor_k==0:
			for r in game.home.layout.rows:
				if not r[L.OUT]: continue
				var delta := (pos-L.point(r)).rotated(L.spin(r)).abs()
				var dims := L.extent(r[L.KIND])*.5
				if delta.x>dims.x+.098 or delta.y>dims.z+.098: continue
				lock_item = r[L.ID]
				recall = r[L.REV]
				message("기존 가구  ·  %s     Delete 키를 누르면 보관해요."%L.title(r[L.KIND]))
				return
		message("다시 놓을 자재를 고르세요.")
		return
	selected = found.duplicate()
	group = int(selected[K.MODEL]/10)
	select_version = game.life.studio.rev()
	redraw()
	refresh()

func erase():
	if not selected.is_empty() and selected[K.ID]>0:
		var token := "erase/%d/%d"%[select_version,selected[K.ID]]
		deselect()
		game.life.studio.request(token)
	elif selected.is_empty() and lock_item>0:
		if lock_item>game.home.layout.rows.size(): return
		var r: Array = game.home.layout.rows[lock_item-1].duplicate()
		if r[L.REV]!=recall or not r[L.OUT]:
			deselect()
			return
		r[L.OUT] = 0
		r[L.X] = 0
		r[L.Z] = 0
		game.request(game.home.WIRE+"set,"+",".join(r))
		deselect()

func locate(pos: Vector2,force0:=false):
	if selected.is_empty(): return
	var q := (pos*100.).snapped(Vector2.ONE*snap).round()
	selected[K.X] = roundi(q.x)
	selected[K.Z] = roundi(q.y)
	cursor.show()
	guide.show()
	cursor.transform = K.transform(selected)
	guide.transform = cursor.transform
	if not force0 and last_point==q and check_again>0.: return
	last_point = q
	check_again = .176
	var doc: Dictionary = game.life.studio.plan()
	reason = K.caution(selected,doc.rows,game.home.layout)
	if not reason and not K.supports_floor(selected,doc.rows): reason = "바닥부터 놓아 주세요."
	if not reason: reason = game.life.studio.safe(selected,false)
	for marker in sides: marker.material_override = game.paint("3fb384" if not reason else "ee5532")
	if response<=.0:
		status.add_theme_color_override("font_color",Color(RED if reason else MOSS))
		status.text = reason if reason else "%.2f m   /   %.2f m      ·     좌클릭으로 놓기"%[q.x*.01,q.y*.01]

func place(pos: Vector2,again:=false):
	if selected.is_empty():
		choose(pos)
		return
	locate(pos,true)
	if reason:
		message(reason)
		return
	if pending_rev>=0: return
	var data := selected.duplicate()
	if again and data[K.ID]: data[K.ID] = 0
	pending_rev = game.life.studio.rev()
	timeout = 3.
	repeated = again
	game.life.studio.request("put/%d/"%(select_version if data[K.ID] else pending_rev)+"/".join(data))

func update(dt: float):
	if not open: return
	var scene = game.life.studio
	if not game.online or game.job!=game.Job.HOME or launched!=game.my or game.seat[launched] or scene.busy(launched):
		close()
		return
	if visible_stamp!=game.home.layout.wings: reset()
	if response>.0:
		response -= dt
		if response<=.0:
			confirm = ""
			status.text = "좌클릭으로 놓거나 우클릭으로 기존 자재를 선택해요."
			check_again = 0.
	check_again -= dt
	timeout -= dt
	if pending_rev>=0 and timeout<=.0: pending_rev = -1
	if selected.is_empty(): return
	if not VIEW.has_point(pointer):
		cursor.hide()
		guide.hide()
		return
	locate(point(pointer))

func input(e: InputEvent):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_B,KEY_ESCAPE: close()
			KEY_R: rotate_by(-18 if e.shift_pressed else 18)
			KEY_TAB: layer(floor_k+1 if floor_k<2 else -1)
			KEY_DELETE,KEY_BACKSPACE: erase()
			KEY_Z:
				if e.ctrl_pressed: undo()
			KEY_BRACKETLEFT: category(-1)
			KEY_BRACKETRIGHT: category(1)
			KEY_Q: rotate_by(-1)
			KEY_E: rotate_by(1)
			KEY_SPACE: orbit_view()
		game.get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		if pressed:
			pan += point(pointer)-point(e.position)
			pan = pan.clamp(Vector2(-12,-16),Vector2(20,10))
			view()
		pointer = e.position
	elif e is InputEventMouseButton:
		pointer = e.position
		if not e.pressed:
			if e.button_index==MOUSE_BUTTON_MIDDLE: pressed = false
			return
		if not VIEW.has_point(pointer): return
		chooser.hide()
		var v := point(pointer)
		match e.button_index:
			MOUSE_BUTTON_LEFT: place(v,e.shift_pressed)
			MOUSE_BUTTON_RIGHT: choose(v)
			MOUSE_BUTTON_MIDDLE: pressed = true
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				zoom = clampf(zoom*(.84 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.84),5.,46.)
				view()
				pan += v-point(pointer)
				pan = pan.clamp(Vector2(-12,-16),Vector2(20,10))
				view()
		game.get_viewport().set_input_as_handled()
