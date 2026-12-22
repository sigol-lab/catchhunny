extends Control
const D = preload("res://village/directory.gd")
var editor
var g
const BOX := Rect2(12,12,184,152)

func setup(edit,parent):
	editor = edit
	g = editor.g
	parent.add_child(self)
	size = Vector2(208,177)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func at(v: Vector3) -> Vector2:
	return BOX.get_center()+Vector2(v.x,v.z)*0.5

func _draw():
	if not editor.active:
		return
	draw_rect(BOX,Color("afd28f"))
	draw_rect(Rect2(12,149,184,15),Color("edce99"))
	draw_rect(Rect2(131,12,8,152),Color("56b0bb"))
	for x in D.AVENUES:
		draw_line(at(Vector3(x,0,-136)),at(Vector3(x,0,136)),Color("fff3cd"),4)
	for z in D.BRIDGES:
		draw_line(at(Vector3(-176,0,z)),at(Vector3(176,0,z)),Color("fff3cd"),4)
	for a in D.FOLK:
		draw_circle(at(D.point(a[2])),2.7,Color("966342"))
	for j in 2:
		draw_circle(at(g.players[j].position),4.0,Color("ffbb36" if j==0 else "3070b6"))
	var p := at(editor.focus)
	var span := Vector2(editor.zoom*0.649,editor.zoom*0.526)
	draw_rect(Rect2(p-span*0.5,span).intersection(BOX),Color("9d4635"),false,2)
	draw_circle(p,2.4,Color("9d4635"))

func _gui_input(e: InputEvent):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		var p: Vector2 = ((e.position-BOX.get_center())*2.0).clamp(-D.LIMIT,D.LIMIT)
		editor.focus = D.point(p)
		editor.move_camera()
		accept_event()
