extends Control
const D = preload("res://village/directory.gd")
var editor
var g
const BOX := Rect2(12,24,184,125)
const R = D.Roads

func setup(edit,parent):
	editor = edit
	g = editor.g
	parent.add_child(self)
	size = Vector2(208,177)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func at(v: Vector3) -> Vector2:
	return BOX.get_center()+Vector2(v.x,v.z)*BOX.size/(R.LIMIT*2)

func _draw():
	if not editor.active:
		return
	R.Coast.prepare()
	draw_rect(BOX,Color("77c0c9"))
	draw_texture_rect(R.Coast.Country.chart(),BOX,false)
	for road in R.Coast.Country.roads:
		var strip := PackedVector2Array()
		for p in road:
			strip.append(at(D.point(p)))
		draw_polyline(strip,Color("f8e0ac"),1.0,true)
	var shape := PackedVector2Array()
	for p in R.Coast.shore:
		shape.append(at(D.point(p)))
	draw_colored_polygon(shape,Color("afd28f"))
	var pearl := PackedVector2Array()
	for p in R.Coast.Islet.coast: pearl.append(at(D.point(p)))
	draw_colored_polygon(pearl,Color("afd28f"))
	draw_polyline(shape,Color("f8daa0"),2,true)
	draw_line(at(Vector3(62,0,-583)),at(Vector3(62,0,565)),Color("56b0bb"),2)
	for road in R.Coast.roads:
		var path := PackedVector2Array()
		for p in road:
			path.append(at(D.point(p)))
		draw_polyline(path,Color("fff3cd"),1.32,true)
	for id in R.LOTS:
		var zone := R.plot(id)
		draw_rect(Rect2(at(D.point(zone.position)),zone.size*BOX.size/(R.LIMIT*2)),Color("bf9f70"))
	for x in R.MERIDIANS:
		draw_line(at(Vector3(x,0,-450)),at(Vector3(x,0,440)),Color("fff3cd"),1.2)
	for z in R.STREETS:
		draw_line(at(Vector3(-670,0,z)),at(Vector3(670,0,z)),Color("fff3cd"),1.2)
	for a in D.FOLK:
		draw_circle(at(D.point(a[2])),1.0,Color("966342"))
	for j in 2:
		draw_circle(at(g.players[j].position+g.street().datum),4.0,Color(g.COATS[j]))
	var p := at(editor.focus)
	var span := Vector2(editor.zoom*0.174,editor.zoom*0.14)
	draw_rect(Rect2(p-span*0.5,span).intersection(BOX),Color("9d4635"),false,2)
	draw_circle(p,2.4,Color("9d4635"))

func _gui_input(e: InputEvent):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		var p: Vector2 = ((e.position-BOX.get_center())*2.0*R.LIMIT/BOX.size).clamp(-D.LIMIT,D.LIMIT)
		editor.focus = D.point(p)
		editor.move_camera()
		accept_event()
