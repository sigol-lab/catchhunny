extends "res://tests/free_trip.gd"
## Movie Maker camera for the same ordinary inputs as the free_trip test.
## The inset is a second camera into the actual world. It never changes
## either character's actions. Players in a room each use a whole screen.
var inset: Panel
var screen: SubViewport
var observer := Camera3D.new()
var other: Label
var text_box: Panel
var headline: Label
var which: Panel
var player: Label
var last_line := ""
var before := ""
var done := false
var look := Vector3.ZERO

func start():
	super.start()
	g.cam.fov = 45
	g.album.panel_buttons.hide()
	g.room_ui.hide()
	g.hud.hide()
	g.album.notice.hide()
	g.waybill.hide()
	for tag in g.tags:
		tag.hide()
	text_box = g.panel(32,617,400,69)
	which = g.panel(44,629,86,45)
	which.get_theme_stylebox("panel").set_corner_radius_all(14)
	player = g.label_at(which,"",0,0,19,"fff8e7")
	player.size = which.size
	player.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	headline = g.label_at(text_box,"",117,0,23,"245653")
	headline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inset = g.panel(860,31,388,261)
	var style: StyleBoxFlat = inset.get_theme_stylebox("panel")
	style.shadow_size = 10
	style.shadow_color = Color("2b292953")
	other = g.label_at(inset,"",19,6,18,"267168")
	other.size = Vector2(347,33)
	other.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	screen = SubViewport.new()
	screen.world_3d = root.world_3d
	screen.size = Vector2i(576,324)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(screen)
	screen.add_child(observer)
	observer.fov = 43
	observer.current = true
	var picture := TextureRect.new()
	picture.position = Vector2(10,43)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(368,207)
	inset.add_child(picture)
	picture.texture = screen.get_texture()

func note(focus: int,message: String,partner: String):
	var title: String = ["1P","2P","함께"][focus]
	if message!=last_line:
		print("Scene ",frame," ",snappedf(frame*DT,0.01)," ",title," ",message)
		last_line = message
		player.text = title
		which.get_theme_stylebox("panel").bg_color = Color(["b35327","266689","24716a"][focus])
		headline.text = message
		headline.size = Vector2(headline.get_minimum_size().x,69)
		text_box.size.x = 141+headline.get_minimum_size().x
	inset.visible = focus!=2
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS if inset.visible else SubViewport.UPDATE_DISABLED
	if inset.visible:
		other.text = ("2P     ·     " if focus==0 else "1P     ·     ")+partner
		other.add_theme_color_override("font_color",Color("235d84" if focus==0 else "a34d25"))
	g.my = focus if focus<2 else 0
	g.sound.hear(g)
	g.my = 0

func aim(camera: Camera3D,point: Vector3,offset: Vector3):
	camera.position = point+offset
	camera.look_at(point)
	if camera==g.cam:
		look = point

func road(camera: Camera3D,rig,home: bool):
	var p: Vector3 = rig.position
	var x: float = p.x+g.visit.centre.x
	if x<45:
		aim(camera,p+Vector3.UP*0.99,Vector3(5.76 if home else -5.35,5.42,7.25 if not home else -7.61))
	elif x<91:
		aim(camera,p+Vector3.UP*1.12,Vector3(6.1-(x-44)*0.17,2.54+absf(x-62)*0.096,6.26))
	elif x<181:
		aim(camera,p+Vector3(0.75,1.09,0),Vector3(9.4 if home else -9.4,3.81,-4.81))
	elif x<217:
		aim(camera,p+Vector3(0.85,0.786,-3.89),Vector3(6.24,14.84,18.63))
	else:
		aim(camera,p+Vector3(0,0.86,-1.47),Vector3(-5.41 if home else 5.41,6.7,8.44))

func depot(camera: Camera3D,pn: int):
	var s = g.street()
	var character: Vector3 = g.players[pn].position
	var spot: Vector3 = s.counter()
	if character.distance_to(spot)>11.0 and pn==0:
		aim(camera,character+Vector3.UP*0.93,Vector3(-4.273,4.63,5.37))
		return
	var van: Vector3 = s.bay_for(pn)
	var mid := character.lerp(van,0.405)+Vector3.UP*0.918
	if pn==0 and crew[0].phase in [65,66,67]:
		aim(camera,mid,Vector3(5.912,3.68,3.53))
	else:
		aim(camera,mid,Vector3(-6.2 if pn==1 else 6.2,5.54,8.46))

func load_view(camera: Camera3D,pn: int):
	var p: Vector3 = g.players[pn].position
	var to_sofa: Vector3 = g.sofa.position-p
	var d := clampf(0.95-to_sofa.length()/8,0,0.536)
	var target := p+Vector3.UP*0.73+to_sofa*d
	aim(camera,target,Vector3(-3.42 if pn==1 else 3.42,2.194,5.185)+Vector3(0,3.6,2.1)*(0.536-d)*1.86)

func together(phase: int):
	var p: Vector3 = g.sofa.position
	if phase==23 or phase==28:
		note(2,"두 사람이 다시 만났어요","")
		aim(g.cam,p+Vector3(0,0.46,1.74),Vector3(3.12,5.82,8.85))
	elif phase in [29,25]:
		note(2,"양쪽을 하나씩 잡고, 하나 둘!","")
		aim(g.cam,p+Vector3.UP*0.05,Vector3(-3.02,2.63,7.37))
	elif phase in [30,31,32,33,34]:
		note(2,"적재함에 쏙. 이제 배달하러 가요","")
		aim(g.cam,p.lerp(g.truck.position,0.28)+Vector3.UP*0.365,Vector3(4.43,4.17,6.32))
	elif phase==35:
		note(2,"빵나무로 01번지    ·    소파 배송 중","")
		aim(g.cam,g.truck.position+Vector3(0,1.136,-0.85),Vector3(-4.75,5.47,8.34))
	elif not g.finished:
		note(2,"새집 러그 위에 살며시 내려놓기","")
		aim(g.cam,p+Vector3.UP*0.161,Vector3(3.16,3.87,6.747))
	else:
		note(2,"배송 완료    ·    공용 가계부에 360코인 입금","")
		aim(g.cam,p+Vector3(0,0.658,0.49),Vector3(2.68,4.59,6.93))

func photography():
	var a: int = crew[0].phase
	var b: int = crew[1].phase
	var s = g.street()
	var signal_text := "%d/%d"%[a,b]
	if before!=signal_text:
		print("Pilot ",frame," ",snappedf(frame*DT,0.01)," ",signal_text)
		before = signal_text
	if b==50 or b==51:
		note(1,"보리의 부탁을 받고 카트로 먼저 출발!","출동 창고로")
		road(g.cam,s.rigs[0],false)
		depot(observer,0)
	elif b in [52,53,57] or (b==58 and a==63):
		note(1,"먼저 도착한 사람이 바로 일을 시작해요","출동 창고")
		load_view(g.cam,1)
		depot(observer,0)
	elif a in [64,65,66,67]:
		note(0,"그사이 트럭을 빌려서 장비를 실어요","빵집 앞마당")
		depot(g.cam,0)
		load_view(observer,1)
	elif a==68:
		note(0,"소파 벨트를 싣고 강 건너 빵집으로","빵집 앞마당")
		road(g.cam,s.rigs[10],false)
		load_view(observer,1)
	elif a in [69,70,71,72,73] and b!=75:
		note(0,"입구에서 장비를 내리고 교대할 시간","카트 주차장")
		var target: Vector3 = g.players[0].position.lerp(s.check_in(),0.2)+Vector3.UP*0.875
		aim(g.cam,target,Vector3(4.35,4.15,6.03))
		aim(observer,g.players[1].position+Vector3.UP*0.933,Vector3(-4.45,4.362,-5.56))
	elif b==75:
		note(1,"한 사람은 다시 창고로, 현장 일은 계속!","소파 정리 중")
		road(g.cam,s.rigs[0],true)
		load_view(observer,0)
	elif b in [76,77,78,79]:
		note(1,"창고 오른쪽에서 트럭을 한 대 더 빌려요","소파 정리 중")
		depot(g.cam,1)
		load_view(observer,0)
	elif b in [80,81]:
		note(1,"두 번째 픽업트럭을 몰고 다시 현장으로","빵집 앞마당")
		road(g.cam,s.rigs[11],false)
		load_view(observer,0)
	elif g.job==0:
		together(a)
	else:
		done = true
		g.sound.stop_all()

func render_step():
	g.animate(DT)
	photography()
	if not done:
		var street = g.street()
		if crew[0].phase in [60,61,62,63]:
			street.art.belt.sightline(observer.position,g.players[0].position+Vector3.UP)
		else:
			street.art.belt.sightline(g.cam.position,look)
		street.compass.hide()
		if is_instance_valid(g.visit.beacon):
			g.visit.beacon.hide()
