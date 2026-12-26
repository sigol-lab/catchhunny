extends SceneTree
## A complete Solo session. Use --capture in a 1280x720 window at fixed
## 60 Hz to export every second frame. The game camera, HUD, vehicle
## dynamics, presets and keyboard bindings stay unmodified.
const V = preload("res://jobs/rig.gd")
const D = preload("res://jobs/chassis.gd")
const FOLDER := "res://.tests/gate-teach"
var g
var failures := 0
var recording := false
var index := 0
var reading := false
var draw_next := false
var clock := 0
var ui: CanvasLayer
var ribbon: Panel
var key_card: Panel
var nameplate: Label
var header: Label
var text: Label
var bar: ColorRect
var pointer: Panel

func _initialize():
	call_deferred("run")

func check(value: bool,why: String):
	if not value:
		print("FAIL ",why)
		failures += 1

func rest(count: int):
	for i in count:
		await physics_frame
		if reading and recording:
			clock += 1
			if clock%2==0: draw_next = true

func draw():
	if not draw_next: return
	draw_next = false
	var path := FOLDER+"/%05d.png"%index
	if root.get_texture().get_image().save_png(path)!=OK:
		check(false,"write "+str(index))
		recording = false
		return
	index += 1

func box(parent: Node,pos: Vector2,extent: Vector2,color: String,r: int) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_corner_radius_all(r)
	panel.add_theme_stylebox_override("panel",style)
	panel.position = pos
	panel.size = extent
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel

func layout():
	ui = CanvasLayer.new()
	ui.layer = 170
	root.add_child(ui)
	ribbon = box(ui,Vector2(342,537),Vector2(596,91),"102f33f4",17)
	key_card = box(ribbon,Vector2(17,16),Vector2(88,59),"ffcc74",12)
	nameplate = g.label_at(key_card,"",0,0,31,"153d3d")
	nameplate.size = key_card.size
	nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nameplate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header = g.label_at(ribbon,"",127,13,16,"a3e8d8")
	text = g.label_at(ribbon,"",127,38,23,"fffaf1")
	bar = ColorRect.new()
	bar.color = Color("6ee3be")
	bar.position = Vector2(127,78)
	ribbon.add_child(bar)
	pointer = box(ui,Vector2.ZERO,Vector2.ZERO,"00000000",14)
	var outline: StyleBoxFlat = pointer.get_theme_stylebox("panel")
	outline.set_border_width_all(4)
	outline.border_color = Color("ffb73e")
	pointer.hide()

func cue(k: String,where: String,detail: String):
	print("guide ",index," ",k," ",detail)
	if not recording: return
	ribbon.show()
	nameplate.text = k
	header.text = where
	text.text = detail
	bar.size = Vector2.ZERO

func stroke(code: Key,on: bool):
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key,before:=18,after:=42):
	await rest(before)
	stroke(code,true)
	await rest(2)
	stroke(code,false)
	await rest(after)

func hold_for(code: Key,count: int):
	await rest(14)
	stroke(code,true)
	for i in count:
		if recording: bar.size = Vector2(438.*(i+1)/count,3)
		await rest(1)
	stroke(code,false)
	await rest(20)

func open():
	cue("F5","Catch hunny    /    싱글 테스트","차량 연습 열기")
	await tap(KEY_F5,99,4)
	var button: Button
	for child in g.solo.chooser.get_children():
		if child is Button and child.text.contains("현장 통과"):
			button = child
	check(g.solo.chooser.visible and is_instance_valid(button),"practice menu")
	if failures: return
	var bounds := button.get_global_rect()
	if recording:
		ribbon.hide()
		pointer.position = bounds.position-Vector2(4,4)
		pointer.size = bounds.size+Vector2(8,8)
		pointer.show()
	await rest(133)
	reading = false
	if recording: pointer.hide()
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = bounds.get_center()
		e.global_position = e.position
		e.pressed = down
		root.push_input(e,true)
	await rest(44)
	g = current_scene
	check(g.solo and g.site.ticket==14 and not g.solo.follow and g.book.memory_only,"chosen layout")
	reading = true

func through():
	var town = g.site
	check(town.intake.visible and town.intake.visibility_range_begin>=4. and town.intake.visibility_range_end>=20.,"gate placard clears camera and remains readable on approach")
	var fork: V = town.rigs[8]
	var car: V = town.rigs[3]
	cue("F","01    /    따치","노란 지게차에 탑승")
	await tap(KEY_F,54,66)
	check(fork.pilot==0,"first driver")
	cue("F2","02    /    캐릭터 전환","뭉치로 바꾸기")
	await tap(KEY_F2,18,50)
	cue("F","02    /    뭉치","빨간 경차에 탑승")
	await tap(KEY_F,26,68)
	check(car.pilot==1 and g.seat==[true,true],"both drivers")
	cue("F2","03    /    캐릭터 전환","지게차 운전석으로 돌아가기")
	await tap(KEY_F2,20,57)
	cue("Q","03    /    따치","포크 조작 모드로 전환")
	await tap(KEY_Q,28,56)
	cue("W","03    /    약 2초 누르기","뭉치가 탄 경차 들어 올리기")
	await hold_for(KEY_W,121)
	check(car.dynamics.mode==D.FORKS and car.position.y>1.85,"lifting")
	cue("Q","04    /    따치","포크를 든 채 주행 모드로 전환")
	await tap(KEY_Q,30,50)
	cue("W","04    /    약 5초 누르기","헛간 안까지 운전하기")
	await hold_for(KEY_W,292)
	await rest(40)
	check(g.job==14 and g.street_plot and car.dynamics.mode==D.FORKS and g.seat==[true,true],"loaded entrance")
	cue("Q","05    /    따치","정차한 뒤 포크 조작 모드로 전환")
	await tap(KEY_Q,28,54)
	cue("S","05    /    약 2.5초 누르기","경차가 땅에 닿을 때까지 내리기")
	await hold_for(KEY_S,154)
	await rest(20)
	check(car.position.y<.04 and not fork.dynamics.engaged(),"landed")
	cue("Q","05    /    따치","다시 주행 모드로 전환")
	await tap(KEY_Q,20,46)
	cue("F2","06    /    캐릭터 전환","뭉치로 바꾸기")
	await tap(KEY_F2,14,47)
	cue("F","06    /    뭉치","경차에서 내리기")
	await tap(KEY_F,19,62)
	check(g.seat==[true,false],"second driver walked out")
	cue("F2","06    /    캐릭터 전환","따치에게 돌아가기")
	await tap(KEY_F2,16,51)
	cue("S","06    /    약 2초 누르기","천천히 후진해 포크 빼기")
	await hold_for(KEY_S,114)
	await rest(86)
	check(town.working.has(8) and not fork.available and g.seat[0],"handoff")
	cue("F","Catch hunny    /    두 사람 모두 도착","지게차에서 내리기")
	await tap(KEY_F,26,78)
	if recording: ribbon.hide()
	await rest(74)
	check(not g.seat.has(true) and g.job==14,"on site")
	check(g.book.data.rows.is_empty() and g.book.memory_only and not g.link.active and not g.cloud,"no persistent changes")

func run():
	recording = "--capture" in OS.get_cmdline_user_args()
	set_meta("practice_job",41)
	change_scene_to_file("res://yard.tscn")
	await rest(48)
	g = current_scene
	if recording:
		DirAccess.make_dir_recursive_absolute(FOLDER)
		layout()
		RenderingServer.frame_post_draw.connect(draw)
	reading = true
	await open()
	if not failures: await through()
	reading = false
	await rest(5)
	if recording:
		RenderingServer.frame_post_draw.disconnect(draw)
		ui.free()
	if not failures: print("PASS Solo tour, F5 click, both seats, full-height carry, gate, drop and exit, frames ",index)
	g.sound.stop_all()
	g.free()
	await process_frame
	quit(int(failures>0))
