extends RefCounted
## Navigation only. Clicking the legend or the paper leaves a local pin.
const D = preload("res://village/directory.gd")
const L = preload("res://village/layout.gd")
const C = L.C
const R = D.Roads
const TOGGLE := Rect2(382,11,158,38)
const CLOSE := Rect2(552,11,102,39)
const WIDE := Rect2(22,81,644,437.4)
var regional := false
var addresses := []
var attention := -1
const INK := Color("443338")
const TEAL := Color("236c63")
const PAPER := Color("fff7dc")
const VIEW := Rect2(22,58,644,532)
var map
var g
var marks := []

func at(p: Vector2) -> Vector2:
	return WIDE.get_center()+p*0.465 if regional else VIEW.get_center()+p*1.75

func caption(p: Vector2,s: String,size:=16,tint:=INK):
	map.draw_string(g.font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func slug(p: Vector2,s: String,tint: Color):
	map.draw_circle(p,13.0,PAPER,true,-1,true)
	map.draw_circle(p,11.2,tint,true,-1,true)
	var x: float = g.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	caption(p+Vector2(-x*0.5,4.5),s,13,Color.WHITE)

func open_for(game):
	var p: Vector2 = game.site.flat(game.players[game.my].position)
	regional = game.site.ticket>=0 or not Rect2(-R.CORE,R.CORE*2).has_point(p)

func render(view,game):
	map = view
	g = game
	marks.clear()
	addresses.clear()
	attention = -1
	map.draw_style_box(map.paper,Rect2(Vector2.ZERO,map.size))
	caption(Vector2(25,39),"꿀바람 마을",23)
	caption(Vector2(173,37),"외곽 도로와 의뢰 현장" if regional else "주민 이름을 눌러 길 표시",15,TEAL)
	map.draw_rect(TOGGLE,TEAL)
	caption(Vector2(402,36),"광장 확대   +" if regional else "마을 전체   −",17,PAPER)
	caption(Vector2(574,39),"닫기  ×",18,TEAL)
	if regional:
		draw_world()
	else:
		draw_centre()
	overlays()
	legend()

func draw_centre():
	map.draw_rect(VIEW,Color("bada95"))
	map.draw_rect(Rect2(22,541,644,49),Color("eed39c"))
	map.draw_rect(Rect2(22,584,644,6),Color("82c7cc"))
	map.draw_rect(Rect2(at(Vector2(54,-152)),Vector2(28,532)),Color("73c4cc"))
	for x in D.AVENUES:
		map.draw_line(at(Vector2(x,-136)),at(Vector2(x,136)),PAPER,14,true)
	for z in D.BRIDGES:
		map.draw_line(at(Vector2(-175,z)),at(Vector2(175,z)),PAPER,14,true)
		map.draw_line(at(Vector2(53,z)),at(Vector2(71,z)),Color("bc8251"),17,true)
	for obstacle in g.village.index.fixed:
		var w: Vector2 = obstacle[1]
		if VIEW.has_point(at(obstacle[0])) and w.x>3.2 and w.y>2.36 and w.x<6 and w.y<6:
			map.draw_rect(Rect2(at(obstacle[0]-w),w*3.5),Color("bd875d"))
	for row in g.village.layout.rows:
		if row[L.OUT] and VIEW.has_point(at(L.point(row))):
			map.draw_circle(at(L.point(row)),clampf(C.size(row[L.KIND]).length()*0.74,2.0,7.5),Color(C.color(row[L.KIND],row[L.DYE])))
	for zone in [[-176,-132,"바람 목장"],[-54,-131,"솔방울 숲"],[80,-133,"별사탕 언덕"],[-111,15,"톱니 골목"],[-64,120,"모래사장"],[102,40,"파도 부두"]]:
		caption(at(Vector2(zone[0],zone[1])),zone[2],15,TEAL)

func draw_world():
	map.draw_rect(WIDE,Color("a7cc89"))
	map.draw_rect(Rect2(at(Vector2(-692,448)),Vector2(644,10.3)),Color("efd096"))
	map.draw_rect(Rect2(at(Vector2(54,-470)),Vector2(8,437.1)),Color("65b6c7"))
	var core := Rect2(at(-R.CORE),2*R.CORE*0.465)
	map.draw_rect(core,Color("f2d898"))
	for lane in R.MERIDIANS+R.CENTRAL:
		var lo: int = R.STREETS[0 if lane in R.MERIDIANS else 1]
		var hi: int = R.STREETS[-1 if lane in R.MERIDIANS else -2]
		map.draw_line(at(Vector2(lane,lo)),at(Vector2(lane,hi)),PAPER,5,true)
	for z in R.CROSSINGS:
		var right := 195 if z in R.LINKS else 670
		map.draw_line(at(Vector2(-right,z)),at(Vector2(right,z)),PAPER,5,true)
		map.draw_line(at(Vector2(53,z)),at(Vector2(71,z)),Color("b97752"),5,true)
	for row in g.village.layout.rows:
		if row[L.OUT]:
			map.draw_circle(at(L.point(row)),1.497,Color(C.color(row[L.KIND],row[L.DYE])))
	var pointer: Vector2 = map.get_local_mouse_position()
	for row in R.ROWS.size():
		var tint := Color(R.PALETTE[row])
		for id in R.ROWS[row]:
			var box := R.plot(id)
			var rect := Rect2(at(box.position),box.size*0.465)
			var pt := at(R.gate(id))+Vector2.UP*6
			var active: bool = id==g.site.job_id()
			var hover := rect.has_point(pointer) or pointer.distance_to(pt)<12
			if hover:
				attention = id
			var color := Color("db592f") if active else tint
			map.draw_rect(rect,color.lightened(0.63 if not hover else 0.3))
			map.draw_rect(rect,color,false,1.8 if active else 0.8)
			map.draw_line(pt,at(R.road(id)),color,1.762,true)
			map.draw_circle(pt,10.5 if active else 9.7,color,true,-1,true)
			caption(pt+Vector2(-7.25,4.25),"%02d"%(id+1),12,PAPER)
			addresses.append([rect,pt,R.gate(id)+Vector2.DOWN*R.BAY])
	caption(at(Vector2(-109,-119)),"광장 · 주민",14,TEAL)
	caption(Vector2(25,70),"북쪽   /   목장     ·     산장     ·     솔숲     ·     부두",15,TEAL)
	caption(Vector2(487,70),"동쪽   /   어항과 등대",15,TEAL)
	for index in D.FOLK.size():
		var p := at(D.FOLK[index][2])
		map.draw_circle(p,2.76,Color("885f43"),true,-1,true)
	if core.has_point(pointer):
		map.draw_rect(core,TEAL,false,1.5)
	var id: int = attention if attention>=0 else g.site.job_id()
	if id>=0:
		caption(Vector2(28,549),R.address(id)+"    ·    "+R.M.TITLE[id],18,INK)
		caption(Vector2(28,577),R.list_text(id),15,TEAL)
	else:
		caption(Vector2(28,549),"번지에 마우스를 올려 주소와 준비물을 확인해요",17,INK)
		caption(Vector2(28,576),"목적지 클릭  ·  길 표시      마을 주민에게 말을 걸어 의뢰를 받아요",15,TEAL)

func overlays():
	var area := WIDE if regional else VIEW
	var office: Vector2 = g.site.art.belt.depot_at
	var centre := at(office)
	if area.has_point(centre):
		map.draw_circle(centre,10 if regional else 13,TEAL,true,-1,true)
		caption(centre+Vector2(-7,5),"출",14,PAPER)
		marks.append([Rect2(),centre,office])
	var route: PackedVector2Array = g.site.path.route
	if route.size()>1:
		for j in range(1,route.size()):
			var a := at(route[j-1]).clamp(area.position,area.end)
			var b := at(route[j]).clamp(area.position,area.end)
			if a.distance_squared_to(b)<1:
				continue
			map.draw_line(a,b,Color("fff7df"),5.42,true)
			map.draw_line(a,b,Color("d65832"),3.017,true)
	var dest: Vector2 = g.site.path.destination
	if dest.is_finite() and area.has_point(at(dest)):
		map.draw_circle(at(dest),15,Color("bd3c2c"),false,2.82,true)
	for rig in g.site.rigs:
		var car := at(g.site.flat(rig.position))
		if area.has_point(car):
			var ext: Vector2 = Vector2.ONE*(2.84 if regional else 4)
			map.draw_rect(Rect2(car-ext,ext*2),Color("475465") if rig.machine_id not in g.site.drivers else Color("9a5214"))
	for i in 2:
		var actor: Node3D = g.players[i]
		var pt := at(g.site.flat(actor.position))
		if not area.has_point(pt):
			continue
		map.draw_circle(pt,7.9,INK,true,-1,true)
		map.draw_circle(pt,6.0,Color("ffbd34" if not i else "53abfb"),true,-1,true)
		map.draw_line(pt,pt+g.site.flat(actor.basis.z)*12,INK,2)

func legend():
	caption(Vector2(694,40),"마을 사람들",22)
	for i in D.FOLK.size()+1:
		var casino := i==D.FOLK.size()
		var folk: Array = D.FOLK[i] if not casino else ["별밤","오락실",g.site.flat(g.site.stall),4]
		var pt := at(folk[2])
		# Keep the three markers around the fountain clear of each other.
		if not regional and i in [0,1,8]:
			var adjusted := pt+Vector2(0,-26) if i==0 else pt+Vector2(-26 if i==1 else 27,3)
			map.draw_line(pt,adjusted,TEAL,1.73)
			pt = adjusted
		var shade := Color(D.HUES[folk[3]]).darkened(0.246)
		var label := str(i+1)
		if not regional:
			slug(pt,label,shade)
		else:
			pt = Vector2.INF
		var line := Vector2(705+213*(i/11),81+43*(i%11))
		var rect := Rect2(line-Vector2(15,18),Vector2(207,37))
		if rect.has_point(map.get_local_mouse_position()):
			map.draw_rect(rect,Color("f2e4c8"))
		slug(line,label,shade)
		caption(line+Vector2(21,6),folk[0]+"  ·  "+("장비·차고·도로" if i==20 else folk[1]),16)
		marks.append([rect,pt,folk[2]])
	for i in 2:
		var p := Vector2(703+99*i,568)
		map.draw_circle(p,7,Color("f5aa29" if i==0 else "499bec"))
		caption(p+Vector2(13,5),str(i+1)+"P"+(" 나" if i==g.my else ""))
	caption(Vector2(906,574),"우클릭  ·  표시 해제",15,TEAL)
	caption(Vector2(972,39),"Tab / N  지도",16,TEAL)

func click(p: Vector2,button: int):
	if not g:
		return
	if button==MOUSE_BUTTON_RIGHT:
		g.site.goal = Vector3.INF
		return
	if button!=MOUSE_BUTTON_LEFT:
		return
	if CLOSE.has_point(p):
		map.enlarged = false
		return
	if TOGGLE.has_point(p):
		regional = not regional
		map.queue_redraw()
		return
	for mark in marks:
		if mark[0].has_point(p) or p.distance_to(mark[1])<14:
			g.site.goal = D.point(mark[2])
			map.enlarged = false
			return
	if regional:
		for marker in addresses:
			if marker[0].has_point(p) or p.distance_to(marker[1])<11:
				g.site.goal = D.point(marker[2])
				map.enlarged = false
				return
		if Rect2(at(-R.CORE),R.CORE*0.93).has_point(p):
			regional = false
			map.queue_redraw()
			return
		if WIDE.has_point(p):
			g.site.goal = D.point((p-WIDE.get_center())/0.465)
	elif VIEW.has_point(p):
		g.site.goal = D.point((p-VIEW.get_center())/1.75)
	map.enlarged = false
