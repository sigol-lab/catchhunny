extends "res://home/architect.gd"
## Uses the same R, right-click, Tab, Ctrl-Z and Esc as the annex.
const Plan = preload("res://home/beach_plan.gd")
const GROUP := ["실내","마당","외관"]
var paint: Button
var help: Label
var preview: Node3D
var ghost := ""
var floor_menu := 0

func make():
	panel = game.panel(16,17,284,686)
	header = game.panel(315,17,945,69)
	game.label_at(panel,"달조개 별장",20,14,24)
	help = game.label_at(panel,"",21,52,14)
	for j in 3: layers.append(button(panel,GROUP[j],18+83*j,85,78,category.bind(j),38))
	for i in 18:
		buttons.append(button(panel,"",17+127*(i%2),139+41*(i/2),122,select.bind(i),36))
		buttons[-1].add_theme_font_size_override("font_size",14)
	game.label_at(panel,"마감 색상",19,517,16)
	for j in 7:
		var b := button(panel,"",18+35*j,550,31,dye.bind(j),28)
		b.tooltip_text = Plan.TINTS[j]
		tones.append(b)
		var swatch := StyleBoxFlat.new()
		swatch.bg_color = Color(Plan.COLORS[j])
		swatch.set_corner_radius_all(11)
		b.add_theme_stylebox_override("normal",swatch)
	paint = button(panel,"선택한 색으로 칠하기",17,302,249,finish_paint,42)
	button(panel,"되돌리기",16,595,116,undo)
	button(panel,"나가기  Esc",139,595,126,close)
	game.label_at(panel,"R  회전   ·   우클릭  지우기",19,647,14)
	heading = game.label_at(header,"",18,8,19)
	status = game.label_at(header,"",18,38,15,"785349")
	button(header,"방향  R",682,14,105,rotate_piece)
	button(header,"시점 전환",798,14,127,rotate_view)

func begin(g):
	if not g.life.voyage.can_build(g.my) or not g.life.voyage.built(): return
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
	orbit = 0
	kind = 0
	pointer = Vector2(-1,-1)
	ghost = ""
	var house: Node3D = game.life.voyage.house.root
	grid = game.group(house)
	cursor = game.group(house)
	for j in 7:
		game.box(grid,Vector3(j*3-9,.059,0),Vector3(.031,.024,18.043),"fff2d3",.003)
		game.box(grid,Vector3(0,.059,j*3-9),Vector3(18.043,.024,.031),"fff2d3",.003)
	for side in [-1,1]:
		game.box(cursor,Vector3(side*1.448,.117,0),Vector3(.067,.065,2.91),"ed7342")
		game.box(cursor,Vector3(0,.117,side*1.448),Vector3(2.909,.071,.092),"ed7342")
		game.box(cursor,Vector3(side*.19,.161,-.724),Vector3(.082,.071,.544),"ffd33d").rotation.y = side*.83
	game.box(cursor,Vector3(0,.162,-1.426),Vector3(2.889,.082,.105),"ffdd56")
	cursor.hide()
	game.batch_props(grid)
	game.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	category(0)
	message("빈 칸에 배치해요. 이미 둔 가구는 지운 뒤 새로 놓을 수 있어요.")

func category(index: int):
	floor_menu = clampi(index,0,2)
	kind = 0
	layer(floor_menu-1)

func layer(index: int):
	if floor_menu!=index+1:
		floor_menu = clampi(index+1,0,2)
		kind = 0
	floor_k = floor_menu-1
	var looking := floor_menu==2
	grid.visible = not looking
	game.life.voyage.house.cutaway(Vector2.INF if not looking else Plan.I.COTTAGE,true)
	if looking:
		game.life.voyage.house.cutaway(Plan.I.COTTAGE+Vector2.DOWN*28.,false)
		cursor.hide()
	camera()
	refresh()

func camera():
	var base: Vector3 = game.life.voyage.house.root.global_position
	var center := base+Vector3(-4.788,.14,-1.203)
	var eye := center+Vector3(0,28,1.73 if orbit==0 else 14.)
	var cam: Camera3D = game.cam
	if floor_menu==2:
		center = base+Vector3(-4.81,2.,.773)
		eye = center+Vector3(-8.5 if orbit==0 else 8.5,13.,29.)
		cam.size = 20.97
	else:
		cam.size = 21.73 if orbit==0 else 21.
	cam.global_position = eye
	cam.look_at(center,Vector3.UP)
	cam.reset_physics_interpolation()

func refresh():
	if not open: return
	for j in 3: layers[j].disabled = j==floor_menu
	var painting := floor_menu==2
	paint.visible = painting
	help.text = "부위와 색을 고르고 칠해 보세요." if painting else "실내와 마당 모두 자유롭게 배치해요."
	for j in buttons.size():
		var b: Button = buttons[j]
		b.visible = not painting or j<Plan.BANDS.size()
		if not b.visible: continue
		b.text = Plan.BANDS[j] if painting else Plan.L.title(Plan.PIECES[floor_menu*18+j])
		b.tooltip_text = b.text
		b.disabled = j==kind
	for j in tones.size(): tones[j].text = "•" if j==tone else ""
	var tint: String = "기본" if tone==0 and not painting else Plan.TINTS[tone]
	tones[0].tooltip_text = Plan.TINTS[0] if painting else "기본"
	heading.text = "%s   ·   %s   ·   %s    %d / 36"%[buttons[kind].text,tint,"칠하기" if painting else ["북","서","남","동"][turn],game.life.voyage.info().r.size()]

func undo():
	game.life.ask("isle/undo/%d"%game.life.voyage.info().v)

func finish_paint():
	if floor_menu!=2: return
	game.life.ask("isle/paint/%d/%d/%d"%[game.life.voyage.info().v,kind,tone])

func point(where: Vector2) -> Vector2i:
	if where.x<307 or where.y<88 or floor_menu==2: return Vector2i(-1,-1)
	var cam: Camera3D = game.cam
	var from := cam.project_ray_origin(where)
	var ray := cam.project_ray_normal(where)
	if absf(ray.y)<.0001: return Vector2i(-1,-1)
	var base: Vector3 = game.life.voyage.house.root.global_position
	var at := Plan.cell(from+ray*((base.y-from.y)/ray.y)-base)
	return Vector2i(at%6,at/6) if at>=0 else Vector2i(-1,-1)

func update(dt: float):
	if not open: return
	if not game.online or launched!=game.my or not game.life.voyage.can_build(launched) or not is_instance_valid(grid):
		close()
		return
	response -= dt
	var grid_at := point(pointer)
	cursor.visible = grid_at.x>=0
	if cursor.visible:
		var cell := grid_at.y*6+grid_at.x
		cursor.position = Plan.pos(cell)
		cursor.rotation.y = turn*PI*.5
		var occupied := Plan.index_of(game.life.voyage.info().r,cell)>=0
		var selection := "%d/%d/%d"%[kind,floor_menu,tone]
		if not occupied and ghost!=selection:
			if is_instance_valid(preview):
				preview.hide()
				preview.queue_free()
			preview = game.group(cursor,Vector3.UP*.118)
			var k: int = Plan.PIECES[kind+18*floor_menu]
			preload("res://home/decor.gd").decorate(game,preview,k,tone)
			ghost = selection
		if is_instance_valid(preview): preview.visible = not occupied
	if response<=0.:
		status.text = "외관은 부위별로 원하는 색을 칠할 수 있어요." if floor_menu==2 else "좌클릭 배치   ·   우클릭 지우기   ·   Tab 종류 전환   ·   Ctrl + Z 되돌리기"

func place(where: Vector2,erase: bool):
	var spot := point(where)
	if spot.x<0: return
	var i := spot.x+spot.y*6
	var rev: int = game.life.voyage.info().v
	if erase:
		game.life.ask("isle/erase/%d/%d"%[rev,i])
	else:
		game.life.ask("isle/put/%d/%d/%d/%d/%d"%[rev,i,kind+floor_menu*18,turn,tone])
