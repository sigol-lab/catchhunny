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
var sizes := {}
var refresh_at := 0.

func setup(game):
	g = game
	g.ui.add_child(self)
	mouse_filter = MOUSE_FILTER_STOP
	position = Vector2(1010,80)
	scale = Vector2.ONE*0.867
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
	visible = g.roster.busy(g) and g.hand_available() and not g.minimap.enlarged
	if visible:
		position.y = 66 if g.compact else 82
		var unit = selected()
		var height := height_for(unit)+(60 if other() else 0)
		if size.y!=height or g.life.pulse>=refresh_at or g.life.pulse<refresh_at-.11:
			size.y = height
			refresh_at = g.life.pulse+.10
			queue_redraw()
	else: refresh_at = 0.

func selected():
	return g.roster.selected(g,g.my)

func other():
	var a = selected()
	var b = g.roster.opposite(a)
	return b if b and b.street() and b.street().ticket>=0 else null

func cycle():
	var b = other()
	if b:
		g.request("track/"+str(b.street().job_id()))
		g.minimap.atlas.attention = -1

func _gui_input(e: InputEvent):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and other() and e.position.y>size.y-60:
		cycle()
		accept_event()

func summary_only(unit) -> bool:
	if not unit.at_site(g.my) or unit.street().goal.is_finite(): return false
	var town = unit.street()
	return town.supplied() or (not town.issued.has(true) and town.hand[g.my]<town.FIRST_KIT)

func height_for(unit) -> int:
	var h := 76
	if not summary_only(unit):
		h += 92+maxi(0,unit.street().kits().size()-1)*26
	if R.M.target_seconds(unit.street().job_id()):
		h += 25
	return h

func label(p: Vector2,txt: String,sz: int,color:=INK,limit: float= -1):
	draw_string(g.font,p,txt,HORIZONTAL_ALIGNMENT_LEFT,limit,sz,color)

# Only the bounded catalogue is cached. Distances, timers and member
# positions change every frame and must never grow this table.
func catalogue(text: String,px: int,limit: int) -> int:
	if not sizes.has(limit): sizes[limit] = {}
	var bucket: Dictionary = sizes[limit]
	if not bucket.has(text):
		while px>11 and g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>limit:
			px -= 1
		bucket[text] = px
	return bucket[text]

func arrow(p: Vector2):
	var unit = selected()
	var path = unit.street().path
	var delta: Vector2 = path.step-unit.street().map_point(unit.players[g.my].position)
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

func letter(unit) -> String:
	return "B" if unit.hub else "A"

func partner() -> String:
	var p: int = 1-g.my
	var unit = g.current(p)
	var s = unit.street()
	var where: Vector3 = unit.players[p].position
	var role := letter(unit)+" 현장"
	if not unit.at_site(p):
		if s.distance(where,s.depot_point())<15:
			role = "출동 창고"
		elif s.ticket>=0 and s.distance(where,s.check_in())<22:
			role = letter(unit)+" 입구"
		elif unit.seat[p]:
			role = "운전 중" if unit.mounted_driver(p) else "동승 중"
		else:
			role = "마을"
	var distance := roundi(s.distance(where,unit.players[g.my].position))
	return "%s   %s   ·   %d m"%[g.CREW[p],role,distance]

func status_row(y: int):
	var who: int = 1-g.my
	var tint := Color(g.COATS[who])
	draw_circle(Vector2(24,y-5),6,tint,true,-1,true)
	draw_circle(Vector2(22,y-7),1.8,Color("fffaeb"),true,-1,true)
	label(Vector2(39,y),partner(),15,SEA,246)

func earnings(unit) -> String:
	var id: int = unit.street().job_id()
	var sec := int(unit.elapsed) if unit.street_plot else 0
	if not unit.street_plot and unit.street().ticket>=100 and g.shifts.cards.has(id):
		sec = g.shifts.cards[id][1]
	var time := R.M.time_text(sec)
	if id==4 and unit.street_plot and unit.high_pressure(): time += " 수압↑"
	var limit := R.M.target_seconds(id)
	var rate := R.M.percent(id,sec)
	if unit.finished:
		return R.M.grade(id,sec)+" 완료   "+time+"   ·   +%d 코인"%R.M.payment(id,sec)
	if not unit.street_plot and not sec:
		return "목표   %s   ·   빠른 완료 +%d"%[R.M.time_text(limit),R.M.bonus(id,0)]
	var paused: bool = unit.street_plot and not unit.counting_time()
	if not rate:
		return time+"   ·   기본 보상 %d 코인"%R.M.REWARD[id]
	var threshold := limit if rate==25 else (limit*3/2 if rate==15 else limit*2)
	return "%s / %s   ·   %s+%d%%"%[time,R.M.time_text(threshold),"휴식 " if paused else "보너스 ",rate]

func _draw():
	if not visible or not g.roster.busy(g):
		return
	var unit = selected()
	var s = unit.street()
	var id: int = s.job_id()
	var kits: Array = s.kits()
	var h := height_for(unit)
	var ink := SEA if not unit.hub else Color("a74f32")
	cap.bg_color = ink
	draw_style_box(style,Rect2(0,0,size.x,h))
	draw_style_box(cap,Rect2(0,0,size.x,36))
	label(Vector2(13,24),letter(unit),17,GOLD)
	label(Vector2(35,24),R.M.TITLE[id],catalogue(R.M.TITLE[id],17,182),PAPER,182)
	label(Vector2(221,24),"현장" if unit.street_plot else "출동",13,PAPER)
	status_row(h-14)
	if R.M.target_seconds(id):
		label(Vector2(16,h-42),earnings(unit),15,ink,265)
	var b = other()
	if b:
		var t: int = b.street().job_id()
		draw_style_box(style,Rect2(0,h+8,size.x,52))
		var alt: String = letter(b)+"    "+R.M.TITLE[t]
		label(Vector2(14,h+30),alt,catalogue(alt,15,191),WOOD,191)
		label(Vector2(210,h+30),g.binds.label("route")+"  전환",14,SEA)
		var state := "출동 준비" if not b.street_plot else ("완료" if b.finished else ("작업 중" if b.counting_time() else "잠시 비움"))
		label(Vector2(37,h+50),state+"   ·   "+R.address(t),13,SUB,248)
	if summary_only(unit):
		return
	label(Vector2(15,57),R.address(id),15,WOOD)
	if kits: label(Vector2(210,57),"선택 대여",13,SUB)
	if kits.is_empty():
		label(Vector2(17,81),"자유 시승    ·    먼저 시작해도 돼요",14,SEA)
	for k in kits.size():
		var y: float = 81+26*k
		var j: int = s.FIRST_KIT+k
		carton(Vector2(21,y-5),ORANGE if k==0 else Color("287da2"))
		label(Vector2(34,y),kits[k],catalogue(kits[k],14,100),INK,100)
		var vehicle: String = R.V.NAMES[s.required_kind(k)]
		label(Vector2(137,y),vehicle,catalogue(vehicle,13,90),SUB,90)
		var done: bool = s.delivered(k)
		var loaded: bool = s.state[j]==s.CARGO
		var took: int = s.hand.find(j)
		var status_text := "인계" if done else "적재" if loaded else str(g.CREW[took]) if took>=0 else "창고" if s.state[j]==s.RACK else "바닥"
		chip.bg_color = Color("d7ead9") if done or loaded else Color("ffebc3")
		draw_style_box(chip,Rect2(231,y-16,47,21))
		label(Vector2(242,y),status_text,13,SEA if done or loaded else WOOD)
	var y := 110+maxi(0,kits.size()-1)*26
	draw_dashed_line(Vector2(12,y-17),Vector2(281,y-17),Color("e7d8ba"),1,4)
	if unit.at_site(g.my) and not s.goal.is_finite():
		label(Vector2(16,y+5),"차량·장비 선택   ·   목표 달성 시 정산",14,SEA)
		return
	if s.recoverable_case(g.my)>=0:
		label(Vector2(16,y+5),g.binds.label("recover")+"   떨어진 장비를 차량으로 회수",14,SEA,263)
		return
	arrow(Vector2(25,y+2))
	var next: String = s.path.caption
	if next.is_empty():
		next = "현장 입구"
	label(Vector2(46,y+8),next+"  ·  %d m"%ceili(s.path.remaining),14,SEA,230)
