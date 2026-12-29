extends Control

# All symbols are projected from the live world. North is negative Z.
var host
var g:
	get:
		return host.current(host.my) if host else null
var atlas := preload("res://village/atlas.gd").new()
var enlarged := false
var wide := false

func town_map() -> bool:
	return g.street()!=null and (g.job==g.Job.VILLAGE or wide or g.on_road(g.my))
var paper := StyleBoxFlat.new()
var offset := Vector2.ZERO
var focus := Vector2(0,-27.5)
var zoom := 3.0
const INK := Color("523d36")

func setup(game) -> void:
	host = game
	host.ui.add_child(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.bg_color = Color("fff9ebf4")
	paper.set_corner_radius_all(18)
	paper.shadow_size = 4
	paper.shadow_color = Color("36172835")
	hide()

func at(v: Vector3) -> Vector2:
	return offset+(Vector2(v.x,v.z)-focus)*zoom

var redraw_in := 0.0

func update_map(dt := 0.0) -> void:
	var opened := not visible
	visible = enlarged and host.hud.visible and (g.street_plot or g.moving_job() or (g.field_job() and g.site)) and not host.ledger.visible and not host.board.visible and not host.album.screen.visible
	if not visible:
		return
	redraw_in -= dt
	if not opened and dt>0 and redraw_in>0.00001:
		return
	redraw_in = 0.05
	if town_map():
		mouse_filter = Control.MOUSE_FILTER_STOP
		size = Vector2(1140,608)
		scale = Vector2.ONE*1.065
		position = (Vector2(1280,720)-size*scale)*0.5
		queue_redraw()
		return
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale = Vector2.ONE
	size = Vector2(440,516)
	position = Vector2(1260-size.x,113)
	if g.street_plot:
		var lot: Array = atlas.R.LOTS[g.job]
		focus = Vector2(0,(lot[2]+22.0-lot[1])*0.5)
		zoom = minf((size.y-100)/(lot[1]+lot[2]+22.0),(size.x-54)/(maxf(16.0,lot[0])*2))
	elif g.field_job():
		focus = Vector2.ZERO
		zoom = minf((size.y-98)/(g.site.area.y*2),(size.x-52)/(g.site.area.x*2))
	else:
		focus = Vector2(0,-27.5)
		zoom = (size.y-78)/95
	offset = Vector2(size.x*0.5,size.y*0.5+2)
	queue_redraw()

func arrow(v: Vector3, direction: Vector3, col: Color) -> void:
	var pos := at(v)
	if not Rect2(Vector2.ZERO,size).has_point(pos):
		return
	var d := Vector2(direction.x,direction.z).normalized()
	var left := Vector2(-d.y,d.x)
	var points := PackedVector2Array([pos+d*9,pos-d*6+left*4,pos-d*4,pos-d*6-left*4])
	draw_colored_polygon(points,col)
	points.append(points[0])
	draw_polyline(points,INK,1,true)

func _gui_input(event: InputEvent):
	if visible and town_map() and event is InputEventMouseButton and event.pressed:
		atlas.click(event.position,event.button_index)
		accept_event()

func forecourt():
	if not g.street_plot:
		return
	var south: float = atlas.R.LOTS[g.job][2]
	var top := at(Vector3(-10,0,south))
	draw_rect(Rect2(top,Vector2(20,22)*zoom),Color("ead2a6"))
	for i in 2:
		var x := -4.621 if i==0 else 4.621
		draw_rect(Rect2(at(Vector3(x-3.12,0,south+3.93)),Vector2(6.24,12.14)*zoom),Color("8fa399"))
	var tip := at(Vector3(0,0,south+19.5))
	draw_line(tip-Vector2.RIGHT*zoom*9.7,tip+Vector2.RIGHT*zoom*9.7,Color("427768"),2.8)
	draw_string(host.font,tip+Vector2(zoom*10+6,5),"마을길",HORIZONTAL_ALIGNMENT_LEFT,-1,14,INK)
	if g.parked_town:
		for r in g.parked_town.rigs:
			var v: Vector3 = r.position
			if r.visible and g.visit.apron(g,v):
				arrow(v,-r.basis.z,Color("5c6d82"))

func simple_yard():
	var lot: Array = atlas.R.LOTS[g.job]
	draw_style_box(paper,Rect2(Vector2.ZERO,size))
	draw_string(host.font,Vector2(18,30),atlas.R.M.TITLE[g.job],HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
	draw_string(host.font,Vector2(size.x-38,28),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
	draw_rect(Rect2(at(Vector3(-lot[0],0,-lot[1])),Vector2(2*lot[0],lot[1]+lot[2])*zoom),Color("d1dca2"))
	forecourt()
	if g.truck.visible and g.truck.position.y>= -1:
		arrow(g.truck.position,-g.truck.basis.z,Color("288d82"))
	if g.job==g.Job.MOVE:
		draw_circle(at(g.sofa.position),7,Color("d9603d"))
		draw_circle(at(g.RUG),13,Color("b25557"),false,2.7)
	for k in 2:
		if not g.seat[k] and (not g.on_road(k) or g.visit.apron(g,g.players[k].position)):
			var p := at(g.players[k].position)
			draw_circle(p,7,INK)
			draw_circle(p,5.7,Color("ffbc17" if k==0 else "38a7ee"))
	draw_string(host.font,Vector2(18,size.y-16),atlas.R.address(g.job),HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)

func _draw() -> void:
	if g and town_map():
		atlas.render(self,host)
		return
	if g and g.field_job() and g.site:
		draw_field()
		return
	if g and g.street_plot and not g.moving_job():
		simple_yard()
		return
	if not g or not g.route:
		return
	draw_style_box(paper,Rect2(Vector2.ZERO,size))
	draw_string(host.font,Vector2(16,26),"이삿길    %d/%d"%[g.work_done,g.moving_count()],HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
	draw_string(host.font,Vector2(size.x-32,26),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
	var top := at(Vector3(-16,0,-75))
	draw_rect(Rect2(top,Vector2(32,95)*zoom),Color("b7ce96"))
	forecourt()
	draw_rect(Rect2(at(Vector3(-6,0,-75)),Vector2(12,95)*zoom),Color("e3c9a0"))
	for z in [-21,-32,-41]:
		var x := 1.5 if z!=-32 else -16.0
		draw_rect(Rect2(at(Vector3(x,0,z)),Vector2(14.5,1.4)*zoom),Color("aa633f"))
	for i in 8:
		var pos: Vector3 = g.route.room_fronts[i]
		var tint: Color = Color(g.Catalog.LIGHTS[i%4])
		var room: String = g.Catalog.ROOMS[i%4]
		var start := at(pos)+Vector2(0 if pos.x>0 else -9.6,-4.68)*zoom
		draw_rect(Rect2(start,Vector2(9.6,9.36)*zoom),tint)
		if enlarged:
			draw_string(host.font,start+Vector2(58 if pos.x>0 else -103,28),("새집 " if i>=4 else "")+room,HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
	arrow(g.truck.position,-g.truck.basis.z,Color("288d82"))
	for i in 2:
		if g.seat[i] or (g.street_plot and g.on_road(i) and not g.visit.apron(g,g.players[i].position)):
			continue
		var spot := at(g.players[i].position)
		draw_circle(spot,6 if i==g.my else 5,INK)
		draw_circle(spot,4.5 if i==g.my else 3.5,Color(g.COATS[i]))
	draw_string(host.font,Vector2(14,size.y-14),"적재 %d/4    %s"%[g.packed_count(),"고정" if g.straps_on else "풀림"],HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)

func draw_field():
	var site = g.site
	var corner: Vector2 = at(Vector3(-site.area.x,0,-site.area.y))
	draw_style_box(paper,Rect2(Vector2.ZERO,size))
	draw_string(host.font,Vector2(18,28),site.main_title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
	draw_string(host.font,Vector2(size.x-38,28),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
	draw_rect(Rect2(corner,site.area*2*zoom),Color(site.shade))
	forecourt()
	for block in site.ground.get_children():
		if not block is CollisionShape3D or block.disabled or not block.shape is BoxShape3D:
			continue
		if block.position.y<=0 or block.position.y>1.99:
			continue
		var dims := Vector2(block.shape.size.x,block.shape.size.z)*zoom
		draw_set_transform(at(block.position),-block.rotation.y)
		draw_rect(Rect2(-dims*0.5,dims),Color("91674880"))
		draw_set_transform(Vector2.ZERO)
	var pin_index := -1
	for pin in site.pins:
		pin_index += 1
		var pos := at(pin[0])
		var text: String = pin[1]
		var fs := 13 if site.code=="yard" else 14
		var w: float = host.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		var anchor := pos
		if site.code=="yard" and pin_index<12:
			pos.y -= 9+24*(pin_index%2)
			draw_line(anchor,pos+Vector2.UP*2,INK,1.1,true)
		var left := clampf(pos.x-w*0.5,5,size.x-w-5)
		draw_rect(Rect2(Vector2(left-3,pos.y-19),Vector2(w+6,19)),Color("fff9ecdc"))
		draw_string(host.font,Vector2(left,pos.y-5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,INK)
		draw_circle(anchor,3,Color(pin[2]))
	for r in site.rigs:
		if not r.available:
			continue
		arrow(r.position,-r.basis.z,Color(r.tone))
	for k in 2:
		if g.street_plot and g.on_road(k) and not g.visit.apron(g,g.players[k].position):
			continue
		var tone := Color("ffbc17" if k==0 else "38a7ee")
		var pos := at(g.players[k].position)
		draw_circle(pos,6,INK)
		draw_circle(pos,4.5,tone)
		if site.flags[k].is_finite():
			var pt := at(site.flags[k])
			draw_line(pt,pt+Vector2.UP*16,INK,1.8,true)
			draw_rect(Rect2(pt+Vector2.UP*17,Vector2(12,8)),tone)
	draw_string(host.font,Vector2(18,size.y-15),site.tally(g.my),HORIZONTAL_ALIGNMENT_LEFT,size.x-36,15,INK)
