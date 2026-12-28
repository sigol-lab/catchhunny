extends RefCounted
const L = preload("res://home/layout.gd")
const Art = preload("res://home/decor.gd")
const Space = preload("res://home/yard_space.gd")
const STEPS := [0.25,0.5,0.05]
var g
const BENEFITS := {
	29:"설치 효과   운전할 때 제동력 향상",
	30:"설치 효과   세차 분사력과 반동 증가",
	31:"설치 효과   운반 중 손을 더 오래 유지",
	32:"추억 앨범에서 고른 내 사진을 표시해요.",
	33:"설치 효과   방지턱 충격 완화",
	34:"설치 효과   물탱크 용량 50% 증가",
	41:"둘이 옆에 앉을 수 있어요.",42:"발치에 나란히 앉을 수 있어요.",43:"폭신한 1인용 자리예요.",
	44:"저녁에는 난롯불이 주변을 밝혀요.",45:"가구 아래에도 깔 수 있어요.",
	46:"저녁에는 은은한 달빛이 켜져요.",47:"저녁에는 물빛 조명이 켜져요.",
	48:"시선을 가려 방을 나눌 수 있어요.",57:"저녁에는 화면이 파랗게 빛나요.",
	60:"둘이 나란히 앉는 그네예요.",
	72:"게임 시간에 맞춰 시계가 돌아가요.",75:"지구본이 천천히 돌아가요.",
	79:"마을의 오늘 날짜가 표시돼요.",94:"유리 안에 눈송이가 떠다녀요.",
	95:"작은 회전목마가 빙글빙글 돌아가요.",100:"작은 촛불 한 쌍이 일렁여요.",
	105:"장작과 불씨가 저녁을 밝혀요.",106:"혼자 쉬어 가는 접이식 의자예요.",
	107:"작은 소품을 상판 위에 놓을 수 있어요.",108:"가구 밑에도 깔 수 있어요.",
	110:"꽃그늘 아래 둘이 나란히 앉아 보세요."}
var active := false
var inventory: Panel
var header: Panel
var tools: Panel
var buttons := []
var catalogue := preload("res://home/catalogue.gd").new()
var tabs := []
var swatches := []
var status: Label
var action: Label
var total: Label
var message: Label
var group_id := 0
var step := 0
var snap: Button
var store_button: Button
var rotate_button: Button
var selection := []
var repeat_after := []
var fine := Vector2.ZERO
var checked_rev := -1
var checked_cash := -1

static func blueprint(row: Array,revision: int) -> Array:
	return [0,row[L.KIND],0,0,row[L.ANGLE],row[L.DYE],1,revision]

var pending := 0
var flash_until := 0
var carried := {}
var preview: Node3D
var lines: Node3D
var edges := []
var center := Vector2.ZERO
var zoom := 26.0
var pointer := Vector2.ZERO
var available := false
var last_point := Vector2.INF
var grid_wings := -1
var survey: Panel
var extend_button: Button
var lots := []
var details: Label
var balance: Label
var order: Button
var estimate := 0
var quote_rev := -1
var highlight: Node3D

func small(parent: Control,text: String,x: int,y: int,w: int,h: int,fn: Callable,fonts := 15) -> Button:
	var control: Button = g.btn(parent,text,x,y,w,fn)
	control.add_theme_font_size_override("font_size",fonts)
	control.size = Vector2(w,h)
	return control

func color_button(b: Button,tint: String,ink: String) -> void:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(8)
	style.bg_color = Color(tint)
	b.add_theme_stylebox_override("normal",style)
	b.add_theme_color_override("font_color",Color(ink))

func setup(game) -> void:
	g = game
	inventory = g.panel(18,18,306,684)
	g.label_at(inventory,"우리 집 설계",20,18,24)
	total = g.label_at(inventory,"",20,59,17,"267465")
	small(inventory,"돌아가기",184,17,103,38,close)
	for i in L.GROUPS.size():
		var b := small(inventory,L.GROUPS[i],14+70*(i%4),85+36*(i/4),66,32,category.bind(i),14)
		tabs.append(b)
	for j in 11:
		var b := small(inventory,"",17,201+32*j,272,30,choose.bind(j))
		buttons.append(b)
	catalogue.setup(g,inventory,buttons)
	message = g.label_at(inventory,"",18,562,15,"9c4936")
	message.size = Vector2(274,48)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	small(inventory,"되돌리기",17,623,128,41,undo)
	store_button = small(inventory,"보관",155,623,133,41,store_item)
	header = g.panel(344,18,918,61)
	status = g.label_at(header,"",21,15,20)
	action = g.label_at(header,"",540,20,15,"79564b")
	extend_button = small(header,"집터 확장",368,10,144,41,show_lots)
	survey = g.panel(18,18,306,684)
	g.label_at(survey,"집터 확장",20,20,25)
	g.label_at(survey,"어디를 먼저 넓힐까요?",20,68,16,"267465")
	for i in [L.NORTH,L.EAST]:
		var b := small(survey,"",18,119+65*(i-1),270,54,select_lot.bind(i),16)
		lots.append(b)
	details = g.label_at(survey,"",21,272,18)
	balance = g.label_at(survey,"",21,418,17,"267465")
	g.label_at(survey,"구매한 땅은 되팔 수 없어요.\n가구와 장비는 그대로 유지돼요.",21,493,15,"85553f")
	order = small(survey,"",17,565,272,45,purchase,16)
	small(survey,"설계로 돌아가기  Esc",17,624,272,39,close_lots)
	tools = g.panel(344,629,918,73)
	g.label_at(tools,"마감",19,24,16)
	for j in L.PIGMENT.size():
		var b := small(tools,"",69+41*j,17,36,37,dye.bind(j),19)
		b.tooltip_text = L.TINTS[j]
		swatches.append(b)
	snap = small(tools,"",375,15,124,42,change_snap)
	rotate_button = small(tools,"회전  E",509,15,107,42,turn.bind(6))
	small(tools,"15°",625,15,72,42,turn.bind(1))
	small(tools,"선택 취소  Esc",706,15,194,42,clear_selection)
	hide_controls()
	g.home.replied.connect(replied)
	g.home.changed.connect(refresh)

func hide_controls():
	for c in [inventory,header,tools,survey]:
		c.hide()

func open():
	if active or g.job!=g.Job.HOME or not g.online:
		return
	if g.seat[g.my] or g.home.seated[g.my]>0:
		g.album.announce("먼저 자리에서 일어나 주세요")
		return
	active = true
	g.hud.hide()
	if g.solo: g.solo.refresh(g)
	for tag in g.tags: tag.hide()
	g.room_ui.hide()
	g.ledger.hide()
	g.board.hide()
	g.album.screen.hide()
	g.cam.release_cursor()
	g.home.space.decorating = true
	g.home.space.sightline(Vector3.ZERO)
	g.home.space.see_inside(g.cam,g.players)
	for c in [inventory,header,tools]:
		c.show()
	g.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	fit_lot(g.home.layout.wings)
	pointer = Vector2(807,360)
	build_grid()
	camera()
	selection = []
	repeat_after.clear()
	pending = 0
	message.text = "물건을 클릭하면 옮길 수 있어요."
	refresh()

func close():
	if not active:
		return
	close_lots()
	clear_selection()
	active = false
	g.home.space.decorating = false
	g.home.space.sightline(g.players[g.my].position)
	hide_controls()
	if lines:
		lines.queue_free()
		lines = null
	g.cam.start_view()
	g.hud.visible = g.online
	g.room_ui.visible = g.online

func build_grid():
	var shown := not lines or lines.visible
	if lines:
		lines.hide()
		lines.queue_free()
	lines = g.group(g.home.space)
	grid_wings = g.home.layout.wings
	lines.visible = shown
	var land := L.land(grid_wings)
	var mid := land.get_center()
	for x in range(int(land.position.x),int(land.end.x)+1):
		g.box(lines,Vector3(x,0.118,mid.y),Vector3(0.016 if x%2 else 0.031,0.005,land.size.y),"f0e0b6",0)
	for z in range(int(land.position.y),int(land.end.y)+1):
		g.box(lines,Vector3(mid.x,0.118,z),Vector3(land.size.x,0.005,0.016 if z%2 else 0.031),"f0e0b6",0)
	for corner in [land.position,land.end]:
		g.box(lines,Vector3(corner.x,0.128,mid.y),Vector3(0.075,0.014,land.size.y),"fff0af",0)
		g.box(lines,Vector3(mid.x,0.128,corner.y),Vector3(land.size.x,0.014,0.075),"fff0af",0)
	g.batch_props(lines)

func fit_lot(wings: int):
	var land := L.land(wings)
	zoom = maxf(land.size.x*0.87,land.size.y*1.3)
	center = land.get_center()
	camera()

func show_lots():
	if pending or not selection.is_empty() or g.home.layout.wings==3:
		return
	survey.show()
	inventory.hide()
	tools.hide()
	extend_button.hide()
	g.home.space.fence.hide()
	select_lot(L.EAST if g.home.layout.wings & L.NORTH else L.NORTH)

func close_lots():
	if not survey.visible:
		return
	survey.hide()
	if highlight:
		highlight.hide()
		highlight.queue_free()
		highlight = null
	g.home.space.fence.show()
	estimate = 0
	tools.show()
	inventory.show()
	fit_lot(g.home.layout.wings)
	refresh()

func select_lot(wing: int):
	var current: int = g.home.layout.wings
	if not survey.visible or current & wing or pending:
		return
	estimate = wing
	quote_rev = g.home.layout.rev
	var next := current|wing
	var before := L.land(current)
	var after := L.land(next)
	var delta := after.size-before.size
	var extra := Rect2(after.position,Vector2(after.size.x,delta.y))
	if wing==L.EAST:
		extra = Rect2(Vector2(before.end.x,before.position.y),Vector2(delta.x,after.size.y))
	if highlight:
		highlight.hide()
		highlight.queue_free()
	highlight = g.group(g.home.space)
	for z in range(int(extra.position.y),int(extra.end.y),2):
		for x in range(int(extra.position.x),int(extra.end.x),2):
			g.box(highlight,Vector3(x+1,0.079,z+1),Vector3(1.94,0.02,1.94),"62c0ad",0)
	for pos in [extra.position,extra.end]:
		g.box(highlight,Vector3(pos.x,0.117,extra.get_center().y),Vector3(0.12,0.03,extra.size.y),"fff0af",0)
		g.box(highlight,Vector3(extra.get_center().x,0.117,pos.y),Vector3(extra.size.x,0.03,0.12),"fff0af",0)
	g.batch_props(highlight)
	fit_lot(next)
	status.text = "%s   ·   +%d m²"%[L.EXTENSIONS[wing],extra.get_area()]
	action.text = "민트색 땅이 새로 생겨요"
	for i in [L.NORTH,L.EAST]:
		var b: Button = lots[i-1]
		b.disabled = (current & i)!=0
		b.text = L.EXTENSIONS[i]+("     보유" if b.disabled else "     %d 코인"%L.COST[i])
		color_button(b,"226b64" if i==wing else "f1e4cf","fffaf1" if i==wing else "795649")
	details.text = "설계 공간   %d × %d m\n\n면적     %d → %d m²\n보유     %d → %d개"%[after.size.x,after.size.y,before.get_area(),after.get_area(),L.capacity(current),L.capacity(next)]
	show_balance()

func show_balance():
	var cash_now: int = g.book.data.cash
	var cost: int = L.COST[estimate]
	balance.text = "공동 잔액    %d 코인\n"%cash_now
	balance.text += "결제 후        %d 코인"%(cash_now-cost) if cash_now>=cost else "%d 코인이 더 필요해요"%(cost-cash_now)
	order.text = "공동 지갑에서 %d 코인 결제"%cost
	order.disabled = cash_now<cost or pending!=0

func purchase():
	if survey.visible and estimate>0 and not order.disabled and not pending:
		submit("expand,%d,%d"%[estimate,quote_rev])

func camera():
	var focus := Vector3(center.x-zoom*0.218,0,center.y)
	g.cam.size = zoom
	g.cam.position = focus+Vector3(0,30,12)
	g.cam.look_at(focus)

func refresh():
	if not active:
		return
	var wings: int = g.home.layout.wings
	if grid_wings!=wings:
		build_grid()
		fit_lot(wings)
	if survey.visible:
		if quote_rev!=g.home.layout.rev:
			close_lots()
		else:
			show_balance()
		return
	extend_button.visible = selection.is_empty() and wings!=3
	total.text = "공용 %s 코인    ·    %d / %d"%[g.book.data.cash,g.home.layout.rows.size(),L.capacity(wings)]
	for i in tabs.size():
		color_button(tabs[i],"226b64" if i==group_id else "f1e4cf","fffaf1" if i==group_id else "795649")
	for j in 11:
		var b: Button = buttons[j]
		b.visible = j<L.KINDS[group_id].size()
		if not b.visible:
			continue
		var k: int = L.KINDS[group_id][j]
		var in_stock := L.stock(g.home.layout,k)
		var fee := "보관 %d"%in_stock if in_stock else "%d 코인"%L.price(k)
		var on: bool = not selection.is_empty() and selection[L.KIND]==k
		catalogue.bind_item(b,j,k,fee,on,in_stock>0)
		color_button(b,"bf5030" if on else ("eee4d4" if j%2 else "f5eddf"),"fffaf2" if on else "4a3639")
	for j in swatches.size():
		var b: Button = swatches[j]
		color_button(b,L.PIGMENT[j],"382c35" if j in [0,3,6] else "ffffff")
		b.text = "✓" if not selection.is_empty() and selection[L.DYE]==j else ("↺" if j==0 else "")
	snap.text = ("간격  %.2fm"%STEPS[step])
	rotate_button.text = "회전  "+g.binds.label("use")
	store_button.disabled = selection.is_empty() or selection[L.ID]==0
	last_point = Vector2.INF
	if not selection.is_empty() and selection[L.ID] and not pending:
		var uid: int = selection[L.ID]
		if uid>g.home.layout.rows.size() or g.home.layout.rows[uid-1][L.REV]!=selection[L.REV]:
			clear_selection()
			message.text = "상대가 먼저 옮겼어요."
			return
		if carried!=L.contents(g.home.layout,selection):
			make_model()
	if not carried.is_empty():
		message.text = "상판 위 소품 %d개도 함께 옮겨요."%carried.size()
	elif not selection.is_empty() and BENEFITS.has(selection[L.KIND]):
		message.text = BENEFITS[selection[L.KIND]]
		flash_until = 0
	elif not selection.is_empty() and L.small(selection[L.KIND]):
		message.text = "책상이나 식탁 위에도 놓을 수 있어요."
	elif flash_until==0:
		message.text = "물건을 클릭하면 옮길 수 있어요."
	if selection.is_empty():
		status.text = "집 · 작업장 · 차고    %d m²"%L.land(wings).get_area()
		action.text = g.binds.describe("WASD  이동     휠  확대     V  눈금     C  가운데")

func category(i: int):
	catalogue.dismiss()
	group_id = i
	refresh()

func choose(j: int):
	if pending or j>=L.KINDS[group_id].size():
		return
	catalogue.dismiss()
	select([0,L.KINDS[group_id][j],0,0,0,0,1,g.home.layout.rev])

func select(row: Array):
	clear_selection()
	selection = row.duplicate()
	var uid: int = selection[L.ID]
	if uid and g.home.space.pieces.has(uid):
		g.home.space.pieces[uid].hide()
	make_model()
	refresh()

func restore_contents():
	for uid in carried:
		if g.home.space and g.home.space.pieces.has(uid):
			g.home.space.pieces[uid].show()
	carried.clear()

func clear_selection():
	fine = Vector2.ZERO
	restore_contents()
	if preview:
		preview.queue_free()
		preview = null
	edges.clear()
	if not selection.is_empty() and g.home.space and g.home.space.pieces.has(selection[L.ID]):
		g.home.space.pieces[selection[L.ID]].show()
	selection = []
	available = false
	refresh()

func make_model():
	if preview:
		preview.queue_free()
	edges.clear()
	preview = g.group(g.home.space)
	var k: int = selection[L.KIND]
	Art.decorate(g,preview,k,selection[L.DYE])
	g.batch_props(preview)
	restore_contents()
	carried = L.contents(g.home.layout,selection)
	for uid in carried:
		var t: Array = g.home.layout.rows[selection[L.ID]-1]
		var r: Array = carried[uid]
		var pos := (L.point(r)-L.point(t)).rotated(L.spin(t))
		var child: Node3D = g.group(preview,Vector3(pos.x,L.table_height(t,r)+.002,pos.y))
		child.rotation.y = L.spin(r)-L.spin(t)
		Art.decorate(g,child,r[L.KIND],r[L.DYE])
		g.batch_props(child)
		if g.home.space.pieces.has(uid):
			g.home.space.pieces[uid].hide()
	var size := L.extent(k)
	for side in [-1,1]:
		edges.append(g.box(preview,Vector3(side*(size.x/2+0.049),0.094,0),Vector3(0.071,0.039,size.z+0.18),"51be79",0))
		edges.append(g.box(preview,Vector3(0,0.094,side*(size.z/2+0.049)),Vector3(size.x+0.18,0.039,0.071),"51be79",0))
	preview.rotation.y = L.spin(selection)
	preview.visible = false
	last_point = Vector2.INF

func dye(index: int) -> void:
	if selection.is_empty() or pending:
		return
	selection[L.DYE] = index
	make_model()
	refresh()

func turn(amount: int):
	if not pending and not selection.is_empty():
		selection[L.ANGLE] = posmod(selection[L.ANGLE]+amount,24)
		preview.rotation.y = L.spin(selection)
		last_point = Vector2.INF

func change_snap():
	step = (step+1)%STEPS.size()
	refresh()

func focused() -> bool:
	return pointer.x>327 and pointer.y>83 and pointer.y<625

func floor_point(y := .083) -> Vector2:
	var start: Vector3 = g.cam.project_ray_origin(pointer)
	var dir: Vector3 = g.cam.project_ray_normal(pointer)
	var pos := start+dir*((y-start.y)/dir.y)
	return Vector2(pos.x,pos.z)

func pick():
	var origin: Vector3 = g.cam.project_ray_origin(pointer)
	var dir: Vector3 = g.cam.project_ray_normal(pointer)
	var query := PhysicsRayQueryParameters3D.create(origin,origin+dir*120,1)
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_meta("piece"):
		var id: int = hit.collider.get_meta("piece")
		select(g.home.space.rows[id])
		return
	var point := floor_point()
	var best := -1
	var row := []
	for r in g.home.layout.rows:
		if not r[L.OUT]:
			continue
		var off := (point-L.point(r)).rotated(L.spin(r))
		var size := L.extent(r[L.KIND])
		var rank := L.layer(r[L.KIND])
		if absf(off.x)<=size.x/2 and absf(off.y)<=size.z/2 and rank>best:
			row = r
			best = rank
	if row:
		select(row)

func placement_point(k: int) -> Vector2:
	if L.small(k):
		# Project the cursor onto the actual tabletop instead of the floor
		# behind it. Give fine control even when the yard grid is coarse.
		var best_height := -1.0
		var where := Vector2.ZERO
		for t in g.home.layout.rows:
			if not t[L.OUT] or t[L.KIND] not in L.TOPS:
				continue
			var h := L.table_height(t)
			if h<=best_height:
				continue
			var p := floor_point(.085+h)
			if not L.on_surface(t,p):
				continue
			best_height = h
			var off := (p-L.point(t)).rotated(L.spin(t))
			if off.length()<.085:
				off = Vector2.ZERO
			where = L.point(t)+off.snapped(Vector2.ONE*.05).rotated(-L.spin(t))
		if best_height>0.0:
			return where
	return floor_point().snapped(Vector2.ONE*STEPS[step])

func ghost():
	if not preview or selection.is_empty():
		return
	var k: int = selection[L.KIND]
	preview.visible = focused()
	var now := placement_point(k) if focused() else Vector2.ZERO
	now += fine
	if now==last_point and checked_rev==g.home.layout.rev and checked_cash==g.book.data.cash:
		return
	checked_rev = g.home.layout.rev
	checked_cash = g.book.data.cash
	last_point = now
	selection[L.X] = roundi(now.x*100)
	selection[L.Z] = roundi(now.y*100)
	preview.position = Space.world_position(selection,g.home.layout)
	var problem := L.valid_position(g.home.layout,selection,g.home.space.obstacles())
	var cost := 0
	var note := "이동"
	if selection[L.ID]==0:
		selection[L.REV] = g.home.layout.rev
		var stock := L.stock(g.home.layout,k)
		cost = 0 if stock else L.price(k)
		note = "보관함에서 꺼내기" if stock else "새로 구매  %d 코인"%cost
		if cost>g.book.data.cash:
			problem = "공동 잔액 부족"
	if preview.position.y>.2:
		note += "  ·  상판"
	available = problem.is_empty()
	for edge in edges:
		edge.material_override = g.paint("34b56b" if available else "ff4436")
	status.text = "%s     ·     %s     ·     %d°"%[L.title(k),note,selection[L.ANGLE]*15]
	action.text = "클릭 배치 · Shift 연속 · Ctrl+D 복제 · 방향키 5cm" if available or not focused() else problem

func submit(command: String):
	if pending:
		return
	pending = Time.get_ticks_msec()+4500
	g.request(g.home.WIRE+command)

func place(again := false):
	if pending:
		return
	if selection.is_empty():
		pick()
		return
	ghost()
	if available:
		repeat_after = blueprint(selection,g.home.layout.rev) if again else []
		submit("set,"+",".join(selection))

func store_item():
	if selection.is_empty() or not selection[L.ID]:
		return
	var row := selection.duplicate()
	row[L.OUT] = 0
	row[L.X] = 0
	row[L.Z] = 0
	submit("set,"+",".join(row))

func undo():
	if not pending:
		clear_selection()
		submit("undo")

func replied(text: String,success: bool):
	var queued := repeat_after
	repeat_after = []
	pending = 0
	if not active:
		return
	close_lots()
	if success or text=="상대가 먼저 옮겼어요":
		clear_selection()
	if success and not queued.is_empty():
		queued[L.REV] = g.home.layout.rev
		select(queued)
	message.text = text
	flash_until = Time.get_ticks_msec()+3200
	g.sound.cue("order" if success else "bonk",-21.0)
	refresh()

func update(dt: float):
	if not active:
		return
	if pending and Time.get_ticks_msec()>pending:
		replied("연결 상태를 확인하세요",false)
	if survey.visible:
		return
	if flash_until and Time.get_ticks_msec()>flash_until:
		flash_until = 0
		message.text = "새 물건은 확정할 때 결제돼요."
	var direction: Vector2 = g.binds.stick()
	if direction.length_squared()>0:
		var land := L.land(grid_wings)
		center = (center+direction.normalized()*dt*zoom*0.62).clamp(land.position,land.end)
		camera()
	ghost()

func input(event: InputEvent):
	if survey.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_ESCAPE:
				close_lots()
			elif g.binds.action(event)=="build":
				close()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if not pending and not selection.is_empty():
			if event.ctrl_pressed and event.keycode==KEY_D:
				select(blueprint(selection,g.home.layout.rev))
				g.get_viewport().set_input_as_handled()
				return
			var steps := {KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}
			if steps.has(event.keycode):
				fine += steps[event.keycode]*.05
				g.get_viewport().set_input_as_handled()
				return
		match g.binds.edit_action(event):
			"build": close()
			"close":
				if selection.is_empty():
					close()
				else:
					clear_selection()
			"use": turn(1 if event.shift_pressed else 6)
			"strap": turn(-1 if event.shift_pressed else -6)
			"store": store_item()
			"view": lines.visible = not lines.visible
			"center": fit_lot(grid_wings)
			"undo": undo()
			_: return
		g.get_viewport().set_input_as_handled()
	if event is InputEventMouse:
		pointer = event.position
	if event is InputEventMouseButton and event.pressed and focused():
		if event.button_index==MOUSE_BUTTON_LEFT:
			place(event.shift_pressed)
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			turn(1 if event.shift_pressed else 6)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			var before := floor_point()
			var land := L.land(grid_wings)
			zoom = clampf(zoom*(1.13 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else 0.884),6.5,land.size.y*1.55)
			camera()
			center = (center+before-floor_point()).clamp(land.position,land.end)
			camera()
		g.get_viewport().set_input_as_handled()
