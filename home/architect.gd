extends RefCounted
## Orthographic editor shares the actual house and collision geometry.
const B = preload("res://home/blueprint.gd")
var game
var panel: Panel
var header: Panel
var status: Label
var heading: Label
var buttons := []
var tones := []
var layers := []
var open := false
var floor_k := 0
var kind := 0
var turn := 0
var tone := 0
var launched := 0
var pointer := Vector2(-1,-1)
var cursor: Node3D
var grid: Node3D
var response := 0.
var orbit := 0
var repeated := 0.

func button(on,text: String,x: int,y: int,w: int,action: Callable,h:=37) -> Button:
	var b: Button = game.btn(on,text,x,y,w,action)
	b.size.y = h
	b.add_theme_font_size_override("font_size",15)
	return b

func make():
	panel = game.panel(16,17,284,686)
	header = game.panel(315,17,945,69)
	game.label_at(panel,"별채 설계도",20,14,24)
	game.label_at(panel,"층을 고르고 빈 칸을 눌러 보세요.",21,52,14)
	for j in 3: layers.append(button(panel,B.NAMES[j],18+83*j,85,78,layer.bind(j-1),38))
	for i in B.TITLES.size():
		buttons.append(button(panel,B.TITLES[i],17+127*(i%2),139+41*(i/2),122,select.bind(i),36))
	game.label_at(panel,"마감 색상",19,517,16)
	for j in 8:
		var b := button(panel,"",18+31*j,550,28,dye.bind(j),28)
		b.tooltip_text = B.PALETTE[j]
		tones.append(b)
		var swatch := StyleBoxFlat.new()
		swatch.bg_color = Color(B.COLORS[j])
		swatch.set_corner_radius_all(12)
		b.add_theme_stylebox_override("normal",swatch)
	button(panel,"되돌리기",16,595,116,undo)
	button(panel,"나가기  Esc",139,595,126,close)
	game.label_at(panel,"R  회전   ·   우클릭  지우기",19,647,14)
	heading = game.label_at(header,"",18,8,19)
	status = game.label_at(header,"",18,38,15,"785349")
	button(header,"방향  R",682,14,105,rotate_piece)
	button(header,"시점 전환",798,14,127,rotate_view)

func begin(g):
	if g.job!=g.Job.HOME or g.seat[g.my] or g.home.seated[g.my]>=0: return
	game = g
	if not is_instance_valid(panel): make()
	launched = g.my
	game.life.journal.close()
	game.cam.release_cursor()
	game.sprinting[launched] = false
	game.motion[launched] = Vector2.ZERO
	game.acting[launched] = false
	game.mouse_hand = false
	game.key_hand = false
	game.dashboard.end()
	game.hud.hide()
	game.room_ui.hide()
	open = true
	panel.show()
	header.show()
	panel.move_to_front()
	header.move_to_front()
	floor_k = 0
	orbit = 0
	grid = game.group(game.home.space)
	cursor = game.group(game.home.space)
	for j in 9:
		game.box(grid,Vector3(j*2-8,.032,0),Vector3(.022,.024,16.04),"fff2d3",.003)
		game.box(grid,Vector3(0,.031,j*2-8),Vector3(16.04,.024,.022),"fff2d3",.003)
	for side in [-1,1]:
		game.box(cursor,Vector3(side*.948,.066,0),Vector3(.068,.047,1.95),"ed7342")
		game.box(cursor,Vector3(0,.065,side*.948),Vector3(1.949,.047,.068),"ed7342")
		game.box(cursor,Vector3(side*.19,.098,-.47),Vector3(.078,.064,.521),"ffd33d").rotation.y = side*.83
	game.box(cursor,Vector3(0,.09,-.931),Vector3(1.905,.082,.091),"ffdd56")
	cursor.hide()
	game.batch_props(grid)
	game.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	layer(0)
	message("창문·벽은 노란 선 쪽에 세워요. 계단은 화살표를 향해 올라가요.")

func close():
	if not open: return
	open = false
	for box in [panel,header]: box.hide()
	for n in [grid,cursor]:
		if is_instance_valid(n): n.queue_free()
	game.cam.start_view()
	game.hud.visible = game.online
	game.room_ui.visible = game.online

func layer(index: int):
	floor_k = clampi(index,-1,1)
	grid.position = B.CENTER+Vector3.UP*floor_k*B.STORY
	var center := grid.position+Vector3(-4.311,.14,-1.31)
	var eye := center+Vector3(0,27,1.4 if orbit==0 else 13.)
	var cam: Camera3D = game.cam
	cam.size = 20.62 if orbit==0 else 19.97
	cam.global_position = eye
	cam.look_at(center,Vector3.UP)
	cam.reset_physics_interpolation()
	refresh()

func select(i: int):
	kind = i
	refresh()

func rotate_piece():
	turn = (turn+1)%4
	refresh()

func rotate_view():
	orbit = 1-orbit
	layer(floor_k)

func dye(i: int):
	tone = i
	refresh()

func refresh():
	if not open: return
	for j in 3: layers[j].disabled = j==floor_k+1
	for j in buttons.size(): buttons[j].disabled = j==kind
	for j in tones.size(): tones[j].text = "•" if j==tone else ""
	heading.text = "%s   ·   %s   ·   %s   ·   %s    %d / %d"%[B.NAMES[floor_k+1],B.TITLES[kind],B.PALETTE[tone],["북","서","남","동"][turn],game.life.annex.rows().size(),B.LIMIT]

func undo():
	game.life.ask("annex/undo/%d"%game.life.annex.rev())

func message(value: String):
	if not open: return
	status.text = value
	response = 3.5

func point(where: Vector2) -> Vector2i:
	if where.x<307 or where.y<88: return Vector2i(-1,-1)
	var cam: Camera3D = game.cam
	var from := cam.project_ray_origin(where)
	var rayon := cam.project_ray_normal(where)
	if absf(rayon.y)<.0001: return Vector2i(-1,-1)
	var pt := from+rayon*((floor_k*B.STORY-from.y)/rayon.y)
	return B.at(pt)

func update(dt: float):
	if not open: return
	if not game.online or game.job!=game.Job.HOME or launched!=game.my:
		close()
		return
	response -= dt
	var grid_at := point(pointer)
	cursor.visible = B.cell(grid_at.x,grid_at.y)
	if cursor.visible:
		cursor.position = B.pos(grid_at.x,grid_at.y,floor_k)
		cursor.rotation.y = turn*PI*.5
	if response<=0.:
		status.text = ("가로 %d  ·  세로 %d    "%[grid_at.x+1,grid_at.y+1] if cursor.visible else "")+"좌클릭 배치    우클릭 지우기    Tab 층 전환"

func place(where: Vector2,erase: bool):
	var spot := point(where)
	if not B.cell(spot.x,spot.y): return
	var command: String = "erase" if erase or kind==B.DELETE else "put"
	game.life.ask("annex/%s/%d/%d/%d/%d/%d/%d/%d"%[command,game.life.annex.rev(),floor_k,spot.x,spot.y,kind,turn,tone])

func input(e: InputEvent):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_R: rotate_piece()
			KEY_TAB: layer(-1 if floor_k==1 else floor_k+1)
			KEY_ESCAPE,KEY_B: close()
			KEY_Z:
				if e.ctrl_pressed: undo()
		game.get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion: pointer = e.position
	elif e is InputEventMouseButton and e.pressed and e.position.x>=307 and e.position.y>=88:
		pointer = e.position
		match e.button_index:
			MOUSE_BUTTON_LEFT: place(pointer,false)
			MOUSE_BUTTON_RIGHT: place(pointer,true)
			MOUSE_BUTTON_WHEEL_DOWN: layer(floor_k-1)
			MOUSE_BUTTON_WHEEL_UP: layer(floor_k+1)
		game.get_viewport().set_input_as_handled()
