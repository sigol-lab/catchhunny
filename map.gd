extends Control

# All symbols are projected from the live world. North is negative Z.
var g
var enlarged := false
var paper := StyleBoxFlat.new()
var offset := Vector2.ZERO
var zoom := 3.0
const INK := Color("523d36")

func setup(game) -> void:
	g = game
	g.ui.add_child(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.bg_color = Color("fff9ebf4")
	paper.set_corner_radius_all(18)
	paper.shadow_size = 4
	paper.shadow_color = Color("36172835")
	hide()

func at(v: Vector3) -> Vector2:
	return offset+Vector2(v.x,v.z+27.5)*zoom

func update_map() -> void:
	visible = enlarged and g.hud.visible and g.moving_job() and not g.ledger.visible and not g.board.visible and not g.album.screen.visible
	if not visible:
		return
	size = Vector2(440,516)
	position = Vector2(1260-size.x,113)
	zoom = (size.y-78)/95
	offset = Vector2(size.x*0.5,size.y*0.5+2)
	queue_redraw()

func arrow(v: Vector3, direction: Vector3, col: Color) -> void:
	var pos := at(v)
	var d := Vector2(direction.x,direction.z).normalized()
	var left := Vector2(-d.y,d.x)
	var points := PackedVector2Array([pos+d*9,pos-d*6+left*4,pos-d*4,pos-d*6-left*4])
	draw_colored_polygon(points,col)
	points.append(points[0])
	draw_polyline(points,INK,1,true)

func _draw() -> void:
	if not g or not g.route:
		return
	draw_style_box(paper,Rect2(Vector2.ZERO,size))
	draw_string(g.font,Vector2(16,26),"이삿길    %d/20"%g.work_done,HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
	draw_string(g.font,Vector2(size.x-32,26),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
	var top := at(Vector3(-16,0,-75))
	draw_rect(Rect2(top,Vector2(32,95)*zoom),Color("b7ce96"))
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
			draw_string(g.font,start+Vector2(58 if pos.x>0 else -103,28),("새집 " if i>=4 else "")+room,HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
	arrow(g.truck.position,-g.truck.basis.z,Color("288d82"))
	for i in 2:
		if g.seat[i]:
			continue
		var spot := at(g.players[i].position)
		draw_circle(spot,6 if i==g.my else 5,INK)
		draw_circle(spot,4.5 if i==g.my else 3.5,Color("ffc120" if i==0 else "40b7ff"))
	draw_string(g.font,Vector2(14,size.y-14),"적재 %d/4    %s"%[g.packed_count(),"고정" if g.straps_on else "풀림"],HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
