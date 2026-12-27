extends RefCounted
## Keep the original 48 numbered pins at their original scale. This wider
## sheet is for choosing roads, places to stop, or the other driver's area.
const R = preload("res://village/addresses.gd")
const B = R.Coast.Country
const TEAL := Color("206b60")
const PAPER := Color("fff9e6")
const INK := Color("443833")
const SCALE := .155
const BOX := Rect2(22,65,792,480)
const CITY := Rect2(354,281,128,45)
const WASH := Color("63b1b9")
static var paths := []
static var island := PackedVector2Array()
static var lagoon := PackedVector2Array()
static var outer := PackedVector2Array()
static var coast := PackedVector2Array()

static func at(p: Vector2) -> Vector2:
	return BOX.get_center()+p*SCALE

static func points(path: PackedVector2Array) -> PackedVector2Array:
	var screen := PackedVector2Array()
	for p in path:
		screen.append(at(p))
	return screen

static func draw(a):
	var view = a.map
	var g = a.g
	var street = a.street
	R.Coast.prepare()
	if not paths:
		for road in B.roads:
			paths.append(points(road))
		island = points(R.Coast.shore)
		lagoon = points(B.lagoon)
		outer = points(B.rim)
		coast = points(R.Coast.roads[0])
	view.draw_rect(BOX,WASH)
	for edge in [outer,lagoon,island]:
		view.draw_polyline(edge,Color("79c1c2"),12,true)
		view.draw_polyline(edge,Color("abe0d4"),6.8,true)
	view.draw_texture_rect(B.chart(),Rect2(at(-B.EXTENT),B.EXTENT*2*SCALE),false)
	view.draw_polyline(outer,Color("f4d28f"),1.8,true)
	view.draw_polyline(lagoon,Color("f4d28f"),1.9,true)
	var pearl := points(R.Coast.Islet.coast)
	view.draw_colored_polygon(pearl,Color("a0cb7b"))
	view.draw_polyline(pearl,Color("f7dda2"),2.5,true)
	view.draw_dashed_line(at(R.Coast.Islet.WEST),at(R.Coast.Islet.EAST),PAPER,1.3,3.)
	view.draw_colored_polygon(island,Color("b1ce83"))
	view.draw_polyline(island,Color("f7dda2"),3.7,true)
	view.draw_line(at(Vector2(62,-583)),at(Vector2(62,565)),WASH,4.,true)
	for x in R.MERIDIANS:
		view.draw_line(at(Vector2(x,-450)),at(Vector2(x,440)),PAPER,1.38,true)
	for z in R.STREETS:
		view.draw_line(at(Vector2(-670,z)),at(Vector2(670,z)),PAPER,1.38,true)
	for id in R.LOTS:
		var lot := R.plot(id)
		view.draw_rect(Rect2(at(lot.position),lot.size*SCALE),Color("d9b673"))
	view.draw_polyline(coast,Color("f6e1ad"),2.81,true)
	for j in range(1,R.Coast.roads.size()):
		view.draw_polyline(points(R.Coast.roads[j]),Color("f4deb1"),1.32,true)
	a.shade(BOX)
	for j in range(B.SPOKES.size()+1,paths.size()):
		view.draw_polyline(paths[j],Color("895536"),2.91,true)
		view.draw_polyline(paths[j],Color("ffbe6b"),1.74,true)
	for j in range(B.SPOKES.size()+1):
		view.draw_polyline(paths[j],Color("795841"),5.48 if j==0 else 4.32,true)
		view.draw_polyline(paths[j],Color("fff1c2"),3.77 if j==0 else 2.57,true)
	var pointer: Vector2 = view.get_local_mouse_position()
	var route: PackedVector2Array = street.path.route
	if route.size()>=2:
		var line := points(route)
		view.draw_polyline(line,PAPER,6.37,true)
		view.draw_polyline(line,Color("d75231"),3.58,true)
	var end: Vector2 = street.path.destination
	if end.is_finite():
		view.draw_circle(at(end),15,Color("b8422c"),false,2.91,true)
	view.draw_rect(CITY,PAPER if not CITY.has_point(pointer) else Color.WHITE)
	view.draw_rect(CITY,TEAL,false,1.71)
	a.caption(CITY.position+Vector2(16,18),"꿀바람 시내   +",15,TEAL)
	a.caption(CITY.position+Vector2(14,36),"주민과 의뢰 현장",13,INK)
	for id in [g,g.roster.second]:
		if not id or not id.street() or id.street().job_id()<0:
			continue
		var position := at(R.gate(id.street().job_id()))
		a.slug(position,"B" if id.hub else "A",Color("b9583a") if id.hub else TEAL)
	var north := Vector2(58,104)
	view.draw_circle(north,21,Color("f7f5dcdf"),true,-1,true)
	view.draw_colored_polygon(PackedVector2Array([north+Vector2(0,-16),north+Vector2(8,9),north+Vector2(0,4),north+Vector2(-8,9)]),TEAL)
	a.caption(Vector2(52,79),"N",13,PAPER)
	view.draw_line(Vector2(39,519),Vector2(39+500.*SCALE,519),PAPER,2.56,true)
	for j in 3:
		var tick := Vector2(39+j*250.*SCALE,519)
		view.draw_line(tick,tick+Vector2.DOWN*6.,PAPER,2.1)
	a.caption(Vector2(53,512),"500 m",14,PAPER)
	for i in B.STOPS.size():
		var stop: Array = B.STOPS[i]
		var marker := at(stop[1])
		var row := Rect2(831,69+52*i,286,47)
		var hover := row.has_point(pointer) or marker.distance_to(pointer)<14.
		var active: bool = end.is_equal_approx(stop[1])
		var color := Color("b75333") if active else TEAL
		var background := Color("f0e5c9") if i%2==0 else Color("faf0d6")
		if active or hover:
			background = Color("efd09a") if active else Color("dfedc7")
			view.draw_circle(marker,16.,PAPER)
		view.draw_rect(row,background)
		a.slug(row.position+Vector2(20,23),str(i+1),color)
		a.slug(marker,str(i+1),color)
		a.caption(row.position+Vector2(40,19),stop[0],16,INK)
		a.caption(row.position+Vector2(40,38),stop[2],13,TEAL)
		a.marks.append([row,marker,stop[1]])
	a.service_points()
	for j in 2:
		var actor: Node3D = g.players[j]
		var where := at(g.street().map_point(actor.position))
		view.draw_circle(where,7.3,INK,true,-1,true)
		view.draw_circle(where,5.5,Color(g.COATS[j]),true,-1,true)
		view.draw_line(where,where+g.street().flat(actor.basis.z)*11.,INK,1.78,true)
		var key := Vector2(854+129*j,563)
		view.draw_circle(key,6.9,Color(g.COATS[j]))
		a.caption(key+Vector2(13,5),g.CREW[j]+(" 나" if j==g.my else ""),15)
	a.caption(Vector2(25,572),"외곽 순환로   %.1f km"%[B.lengths[0]/1000.],17,INK)
	for k in 2:
		var v := Vector2(231+k*136,566)
		view.draw_line(v,v+Vector2(29,0),Color("895536"),6.)
		view.draw_line(v,v+Vector2(29,0),Color("ffbe6b" if k else "fff1c2"),3.5)
		a.caption(v+Vector2(38,5),"숲 샛길" if k else "자갈길",14,INK)
	if end.is_finite():
		a.caption(Vector2(518,572),street.path.caption+"   ·   %.2f km"%(street.path.remaining/1000.),16,TEAL)
	a.caption(Vector2(25,594),"장소를 누르면 현재 위치에서 길을 안내합니다",14,TEAL)
	a.caption(Vector2(855,594),"우클릭  ·  표시 해제",14,TEAL)
	var fill := Rect2(968,15,129,34)
	view.draw_rect(fill,Color("943b27") if fill.has_point(pointer) else Color("bf5731"))
	a.caption(fill.position+Vector2(13,23),"가까운 주유소",15,PAPER)
	a.marks.append([fill,Vector2.INF,null])
