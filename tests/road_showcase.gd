extends SceneTree
## A continuous trip in Godot Movie Maker. Reuse the controller from the
## two-process playthrough, and move only the spectator camera between shots.
const Game = preload("res://yard.gd")
const DELTA := 1.0/60
class Player:
	extends "res://tests/live_drive.gd"

	func click(game,_where:=Vector2.ZERO):
		game.decide(game.my,"grab")

var g := Game.new()
var crew := [Player.new(),Player.new()]
var total := 0
var arrival := 0
var departure := 0
var lift := 0
var stop := false
var title: Panel
var foot: Label
var last_title := ""
var trip_begin := 0
var trace := ""

func _initialize():
	call_deferred("start")

func start():
	root.add_child(g)
	g.book.path = "res://.tests/story_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.folder = "res://.tests/album"
	g.album.enabled = false
	g.online = true
	g.started = true
	g.enter()
	g.set_process(false)
	g.set_physics_process(false)
	g.configure_work(41,false)
	g.cam.fov = 47
	g.album.panel_buttons.hide()
	g.room_ui.hide()
	title = g.panel(28,28,540,55)
	foot = g.label_at(title,"",22,12,20,"1d6861")
	physics_frame.connect(step)

func tag(message: String):
	if last_title==message:
		return
	print("Take ",total," (",snappedf(total*DELTA,0.1),") ",message)
	last_title = message
	title.visible = not message.is_empty()
	foot.text = message
	foot.reset_size()
	title.size.x = 43+foot.get_minimum_size().x

func aim(p: Vector3,delta: Vector3):
	g.cam.position = p+delta
	g.cam.look_at(p)

func walk(k: int,x: float,z: float):
	var d: Vector3 = Vector3(x,0,z)-g.players[k].position
	g.motion[k] = (Vector2(d.x,d.z)*1.56).limit_length(0.79)
	if absf(d.x)+absf(d.z)<0.16:
		g.motion[k] = Vector2.ZERO

func controls():
	if total<65:
		return
	if total<125:
		walk(0,1.43,3.586)
		return
	if total==125:
		g.motion[0] = Vector2.ZERO
		if not g.talk_here():
			fail("missed resident")
			return
		g.dialogue.cycle()
		g.dialogue.cycle()
		g.dialogue.cycle()
		if g.dialogue.job!=0:
			fail("incorrect job")
			return
	elif total==249:
		g.dialogue.accept()
	elif total==269:
		g.decide(1,"vote0")
		if g.job!=41 or g.site.ticket!=0:
			fail("invitation")
			return
	elif total==300 or total==433:
		g.toggle_map()
	elif total==440:
		for actor in crew:
			actor.advance(4)
	if total<440:
		return
	if g.job==41 or (g.street_plot and not g.street().supplied()):
		for pn in 2:
			var actor = crew[pn]
			if actor.phase<20:
				g.my = pn
				actor.step(g,pn,DELTA,func(key):g.decide(pn,key))
				g.my = 0
			else:
				g.motion[pn] = Vector2.ZERO
		if not departure and crew[0].phase==14 and g.seat==[true,true]:
			departure = total
		if not trip_begin and g.street().rigs.size()>10 and g.street().rigs[10].position.x>44:
			trip_begin = total
		var message := str(crew[0].phase)+"/"+str(crew[1].phase)
		if trace!=message:
			trace = message
			print("input ",total," ",trace)
		return
	if not arrival:
		arrival = total
		g.motion = [Vector2.ZERO,Vector2.ZERO]
	if total-arrival>61 and not lift:
		for pn in 2:
			walk(pn,(pn*2-1)*1.95,3.21)
		if g.motion==[Vector2.ZERO,Vector2.ZERO]:
			g.decide(0,"grab")
			g.decide(1,"grab")
			if g.carried!=[-1,1]:
				fail("sofa handles")
				return
			lift = total
	if lift:
		for pn in 2:
			g.motion[pn] = Vector2(0,0.705) if total-lift>43 and total-lift<142 else Vector2.ZERO

func photography():
	var a: Vector3 = g.players[0].position
	var b: Vector3 = g.players[1].position
	var mid := a.lerp(b,0.5)
	var elapsed := float(total)
	if g.job==0:
		if lift:
			tag("Catch hunny     ·     이제 같이 들어 볼까?")
			var t := (total-lift)/180.0
			aim(g.sofa.position+Vector3.UP*0.57,Vector3(-2.81+t*3.15,1.84-t*0.72,6.43))
		elif not arrival or total-arrival<59:
			tag("빵나무로 01번지     ·     차단기가 열렸어요")
			aim(mid+Vector3(0,0.66,-1.0),Vector3(2.87,5.61,8.46))
		else:
			tag("보리의 부탁     ·     빵집 소파 배송")
			aim(mid.lerp(g.sofa.position,0.282)+Vector3.UP*0.64,Vector3(-3.175,5.832,8.331))
		return
	var s = g.site
	if total<125:
		tag("Catch hunny     ·     두 사람의 첫 출동")
		aim(mid+Vector3(0,0.985,-1.2),Vector3(-5.757+0.041*elapsed,3.634-0.015*elapsed,7.116))
	elif total<270:
		tag("")
		aim(s.residents[0].position+Vector3(0,0.05,0.573),Vector3(3.631,2.42,4.65))
	elif total<440:
		tag("" if g.minimap.enlarged else "의뢰 수락     ·     먼저 출동 창고로")
		aim(Vector3(0,1.22,2.1),Vector3(-6.43,6.25,7.83))
	elif crew[0].phase<7:
		tag("광장 동쪽     ·     출동 창고로")
		if mid.x<8.55:
			var t := smoothstep(467.0,751.0,elapsed)
			aim(mid+Vector3.UP*0.983,Vector3(-3.4+4.32*t,3.81-1.26*t,6.69))
		else:
			# Look down the path between the post office and cleaning shop.
			aim(mid+Vector3(1.228,0.719,-0.84),Vector3(-8.8,4.37,0.28))
	elif not departure:
		if s.rigs.size()==10:
			tag("창고 접수대     ·     오늘의 차 빌리기")
			aim(Vector3(30.07,1.297,4.077),Vector3(-5.125,4.413,-12.323))
		else:
			tag("소파 벨트     ·     픽업트럭에 싣기")
			var focus: Vector3 = b.lerp(s.rigs[10].position,0.33)+Vector3.UP*0.92
			if s.hand[1]!=5 and s.owner_id[5]!=10:
				aim(Vector3(29.48,0.89,3.25),Vector3(9.28,5.743,0.78))
			else:
				aim(focus,Vector3(5.612,2.46,2.94))
	else:
		var cab = s.rigs[10]
		var p: Vector3 = cab.position
		if crew[0].phase==14 and p.x<43.5:
			tag("둘이 타고 동쪽 다리로")
			aim(p+Vector3.UP*1.183,Vector3(-5.82,6.043,8.21))
		elif crew[0].phase==14 and p.x<91:
			tag("꿀바람 강     ·     일곱 개의 다리")
			aim(p+Vector3.UP*1.17,Vector3(5.9-(p.x-44)*0.145,2.007+absf(p.x-62)*0.127,6.237))
		elif crew[0].phase==14 and p.x<181:
			tag("마을 한 바퀴     ·     48개의 목적지")
			aim(p+Vector3(1.42,1.276,0),Vector3(-10.66,3.631,-3.773))
		elif crew[0].phase==14 and p.x<221:
			tag("빵나무로     ·     왼쪽 진입로")
			aim(p+Vector3(3.85,0.584,-4.36),Vector3(-7.14,18.394,22.134))
		elif crew[0].phase==14:
			tag("주차 칸에 세우고 함께 내리기")
			aim(p+Vector3(0,1.12,-1.47),Vector3(5.334,6.231,7.972))
		else:
			tag("차에서 내린 장비는 입구 발판으로")
			var spot: Vector3 = s.check_in()
			aim(b.lerp(spot,0.33)+Vector3.UP*0.87,Vector3(4.114,3.59,5.967))
	s.art.belt.sightline(g.cam.position,mid+Vector3.UP)

func fail(why: String):
	print("FAIL ",why," frame ",total," ",g.players[0].position," ",g.players[1].position)
	stop = true
	quit(1)

func step():
	if stop:
		return
	controls()
	if stop:
		return
	g.tick(DELTA)
	g.animate(DELTA)
	g.sound.hear(g)
	g.dialogue.update()
	g.hud.show()
	g.minimap.update_map()
	g.waybill.update()
	g.hud.hide()
	g.album.notice.hide()
	for label in g.tags:
		label.hide()
	photography()
	total += 1
	if total>=4720:
		fail("timeout")
	if lift and total-lift==189:
		g.sound.stop_all()
		stop = true
		if not departure or not trip_begin or g.carried!=[-1,1] or g.sofa.position.z<4.1:
			fail("missed cargo or trip")
			return
		print("PASS on the road, continuous input to delivery, sofa lifted, ",total," frames")
		quit(0)
