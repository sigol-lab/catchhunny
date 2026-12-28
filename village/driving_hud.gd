extends Control
## North-up inset. Use the same road graph, route and world datum as M.
const Fuel = preload("res://village/fuel.gd")
const Readout = preload("res://jobs/rig_readout.gd")
const PAPER := Color("fff6df")
const MINT := Color("6ce6be")
const AMBER := Color("ffbd56")
const DARK := Color("142d36ee")
const C := Vector2(92,96)
var g
var cooldown := 0.0
var skin := StyleBoxFlat.new()
var center := Vector2.ZERO
var zoom := 1.0
var cached_at := Vector2.INF
var nearby := []
var gauge := {}
var gauge_bounds := Rect2()
var last_operator := -1
var last_map := 0
var cargo := preload("res://village/cargo_note.gd").new()
var sample_time := 0.
var expanded := false
var cargo_card := Control.new()
var details := false

func fold_cargo():
	details = false
	cargo_card.hide()

func cargo_input(e: InputEvent):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		cargo_card.accept_event()
		details = not details
		position_cargo()
		queue_redraw()

func position_cargo():
	var y := (12. if expanded else 100.)-42.
	var x := size.x-174.-(181. if not gauge.is_empty() else 0.)
	cargo_card.position = Vector2(x,y-(80. if details else 0.))
	cargo_card.size = Vector2(174,115 if details else 35)
	cargo_card.show()

func draw_cargo():
	if not cargo_card.visible: return
	var card := cargo_card.position
	if details:
		box(Rect2(card,Vector2(174,90)),DARK)
		var p := card+Vector2(11,10)
		box(Rect2(p,Vector2(53,59)),Color("345156"))
		draw_line(p+Vector2(8,11),p+Vector2(45,11),MINT,3.)
		var pin_at := p+Vector2(26.5,34.)
		draw_circle(pin_at,5,PAPER,false,1.3,true)
		if cargo.loose:
			var delta: Vector2 = cargo.shift.limit_length(.38)*44.
			draw_line(pin_at,pin_at+delta,AMBER,2.5,true)
			draw_circle(pin_at+delta,4.,AMBER,true,-1,true)
		text(card+Vector2(76,24),"화물  %d개"%cargo.total,14,PAPER,93)
		text(card+Vector2(76,46),"고정  %d개"%(cargo.total-cargo.loose),13,MINT,93)
		text(card+Vector2(76,65),"풀림  %d개"%cargo.loose,13,AMBER,93)
		card.y += 80.
	box(Rect2(card,Vector2(174,35)),AMBER)
	var ink := Color("472c16")
	var line: String = cargo.line()
	var sz := 13 if g.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>139. else 14
	text(card+Vector2(10,23),line,sz,ink,141)
	var tip := card+Vector2(157,17)
	var dy := 3. if details else -3.
	draw_polyline(PackedVector2Array([tip+Vector2(-5,-dy),tip+Vector2(0,dy),tip+Vector2(5,-dy)]),ink,2.,true)


func setup(game):
	g = game
	mouse_filter = MOUSE_FILTER_IGNORE
	g.ui.add_child(self)
	add_child(cargo_card)
	cargo_card.mouse_filter = MOUSE_FILTER_STOP
	cargo_card.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	cargo_card.gui_input.connect(cargo_input)
	fold_cargo()
	position = Vector2(16,504)
	size = Vector2(1248,198)
	skin.set_corner_radius_all(14)
	skin.shadow_size = 4
	skin.shadow_color = Color("0a1c223a")
	hide()

func clear_toolbar(open: bool):
	# Translate the inset, speed and turn guidance together, leaving
	# the player's dot in the centre and the gear panel above navigation.
	var top := 444. if open else 504.
	if position.y!=top: position.y = top

func route_for(u,pn: int):
	var town = u.street()
	if not town: return null
	var selected = g.roster.selected(g,pn)
	if not town.goal.is_finite() and selected!=u and selected.street() and selected.street().ticket>=0:
		return selected.street().path
	return town.path

func refresh(dt: float):
	var was := visible
	var u = g.current(g.my)
	visible = g.hand_available() and not g.minimap.enlarged and (u.seat[g.my] or (u.street() and u.on_road(g.my)))
	if not visible:
		if was: cargo.sample(null,null,0.)
		fold_cargo()
		gauge.clear()
		gauge_bounds = Rect2()
		return
	sample_time += dt
	cooldown -= dt
	if not was or cooldown<=0 or last_operator!=g.my:
		if last_operator!=g.my: fold_cargo()
		last_operator = g.my
		cooldown = .05
		var body = u.mounted_body(g.my) if u.seat[g.my] else null
		if not body or body.get_instance_id()!=cargo.key: fold_cargo()
		cargo.sample(u,body,sample_time)
		sample_time = 0.
		gauge = Readout.status(body,g.my,g.binds) if body and body!=u.truck else {}
		var path = route_for(u,g.my) if u.on_road(g.my) else null
		var nav: bool = path!=null and path.route.size()>1
		expanded = nav
		gauge_bounds = Rect2(size.x-174.,-58. if nav else 30.,174,61) if gauge else Rect2()
		if body and (cargo.lost>0. or (cargo.loose and (details or cargo.danger>.35 or gauge.is_empty()))):
			position_cargo()
		else: fold_cargo()
		queue_redraw()

func box(rect: Rect2,color: Color):
	skin.bg_color = color
	draw_style_box(skin,rect)

func text(p: Vector2,msg: String,sz: int,col:=PAPER,width:=160):
	draw_string(g.font,p,msg,HORIZONTAL_ALIGNMENT_LEFT,width,sz,col)

func pin(p: Vector2) -> Vector2:
	return C+(p-center)*zoom

func stroke(a: Vector2,b: Vector2,width: float,col: Color):
	var v := pin(a)-C
	var d := pin(b)-C-v
	var length := d.length()
	if length<0.01: return
	d /= length
	var mid := -v.dot(d)
	var span := 76.*76.-(v+d*mid).length_squared()
	if span<=0: return
	var start := maxf(0.,mid-sqrt(span))
	var end := minf(length,mid+sqrt(span))
	if start<end:
		draw_line(C+v+d*start,C+v+d*end,col,width,true)

# Ignore the short perpendicular projection from a lane to its centreline.
static func next_turn(route: PackedVector2Array,here: Vector2,heading: Vector2) -> Array:
	var last := here
	var incoming := heading
	var meters := 0.0
	for i in range(1,route.size()):
		var v := route[i]-last
		last = route[i]
		if v.length()<0.5 or (i==1 and route.size()>2 and v.length()<5.0):
			continue
		var angle := incoming.angle_to(v)
		if absf(angle)>2.55:
			return ["유턴",meters,2]
		if absf(angle)>0.73 and (meters>0.0 or v.length()>3.0):
			return ["우회전" if angle>0 else "좌회전",meters,1 if angle>0 else -1]
		meters += v.length()
		incoming = v.normalized()
	return ["목적지",meters,0]

func guide(path,heading: Vector2,speed: float):
	var info := next_turn(path.route,center,heading)
	var remain: float = path.remaining
	var close := remain<5.0
	var dist: float = info[1]
	var turn: int = info[2]
	var soon := dist<maxf(18.,speed*3.0)
	var ink := AMBER if soon else MINT
	if not g.current(g.my).seat[g.my]: box(Rect2(186,12,174,79),DARK)
	var p := Vector2(211,47)
	var points := PackedVector2Array([p+Vector2(0,15),p+Vector2(0,-14)])
	if turn==2:
		points = PackedVector2Array([p+Vector2(9,15),p+Vector2(9,-12),p+Vector2(-9,-12),p+Vector2(-9,8)])
	elif turn:
		points = PackedVector2Array([p+Vector2(-7*turn,15),p+Vector2(-7*turn,-8),p+Vector2(12*turn,-8)])
	if close:
		draw_circle(p,10,ink,false,4,true)
	else:
		draw_polyline(points,ink,4,true)
		var tip := points[-1]
		var d := points[-2].direction_to(tip)
		draw_colored_polygon([tip+d*6,tip-d*5+d.orthogonal()*7,tip-d*5-d.orthogonal()*7],ink)
	var instruction := "지금 "+str(info[0]) if turn and dist<2. else "유턴  %d m"%roundi(dist) if turn==2 else "%d m"%roundi(dist)
	text(Vector2(237,37),"도착" if close else instruction,19 if instruction.length()<9 else 16,ink,120)
	text(Vector2(237,58),"도움 요청" if g.life.radio.followed>=0 else path.caption,13,PAPER,116)
	text(Vector2(237,77),"남은 거리  %d m"%roundi(remain),12,Color("bfdbd7"),116)

func draw_gauge():
	if gauge.is_empty(): return
	var p := gauge_bounds.position
	var tone := AMBER if gauge.level==Readout.CAUTION else MINT if gauge.level==Readout.READY else PAPER
	box(gauge_bounds,DARK)
	draw_circle(p+Vector2(15,17),3.3,tone,true,-1,true)
	text(p+Vector2(26,22),gauge.title,14,tone,143)
	text(p+Vector2(12,42),gauge.line,13,Color("e2efe7"),152)
	if gauge.fraction>=0:
		var a := p+Vector2(13,51)
		draw_line(a,a+Vector2(146,0),Color("49616a"),3)
		if gauge.fraction>0.:
			draw_line(a,a+Vector2(146*gauge.fraction,0),AMBER if gauge.fraction>.92 else MINT,3)

func driver_label(unit,pn: int,body) -> String:
	if body!=unit.truck:
		if body.dynamics.mode==body.dynamics.FLIGHT: return "공중"
		if body.dynamics.mode!=body.dynamics.ROAD or body.pinned: return "조작 대기"
		if body.operating: return "작업 기어"
	if not unit.mounted_driver(pn): return "동승 중"
	var cab = unit.controls_cab if body==unit.truck else body.controls_cab
	if not cab.motorized: return "자유 주행"
	if not cab.running(): return "시동 꺼짐"
	if cab.locked(): return "잠금"
	return "" if body==unit.truck or body.can_boost() else "저속 주행"

func _draw():
	if not visible: return
	var pn: int = g.my
	var u = g.current(pn)
	var driving: bool = u.seat[pn]
	var road: bool = u.street()!=null and u.on_road(pn)
	var body = u.mounted_body(pn) if driving else u.players[pn]
	var speed: float = (u.speed if body==u.truck else body.speed) if driving else 0.
	var front: Vector3 = -body.global_basis.z if driving else -g.cam.global_basis.z
	if driving and body!=u.truck and body.dynamics.supported():
		var carrier = body.dynamics.support(body)
		if carrier:
			speed = carrier.speed
			front = -carrier.global_basis.z
	var heading := Vector2(front.x,front.z).normalized()
	if driving:
		draw_gauge()
		var pos := Vector2(size.x-174,100)
		if expanded:
			box(Rect2(pos-Vector2(0,88),Vector2(174,168)),DARK)
			draw_line(pos+Vector2(13,-3),pos+Vector2(161,-3),Color("598580"),1.4)
		else: box(Rect2(pos,Vector2(174,80)),DARK)
		draw_cargo()
		text(pos+Vector2(12,36),str(roundi(absf(speed)*3.6)),30)
		text(pos+Vector2(82,33),"km/h",13,MINT)
		var cab = u.controls_cab if body==u.truck else body.controls_cab
		var gear: String = cab.GEARS[cab.gear] if cab.gear!=cab.AUTO else ("R" if speed<-.05 else "D" if speed>.05 else "–")
		text(pos+Vector2(135,33),gear,16,AMBER)
		var fuel: float = clampf(cab.fuel,0,100)
		text(pos+Vector2(13,57),"연료 %d%%"%roundi(fuel) if cab.motorized else "무동력",12,AMBER if fuel<20 else PAPER)
		text(pos+Vector2(83,57),driver_label(u,pn,body),12,MINT,80)
		draw_line(pos+Vector2(14,67),pos+Vector2(152,67),Color("49616a"),4)
		draw_line(pos+Vector2(14,67),pos+Vector2(14+1.38*fuel,67),AMBER if fuel<20 else MINT,4)
	if not road: return
	var s = u.street()
	center = s.map_point(body.position)
	zoom = 1.35/(1.+absf(speed)*.036)
	draw_circle(C,86,DARK,true,-1,true)
	draw_circle(C,79,Color("aecf9b"),true,-1,true)
	if last_map!=s.get_instance_id() or center.distance_squared_to(cached_at)>900.:
		last_map = s.get_instance_id()
		cached_at = center
		nearby.clear()
		for link in s.path.nearby_links(center):
			if Geometry2D.get_closest_point_to_segment(center,link[2],link[3]).distance_squared_to(center)<40000.:
				nearby.append(link)
	if absf(center.x-62)<180.:
		for i in range(52,73,2):
			stroke(Vector2(i,-583),Vector2(i,565),zoom*2.3,Color("4e9eb6"))
	for link in nearby:
		stroke(link[2],link[3],9,Color("739b7d"))
	for link in nearby: stroke(link[2],link[3],6,Color("fff5dd"))
	for rig in s.rigs:
		var vehicle = s.road_body(rig)
		if vehicle==body or not vehicle.visible: continue
		var marker := pin(s.map_point(vehicle.position))
		if marker.distance_to(C)<72:
			draw_rect(Rect2(marker-Vector2(3,4),Vector2(6,8)),DARK)
			draw_rect(Rect2(marker-Vector2(2,3),Vector2(4,6)),PAPER)
	for npc in s.residents:
		var spot := pin(s.map_point(npc.position))
		if spot.distance_to(C)<72:
			draw_circle(spot,4.2,Color("724b2e"))
			draw_circle(spot,3.,Color("ffc087"))
	var depot := pin(s.art.belt.depot_at)
	if depot.distance_to(C)<69:
		draw_circle(depot,9,DARK)
		text(depot+Vector2(-6,4),"창",11,MINT)
	var path = route_for(u,pn)
	if path.route.size()>1:
		for w in [6,4]:
			for i in range(1,path.route.size()):
				stroke(center if i==1 else path.route[i-1],path.route[i],w,AMBER if w==4 else Color("a8552e"))
		var dest := pin(path.destination)
		if dest.distance_to(C)<74: draw_circle(dest,6,AMBER)
		else:
			# A separate inner pointer stays clear of a partner at the rim.
			var v := C.direction_to(dest)
			var arrow := C+v*58.
			draw_circle(arrow,7.,DARK,true,-1,true)
			draw_colored_polygon([arrow+v*5.,arrow-v*3.+v.orthogonal()*4.,arrow-v*3.-v.orthogonal()*4.],AMBER)
		draw_set_transform(Vector2(size.x-360,0))
		guide(path,heading,absf(speed))
		draw_set_transform(Vector2.ZERO)
	for pump in Fuel.list(g):
		var point := pin(pump[0])
		if point.distance_to(C)<70:
			draw_circle(point,8,DARK)
			text(point+Vector2(-4,4),"F",11,AMBER)
	var mate: Vector2 = g.life.radio.where(1-pn)
	draw_circle(C+Vector2(0,-75),10,DARK,true,-1,true)
	text(C+Vector2(-5,-71),"N",12)
	draw_circle(C,12,DARK,true,-1,true)
	draw_colored_polygon([C+heading*11,C-heading*7+heading.orthogonal()*7,C-heading*4,C-heading*7-heading.orthogonal()*7],Color(g.COATS[pn]))
	if mate.is_finite():
		var vector := (mate-center)*zoom
		var v := vector.normalized()
		var distant := vector.length()>=73.
		if vector.length()<13.: vector = Vector2(14,4)
		var at := C+vector.limit_length(74.)
		draw_circle(at,10 if distant else 7,DARK,true,-1,true)
		draw_circle(at,8 if distant else 5,Color(g.COATS[1-pn]),true,-1,true)
		if distant: draw_polyline(PackedVector2Array([at-v*2.+v.orthogonal()*4.,at+v*3.,at-v*2.-v.orthogonal()*4.]),DARK,2.5,true)
