extends Control
## A call is ephemeral. Only the host chooses its location. Responding changes
## the recipient's local route, never the assignment or either player's seat.
const R = preload("res://village/addresses.gd")
const Chap = preload("res://village/chapter.gd")
const ASK := ["같이 들자!","차 가져와 줘","여기로 와 줘","잠깐 기다려 줘"]
const OFFSET := [Vector2(0,-83),Vector2(138,0),Vector2(0,83),Vector2(-138,0)]
const HOLD := .33
const LIFE := 28.
var g
var shown := -1
var calls := [{},{}]
var sent := [-30.,-30.]
var nonce := [0,0]
var chosen := -1
var finger := -1
var duration := 0.
var origin := Vector2.ZERO
var press_at := Vector2.ZERO
var release_at := Vector2.ZERO
var hovering := false
var card: Panel
var answer: Button
var detail: Label
var title: Label
var face: Control
var period := 0.
var followed := -1
var followed_id := -1
var saved := Vector3.INF
var target := Vector3.INF
var guide_unit := 0

func setup(game):
	g = game
	game.ui.add_child(self)
	size = Vector2(1280,720)
	mouse_filter = MOUSE_FILTER_IGNORE
	card = g.panel(17,13,305,70)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("fff8e9")
	paper.set_corner_radius_all(25)
	paper.shadow_color = Color("1b21214a")
	paper.shadow_size = 5
	card.add_theme_stylebox_override("panel",paper)
	face = Control.new()
	face.position = Vector2(7,6)
	face.size = Vector2(58,58)
	face.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(face)
	face.draw.connect(portrait)
	title = g.label_at(card,"",66,11,16,"164644")
	detail = g.label_at(card,"",66,38,14,"46605c")
	answer = g.btn(card,"길 안내",202,13,92,accept)
	answer.add_theme_font_size_override("font_size",16)
	card.hide()
	g.get_window().focus_exited.connect(cancel)

func portrait():
	var a := Vector2(29,30)
	var p: int = 1-g.my
	var hue := Color(g.COATS[p])
	for side in [-1,1]:
		face.draw_circle(a+Vector2(side*15,-17),8,hue.darkened(.09),true,-1,true)
		face.draw_circle(a+Vector2(side*15,-17),4.8,hue.darkened(.28),true,-1,true)
	face.draw_circle(a,23,hue,true,-1,true)
	face.draw_circle(a+Vector2(0,3),17,Color("fff0d1"),true,-1,true)
	for side in [-1,1]:
		face.draw_circle(a+Vector2(side*7,2),2.25,Color("412d34"),true,-1,true)
		face.draw_circle(a+Vector2(side*12,7),2.3,Color("ffad92"),true,-1,true)
	face.draw_arc(a+Vector2(0,4),5,.6,PI-.6,12,Color("633c32"),1.8,true)

func where(p: int,gate:=true) -> Vector2:
	var u = g.current(p)
	var s = u.street()
	if not is_instance_valid(s): return Vector2.INF
	if gate and u.at_site(p) and R.LOTS.has(u.job): return R.gate(u.job)
	var body = u.mounted_body(p) if u.seat[p] else u.players[p]
	if not is_instance_valid(body): return Vector2.INF
	return s.map_point(body.position)

func reset():
	cancel()
	stop_route()
	card.hide()
	calls = [{},{}]
	sent.fill(-30.)
	nonce.fill(0)
	shown = -1

func cancel():
	if finger<0: return
	finger = -1
	hovering = false
	chosen = -1
	queue_redraw()

func capture(e: InputEvent) -> bool:
	if finger>=0:
		if g.my!=finger or not g.hand_available() or g.minimap.enlarged:
			cancel()
		elif e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_MIDDLE:
			if hovering:
				if chosen>=0: g.life.ask("call/"+str(chosen))
			else: g.life.point_at(press_at,false)
			cancel()
			return true
		elif e is InputEventMouseMotion:
			release_at = e.position
			if hovering: pick()
			return true
		elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
			cancel()
			return true
		elif e is InputEventMouseButton and e.pressed:
			cancel()
			return true
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_MIDDLE and g.hand_available() and not g.minimap.enlarged and not e.shift_pressed and not g.cam.elevated:
		press_at = e.position
		release_at = press_at
		origin = press_at.clamp(Vector2(238,130),Vector2(1042,590))
		duration = 0.
		finger = g.my
		return true
	return false

func pick():
	var delta := release_at-press_at
	if origin!=press_at and delta.length()>30. and release_at.distance_to(origin)<210: delta = release_at-origin
	var i := -1
	if delta.length()>=30.:
		i = (1 if delta.x>0 else 3) if absf(delta.x)>absf(delta.y) else (2 if delta.y>0 else 0)
	if i!=chosen:
		chosen = i
		queue_redraw()

func _draw():
	if not hovering: return
	var paper := StyleBoxFlat.new()
	paper.set_corner_radius_all(20)
	paper.shadow_size = 5
	paper.shadow_color = Color("14283345")
	draw_circle(origin,60,Color("153638e8"),true,-1,true)
	draw_string(g.font,origin+Vector2(-52,6),"도움 요청" if chosen<0 else "놓아 보내기",HORIZONTAL_ALIGNMENT_CENTER,104,16,Color("ffebbb"))
	for i in 4:
		var pos: Vector2 = origin+OFFSET[i]
		paper.bg_color = Color("ffce69" if chosen==i else "fff6e3")
		draw_style_box(paper,Rect2(pos-Vector2(78,22),Vector2(156,44)))
		draw_string(g.font,pos+Vector2(-76,6),ASK[i],HORIZONTAL_ALIGNMENT_CENTER,152,16,Color("214441"))

func command(p: int,parts: PackedStringArray):
	if parts.size()!=4 or not parts[3].is_valid_int(): return
	var i := int(parts[3])
	if i<0 or i>=ASK.size() or g.life.pulse-sent[p]<2.: return
	var at := where(p)
	if not g.life.bounded(at):
		g.life.notice(p,"마을이나 의뢰 현장에서 불러 주세요")
		return
	nonce[p] += 1
	sent[p] = g.life.pulse
	calls[p] = {"at":at,"kind":i,"id":nonce[p],"expires":g.life.pulse+LIFE}
	g.life.ping(p,at,false)
	g.life.send("call",{"rows":rows()})
	g.life.notice(p,g.CREW[1-p]+"에게 보냈어요   ·   "+ASK[i],true)

func active(p: int) -> bool:
	return not calls[p].is_empty() and calls[p].expires>g.life.pulse

func rows() -> Array:
	var pair := [[],[]]
	for p in 2:
		if active(p):
			var a: Dictionary = calls[p]
			pair[p] = [roundi(a.at.x*4),roundi(a.at.y*4),a.kind,a.id,ceili((a.expires-g.life.pulse)*10)]
	return pair

func receive(data):
	if not data is Array or data.size()!=2: return
	for p in 2:
		var row = data[p]
		if not Chap.ints(row,5,-10000000,10000000): continue
		var at := Vector2(row[0],row[1])*.25
		var kind := int(row[2])
		if not g.life.bounded(at) or kind<0 or kind>=ASK.size() or row[3]<=nonce[p] or row[4]<=0 or row[4]>280: continue
		nonce[p] = int(row[3])
		calls[p] = {"at":at,"kind":kind,"id":nonce[p],"expires":g.life.pulse+row[4]*.1}

func accept():
	var p: int = 1-g.my
	if p!=shown or (not active(p) and followed<0) or not g.hand_available(): return
	if followed==p:
		stop_route()
	else:
		var s = g.current(g.my).street()
		if not is_instance_valid(s): return
		var at: Vector2 = calls[p].at
		saved = s.goal
		target = Vector3(at.x,0,at.y)
		guide_unit = s.get_instance_id()
		s.goal = target
		followed = p
		followed_id = calls[p].id
		if not g.current(g.my).on_road(g.my): g.life.notice(g.my,"마을길로 나가면 안내를 시작해요")
	period = 0.
	var unit = g.current(g.my)
	if unit.on_road(g.my) and unit.street():
		unit.street().path.update(unit.street(),g.my)
		if g.get("road_hud"): g.road_hud.refresh(.1)

func stop_route():
	if followed<0: return
	var s = g.current(1-followed).street()
	if is_instance_valid(s) and s.get_instance_id()==guide_unit and s.goal==target:
		s.goal = saved
	followed = -1

func tick(dt: float):
	var ready: bool = g.online and g.hand_available() and not g.minimap.enlarged
	if finger>=0:
		if not ready or finger!=g.my: cancel()
		else:
			duration += dt
			if duration>=HOLD and not hovering:
				hovering = true
				pick()
				queue_redraw()
	var p: int = 1-g.my
	var s = g.current(g.my).street() if g.online else null
	if followed>=0:
		if followed!=p or not is_instance_valid(s) or guide_unit!=s.get_instance_id() or s.goal!=target or calls[p].get("id")!=followed_id or where(g.my,false).distance_to(calls[p].at)<5.:
			if followed==p and calls[p].get("id")==followed_id: calls[p].clear()
			stop_route()
	if not ready or not is_instance_valid(s) or (not active(p) and followed<0):
		shown = -1
		card.hide()
		return
	period -= dt
	if shown!=p or period<=0.:
		shown = p
		period = .16
		var dist := roundi(where(g.my,false).distance_to(calls[p].at))
		title.text = "찾아가는 중" if followed==p else ASK[calls[p].kind]
		detail.text = "%s  ·  %d m"%[g.CREW[p],dist]
		answer.text = "안내 끄기" if followed==p else "길 안내"
		face.queue_redraw()
		card.show()
