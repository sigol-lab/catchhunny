extends Control
## Shared top-down centimetre plan. An edit names a revision, item and pose.
## No lock is held while considering a change. A late pointer release from
## either PC cannot pick up a different piece after a deletion or reorder.
var ui
var depot
var location := 0
var header: Label
var amount: Label
var legend: Label
var hint: Label
var canvas: Control
var span := Vector2.ZERO
var scale_cm := 1.
var center := Vector2.ZERO
var buttons := []
var catalog := []
var paints := []
var rows := []
var target := -1
var selection := -1
var shown := -1
var pin := 1
var turn := 0
var mouse := Vector2.ZERO
var stamp := -1
var message := ""
var tools := []
var base := 0
var flip := []
var backing: Control
const INK := "213c40"
const MINT := "397569"

func start(host,feature,id: int):
	ui = host
	depot = feature
	location = id
	name = "RoomPlan"
	ui.close_drawing()
	ui.add_child(self)
	ui.drawing = self
	size = Vector2(1280,720)
	mouse_filter = MOUSE_FILTER_STOP
	ui.block(Rect2(0,0,1280,720),"192932cf",0,self)
	ui.block(Rect2(106,42,1068,635),"fff9eb",29,self)
	header = ui.note(self,"",154,72,811,27,INK)
	ui.note(self,"배치할 물건",157,141,216,18,INK)
	command("수첩으로   Esc",968,68,161,44,done)
	backing = ui.block(Rect2(413,129,716,458),"ece2cb",18,self)
	canvas = Control.new()
	add_child(canvas)
	canvas.position = backing.position
	canvas.size = backing.size
	center = canvas.size*.5
	canvas.mouse_filter = MOUSE_FILTER_STOP
	canvas.draw.connect(paint)
	canvas.gui_input.connect(interact)
	canvas.mouse_exited.connect(func(): shown = -1; canvas.queue_redraw())
	for i in 7:
		buttons.append(command("",150,181+i*48,237,41,pick.bind(i)))
	flip.append(command("‹",150,525,53,39,tab.bind(-7)))
	flip.append(command("›",333,525,53,39,tab.bind(7)))
	amount = ui.note(self,"",206,534,126,16,INK)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend = ui.note(self,"",154,577,253,16,MINT)
	hint = ui.note(self,"",154,615,557,16,INK)
	tools.append(command("회전  R",732,603,108,43,rotate_plan))
	tools.append(command("",851,603,143,43,bolt))
	tools.append(command("치우기",1006,603,123,43,erase))
	refresh()

func tab(delta: int):
	base = clampi(base+delta,0,((catalog.size()-1)/7)*7)
	build_buttons()

func build_buttons():
	for i in 7:
		var k := i+base
		var b: Button = buttons[i]
		b.visible = k<catalog.size()
		if b.visible:
			b.text = catalog[k][0]
			ui.tint(b,MINT if selection==k else "e7eddc","ffffff" if selection==k else INK)
	for b in flip: b.visible = catalog.size()>7
	flip[0].disabled = base<=0
	flip[1].disabled = base+7>=catalog.size()
	amount.text = "%d / %d"%[1+base/7,ceili(catalog.size()/7.)] if catalog.size()>7 else "%d개 배치"%rows.size()
	tools[0].disabled = selection<0
	tools[1].visible = depot.allow_loose(location)
	tools[1].text = "바닥 고정   ●" if pin else "자유 이동   ○"
	tools[2].disabled = target<0
	legend.text = "10cm 간격  ·  모두 공유" if selection<0 else "%d × %d cm  ·  %d°"%[catalog[selection][1],catalog[selection][2],90*turn]
	hint.text = message if message else "가구나 도면을 눌러 선택  ·  우클릭으로 선택 해제" if selection==-1 else "놓을 위치를 클릭하세요  ·  빨간 곳은 비워 주세요"
	canvas.queue_redraw()

func command(txt: String,x: int,y: int,w: int,h: int,cb: Callable):
	var b: Button = ui.game.btn(self,txt,x,y,w,cb)
	b.size.y = h
	b.add_theme_font_size_override("font_size",16)
	ui.tint(b,"d9e9df",INK)
	return b

func refresh():
	var v: int = depot.rev()
	if stamp==v: return
	var data: Array = depot.plan_data(location)
	if data.is_empty():
		done()
		return
	header.text = data[0]
	catalog = data[1]
	span = data[2]
	scale_cm = minf((canvas.size.x-60.)/span.x,(canvas.size.y-52.)/span.y)
	rows = data[3].duplicate(true)
	message = "" if stamp<0 else "두 사람의 도면에 반영했어요"
	stamp = v
	reset_pick()

func done():
	ui.close_drawing()
	ui.refresh()

func shortcut(e: InputEventKey):
	if not e.pressed or e.echo: return
	match e.keycode:
		KEY_ESCAPE: done()
		KEY_R: rotate_plan()
		KEY_DELETE: erase()

func reset_pick():
	target = -1
	selection = -1
	shown = -1
	turn = 0
	pin = 1
	build_buttons()

func pick(k: int):
	reset_pick()
	message = ""
	selection = k+base
	build_buttons()

func rotate_plan():
	if selection<0: return
	turn = (turn+1)%4
	build_buttons()

func publish(row: Array):
	if not depot.legal_plan(location,target,row):
		message = "다른 물건과 겹치거나 방을 벗어났어요"
	else:
		message = "배치를 확인하고 있어요"
		depot.write_plan(location,stamp,target,row)
	build_buttons()

func bolt():
	pin = 1-pin
	if target>=0:
		var d: Array = rows[target].duplicate()
		d[4] = pin
		publish(d)
	else: build_buttons()

func erase():
	if target>=0: publish([])

func preview() -> Array:
	return [selection,roundi((mouse.x-center.x)/scale_cm/10.)*10,roundi((mouse.y-center.y)/scale_cm/10.)*10,turn,pin]

func room_box(row: Array) -> Rect2:
	var code: int = row[0]
	var extent := Vector2(catalog[code][1],catalog[code][2])*scale_cm
	if int(row[3])%2: extent = Vector2(extent.y,extent.x)
	return Rect2(center+Vector2(row[1],row[2])*scale_cm-extent*.5,extent)

func interact(e: InputEvent):
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		mouse = e.position
		shown = selection
		canvas.queue_redraw()
	if not e is InputEventMouseButton or not e.pressed: return
	message = ""
	if e.button_index==MOUSE_BUTTON_RIGHT:
		reset_pick()
	elif e.button_index==MOUSE_BUTTON_LEFT:
		if selection>=0:
			publish(preview())
			return
		for i in range(rows.size()-1,-1,-1):
			if not room_box(rows[i]).has_point(mouse): continue
			target = i
			selection = int(rows[i][0])
			base = (selection/7)*7
			turn = int(rows[i][3])
			pin = int(rows[i][4])
			build_buttons()
			return

func paint():
	var dims := span*scale_cm
	var panel := Rect2(center-dims*.5,dims)
	canvas.draw_rect(panel,Color("fff8e9"))
	var pitch := 10.*scale_cm
	if pitch<5.: pitch *= 5.
	for side in [Vector2.RIGHT,Vector2.DOWN]:
		var perp: Vector2 = side.orthogonal().abs()
		var count := floori(dims.dot(side)/pitch*.5)
		for k in range(-count,count+1):
			var a: Vector2 = center+side*k*pitch
			var v: Vector2 = perp*dims*.5
			canvas.draw_line(a-v,a+v,Color("ceb994" if k%5==0 else "eadfc8"),1.)
	canvas.draw_rect(panel,Color("9f7854"),false,3.)
	var cabin: bool = depot.has_method("plan_overlay")
	canvas.draw_string(ui.heading.get_theme_font("font"),panel.position+Vector2(0,-6),"뒤쪽" if cabin else "앞쪽",HORIZONTAL_ALIGNMENT_CENTER,dims.x,15,Color(INK))
	if cabin:
		depot.plan_overlay(self)
		canvas.draw_string(ui.heading.get_theme_font("font"),panel.end+Vector2(-dims.x,18.),"기관실",HORIZONTAL_ALIGNMENT_CENTER,dims.x,15,Color(INK))
	for i in rows.size(): paint_item(rows[i],i==target,false)
	if shown>=0 and selection>=0:
		paint_item(preview(),true,true)

func paint_item(row: Array,active: bool,ghost: bool):
	var rect := room_box(row)
	var ink := Color("237968") if active else Color("3b5953")
	if ghost and not depot.legal_plan(location,target,row): ink = Color("b03e2f")
	var shade := Color(catalog[row[0]][3])
	canvas.draw_rect(rect,Color(ink,.47) if ghost else Color(shade,.82))
	canvas.draw_rect(rect,ink,false,3. if active else 1.5)
	var toward := Vector2.DOWN.rotated(-float(row[3])*PI*.5)
	canvas.draw_circle(rect.get_center()+toward*rect.size*.39,clampf(scale_cm*4.,1.6,5.),ink)
	if rect.size.x>=38. and rect.size.y>=20.:
		var txt = catalog[row[0]][0]
		canvas.draw_string(ui.heading.get_theme_font("font"),rect.position+Vector2(0,rect.size.y*.5+5.),txt,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,14,Color("173831"))
	if row[4]==1 and depot.allow_loose(location): canvas.draw_circle(rect.position+Vector2.ONE*5.,3.,Color("ffe5a8"))
