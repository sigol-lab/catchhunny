extends "res://tests/solo_bed.gd"
## Plays F5 scenarios through viewport events. During a take only the
## observer camera and small caption change. Use --capture for 30 fps PNGs. Carrying, crashes, release
## and recovery are all resolved by the same game as a regular player.
var segment := ""
var timer := 0
var serial := 0
var total := 0
var stars := []
var write_frame := false
var caption: CanvasLayer
var title: Label
var desc: Label
var meter: Panel
var number: Label
var speed: Label
var recording := false
var output := ""

func make_label():
	caption = CanvasLayer.new()
	caption.layer = 200
	root.add_child(caption)
	var b := Panel.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("142e33ed")
	bg.set_corner_radius_all(15)
	b.add_theme_stylebox_override("panel",bg)
	b.position = Vector2(34,596)
	b.size = Vector2(432,92)
	caption.add_child(b)
	title = g.label_at(b,"",22,14,16,"ffcc77")
	desc = g.label_at(b,"",22,38,24,"fffaf0")
	meter = Panel.new()
	meter.position = Vector2(1092,616)
	meter.size = Vector2(154,72)
	meter.add_theme_stylebox_override("panel",bg)
	caption.add_child(meter)
	number = g.label_at(meter,"",18,8,15,"99ded3")
	speed = g.label_at(meter,"",18,30,20,"ffffff")
	caption.hide()

func take(key: String,tag: String,sub: String,nodes: Array):
	segment = key
	timer = 0
	stars = nodes
	if caption:
		title.text = "Catch hunny    /    "+tag
		desc.text = sub
		caption.show()
	g.ui.hide()
	print("take ",segment," start ",serial)

func cut():
	write_frame = false
	print("cut ",segment," at ",serial)
	segment = ""
	if caption: caption.hide()
	g.ui.show()
	stars.clear()
	intact()

func aim(focus: Vector3,offset: Vector3,fov := 44.):
	g.cam.global_position = focus+offset
	g.cam.look_at(focus)
	g.cam.fov = fov
	g.cam.reset_physics_interpolation()

func badge(a: String,b: String):
	if caption:
		number.text = a
		speed.text = b
		meter.show()

func compose():
	timer += 1
	var t := float(timer)/60.
	var r = stars[0]
	var at:Vector3 = r.global_position
	var target:Vector3 = stars[1].global_position if stars.size()>=2 else at
	var front := Vector3.UP
	match segment:
		"fork":
			aim(at.lerp(target,.56)+front*.98,Vector3(6.5,2.7,1.9-1.42*t),43.)
			badge("포크 높이","%.2f m"%r.height)
		"deck":
			aim(at.lerp(target,.56)+front*1.05,Vector3(-10.4+minf(t,7.)*.36,3.8,3.8-t*.61),44.)
			badge("견인차","견인 중" if not r.attached else "적재 중" if r.operating else "고정 완료")
		"haul":
			aim(at.lerp(target,.36)+front*1.42,Vector3(-8.7,2.25,.7-t*1.4),43.)
			badge("견인차","%02d km/h"%roundi(absf(r.speed)*3.6))
		"crane":
			aim(at.lerp(target,.52)+front*1.44,Vector3(9.7-t*.4,4.5,8.8),45.)
			badge("인양 높이","%.2f m"%maxf(0.,target.y-at.y))
		"tipper":
			aim(at.lerp(target,.55)+front*1.5,Vector3(8.8,2.1,3.1+t*.83),42.)
			badge("덤프트럭","하역 중" if r.open else "적재함 올림")
		"loose":
			aim(at+Vector3(0,1.18,1.32+maxf(0.,t-1.4)*.85),Vector3(6.8,2.6,4.8),46.)
			badge("적재함","%d개 남음"%g.site.cargo_count(r))
		"crest":
			aim(at+Vector3(0,1.0,-.38),Vector3(-6.8+minf(4.,t*.85),2.0,5.3),45.)
			badge("산길 주행","%d km/h"%roundi(absf(r.speed)*3.6))
		"roll","rescue":
			aim(at.lerp(target,.61)+front*1.04,Vector3(4.1+t*.46,3.7,8.45),46.)
			var d = stars[1].dynamics
			badge("카트","전복" if d.mode==D.OVERTURNED else "회전 중" if d.mode==D.AIR else "바퀴 접지")

func frames(n := 1):
	for i in n:
		await physics_frame
		total += 1
		g._physics_process(DT)
		g._process(DT)
		if not segment.is_empty():
			compose()
			if timer%2==0: write_frame = true

func draw():
	if not write_frame: return
	write_frame = false
	if recording:
		var path := output+"/%05d.png"%serial
		var frame := root.get_texture().get_image()
		if frame.save_png(path)!=OK:
			print("FAIL writing ",path)
			quit(1)
	serial += 1

func forks():
	await launch(Layout.FORK)
	await second()
	var fork = g.site.rigs[V.FORK]
	var car = g.site.rigs[V.MINI]
	await press(KEY_Q)
	take("fork","01    지게차","경차를 들어 올리면 동료도 함께",[fork,car])
	await frames(22)
	await hold(KEY_W,116)
	await frames(20)
	check(car.dynamics.mode==D.FORKS and car.position.y>1.8 and car.pilot==1,"occupied forks")
	await press(KEY_Q)
	await hold(KEY_S,58)
	await frames(38)
	cut()

func towing():
	await launch(Layout.WINCH)
	await second()
	var tow = g.site.rigs[V.TOW]
	var car = g.site.rigs[V.MINI]
	await press(KEY_Q)
	await hold(KEY_S,88)
	await frames(8)
	click()
	await frames(11)
	check(tow.dynamics.tow_id==0,"attached")
	take("deck","02    견인차","줄을 감아 앞바퀴부터 경사판에",[tow,car])
	await frames(23)
	mouse(true)
	await frames(146)
	mouse(false)
	await frames(21)
	check(car.dynamics.mode==D.BED,"on ramp")
	await press(KEY_Q)
	await hold(KEY_W,143)
	await frames(18)
	await press(KEY_Q)
	await frames(72)
	check(tow.attached and car.pilot==1,"aboard")
	cut()
	take("haul","02    견인차","데크를 고정하고 출발",[tow,car])
	await hold(KEY_W,78)
	await frames(60)
	cut()

func hoist():
	await launch(Layout.TRANSFER)
	var car = g.site.rigs[3]
	var crane = g.site.rigs[8]
	var tipper = g.site.rigs[9]
	await second()
	await press(KEY_Q)
	await hold(KEY_W,67,true)
	await hold(KEY_W,60)
	await frames(210)
	click()
	take("crane","03    크레인","후크에 걸고 덤프트럭까지",[crane,car])
	await hold(KEY_W,196,true)
	check(car.dynamics.mode==D.HOOK and car.position.y>2.4,"hanging")
	await hold(KEY_A,96)
	await frames(36)
	cut()
	await frames(188)
	take("tipper","03    크레인과 덤프트럭","흔들림이 잦아들면 내려놓기",[tipper,car])
	await frames(16)
	await press(KEY_G,66)
	check(car.dynamics.mode==D.BED and tipper.dynamics.load_id==3,"catch")
	cut()
	await hold(KEY_D,96)
	await press(KEY_F2)
	await press(KEY_Q)
	take("tipper","04    덤프트럭","적재함을 기울이고 뒤판을 열면",[tipper,car])
	await hold(KEY_W,80)
	check(car.dynamics.mode==D.BED and car.position.y>1.8,"tilted")
	click()
	await frames(190)
	check(car.dynamics.mode==D.ROAD and tipper.dynamics.load_id<0,"unload")
	cut()

func pickup():
	await launch(Layout.FREIGHT)
	var car = g.site.rigs[2]
	await second(false)
	await buckle("풀기","unused")
	await press(KEY_F2)
	take("loose","05    픽업","고정끈을 풀고 뒤판을 열면",[car])
	await press(KEY_Q,42)
	await hold(KEY_W,88)
	await frames(89)
	check(g.site.state[0]==g.site.LOOSE and g.site.state[1]==g.site.LOOSE,"two free")
	cut()

func sprint_key(on: bool):
	var e := InputEventKey.new()
	e.keycode = KEY_SHIFT
	e.physical_keycode = KEY_SHIFT
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func hills():
	await launch(Layout.CREST)
	var car = g.site.rigs[3]
	await second()
	sprint_key(true)
	move(true)
	await frames(46)
	take("crest","06    남쪽 산길","언덕을 넘을 때는 관성 그대로",[car])
	await frames(155)
	move(false)
	sprint_key(false)
	check(car.dynamics.mode==D.FLIGHT and car.position.y-g.floor_at(car.position)>1.,"jump")
	await frames(121)
	check(car.dynamics.mode==D.ROAD,"land")
	cut()

func show_frame(_label: String):
	pass

func tumble():
	await launch(Layout.ROLL)
	var cart = g.site.rigs[V.CART]
	var dig = g.site.rigs[V.DIGGER]
	await second(false)
	await buckle("풀기","unused")
	await press(KEY_F2)
	await press(KEY_Q)
	await press(KEY_G)
	take("roll","07    굴삭기","묶지 않은 짐은 옆으로 쏟아져요",[dig,cart])
	await frames(45)
	await hold(KEY_D,33)
	await frames(113)
	check(cart.dynamics.mode==D.OVERTURNED and g.site.state[2]==g.site.LOOSE,"overturn")
	cut()
	take("rescue","07    굴삭기","동료가 바퀴 쪽을 밀어 다시 세워요",[dig,cart])
	await frames(20)
	await hold(KEY_D,53)
	await frames(128)
	check(cart.dynamics.mode==D.ROAD and cart.pilot==1,"righted by bucket")
	cut()

func start():
	await stage(41)
	recording = "--capture" in OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless":
		make_label()
		if recording:
			output = ProjectSettings.globalize_path("res://.tests/film_"+str(OS.get_process_id()))
			if DirAccess.make_dir_recursive_absolute(output)!=OK:
				print("FAIL output folder")
				quit(1)
				return
			print("Frames ",output)
		RenderingServer.frame_post_draw.connect(draw)
	await forks()
	await towing()
	await hoist()
	await pickup()
	await hills()
	await tumble()
	if caption:
		RenderingServer.frame_post_draw.disconnect(draw)
		caption.queue_free()
		if recording: check(serial==1189,"continuous capture")
	print("film ticks ",total," screens ",serial)
	if errors:
		quit(1)
		return
	print("PASS keyboard and mouse tour of seven practice scenarios")
	g.close_game()
