extends RefCounted
## Navigation only. Clicking the legend or the paper leaves a local pin.
const Fuel = preload("res://village/fuel.gd")
const Fleet = preload("res://village/fleet.gd")
const D = preload("res://village/directory.gd")
const L = preload("res://village/layout.gd")
const C = L.C
const R = D.Roads
const Drive = preload("res://village/drive_map.gd")
const COUNTRY := Rect2(193,11,167,38)
const TOGGLE := Rect2(382,11,158,38)
const CLOSE := Rect2(552,11,102,39)
const Surfaces = preload("res://village/surfaces.gd")
const SCALE := 0.313
var island := PackedVector2Array()
var winding := []
var pearl := PackedVector2Array()
const WIDE := Rect2(22,65,792,480)
var regional := true
var prefer_region := true
var rural := false
var prefer_rural := false
var addresses := []
var attention := -1
var preview_trip := PackedVector2Array()
var preview_id := -1
var preview_base := Vector2.INF
const INK := Color("443338")
const TEAL := Color("236c63")
const PAPER := Color("fff7dc")
const VIEW := Rect2(22,58,644,532)
var map
var g
var marks := []
var street:
	get:
		return g.roster.selected(g,g.my).street()

func at(p: Vector2) -> Vector2:
	if rural:
		return Drive.at(p)
	return WIDE.get_center()+p*SCALE if regional else VIEW.get_center()+p*1.75

func caption(p: Vector2,s: String,size:=16,tint:=INK):
	map.draw_string(g.font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func slug(p: Vector2,s: String,tint: Color):
	map.draw_circle(p,13.0,PAPER,true,-1,true)
	map.draw_circle(p,11.2,tint,true,-1,true)
	var x: float = g.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	caption(p+Vector2(-x*0.5,4.5),s,13,Color.WHITE)

func open_for(game):
	var p: Vector2 = game.street().map_point(game.players[game.my].position)
	rural = prefer_rural or R.Coast.Country.in_country(p)
	regional = rural or prefer_region or game.roster.busy(game) or not Rect2(-R.CORE,R.CORE*2).has_point(p)

func render(view,game):
	map = view
	g = game
	marks.clear()
	addresses.clear()
	attention = -1
	map.draw_style_box(map.paper,Rect2(Vector2.ZERO,map.size))
	caption(Vector2(25,39),"꿀바람 마을",23)
	map.draw_rect(COUNTRY,Color("b2613a" if rural else "32615d"))
	caption(Vector2(218,36),"도심 · 의뢰" if rural else "외곽 드라이브",17,PAPER)
	map.draw_rect(TOGGLE,TEAL)
	caption(Vector2(402,36),"광장 확대   +" if regional else "도심 · 의뢰",17,PAPER)
	caption(Vector2(574,39),"닫기  ×",18,TEAL)
	if rural:
		caption(Vector2(827,40),"쉬어 가는 곳",19,TEAL)
		Drive.draw(self)
		return
	if regional:
		draw_world()
	else:
		draw_centre()
	overlays()
	service_points()
	legend()

func draw_centre():
	map.draw_rect(VIEW,Color("b6d28b"))
	for j in 132:
		var p := Vector2(33+fposmod(j*131.91,616),68+fposmod(j*56.94,496))
		map.draw_circle(p,3.4+fposmod(j*3.04,6.7),Color("9ab97477"),true,-1,true)
	map.draw_rect(Rect2(22,541,644,49),Color("ead098"))
	map.draw_rect(Rect2(at(Vector2(54,-152)),Vector2(28,532)),Color("69b8c1"))
	for i in 41:
		var p := at(Vector2(57+10*fposmod(0.76*i,1.0),-149+i*7.25))
		map.draw_line(p,p+Vector2(4,0),Color("98dbd7"),1.52,true)
	shade(VIEW)
	for obstacle in g.village.index.fixed:
		var centre := at(obstacle[0])
		var w: Vector2 = obstacle[1]
		if not VIEW.grow(-10).has_point(centre):
			continue
		if w.x<0.8 and w.y<0.8 and (obstacle[2].contains("나무") or obstacle[2].contains("시설")):
			fir(centre,Color("548765"),5.35)
		elif w.x>2.6 and w.y>2.04 and w.x<8.45 and w.y<8.45:
			var house := Rect2(centre-w*1.7,w*3.4)
			map.draw_rect(house.grow(1.58),Color("7d715389"))
			map.draw_rect(house,Color("bd7753"))
			map.draw_rect(Rect2(house.position,house.size*Vector2(1,0.45)),Color("eeac6d"))
	for j in 36:
		var tree := Vector2(35+fposmod(j*139.17,606),75+fposmod(j*61.41,472))
		if absf(tree.x-at(Vector2(62,0)).x)<37:
			continue
		for k in 3:
			fir(tree+Vector2(k*7.41,k%2*6.3),Color("659666" if j%2 else "639677"),6.3-k*0.89)
	var park := at(Vector2(0,0))
	map.draw_circle(park,21.3,Color("edc98b"))
	map.draw_circle(park,16.2,PAPER,false,1.7,true)
	map.draw_circle(park,6.83,Color("60b5c8"))
	for x in D.AVENUES:
		street_line(PackedVector2Array([at(Vector2(x,-152)),at(Vector2(x,152))]),12.2)
	for z in D.BRIDGES:
		street_line(PackedVector2Array([at(Vector2(-184,z)),at(Vector2(184,z))]),12.2)
		map.draw_line(at(Vector2(53,z)),at(Vector2(71,z)),Color("bc8251"),16.0,true)
		for i in 8:
			var p := at(Vector2(54+i*2.2,z))
			map.draw_line(p-Vector2(0,6),p+Vector2(0,6),Color("d79d68"),2)
	for row in g.village.layout.rows:
		if row[L.OUT] and VIEW.has_point(at(L.point(row))):
			map.draw_circle(at(L.point(row)),clampf(C.size(row[L.KIND]).length()*0.74,2.0,7.5),Color(C.color(row[L.KIND],row[L.DYE])))
	for zone in [[-176,-132,"바람 목장"],[-54,-131,"솔방울 숲"],[80,-133,"별사탕 언덕"],[-111,15,"톱니 골목"],[-64,120,"모래사장"],[102,40,"파도 부두"]]:
		caption(at(Vector2(zone[0],zone[1])),zone[2],15,TEAL)

func fir(p: Vector2,shade: Color,scale: float):
	map.draw_line(p+Vector2.DOWN*scale*0.1,p+Vector2.DOWN*scale,Color("946248"),scale*0.38)
	map.draw_circle(p+Vector2.DOWN*scale*0.1,scale*0.78,shade.darkened(0.08),true,-1,true)
	map.draw_circle(p+Vector2.UP*scale*0.3,scale*0.63,shade,true,-1,true)

func miniature(rect: Rect2,id: int,tint: Color):
	var w := rect.size.x
	var h := rect.size.y
	if h<24 or w<9:
		return
	var mid := rect.get_center()
	var inset := minf(7.0,w*0.33)
	var snow := id in [26,27]
	var dock := id in [20,24,25,34,35,48]
	var orchard := id in [22,23,28,29,30,31,49]
	if dock:
		map.draw_rect(rect.grow(-1),Color("85c9d0"))
		map.draw_rect(Rect2(Vector2(mid.x-1.73,rect.position.y+5),Vector2(3.46,h-8)),Color("d4985c"))
		for k in 3:
			var y := rect.position.y+9.0+k*(h-27.0)/3.0
			map.draw_line(Vector2(mid.x-(inset-1),y),Vector2(mid.x+(inset-1),y),PAPER,1.35)
		return
	var ground := Color("eaf8ef" if snow else "8bbd76" if orchard else "f0d39e")
	map.draw_rect(rect.grow(-1.23),ground)
	if w>18 and h>39:
		for k in [0,1,2]:
			var px := rect.position.x+5 if k!=1 else rect.end.x-5
			fir(Vector2(px,rect.position.y+5+k*(h-24)*0.43),Color("71a185" if snow else "629663"),3.4)
	var from := rect.position.y+(h-15)*0.5
	var pos := Vector2(mid.x,from)
	if id in [32,33]:
		map.draw_circle(pos,6.0,tint,false,2.13,true)
		for j in 6:
			var point := pos+Vector2.from_angle(TAU*j/6)*6.0
			map.draw_line(pos,point,Color("af714e"),1.1)
			map.draw_circle(point,1.983,Color("ea7947") if j%2==0 else PAPER)
	elif orchard:
		fir(pos,Color("407862"),5.03)
	elif w>=12:
		var r := minf(inset,6.8)
		map.draw_rect(Rect2(pos-Vector2(r*0.81,1),Vector2(r*1.62,r)),Color("fff8e4"))
		map.draw_rect(Rect2(pos+Vector2(-1.16,0.7),Vector2(2.33,r-1.6)),Color("825a44"))
		map.draw_colored_polygon(PackedVector2Array([pos+Vector2(-r,0),pos+Vector2(0,-r*0.89),pos+Vector2(r,0)]),tint)

func street_line(points: PackedVector2Array,width: float):
	map.draw_polyline(points,Color("ae9e80"),width+1.54,true)
	map.draw_polyline(points,Color("fff1ce"),width,true)
	if width>7:
		map.draw_dashed_line(points[0],points[-1],Color("d6b375"),1.27,5.1,true)

func shade(area: Rect2):
	map.draw_texture_rect(Surfaces.paper(),area,false,Color(0.89,0.94,0.83,0.19))

func draw_world():
	R.Coast.prepare()
	if not island:
		for p in R.Coast.shore:
			island.append(at(p))
		for p in R.Coast.Islet.coast: pearl.append(at(p))
		for road in R.Coast.roads:
			var curve := PackedVector2Array()
			for p in road:
				curve.append(at(p))
			winding.append(curve)
	map.draw_rect(WIDE,Color("57aeb9"))
	map.draw_polyline(island,Color("6ebdc1"),23,true)
	map.draw_polyline(island,Color("95d4ca"),18,true)
	map.draw_polyline(island,Color("d6eee0"),11,true)
	map.draw_colored_polygon(island,Color("add086"))
	map.draw_polyline(island,Color("f6dc98"),6,true)
	map.draw_polyline(pearl,Color("92d7cd"),16,true)
	map.draw_colored_polygon(pearl,Color("acd78c"))
	map.draw_polyline(pearl,Color("f6dc98"),5,true)
	for p in [Vector2(616,-425),Vector2(-540,409),Vector2(812,132),Vector2(-927,-142),Vector2(211,574),Vector2(-361,-201)]:
		for j in 7:
			var patch := at(p)+Vector2(18*cos(j),15*sin(j))
			map.draw_circle(patch,19+j%3*6,Color("699c5921"),true,-1,true)
	for patch in R.Coast.fields:
		var strip := PackedVector2Array()
		for edge in patch.outline:
			strip.append(at(edge))
		map.draw_colored_polygon(strip,Color(R.Coast.FIELD_TINT[patch.kind]))
		for j in [0.23,0.5,0.77]:
			map.draw_line(strip[0].lerp(strip[3],j),strip[1].lerp(strip[2],j),Color("ffebb296"),0.92,true)
	for j in 508:
		var world := Vector2(fposmod(211.71*j,2220.0)-1110, fposmod(j*146.74,1432.0)-716)
		var p := at(world)
		if Geometry2D.is_point_in_polygon(world,R.Coast.shore) or R.Coast.Islet.district(world):
			if absf(world.x-62)>24:
				fir(p,Color("6d9e75" if world.y<0 else "83b573"),3.92 if j%5 else 5.48)
		else:
			map.draw_line(p,p+Vector2(5,0),Color("a5ddd9"),1.3,true)
	map.draw_line(at(Vector2(62,-583)),at(Vector2(62,565)),Color("72bec3"),6.57,true)
	shade(WIDE)
	var core := Rect2(at(-R.CORE),2*R.CORE*SCALE)
	map.draw_rect(core,Color("e3d293"))
	# The bridge mouths stay visible on the larger city detail sheet.
	for link in R.Coast.Country.crossed:
		var begin := at(link[0])
		var dir: Vector2 = link[2]
		var tip := begin
		for j in range(4,219,4):
			if not WIDE.grow(-13.).has_point(begin+dir*j):
				break
			tip = begin+dir*j
		if tip.distance_to(begin)>12.:
			map.draw_line(begin,tip,Color("ab6540"),5.24,true)
			map.draw_line(begin,tip,Color("ffe7a4"),3.32,true)
			map.draw_colored_polygon(PackedVector2Array([tip+dir*6.1,tip-dir*4.8+dir.orthogonal()*5.43,tip-dir*4.8-dir.orthogonal()*5.43]),Color("b2613a"))
	for curve in winding:
		street_line(curve,3.36)
	for lane in R.MERIDIANS+R.CENTRAL:
		var lo: int = R.STREETS[0 if lane in R.MERIDIANS else 1]
		var hi: int = R.STREETS[-1 if lane in R.MERIDIANS else -2]
		street_line(PackedVector2Array([at(Vector2(lane,lo)),at(Vector2(lane,hi))]),3.48)
	for z in R.CROSSINGS+R.Coast.WATER_GATES:
		if z in R.CROSSINGS:
			var right := 195 if z in R.LINKS else 670
			street_line(PackedVector2Array([at(Vector2(-right,z)),at(Vector2(right,z))]),3.48)
		map.draw_line(at(Vector2(51,z)),at(Vector2(73,z)),Color("af7251"),4,true)
	var port := at(R.Coast.Islet.WEST)
	var pier := at(R.Coast.Islet.EAST)
	map.draw_dashed_line(port,pier,PAPER,2.5,4.)
	for dock in R.Coast.Islet.PIER:
		map.draw_circle(at(dock),4.2,PAPER)
		map.draw_circle(at(dock),3.1,Color("206c8a"))
		marks.append([Rect2(at(dock)-Vector2.ONE*6,Vector2.ONE*12),at(dock),dock])
	var quay := Rect2(at(Vector2(928,-546)),Vector2(65,20))
	map.draw_rect(quay,PAPER)
	caption(quay.position+Vector2(5,15),"달조개섬",14,TEAL)
	marks.append([quay,at(R.Coast.Islet.LIGHT),R.Coast.Islet.LIGHT])
	for place in R.Coast.STOPS:
		var marker := at(place[1])
		var shift := Vector2(7,5)
		if place[1].x>660:
			shift = Vector2(-79,5)
		elif place[1].x< -700:
			shift = Vector2(9,1)
		elif place[1].y<0:
			shift = Vector2(-31,-10)
		elif place[1].y>500:
			shift = Vector2(-32,17)
		var rect := Rect2(marker+shift-Vector2(3,12),Vector2(73,17))
		map.draw_rect(rect,Color("fff8e5ec"))
		map.draw_circle(marker,6.1,Color("fff8e5"))
		map.draw_circle(marker,4.7,TEAL)
		caption(marker+shift,place[0],12,TEAL)
		marks.append([rect,marker,place[1]])
	for row in g.village.layout.rows:
		if row[L.OUT]:
			map.draw_circle(at(L.point(row)),1.497,Color(C.color(row[L.KIND],row[L.DYE])))
	var pointer: Vector2 = map.get_local_mouse_position()
	attention = address_at(pointer)
	for row in R.ROWS.size():
		var tint := Color(R.PALETTE[row])
		for id in R.ROWS[row]:
			var box := R.plot(id)
			var rect := Rect2(at(box.position),box.size*SCALE)
			var pt := at(R.gate(id))+Vector2.UP*6
			var unit = g.roster.find_job(g,id)
			var active: bool = unit!=null
			var hover: bool = attention==id
			var color := (Color("af5033") if unit.hub else TEAL) if active else tint
			map.draw_rect(rect,color.lightened(0.68))
			miniature(rect,id,color)
			if active or hover:
				map.draw_rect(rect.grow(2.5),PAPER,false,3.7)
				map.draw_circle(pt,13.2,PAPER,true,-1,true)
			map.draw_rect(rect,color,false,2.41 if active or hover else 0.96)
			map.draw_line(pt,at(R.road(id)),color,1.762,true)
			map.draw_circle(pt,10.5 if active else 9.7,color,true,-1,true)
			if active:
				caption(pt+Vector2(-4.75,5),"B" if unit.hub else "A",14,PAPER)
			else:
				caption(pt+Vector2(-7.25,4.25),"%02d"%(id+1),12,PAPER)
			addresses.append([rect,pt,R.gate(id)+Vector2.DOWN*R.BAY,id])
	caption(at(Vector2(-115,-119)),"광장 · 주민",14,TEAL)
	var north := Vector2(57,111)
	map.draw_circle(north,21,Color("f7f5dcdf"),true,-1,true)
	map.draw_colored_polygon(PackedVector2Array([north+Vector2(0,-16),north+Vector2(8,9),north+Vector2(0,4),north+Vector2(-8,9)]),TEAL)
	caption(Vector2(52,85),"N",14,PAPER)
	var scale_bar := Vector2(43,514)
	map.draw_line(scale_bar,scale_bar+Vector2.RIGHT*200*SCALE,PAPER,3)
	for j in 3:
		var tick := scale_bar+Vector2.RIGHT*100*SCALE*j
		map.draw_line(tick,tick-Vector2.UP*6,PAPER,2)
	caption(scale_bar+Vector2(9,-7),"200 m",14,Color.WHITE)
	caption(Vector2(641,89),"해안 순환로  ·  %.2f km"%(R.Coast.loop_length/1000),15,Color.WHITE)
	caption(Vector2(652,110),"전망대 6곳",14,PAPER)
	for index in D.FOLK.size():
		var p := at(D.FOLK[index][2])
		map.draw_circle(p,2.76,Color("885f43"),true,-1,true)
	if core.has_point(pointer):
		map.draw_rect(core,TEAL,false,1.5)
	var id: int = attention if attention>=0 else street.job_id()
	if id>=0:
		caption(Vector2(28,569),R.address(id)+"    ·    "+R.M.TITLE[id],18,INK)
		caption(Vector2(28,592),R.list_text(id),15,TEAL)
	else:
		caption(Vector2(28,569),g.binds.label("route")+"  ·  두 의뢰 길 안내 전환" if g.roster.count(g)==2 else "번지에 마우스를 올려 주소와 대여 목록을 확인해요",17,INK)
		caption(Vector2(28,592),"목적지 클릭  ·  길 표시      마을 주민에게 말을 걸어 의뢰를 받아요",15,TEAL)

func overlays():
	var area := WIDE if regional else VIEW
	var office: Vector2 = g.street().art.belt.depot_at
	var centre := at(office)
	var path = street.path
	if regional and street.ticket>=0 and street.needs_pickup(g.my):
		var id: int = street.job_id()
		if preview_id!=id or preview_base!=office:
			preview_id = id
			preview_base = office
			preview_trip = path.trace(office,R.gate(id)+Vector2.DOWN*R.BAY,R.road(id))
		for j in range(1,preview_trip.size()):
			map.draw_dashed_line(at(preview_trip[j-1]),at(preview_trip[j]),Color("ab5a33"),2.35,5.0)
	if area.has_point(centre):
		map.draw_circle(centre,10 if regional else 13,TEAL,true,-1,true)
		caption(centre+Vector2(-7,5),"출",14,PAPER)
		var tag := centre+Vector2(41,12) if regional else centre+Vector2(6,-32)
		if regional and office==R.ANNEX:
			tag = centre+Vector2(-57,-27)
		if regional:
			map.draw_line(centre+Vector2(0,-7),tag+Vector2(3,-12),TEAL,1.6,true)
		var tag_box := Rect2(tag-Vector2(5,14),Vector2(70,20))
		map.draw_rect(tag_box,TEAL)
		caption(tag,"출동 창고",13,PAPER)
		marks.append([tag_box,centre,office])
	var route: PackedVector2Array = street.path.route
	if route.size()>1:
		for j in range(1,route.size()):
			var a := at(route[j-1]).clamp(area.position,area.end)
			var b := at(route[j]).clamp(area.position,area.end)
			if a.distance_squared_to(b)<1:
				continue
			map.draw_line(a,b,Color("fff7df"),5.42,true)
			map.draw_line(a,b,Color("d65832"),3.017,true)
	var dest: Vector2 = street.path.destination
	if dest.is_finite() and area.has_point(at(dest)):
		map.draw_circle(at(dest),15,Color("bd3c2c"),false,2.82,true)
	for room in [g,g.roster.second]:
		if not room or not room.street():
			continue
		var s = room.street()
		for rig in s.rigs:
			var car := at(s.map_point(s.road_body(rig).position))
			if area.has_point(car):
				var ext: Vector2 = Vector2.ONE*(2.84 if regional else 4)
				map.draw_rect(Rect2(car-ext,ext*2),Color("475465") if rig.machine_id not in s.drivers else (Color("af5033") if room.hub else TEAL))
	for i in 2:
		var actor: Node3D = g.players[i]
		var pt := at(g.street().map_point(actor.position))
		if not area.has_point(pt):
			continue
		map.draw_circle(pt,7.9,INK,true,-1,true)
		map.draw_circle(pt,6.0,Color(g.COATS[i]),true,-1,true)
		map.draw_line(pt,pt+g.street().flat(actor.basis.z)*12,INK,2)

func service_points():
	var extent := WIDE if regional else VIEW
	var origin: Vector2 = street.map_point(street.here(g.my))
	for station in Fuel.list(g):
		if rural!=R.Coast.Country.in_country(station[0]):
			continue
		var p := at(station[0])
		if not extent.grow(-5).has_point(p):
			continue
		var radius := 7.7 if regional else 10.5
		var tint := Color("b34d26" if not station[3] else "266d61")
		map.draw_circle(p,radius+1.7,PAPER,true,-1,true)
		map.draw_circle(p,radius,tint,true,-1,true)
		var icon := p-Vector2(2.0,0.0)
		map.draw_rect(Rect2(icon-Vector2(2.9,4.84),Vector2(5.81,9.68)),PAPER)
		map.draw_rect(Rect2(icon-Vector2(2,3.82),Vector2(4,3.3)),tint)
		map.draw_line(icon+Vector2(-3.66,4.7),icon+Vector2(3.66,4.7),PAPER,1.2)
		map.draw_polyline(PackedVector2Array([p+Vector2(0,1),p+Vector2(2.8,1),
			p+Vector2(2.8,3.1),p+Vector2(4.38,3.1),p+Vector2(4.38,-1.64),p+Vector2(2.4,-3.67)]),PAPER,1.13,true)
		var area := Rect2(p-Vector2.ONE*(radius+2),Vector2.ONE*(radius+2)*2)
		if area.has_point(map.get_local_mouse_position()):
			var label := (p+Vector2(-54,-35)).clamp(extent.position,extent.end-Vector2(126,22))
			map.draw_rect(Rect2(label,Vector2(126,22)),PAPER)
			caption(label+Vector2(4,16),station[2],14,tint)
		marks.append([area,p,Fuel.approach(station,origin)])

func legend():
	caption(Vector2(694,40),"마을 사람들",22)
	var dealer_box := Rect2(831,15,126,34)
	map.draw_rect(dealer_box,Color("bc592e") if dealer_box.has_point(map.get_local_mouse_position()) else TEAL)
	caption(dealer_box.position+Vector2(12,23),"토크 · 차량 구매",15,PAPER)
	var point := Vector2.INF
	if not regional:
		var stall := at(Fleet.ENTRY)
		point = stall+Vector2(-37,19)
		map.draw_line(stall,point,TEAL,2,true)
		slug(point,"차",TEAL)
	marks.append([dealer_box,point,Fleet.ENTRY])
	for i in D.FOLK.size()+1:
		var casino := i==D.FOLK.size()
		var folk: Array = D.FOLK[i] if not casino else ["별밤","오락실",g.street().flat(g.street().stall),4]
		var pt := at(folk[2])
		# Keep the three markers around the fountain clear of each other.
		if not regional and i in [0,1,8]:
			var adjusted := pt+Vector2(0,-32) if i==0 else pt+Vector2(-34 if i==1 else 42,10)
			map.draw_line(pt,adjusted,TEAL,1.73)
			pt = adjusted
		var shade := Color(D.HUES[folk[3]]).darkened(0.246)
		var label := str(i+1)
		if not regional:
			slug(pt,label,shade)
		else:
			pt = Vector2.INF
		var line := Vector2(852,76+21.25*i) if regional else Vector2(705+213*(i/11),81+43*(i%11))
		var rect := Rect2(line-Vector2(16,10.5),Vector2(263,21)) if regional else Rect2(line-Vector2(15,18),Vector2(207,37))
		if rect.has_point(map.get_local_mouse_position()):
			map.draw_rect(rect,Color("f2e4c8"))
			if regional:
				var pin := at(folk[2])
				map.draw_circle(pin,12.25,PAPER,true,-1,true)
				map.draw_circle(pin,9.35,shade,true,-1,true)
		if regional:
			map.draw_circle(line,6.4,shade,true,-1,true)
		else:
			slug(line,label,shade)
		caption(line+Vector2(21,6),folk[0]+"  ·  "+folk[1],16)
		marks.append([rect,pt,folk[2]])
	for i in 2:
		var p := Vector2(852+110*i,554) if regional else Vector2(703+99*i,568)
		map.draw_circle(p,7,Color(g.COATS[i]))
		caption(p+Vector2(13,5),g.CREW[i]+(" 나" if i==g.my else ""))
	caption(Vector2(843,588) if regional else Vector2(906,574),"우클릭  ·  표시 해제",15,TEAL)
	var pump_box := Rect2(968,15,129,34)
	map.draw_rect(pump_box,Color("943b27") if pump_box.has_point(map.get_local_mouse_position()) else Color("c05a30"))
	caption(pump_box.position+Vector2(13,23),"가까운 주유소",15,PAPER)
	marks.append([pump_box,Vector2.INF,null])

# Some adjacent gates are less than two marker diameters apart. A click
# should always pick the nearest number, regardless of job ID or draw order.
func address_at(p: Vector2) -> int:
	var which := -1
	var best := INF
	for id in R.LOTS:
		var centre := at(R.gate(id))+Vector2.UP*6
		var distance := p.distance_squared_to(centre)
		if distance<=144 and distance<best:
			best = distance
			which = id
		elif best==INF and R.plot(id).has_point((p-WIDE.get_center())/SCALE):
			which = id
	return which

func click(p: Vector2,button: int):
	if not g:
		return
	if button==MOUSE_BUTTON_RIGHT:
		street.goal = Vector3.INF
		return
	if button!=MOUSE_BUTTON_LEFT:
		return
	if CLOSE.has_point(p):
		map.enlarged = false
		return
	if COUNTRY.has_point(p) or (rural and Drive.CITY.has_point(p)):
		rural = not rural
		prefer_rural = rural
		regional = true
		prefer_region = true
		map.queue_redraw()
		return
	if TOGGLE.has_point(p):
		rural = false
		prefer_rural = false
		regional = not regional
		prefer_region = regional
		map.queue_redraw()
		return
	for mark in marks:
		if mark[0].has_point(p) or (mark[0].size.x>26 and p.distance_to(mark[1])<14):
			var target: Vector2 = mark[2] if mark[2]!=null else Fuel.nearest(g.current(g.my),street.map_point(street.here(g.my))).point
			street.goal = D.point(target)
			map.enlarged = false
			return
	if rural:
		if WIDE.has_point(p):
			var location := (p-WIDE.get_center())/Drive.SCALE
			if R.Coast.contains(location):
				street.goal = D.point(location)
				map.enlarged = false
		return
	if regional:
		var selected := address_at(p)
		for marker in addresses:
			if selected==marker[3]:
				if g.roster.find_job(g,marker[3]):
					g.request("track/"+str(marker[3]))
				else:
					street.goal = D.point(marker[2])
				map.enlarged = false
				return
		if Rect2(at(-R.CORE),R.CORE*2*SCALE).has_point(p):
			regional = false
			prefer_region = false
			map.queue_redraw()
			return
		if WIDE.has_point(p):
			var dest := (p-WIDE.get_center())/SCALE
			if not R.Coast.contains(dest):
				return
			street.goal = D.point(dest)
	elif VIEW.has_point(p):
		street.goal = D.point((p-VIEW.get_center())/1.75)
	map.enlarged = false
