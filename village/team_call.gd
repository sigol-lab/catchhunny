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
var later: Button
var marker := Vector2.INF
var request_target := ""
var focus_timer := 0.
var confirm_at := 0.
var regrip := false
const Catalog = preload("res://furniture.gd")
const Freight = preload("res://village/cargo_call.gd")
const LOTS := {3:"이삿집",10:"담쟁이집",11:"언덕집"}
var detail: Label
var title: Label
var face: Control
var period := 0.
var followed := -1
var followed_id := -1
var saved := Vector3.INF
var target := Vector3.INF
var guide_unit := 0
var guide_version := -1

func owns_route(s) -> bool:
	return followed>=0 and is_instance_valid(s) and s.get_instance_id()==guide_unit and guide_version==s.goal_generation and s.goal==target

func setup(game):
	g = game
	game.ui.add_child(self)
	size = Vector2(1280,720)
	mouse_filter = MOUSE_FILTER_IGNORE
	card = g.panel(17,13,414,70)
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
	answer = g.btn(card,"갈게!",244,13,79,accept)
	later = g.btn(card,"잠깐만",329,13,75,defer_call)
	later.add_theme_font_size_override("font_size",15)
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
	marker = Vector2.INF
	queue_redraw()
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
				if chosen>=0:
					if chosen==3 and active(g.my): g.life.ask("call/cancel/"+str(calls[g.my].id))
					elif chosen==1 and regrip:
						var u = g.current(g.my)
						if u.moving_job() and u.grabbing[g.my]>=0:
							var shift: int = u.handle_shift[g.my]
							g.life.ask("call/grip/%d/%d/%d/%d"%[u.job,u.round_id,u.grabbing[g.my],shift+1 if shift<1 else -1])
					else: g.life.ask("call/"+str(chosen)+(request_target if chosen==0 else ""))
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
		request_target = ""
		regrip = false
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
	if marker.is_finite():
		draw_circle(marker,15,Color("113e4599"))
		draw_arc(marker,12,0,TAU,24,Color("fff4b7"),2.5,true)
		draw_circle(marker,4,Color("ffc653"))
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
		var label: String = ASK[i]
		if i==1 and regrip: label = "잡는 위치 변경"
		if i==3 and active(g.my): label = "요청 거두기"
		if i==0 and not request_target.is_empty() and not regrip and g.current(g.my).grabbing[g.my]>=0: label = "건네줄게!"
		draw_string(g.font,pos+Vector2(-76,6),label,HORIZONTAL_ALIGNMENT_CENTER,152,16,Color("214441"))

func select_end():
	var u = g.current(g.my)
	if u.on_road(g.my):
		request_target = Freight.select(g,press_at)
		return
	if not u.moving_job() or u.seat[g.my]: return
	var id: int = u.grabbing[g.my]
	var end: int = -u.grip_side[g.my]
	if id>=0:
		regrip = Catalog.heavy(id)
	else:
		var best := 98.
		for i in u.loads.size():
			if u.bay[i]!=u.FREE or u.players[g.my].position.distance_squared_to(u.loads[i].position)>25.: continue
			for s in [-1,1]:
				var world: Vector3 = u.to_global(u.grip_world(i,s))
				if g.cam.is_position_behind(world): continue
				var d: float = g.cam.unproject_position(world).distance_to(press_at)
				if d<best:
					best = d
					id = i
					end = s
	if id>=0: request_target = "/%d/%d/%d/%d"%[u.job,u.round_id,id,end]

func close_call(p: int):
	nonce[p] += 1
	calls[p] = {}
	g.life.send("call",{"rows":rows()})
	period = 0.

func defer_call():
	if shown!=1-g.my or not active(shown) or not g.hand_available(): return
	g.life.ask("call/wait/"+str(calls[shown].id))
	stop_route()

func focus_unit(a: Dictionary):
	if not a.has("job"): return null
	if a.job==Freight.STREET: return Freight.load_body(g,a)
	for u in [g,g.roster.second]:
		if u and u.job==a.job and u.round_id==a.round and u.moving_job() and not u.finished and u.bay[a.item] not in [u.OMITTED,u.DONE]:
			return u
	return null

func can_receive(p: int,a: Dictionary) -> bool:
	if not a.has("item") or a.job==Freight.STREET or Catalog.heavy(a.item): return false
	var u = focus_unit(a)
	return u and u==g.current(p) and u==g.current(1-p) and u.grabbing[1-p]==a.item and u.grabbing[p]<0 and not u.seat[p] and (u.players[p].position+Vector3.UP*1.02).distance_to(u.loads[a.item].position)<=1.8

func command(p: int,parts: PackedStringArray):
	if parts.size()<4: return
	var u = g.current(p)
	var q := 1-p
	if parts[3] in ["go","wait","cancel","take","end"]:
		var x := p if parts[3]=="cancel" else q
		if parts.size()!=5 or not active(x) or parts[4]!=str(calls[x].id): return
		if parts[3]=="take":
			if can_receive(p,calls[x]) and u.pass_load(q,calls[x].item):
				close_call(x)
				g.life.notice(q,g.CREW[p]+"에게 건넸어요",true)
			return
		if parts[3] in ["cancel","end"]: close_call(x)
		elif parts[3]=="wait":
			g.life.notice(q,g.CREW[p]+" · 잠깐만!",true)
			close_call(q)
		else:
			if not calls[x].get("answered",false):
				calls[x].answered = true
				g.life.notice(q,g.CREW[p]+" · 갈게!",true)
			if p==1 or calls[x].has("job"): g.life.send("call_ack",{"id":calls[x].id,"caller":x})
		return
	if parts[3]=="grip":
		if parts.size()==8 and parts[4]==str(u.job) and parts[5]==str(u.round_id) and parts[6]==str(u.grabbing[p]) and parts[7] in ["-1","0","1"]:
			u.move_handle(p,u.grabbing[p],int(parts[7]))
		return
	if parts.size() not in [4,8] or not parts[3].is_valid_int(): return
	var focus := {}
	if parts.size()==8 and parts[4]==str(Freight.STREET):
		if parts[3]!="0": return
		focus = Freight.resolve(g,p,parts)
		if focus.is_empty(): return
	elif parts.size()==8:
		if parts[3]!="0" or not u.moving_job() or u.on_road(p) or u.seat[p] or parts[4]!=str(u.job) or parts[5]!=str(u.round_id) or not parts[6].is_valid_int() or parts[7] not in ["-1","1"]: return
		var id := int(parts[6])
		if id<0 or id>=u.loads.size() or u.bay[id]!=u.FREE or u.players[p].position.distance_squared_to(u.loads[id].position)>36.: return
		focus = {"job":u.job,"round":u.round_id,"item":id,"end":int(parts[7])}
	var i := int(parts[3])
	if i<0 or i>=ASK.size() or g.life.pulse-sent[p]<2.: return
	var at := Freight.position(g,focus) if focus.get("job")==Freight.STREET else where(p)
	if not g.life.bounded(at):
		g.life.notice(p,"마을이나 의뢰 현장에서 불러 주세요")
		return
	nonce[p] += 1
	sent[p] = g.life.pulse
	calls[p] = {"at":at,"kind":i,"id":nonce[p],"expires":g.life.pulse+LIFE}
	calls[p].merge(focus)
	g.life.ping(p,at,false)
	g.life.send("call",{"rows":rows()})
	g.life.notice(p,g.CREW[1-p]+"에게 보냈어요   ·   "+ASK[i],true)

func active(p: int) -> bool:
	var a: Dictionary = calls[p]
	return not a.is_empty() and (a.expires>g.life.pulse or (a.has("job") and a.get("answered",false)))

func acknowledged(info: Dictionary):
	var p = info.get("caller",0)
	if not Chap.number(p,0,1): return
	var x := int(p)
	if calls[x].is_empty() or info.get("id")!=calls[x].id: return
	calls[x].answered = true
	if followed==x and followed_id==calls[x].id: confirm_at = INF

func finish_guidance(p: int):
	if followed!=p or calls[p].get("id")!=followed_id: return
	if active(p) and calls[p].has("job"):
		g.life.ask("call/end/"+str(followed_id))
	calls[p].clear()

func rows() -> Array:
	var pair := [[],[]]
	for p in 2:
		if active(p):
			var a: Dictionary = calls[p]
			# Addition followed by subtraction can round 28 s up to
			# 28.000000000000004. Never emit an invalid 281-tenth TTL.
			pair[p] = [roundi(a.at.x*4),roundi(a.at.y*4),a.kind,a.id,clampi(ceili((a.expires-g.life.pulse)*10),1,int(LIFE*10))]
			if a.has("job"): pair[p].append_array([a.job,a.round,a.item,a.end])
		elif nonce[p]: pair[p] = [nonce[p]]
	return pair

func receive(data):
	if not data is Array or data.size()!=2: return
	for p in 2:
		var row = data[p]
		if Chap.ints(row,1,1,2147483647):
			if row[0]>nonce[p]:
				nonce[p] = int(row[0])
				calls[p] = {}
			continue
		if not row is Array or row.size() not in [5,9] or not Chap.ints(row,row.size(),-10000000,10000000): continue
		if row.size()==9:
			if row[2]!=0 or row[6]<0 or row[7]<0 or absf(row[8])!=1.: continue
			if row[5]==Freight.STREET:
				if row[6]>255 or row[7]>Freight.LAST: continue
			elif not LOTS.has(int(row[5])) or row[7]>=Catalog.DATA.size(): continue
		var at := Vector2(row[0],row[1])*.25
		var kind := int(row[2])
		if not g.life.bounded(at) or kind<0 or kind>=ASK.size() or row[3]<=nonce[p] or row[4]<=0 or row[4]>280: continue
		nonce[p] = int(row[3])
		calls[p] = {"at":at,"kind":kind,"id":nonce[p],"expires":g.life.pulse+row[4]*.1}
		if row.size()==9: calls[p].merge({"job":int(row[5]),"round":int(row[6]),"item":int(row[7]),"end":int(row[8])})

func accept():
	var p: int = 1-g.my
	if p!=shown or (not active(p) and followed<0) or not g.hand_available(): return
	if can_receive(g.my,calls[p]):
		g.life.ask("call/take/"+str(calls[p].id))
		return
	if followed==p:
		finish_guidance(p)
		stop_route()
	else:
		var s = g.current(g.my).street()
		if not is_instance_valid(s): return
		var at: Vector2 = calls[p].at
		saved = s.goal
		target = Vector3(at.x,0,at.y)
		guide_unit = s.get_instance_id()
		s.goal = target
		guide_version = s.goal_generation
		followed = p
		followed_id = calls[p].id
		confirm_at = g.life.pulse+2.
		g.life.ask("call/go/"+str(followed_id))
		if not g.current(g.my).on_road(g.my): g.life.notice(g.my,"마을길로 나가면 안내를 시작해요")
	period = 0.
	var unit = g.current(g.my)
	if unit.on_road(g.my) and unit.street():
		unit.street().path.update(unit.street(),g.my)
		if g.get("road_hud"): g.road_hud.refresh(.1)

func stop_route():
	if followed<0: return
	var s = g.current(1-followed).street()
	if owns_route(s):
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
				select_end()
				pick()
				queue_redraw()
	var p: int = 1-g.my
	var s = g.current(g.my).street() if g.online else null
	if g.online and (g.my==0 or g.solo):
		focus_timer -= dt
		if focus_timer<=0.:
			focus_timer = .20
			for k in 2:
				if active(k) and calls[k].has("job") and not focus_unit(calls[k]): close_call(k)
	var mark := Vector2.INF
	if active(p) and calls[p].get("job")==Freight.STREET:
		var note: Dictionary = calls[p]
		var body := Freight.load_body(g,note)
		if body:
			note.at = Freight.position(g,note)
			# Preserve a manually changed route. Only move the old pin
			# when the load has changed location by several metres.
			if followed==p and followed_id==note.id and owns_route(s):
				var aim := Vector3(note.at.x,.0,note.at.y)
				if target.distance_squared_to(aim)>12.25:
					target = aim
					s.goal = target
					guide_version = s.goal_generation
			if ready and g.current(g.my).on_road(g.my):
				var pos := Freight.point(g.life.haul,note.item,note.end)
				if g.current(g.my).players[g.my].global_position.distance_squared_to(pos)<169. and not g.cam.is_position_behind(pos):
					mark = g.cam.unproject_position(pos).round()
	elif ready and active(p) and calls[p].has("job"):
		var u = focus_unit(calls[p])
		if u and u==g.current(g.my):
			var pos: Vector3 = u.to_global(u.load_pose(calls[p].item)*Vector3(calls[p].end*u.joinery.dimensions(calls[p].item).x*.49,0,0))
			if u.players[g.my].global_position.distance_squared_to(pos)<169. and not g.cam.is_position_behind(pos):
				mark = g.cam.unproject_position(pos).round()
	if mark!=marker:
		marker = mark
		queue_redraw()
	if followed>=0:
		if followed!=p or not owns_route(s) or calls[p].get("id")!=followed_id or (not active(p) and calls[p].has("job")) or (not calls[p].has("job") and where(g.my,false).distance_to(calls[p].at)<5.):
			finish_guidance(p)
			stop_route()
		elif not g.solo and g.my==1 and active(p) and g.life.pulse>confirm_at:
			confirm_at = g.life.pulse+3.
			g.life.ask("call/go/"+str(followed_id))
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
		if calls[p].get("job")==Freight.STREET:
			var a: Dictionary = calls[p]
			var body := Freight.load_body(g,a)
			if body:
				title.text = "%s · %s"%[g.CREW[p],body.get_meta("label")]
				detail.text = "%s 끝  ·  %d m"%["왼쪽" if a.end<0 else "오른쪽",dist]
		elif calls[p].has("job"):
			var a: Dictionary = calls[p]
			title.text = "%s · %s"%[g.CREW[p],LOTS[a.job]]
			var obj: String = Catalog.DATA[a.item][0]
			detail.text = "%s %s  ·  %d m"%[obj,"왼쪽" if a.end<0 else "오른쪽",dist]
		answer.text = "받기" if can_receive(g.my,calls[p]) else "안내 끄기" if followed==p else "갈게!"
		face.queue_redraw()
		card.show()
