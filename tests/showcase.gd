extends SceneTree
## Godot Movie Maker. The cut loads a fresh site between takes, places
## operators at their seats, then runs gameplay at 60 Hz with scripted input.
const Game = preload("res://yard.gd")
const CUT := [
	["plaza",167,"Catch hunny     ·     꿀바람 마을"],
	["ask",118,""],
	["five",93,"둘이 마주 보고    ·    하이파이브"],
	["carry",165,"같이 걷기     ·     업어주기"],
	["plan",211,""],
	["ladder",222,""],["wheel",222,""],["dice",222,""],
	["garage",274,""],
	["dash",155,""],
	["fork",257,"지게차     ·     팔레트 들어 올리기"],
	["digger",245,"굴삭기     ·     버킷 말기와 선회"],
	["laddertruck",225,"사다리차     ·     둘이서 별등 켜기"],
	["timber",198,"집게차     ·     통나무 옮기기"],
	["pump",398,"소방 펌프차     ·     두 줄기로 진화"],
	["hug",188,"Catch hunny     ·     같이 돌아온 저녁"]]
var g := Game.new()
var sequence := 0
var frame := 0
var total := 0
var r
var caption: Panel
var line: Label
var errors := 0
var out := false
var editor
var here = Vector3.ZERO

func _initialize():
	call_deferred("start")

func start():
	g.args.append("--tour")
	g.book.memory_only = true
	root.add_child(g)
	if g.cloud or g.book.cloud or g.link.active or not g.book.memory_only:
		printerr("FAIL movie requires an isolated game")
		quit(1)
		return
	g.set_process(false)
	g.set_physics_process(false)
	g.album.folder = "res://.tests/album"
	g.album.enabled = false
	g.online = true
	g.enter()
	g.book.record(0,-1,3)
	g.sync_book()
	g.fair.random.seed = 644
	caption = g.panel(24,26,480,53)
	line = g.label_at(caption,"",19,12,20,"275b55")
	editor = g.town_editor
	physics_frame.connect(step)

func check(value: bool,detail: String):
	if not value:
		errors += 1
		print("FAIL ",detail," at ",total)

func view(point: Vector3,eye: Vector3):
	g.cam.position = point+eye
	g.cam.look_at(point)

func place(x: float,z: float,delta:=1.512):
	for i in 2:
		var p = g.players[i]
		p.position = Vector3(x+(i-0.5)*delta,0.052,z)
		p.rotation.y = (0.5-i)*0.412
		p.velocity = Vector3.ZERO
		p.force_update_transform()

func scene(which: int):
	g.round_id += 1
	g.configure_work(which,false)
	g.hud.hide()
	g.room_ui.hide()
	g.minimap.hide()
	g.album.panel_buttons.hide()
	g.cam.fov = 47
	for b in g.tags:
		b.hide()

func machine(track: int,index: int,both:=false):
	scene(track)
	r = g.site.rigs[index]
	here = r.position
	r.pilot = 0
	if both:
		r.rider = 1
	else:
		g.players[1].position = r.to_global(Vector3(2.65,0.031,-2.76))
		g.players[1].rotation.y = r.rotation.y-1
	g.site.reseat()

func shot(key: String):
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	var txt: String = CUT[sequence][2]
	caption.visible = not txt.is_empty()
	line.text = txt
	caption.size.x = 42+line.get_minimum_size().x
	print("Take ",key," at ",total/60.0)
	match key:
		"plaza":
			scene(41)
		"ask":
			var friend: Vector3 = g.site.residents[0].position
			place(friend.x-0.38,friend.z+1.841)
			for i in 2:
				g.players[i].rotation.y = PI
			g.talk_here()
			check(g.board.visible,"conversation")
		"five","carry","hug":
			scene(41)
			place(-1.96 if key=="five" else 0.0,6.8 if key!="carry" else 4.85)
			if key=="hug":
				g.decide(0,"town/night")
				g.site.avenue.daylight(1.0)
			g.decide(0,"pose/"+str(14 if key=="five" else 18 if key=="carry" else 13))
		"plan":
			scene(41)
			g.open_design()
			editor.focus = Vector3(5.5,0,14.5)
			editor.zoom = 17.8
			editor.move_camera()
			editor.choose_group(2)
			editor.choose(1)
		"ladder":
			editor.close()
			scene(41)
			place(g.site.stall.x,g.site.stall.z-2.11)
			g.talk_here()
			g.arcade.select_option(2)
			g.arcade.start_round()
		"wheel","dice":
			g.arcade.select_game(1 if key=="wheel" else 2)
			g.arcade.select_option(1)
			g.arcade.start_round()
		"garage":
			scene(41)
			place(-108.72,105.84,1.31)
			for i in 2:
				g.players[i].rotation.y = PI
			check(g.talk_here() and g.motor_desk.menu.visible,"garage")
			g.motor_desk.select(4)
		"dash":
			scene(0)
			g.hud.show()
			for i in 2:
				g.players[i].position = g.truck.to_global(Vector3((2*i-1)*2.08,0.03,-1.06))
				g.act(i,"ride")
			g.dashboard.begin()
			g.dashboard.advance(0.6)
			g.hud.hide()
			check(g.dashboard.menu.visible,"cab")
		"fork":
			machine(40,3)
		"digger":
			machine(40,4)
			g.act(0,"strap")
		"laddertruck":
			machine(42,0,true)
			g.act(0,"strap")
		"timber":
			machine(42,9,true)
			g.act(0,"strap")
		"pump":
			scene(48)
			g.site.flowing = 1
			here = (g.site.rigs[0].position+g.site.rigs[1].position)/2.0
			for p in 2:
				r = g.site.rigs[p]
				r.pilot = p
				r.operating = true
				var delta: Vector3 = g.site.hotspot(6)-r.head.global_position
				var x := Vector2(delta.x,delta.z).length()
				var angle := atan2(-delta.x,-delta.z)
				var low := -0.617
				var high := 0.581
				for try_id in 14:
					var h := (high+low)*0.5
					var y: float = r.head.global_position.y+0.514+1.411*sin(h)
					var v: float = sin(h)*r.reach
					var reach: float = cos(h)*(1.411+r.reach*(v+sqrt(v*v+19.62*y))/9.81)
					if reach<x:
						low = h
					else:
						high = h
				r.yaw_arm = angle
				r.height = low
				r.update_gear()
			g.site.reseat()

func input(key: String):
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	match key:
		"carry":
			if frame>22:
				g.motion[0] = Vector2(-0.37,0.82)
		"plan":
			var p = g.cam.unproject_position(Vector3(5,0.05,14))
			if frame<80:
				editor.cursor = p+Vector2(-84,37)*(1.0-smoothstep(0.0,49.0,frame))
			elif frame<142:
				if frame==80:
					editor.choose_group(0)
					editor.choose(0)
				editor.cursor = g.cam.unproject_position(Vector3(11,0.05,11))
			else:
				if frame==142:
					editor.choose_group(1)
					editor.choose(0)
				editor.cursor = g.cam.unproject_position(Vector3(11.5,0.05,13.5))
			editor.update(1.0/60)
			if frame in [62,117,185]:
				check(editor.can_place,"place "+editor.reason)
				editor.place()
				editor.clear()
				g.sound.cue("buckle")
		"ladder","wheel","dice":
			if frame==170:
				check(g.arcade.recent.get("mode",-1)==["ladder","wheel","dice"].find(key),key)
		"garage":
			if frame==157:
				g.motor_desk.submit()
				g.sound.cue("buckle")
			if frame==193:
				check(g.site.rigs[8].kind==4 and g.book.data.cash>=500,"digger purchase")
				g.motor_desk.close()
				place(-109.44,117.95,1.29)
			g.motor_desk.update(1.0/60)
		"dash":
			if frame==12: g.dashboard.select("door1")
			if frame==38: g.dashboard.select("glass0")
			if frame==63: g.dashboard.select("wipe")
			if frame==89: g.dashboard.select("station")
			if frame==122: g.dashboard.select("door1")
		"fork":
			if frame<75:
				g.motion[0] = Vector2.UP
			if frame==124:
				g.act(0,"strap")
				g.act(0,"grab")
			if frame>=125 and frame<=227:
				g.motion[0] = Vector2(0.22,-0.95)
			if frame==224:
				check(r.snare==0 and g.site.goods[0].position.y>1.6,"lift")
		"digger":
			g.acting[0] = frame<53
			if frame==89:
				check(r.snare==1,"bucket")
				g.act(0,"punch")
			if frame>=90 and frame<154:
				g.motion[0] = Vector2(-0.88,-0.42)
			if frame>=154 and frame<209:
				g.acting[0] = true
				g.motion[0] = Vector2.LEFT
			if frame==234:
				check(r.snare<0,"bucket release")
		"laddertruck":
			if frame<77:
				g.motion[0] = Vector2.UP
			if frame>=42 and frame<116:
				g.motion[1] = Vector2.UP
			if frame==134:
				g.act(1,"grab")
				check(g.site.lamp_bits==1,"lamp")
			if frame==184:
				g.act(0,"strap")
		"timber":
			if frame<41:
				g.motion[0] = Vector2.DOWN
			if frame==41:
				g.act(0,"grab")
				check(r.snare==3,"grab logs")
			if frame>41 and frame<132:
				g.motion[0] = Vector2.UP
			if frame>=110 and frame<174:
				g.motion[0] = Vector2.LEFT
				g.motion[1] = Vector2.UP
			if frame==175:
				g.act(0,"grab")
		"pump":
			for k in 2:
				g.acting[k] = frame>8+11*k
			if frame==390:
				check(g.site.spray_time[6]>=1.0,"twin water")

func frame_camera(key: String,t: float):
	match key:
		"plaza":
			view(Vector3(0,0.97,2.8),Vector3(4.36-4.36*t,5.47-2.83*t,14.7-7.3*t))
		"ask":
			view(g.site.residents[0].position+Vector3(0,0.45,0.76),Vector3(4.03,2.47,3.73-t*0.3))
		"five","carry","hug":
			var aim: Vector3 = (g.players[0].position+g.players[1].position)*0.5+Vector3.UP*1.04
			var orbit := Vector3(0.0,0.629,4.78)
			if key=="carry":
				orbit = Vector3(-3.59+3.51*t,0.834,4.29)
			elif key=="five":
				orbit = Vector3(-1.16+t,0.658,-3.94)
			else:
				orbit = Vector3(1.996-2.57*t,0.466+0.767*t,5.15)
			view(aim,orbit)
		"ladder","wheel","dice":
			view(g.site.stall+Vector3.DOWN*0.23,Vector3(2.32,4.63,-6))
		"garage":
			if frame<193:
				view(Vector3(-108.72,1.53,104.24),Vector3(1.56,3.65,7.67))
			else:
				view(Vector3(-109.94,1.4,115.45),Vector3(-4.64+t*7.86,5.03,10.427))
		"dash":
			view(g.truck.position+Vector3(1.66,1.01,-1.21),Vector3(5.39-t*2.233,1.339,-6.489))
		"fork":
			view(r.position+r.basis*Vector3(0,1.314,-1.517),r.basis*Vector3(6.132,2.326,-4.725+2.31*t))
		"digger":
			view(r.position+r.basis*Vector3(-1.0,1.94,-1.623),r.basis*Vector3(8.384-t*1.318,2.098,-6.861))
		"laddertruck":
			var pivot: Vector3 = r.bucket.global_position.lerp(g.site.plugs[0].position,0.26)
			view(pivot,Vector3(-7.16+2.477*t,2.22,3.31))
		"timber":
			view(r.to_global(Vector3(-1.104,1.919,1.358)),r.basis*Vector3(9.964-1.285*t,3.629,6.425))
		"pump":
			view(here+Vector3(0,0.58,-5.21),Vector3(3.18-4.18*t,11.173+1.872*t,10.24))

func step():
	if out:
		return
	if sequence>=CUT.size():
		out = true
		g.sound.stop_all()
		if not errors:
			print("PASS production showcase ",total," physics frames")
		quit(mini(1,errors))
		return
	var key: String = CUT[sequence][0]
	var count: int = CUT[sequence][1]
	if not frame:
		shot(key)
	input(key)
	g.tick(1.0/60)
	g.animate(1.0/60)
	g.sound.hear(g)
	if key=="dash":
		g.dashboard.update()
	frame_camera(key,float(frame)/count)
	frame += 1
	total += 1
	if frame==count:
		sequence += 1
		frame = 0
