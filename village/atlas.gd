extends RefCounted
## Navigation only. Clicking the legend or the paper leaves a local pin.
const D = preload("res://village/directory.gd")
const L = preload("res://village/layout.gd")
const C = L.C
const INK := Color("443338")
const TEAL := Color("236c63")
const PAPER := Color("fff7dc")
const VIEW := Rect2(22,58,644,532)
var map
var g
var marks := []

func at(p: Vector2) -> Vector2:
	return VIEW.get_center()+p*1.75

func caption(p: Vector2,s: String,size:=16,tint:=INK):
	map.draw_string(g.font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func slug(p: Vector2,s: String,tint: Color):
	map.draw_circle(p,13.0,PAPER,true,-1,true)
	map.draw_circle(p,11.2,tint,true,-1,true)
	var x: float = g.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	caption(p+Vector2(-x*0.5,4.5),s,13,Color.WHITE)

func render(view,game):
	map = view
	g = game
	marks.clear()
	map.draw_style_box(map.paper,Rect2(Vector2.ZERO,map.size))
	caption(Vector2(25,40),"꿀바람 마을",24)
	caption(Vector2(202,39),"지도나 주민 이름을 눌러 길 표시",16,TEAL)
	caption(Vector2(574,39),"닫기  ×",18,TEAL)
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
		if w.x>3.2 and w.y>2.36 and w.x<6 and w.y<6:
			map.draw_rect(Rect2(at(obstacle[0]-w),w*3.5),Color("bd875d"))
	for row in g.village.layout.rows:
		if row[L.OUT]:
			map.draw_circle(at(L.point(row)),clampf(C.size(row[L.KIND]).length()*0.74,2.0,7.5),Color(C.color(row[L.KIND],row[L.DYE])))
	for zone in [[-176,-132,"바람 목장"],[-54,-131,"솔방울 숲"],[80,-133,"별사탕 언덕"],[-111,15,"톱니 골목"],[-64,120,"모래사장"],[102,40,"파도 부두"]]:
		caption(at(Vector2(zone[0],zone[1])),zone[2],15,TEAL)
	for rig in g.site.rigs:
		map.draw_rect(Rect2(at(g.site.flat(rig.position))-Vector2(4,4),Vector2(8,8)),Color("647272"))
	var dest: Vector3 = g.site.goal
	if dest.is_finite():
		var p := at(g.site.flat(dest))
		map.draw_line(at(g.site.flat(g.players[g.my].position)),p,Color("b76649"),2,true)
		map.draw_circle(p,18.0,Color("c54435"),false,3,true)
	for i in 2:
		var actor: Node3D = g.players[i]
		var pt := at(g.site.flat(actor.position))
		map.draw_circle(pt,7.9,INK,true,-1,true)
		map.draw_circle(pt,6.0,Color("ffbd34" if not i else "53abfb"),true,-1,true)
		map.draw_line(pt,pt+g.site.flat(actor.basis.z)*12,INK,2)
	caption(Vector2(694,40),"마을 사람들",22)
	for i in D.FOLK.size()+1:
		var casino := i==D.FOLK.size()
		var folk: Array = D.FOLK[i] if not casino else ["별밤","오락실",g.site.flat(g.site.stall),4]
		var pt := at(folk[2])
		# Keep the three markers around the fountain clear of each other.
		if i in [0,1,8]:
			var adjusted := pt+Vector2(0,-26) if i==0 else pt+Vector2(-26 if i==1 else 27,3)
			map.draw_line(pt,adjusted,TEAL,1.73)
			pt = adjusted
		var shade := Color(D.HUES[folk[3]]).darkened(0.246)
		var label := str(i+1)
		slug(pt,label,shade)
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
	for mark in marks:
		if mark[0].has_point(p) or p.distance_to(mark[1])<14:
			g.site.goal = D.point(mark[2])
			map.enlarged = false
			return
	if VIEW.has_point(p):
		g.site.goal = D.point((p-VIEW.get_center())/1.75)
	map.enlarged = false
