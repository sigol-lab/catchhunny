extends Control
## The number is the real play time until the next light change.
var g
var box := StyleBoxFlat.new()
var previous := -1
# Client render rate, independent of the physics clock, cap and host.
var fps_on := false
var fps_label := ""
var fps_sample_at := 0
var fps_box := StyleBoxFlat.new()

func setup(game):
	g = game
	game.hud.add_child(self)
	mouse_filter = MOUSE_FILTER_PASS
	position = Vector2(1064,0)
	size = Vector2(184,44)
	box.set_corner_radius_all(16)
	fps_box.bg_color = Color("152d34dc")
	fps_box.set_corner_radius_all(11)
	box.shadow_size = 5
	box.shadow_color = Color("35252031")

func toggle_fps():
	fps_on = not fps_on
	fps_sample_at = 0
	queue_redraw()

func refresh():
	if fps_on:
		var now := Time.get_ticks_msec()
		if now>=fps_sample_at:
			fps_sample_at = now+250
			var fps := Engine.get_frames_per_second()
			var next := "%d FPS"%fps if fps>0 else "– FPS"
			if next!=fps_label:
				fps_label = next
				queue_redraw()
	var second := floori(g.calendar.seconds)
	if second!=previous:
		previous = second
		var clock = g.calendar
		tooltip_text = "%s · 지금 %s   /   다음 %s"%[clock.SEASONS[clock.season()],clock.SKY_NAMES[clock.weather()],clock.SKY_NAMES[clock.weather(1)]]
		queue_redraw()

func _draw():
	if fps_on:
		draw_style_box(fps_box,Rect2(-106,6,96,32))
		draw_string(g.font,Vector2(-106,27),fps_label,HORIZONTAL_ALIGNMENT_CENTER,96,16,Color("bff7de"))
	var c = g.calendar
	var night: bool = c.night()
	var ink := Color("ffefd1" if night else "274c4a")
	var date: String = c.date_text()+"  "+c.SKY_NAMES[c.weather()]
	box.bg_color = Color("233956f5" if night else "fff9eaf7")
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	var sun := Vector2(22,22)
	if night:
		draw_circle(sun,10,Color("ffe4a2"),true,-1,true)
		draw_circle(sun+Vector2(4,-4),8,Color("233956"),true,-1,true)
		draw_circle(sun+Vector2(10,-8),1.9,ink)
	else:
		draw_circle(sun,7,Color("f6a433"),true,-1,true)
		for i in 8:
			var axis := Vector2.from_angle(i*PI/4)
			draw_line(sun+axis*9,sun+axis*12,Color("e87e25"),2,true)
	draw_string(g.font,Vector2(44,18),date,HORIZONTAL_ALIGNMENT_LEFT,130,14,ink)
	draw_string(g.font,Vector2(44,35),("밤   ·   일출 " if night else "낮   ·   일몰 ")+c.countdown(),HORIZONTAL_ALIGNMENT_LEFT,135,13,ink)
