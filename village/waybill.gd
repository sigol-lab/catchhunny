extends Control
## A shared paper waybill. The arrow is local to each camera; nothing on
## the sheet can start a job, summon a vehicle or send the other player away.
const R = preload("res://village/addresses.gd")
const INK := Color("463739")
const WOOD := Color("93512f")
const SEA := Color("226f67")
const PAPER := Color("fffaebf8")
const SUB := Color("836b58")
const ORANGE := Color("c55832")
const GOLD := Color("ffbe54")
var g
var style := StyleBoxFlat.new()
var chip := StyleBoxFlat.new()
var cap := StyleBoxFlat.new()

func setup(game):
	g = game
	g.ui.add_child(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(964,112)
	size = Vector2(293,166)
	style.bg_color = PAPER
	style.shadow_size = 5
	style.shadow_color = Color("35252046")
	style.set_corner_radius_all(16)
	chip.set_corner_radius_all(8)
	cap.bg_color = SEA
	cap.corner_radius_top_left = 16
	cap.corner_radius_top_right = 16
	hide()

func update():
	visible = g.hud.visible and g.street() and g.street().ticket>=0 and not g.minimap.enlarged and not g.ledger.visible and not g.board.visible and not g.album.screen.visible and not g.dashboard.menu.visible and not g.arcade.menu.visible and not g.gestures.menu.visible and not g.motor_desk.menu.visible
	if visible:
		position.y = 18 if g.compact and g.hud.size.x<919 else 113
		size.y = 123+maxi(0,g.street().kits().size()-1)*26+(37 if g.street_plot else 0)
		if summary_only():
			size.y = 70
		queue_redraw()

func label(p: Vector2,txt: String,sz: int,color:=INK,limit: float= -1):
	draw_string(g.font,p,txt,HORIZONTAL_ALIGNMENT_LEFT,limit,sz,color)

func arrow(p: Vector2):
	var path = g.street().path
	var delta: Vector2 = path.step-g.street().map_point(g.players[g.my].position)
	var dir := delta.rotated(g.cam.rotation.y).normalized()
	var across := dir.orthogonal()
	draw_circle(p,14,Color("d8eae0"),true,-1,true)
	if path.remaining<5.0:
		draw_circle(p,5,SEA)
		return
	if dir.is_zero_approx():
		dir = Vector2.UP
		across = Vector2.RIGHT
	draw_colored_polygon(PackedVector2Array([p+dir*10,p-dir*7+across*7,p-dir*3,p-dir*7-across*7]),SEA)

func carton(p: Vector2,tint: Color):
	draw_rect(Rect2(p-Vector2(7,4),Vector2(14,10)),tint)
	draw_line(p+Vector2(-3,-4),p+Vector2(-3,-7),tint,2)
	draw_line(p+Vector2(-4,-7),p+Vector2(4,-7),tint,2)
	draw_line(p+Vector2(3,-7),p+Vector2(3,-4),tint,2)
	draw_line(p+Vector2(-7,0),p+Vector2(7,0),PAPER,1.1)
	draw_rect(Rect2(p-Vector2(1.3,1.35),Vector2(2.6,3.1)),PAPER)

func summary_only() -> bool:
	return g.street_plot and not g.on_road(g.my) and g.street().supplied()

func partner() -> String:
	var p: int = 1-g.my
	var s = g.street()
	var where: Vector3 = g.players[p].position
	var role := "현장"
	if g.on_road(p):
		if s.distance(where,s.depot_point())<15:
			role = "출동 창고"
		elif s.distance(where,s.check_in())<22:
			role = "현장 입구"
		elif g.seat[p]:
			role = "운전 중" if g.mounted_driver(p) else "동승 중"
		else:
			role = "마을"
	var distance: int = roundi(s.distance(where,g.players[g.my].position))
	return "%dP   %s   ·   %d m"%[p+1,role,distance]

func status_row():
	var y := size.y-14
	var who: int = 1-g.my
	var tint := Color("e59226") if who==0 else Color("369cd4")
	draw_circle(Vector2(24,y-5),6,tint,true,-1,true)
	draw_circle(Vector2(22,y-7),1.8,Color("fffaeb"),true,-1,true)
	label(Vector2(39,y),partner(),15,SEA,246)

func _draw():
	if not visible or not g.street() or g.street().ticket<0:
		return
	var s = g.street()
	var id: int = s.job_id()
	var kits: Array = s.kits()
	draw_style_box(style,Rect2(Vector2.ZERO,size))
	draw_style_box(cap,Rect2(0,0,size.x,36))
	draw_circle(Vector2(18,18),4.9,GOLD)
	label(Vector2(32,24),R.M.TITLE[id],17,PAPER,202)
	label(Vector2(221,24),"마을 Tab" if g.street_plot else "지도 N",13,Color("e6f1da"))
	if summary_only():
		status_row()
		return
	label(Vector2(15,57),R.address(id),15,WOOD)
	label(Vector2(210,57),"출동표  %02d"%(id+1),13,SUB)
	if kits.is_empty():
		label(Vector2(17,81),"자유 시승    ·    먼저 시작해도 돼요",14,SEA)
	for k in kits.size():
		var y: float = 81+26*k
		var j: int = s.FIRST_KIT+k
		carton(Vector2(21,y-5),ORANGE if k==0 else Color("287da2"))
		label(Vector2(34,y),kits[k],14,INK,103)
		label(Vector2(137,y),R.V.NAMES[s.required_kind(k)],13,SUB,90)
		var done: bool = s.delivered(k)
		var loaded: bool = s.state[j]==s.CARGO
		var took: int = s.hand.find(j)
		var status_text := "인계" if done else "적재" if loaded else "%dP"%(took+1) if took>=0 else "창고" if s.state[j]==s.RACK else "바닥"
		chip.bg_color = Color("d7ead9") if done or loaded else Color("ffebc3")
		draw_style_box(chip,Rect2(231,y-16,47,21))
		label(Vector2(242,y),status_text,13,SEA if done or loaded else WOOD)
	if g.street_plot:
		draw_line(Vector2(15,size.y-35),Vector2(size.x-15,size.y-35),Color("e7d8ba"),1)
		status_row()
	var y := size.y-19-(37 if g.street_plot else 0)
	draw_dashed_line(Vector2(12,y-11),Vector2(281,y-11),Color("e7d8ba"),1,4)
	if g.street_plot and not g.on_road(g.my):
		label(Vector2(16,y+9),"먼저 작업 가능   ·   장비 인계 후 정산",14,SEA)
		return
	arrow(Vector2(25,y+3))
	var next: String = s.path.caption
	if next.is_empty():
		next = "현장 입구"
	label(Vector2(46,y+9),next+"  ·  %d m"%ceili(s.path.remaining),14,SEA,163)
	label(Vector2(216,y+9),"닫기 Esc" if g.street_plot else "취소 Esc",13,SUB)
