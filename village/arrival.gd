extends Control
## A small itinerary, driven by room state. The moving truck never stands
## for bytes or a percentage we cannot know.
const Graphics = preload("res://village/lettering.gd")
const LABELS := ["초대 연결","마을 확인","도착 준비"]
var game
var phase := 0
var t := 0.
var next := 0.

func setup(g):
	game = g
	position = Vector2(29,228)
	size = Vector2(472,121)
	mouse_filter = MOUSE_FILTER_IGNORE
	g.waiting_ui.add_child(self)
	g.waiting_ui.visibility_changed.connect(refresh)
	g.copy_button.visibility_changed.connect(refresh)
	refresh()

func refresh():
	visible = game.waiting_ui.visible and not game.copy_button.visible
	set_process(visible)
	t = 0.
	next = 0.

func _process(dt: float):
	var stage := 2 if game.awaiting_scene else 0
	if stage==0 and game.cloud:
		match str(game.cloud.phase):
			"ready","loading": stage = 2
			"request","ticket","offer","accepting": stage = 1
	var motion: bool = not game.life.preferences or game.life.preferences.shake>0
	if not motion and stage==phase and t>0.: return
	t += dt
	next -= dt
	if next>0. and stage==phase: return
	phase = stage
	next = .038
	queue_redraw()

func _draw():
	if not game: return
	var path := PackedVector2Array()
	for i in 3:
		var pos := Vector2(58+178*i,54)
		path.append(pos)
		if i>0:
			if i<=phase: draw_line(pos-Vector2(178,0),pos,Color("2a8172"),5.,true)
			else: draw_dashed_line(pos-Vector2(165,0),pos-Vector2(15,0),Color("d6c09f"),3.,7.)
	for i in 3:
		var pos := path[i]
		draw_circle(pos,12.,Color("fff4d5"),true,-1.,true)
		draw_circle(pos,8.,Color("2d7d6d" if i<phase else "e59b34" if i==phase else "d1bb96"),true,-1.,true)
		draw_circle(pos,3.5,Color("fffdf3"),true,-1.,true)
		draw_string(game.font,pos+Vector2(-56,43),LABELS[i],HORIZONTAL_ALIGNMENT_CENTER,112,15,Color("2b6e62" if i<=phase else "8e755f"))
	var at := path[phase]+Vector2(-24,-53)
	if game.life.preferences and game.life.preferences.shake>0:
		at += Vector2(3.*sin(t*2.94),1.71*cos(t*7.21))
	var icon := Graphics.emblem(2)
	if icon: draw_texture_rect(icon,Rect2(at,Vector2(48,48)),false)
