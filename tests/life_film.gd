extends "res://tests/drive_film.gd"
## Actual gameplay and models. Camera cuts, route phases and furniture layout
## are staged in a temporary wallet, with no cloud connection or player saves.
const L = preload("res://home/layout.gd")
const TAKES := [
	["morning",244],["hello",151],["yield",336],["turn",298],
	["trip",244],["late",205],["planner",353],["kitchen",156],["loft",205],
	["music",158],["fish",180],["room",207],["sofa",226],
	["garden",266],["swing",254]]
var sim
var at_swing := 0

func vehicle_phase(i: int,pos: Vector2):
	sim.phase[i] = sim.paths[i].closest(pos)
	sim.pace[i] = sim.Routes.cruise[i]
	sim.locate(i)

func furniture(k: int,x: float,z: float,angle:=0,dye:=0):
	var rev: int = g.home.layout.rev
	g.decide(0,"home/set,0,%d,%d,%d,%d,%d,1,%d"%[k,roundi(x*100),roundi(z*100),posmod(angle,24),dye,rev])
	check(g.home.layout.rev==rev+1,"prop "+str([k,x,z]))

func studio():
	var base := L.initial()
	base.wings = L.NORTH
	base.rows = base.rows.slice(0,17)
	g.book.data.plot = base
	for j in 4:
		g.book.record(j%2,-1,3)
	scene(6)
	for pair in [[47,-10.1,-7.78],[44,-7.5,-7.8],[53,-4.98,-7.77],[46,-5.57,-5.03],
		[41,-7.5,-5.93],[45,-7.5,-3.83],[58,-4.48,-4.34],
		[51,-2.15,-7.78],[52,-.21,-7.78],[59,1.77,-7.76],[57,3.67,-7.55],
		[43,1.57,-4.46],[42,-8.72,-14.05],[46,-6.72,-14.25],[46,-10.75,-14.39],
		[50,-.36,-14.35],[49,-3.44,-14.86],[24,-8.63,-11.74]]:
		furniture(pair[0],pair[1],pair[2])
	for j in 8:
		furniture(21 if j%3==0 else 20,j*2-10.5,-15.5)
	for j in 3:
		furniture(20,-11.5,-14.40+j*2,6)
	furniture(48,-5.51,-14.11,6)
	furniture(54,-10.73,-5.94,6)
	furniture(55,-10.63,-4.13,5)
	furniture(56,3.64,-5.76,-5)
	for pos in [-7.,-5.,-3.,-1.]:
		for z in [3.,5.,7.]:
			furniture(25,pos,z)
	for pos in [-7.,-5.,-3.,-1.]:
		furniture(35,pos,1.94)
	for side in [-1,1]:
		furniture(39,-4+side*4.74,.79)
		furniture(39,-4+side*6.83,4.21)
		furniture(36,-4+side*3.47,1.13)
		furniture(37,-4+side*2.61,4.69)
		furniture(37,-4+side*3.1,6.78)
	g.work_ui()
	g.planner.open()
	g.planner.category(5)
	g.planner.choose(1)

func prepare(action: String):
	g.cam.start_view()
	g.cam.fov = 49.
	g.acting = [false,false]
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.hud.hide()
	g.room_ui.hide()
	g.minimap.hide()
	road = PackedVector2Array()
	print("Take ",action," at ",total)
	match action:
		"morning":
			g.calendar.restore(479)
			scene(41)
			sim = g.site.traffic
			place(5,-17.35,1.38)
		"hello":
			vehicle_phase(31,Vector2(-2.699,-3.48))
			place(-7.22,.28,1.32)
		"yield":
			vehicle_phase(0,Vector2(-11.,-10.28))
			vehicle_phase(4,Vector2(64,-14.24))
			place(2.82,-10.24,1.246)
			for p in 2:
				g.players[p].rotation.y = -PI*.5
		"turn":
			g.calendar.restore(1749)
			vehicle_phase(2,Vector2(87,-10.28))
			vehicle_phase(38,Vector2(102.2,-7.))
			place(93.4,-4.22)
		"trip":
			g.calendar.restore(540)
			vehicle_phase(24,Vector2(-1818.5,-573))
			steer_to(Vector2(-1822.05,-613),Vector2.DOWN,9.5)
		"late":
			g.calendar.restore(1914)
			r.pilot = -1
			r.rider = -1
			g.seat = [false,false]
			place(3.,-17.65)
			vehicle_phase(1,Vector2(-9,-10.28))
			vehicle_phase(7,Vector2(19,-14.24))
		"planner":
			g.calendar.restore(514)
			studio()
		"kitchen":
			g.planner.close()
			g.hud.hide()
			g.room_ui.hide()
			place(.12,-2.38)
			g.cam.fov = 47.
		"loft":
			place(2.4,-2.)
			g.cam.fov = 51.
		"music":
			place(-1.,1.26)
			g.cam.fov = 43.
		"fish":
			g.calendar.restore(1758)
			g.cam.fov = 41.
		"room":
			g.calendar.restore(1778)
			g.cam.fov = 51.
		"sofa":
			g.calendar.restore(1811)
			place(-7.5,-4.62,1.02)
			for i in 2:
				g.decide(i,"grab")
			check(g.home.seated[0]>0 and g.home.seated[0]==g.home.seated[1],"shared sofa")
		"garden":
			for i in 2:
				g.decide(i,"jump")
			place(-4.,7.93,1.02)
			g.calendar.restore(1708)
			g.cam.fov = 49.
		"swing":
			g.calendar.restore(1767)
			g.cam.fov = 46.
	g.calendar.light(g)

func control(action: String):
	match action:
		"yield":
			if frame==130:
				check(sim.pace[0]<.01,"vehicle yielded")
			if frame>=151 and frame<259:
				g.motion = [Vector2.UP,Vector2.UP]
			else:
				g.motion.fill(Vector2.ZERO)
			if frame==311:
				check(sim.pace[0]>3.3,"continued after crossing")
		"trip":
			g.motion[0] = Vector2(0,-.643)
		"planner":
			var ui = g.planner
			match frame:
				91:
					ui.category(6)
					ui.choose(9)
				178: ui.dye(5)
				222: ui.dye(0)
				269:
					ui.place()
					at_swing = g.home.layout.rows.size()
					check(g.home.layout.rows.back()[L.KIND]==60,"installed swing")
			if frame<269:
				var p := Vector3(-5.25,.083,4.25) if frame<91 else Vector3(1.,.083,6.5).lerp(Vector3(-4.,.083,4.75),smoothstep(92.,172.,float(frame)))
				ui.pointer = g.cam.unproject_position(p)
				ui.ghost()
		"garden":
			for i in 2:
				g.motion[i] = Vector2.UP if g.players[i].position.z>6.04 and g.home.seated[i]<0 else Vector2.ZERO
			if frame==102:
				g.decide(0,"grab")
			if frame==147:
				g.decide(1,"grab")
			if frame==212:
				check(g.home.seated==[at_swing,at_swing],"board swing")

func lens(action: String,t: float):
	match action:
		"morning":
			view(Vector3(4.372+2.17*t,1.271,-12.12),Vector3(-3.448+2.58*t,3.9-.592*t,-12.3+.946*t))
		"hello":
			var walker: Node3D = sim.visuals[31].root
			view(walker.position+Y*.913,Vector3(-.71+t*.58,.964,3.399-t*.37))
		"yield":
			var w := smoothstep(.55,.99,t)
			view(Vector3(1.34+2.*w,1.02,-10.61-w*1.42),Vector3(5.41-.47*t,1.98,-5.311-w*3.648))
		"turn":
			view(Vector3(96.4,1.062,-8.97+1.626*t),Vector3(6.69,3.891-t*.57,6.321-t*.364))
		"trip":
			view(r.position+Y*1.23+Vector3.BACK*3.36+X*.954,Vector3(2.947,5.62-t*1.639,-9.32).rotated(Y,.154*t))
		"late":
			view(Vector3(5.7,1.,-11.952),Vector3(-2.357,4.47-.72*t,-11.866+t*.928))
		"kitchen":
			view(Vector3(-1.37+t*2.34,1.02,-7.66),Vector3(.614,.876,3.196))
		"loft":
			view(Vector3(-7.51+t*4.19,1.135,-14.21),Vector3(.243-t*.54,1.761,5.26))
		"music":
			view(Vector3(-5.224+.467*t,.795,-7.633),Vector3(-.273+.612*t,.962,1.872))
		"fish":
			view(Vector3(-10.26+.52*t,1.153,-7.854),Vector3(.485-.731*t,.28,1.966))
		"room":
			# The actors are still outside during this interior cut. The
			# spectator looks into the room from above the porch.
			var target := Vector3(-7.38,1.24,-5.962)
			g.home.space.sightline(target)
			check(not g.home.space.attic.visible,"cutaway for room")
			view(target,Vector3(1.03-1.56*t,2.81-1.28*t,5.36))
		"sofa":
			view(Vector3(-7.5,1.286,-5.86),Vector3(-.548+1.32*t,.781-.286*t,3.887-.54*t))
		"garden":
			view(Vector3(-4,1.217,5.251),Vector3(2.283,2.245,5.686).rotated(Y,-t*.216))
		"swing":
			view(Vector3(-4.,1.299,4.923),Vector3(-.68,.761,3.519).rotated(Y,.511*t))

func step():
	if out:
		return
	if sequence==TAKES.size():
		out = true
		g.sound.stop_all()
		g.started = false
		g.online = false
		print("PASS neighbourhood film %d physics frames"%total if not errors else "FAIL neighbourhood film "+str(errors))
		quit(mini(1,errors))
		return
	var action: String = TAKES[sequence][0]
	var ticks: int = TAKES[sequence][1]
	if frame==0:
		prepare(action)
	control(action)
	g.calendar.advance(DT)
	g.tick(DT)
	g._process(DT)
	lens(action,frame/float(ticks))
	if frame+1==ticks:
		if action=="trip":
			check(g.seat==[true,true] and r.speed>6. and not r.broken,"countryside pass")
		sequence += 1
		frame = 0
	else:
		frame += 1
	total += 1
