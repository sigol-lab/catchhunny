extends "res://tests/showcase.gd"
## Run in Movie Maker mode at 30 fps. Gameplay has two 60 Hz physics
## ticks per output frame. Each take starts with staged positions. No login.
const B = preload("res://village/backroads.gd")
const Driver = preload("res://tests/live_drive.gd")
const Roadside = preload("res://village/lookouts.gd")
const DT := 1./60
const Y := Vector3.UP
const X := Vector3.RIGHT
const SHOTS := [
	["pair",124],["foam",94],["water",102],["pump",224],
	["showroom",288],["cart",144],["map",172],["span",264],
	["valley",252],["pines",242],["wind",206],["gulch",215],
	["light",230],["trail",240],["camp",232],["together",200]]
var driver := Driver.new()
var road := PackedVector2Array()
var cursor := 0
var anchor := Vector3.ZERO
var forward := X
var side := Vector3.BACK
var chase := 0.

func start():
	super.start()
	caption.hide()
	g.started = true
	g.album.enabled = false
	g.cam.current = true

func wash():
	scene(4)
	g.truck.transform = Transform3D(Basis.IDENTITY,g.PAD)
	g.truck.force_update_transform()
	for i in 2:
		var p = g.players[i]
		p.position = g.PAD+Vector3(-4.12,.053,-.93 if i==0 else 1.28)
		p.rotation.y = PI*.5
		p.force_update_transform()
	for j in [2,3,4,6]:
		g.spots[j].value = 2.0

func steer_to(p: Vector2,h: Vector2,initial:=8.31):
	r = g.site.rigs[2]
	var yaw := atan2(-h.x,-h.y)
	r.transform = B.ground_pose(p,yaw)
	r.target_pose = r.transform
	r.force_update_transform()
	r.pilot = 0
	r.rider = 1
	r.speed = initial
	r.wheel_input = 0.
	chase = yaw
	g.site.reseat()
	if g.site.state[0]!=g.site.CARGO:
		g.site.mount_item(r,0,0)
		g.site.settling.clear()
	g.site.cargo_tick(DT)
	g.site.goods[0].force_update_transform()

func destination(index: int):
	var p: Vector2 = B.STOPS[index][1]
	var face := Roadside.new().facing(p)
	if index%2:
		face *= -1
	anchor = Vector3(p.x,B.elevation(p),p.y)
	forward = Vector3(face.x,0,face.y)
	side = Vector3(face.y,0,-face.x)

func roadshot(key: Vector2,route_index:=0,skip:=-2):
	road = B.roads[route_index].duplicate()
	var i := road.find(key)+skip
	assert(i>=0 and i+1<road.size())
	cursor = i+1
	steer_to(road[i],road[i].direction_to(road[cursor]))

func camp():
	destination(2)
	var c := anchor+side*10.55+forward*4.68
	steer_to(Vector2(c.x,c.z),Vector2(forward.x,forward.z),0.)
	r.pilot = -1
	r.rider = -1
	g.site.reseat()
	for i in 2:
		var p = g.players[i]
		p.position = anchor+side*13.65+forward*(-.79+(i-.5)*1.436)+Y*.043
		p.rotation.y = atan2(forward.x,forward.z)+PI*i
		p.velocity = Vector3.ZERO
		p.force_update_transform()

func prepare(action: String):
	g.cam.start_view()
	g.cam.fov = 51
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	g.calendar.restore(841)
	g.hud.hide()
	g.minimap.hide()
	road = PackedVector2Array()
	print("Take ",action," tick ",total)
	match action:
		"pair","foam","water":
			wash()
		"pump":
			shot("pump")
			caption.hide()
		"showroom":
			scene(41)
			place(-108.68,105.8,1.61)
			g.hud.show()
			g.cam.center()
			g.cam.fresh = true
		"cart":
			g.motor_desk.close()
			r = g.site.rigs[9]
			check(r.kind==10 and r.finish_id==8,"trolley")
			g.cam.fov = 43
		"map":
			scene(41)
			g.hud.show()
			destination(1)
			steer_to(Vector2(anchor.x,anchor.z),Vector2(forward.x,forward.z),0.)
			g.site.goal = g.site.D.point(B.STOPS[4][1])
			g.site.path.update(g.site,0)
			g.minimap.enlarged = true
			g.minimap.atlas.open_for(g)
			g.minimap.update_map()
			check(g.minimap.atlas.rural and g.site.path.remaining>1000,"route")
		"span":
			g.minimap.enlarged = false
			g.site.goal = Vector3.INF
			roadshot(Vector2(501,-616),3,4)
			for j in road.size():
				road[j].x += 2.43
			steer_to(road[cursor-1],Vector2.UP)
			g.cam.fov = 59
		"valley":
			roadshot(Vector2(-375,-1184),0,2)
		"pines":
			destination(1)
			roadshot(B.STOPS[1][1])
		"wind":
			destination(3)
			roadshot(B.STOPS[3][1])
		"gulch":
			destination(0)
			roadshot(B.STOPS[0][1])
		"light":
			destination(4)
			roadshot(B.STOPS[4][1])
			g.calendar.restore(1717)
		"trail":
			roadshot(Vector2(-1932,131),18,-1)
			g.calendar.restore(1741)
		"camp":
			camp()
			g.calendar.restore(1760)
		"together":
			g.calendar.restore(1797)
			g.decide(0,"pose/13")
	g.calendar.light(g)

func control(action: String):
	if not road.is_empty():
		var pos: Vector2 = g.site.flat(r.position)
		if pos.distance_to(road[cursor])<3.5:
			cursor += 1
		driver.go(g,r,road[cursor],11.85)
		return
	match action:
		"pair","foam","water":
			g.acting = [frame>4 and frame<89,frame>9 and frame<94]
			if frame==42:
				check(g.jets[0].visible and g.jets[1].visible,"both sprays")
		"pump":
			input(action)
		"showroom":
			var desk = g.motor_desk
			match frame:
				24:
					check(g.talk_here() and desk.menu.visible,"dealer")
				29:
					desk.select(4)
				71:
					desk.choose_finish(6)
				130:
					desk.submit()
				162:
					check(g.village.color_for(4)==6 and g.site.rigs[8].finish_id==6,"blue digger")
					desk.select(10)
					desk.select_bay(1)
				186:
					desk.choose_finish(8)
				249:
					desk.submit()

func lens(action: String,t: float):
	if not road.is_empty():
		chase = lerp_angle(chase,r.rotation.y,1.-exp(-5.*DT))
	var local := Basis(Y,chase)
	match action:
		"pair":
			view(g.PAD+Vector3(-2.48,1.11,.2),Vector3(-4.83+.96*t,2.74,5.32))
		"foam":
			view(g.PAD+Vector3(-2.46,1.16,-.86),Vector3(-1.2+.7*t,1.04+.24*t,-3.76))
		"water":
			view(g.PAD+Vector3(-2.48,.97,1.25),Vector3(-1.48+.44*t,.83+.39*t,3.47))
		"pump":
			if frame<112:
				var a = g.site.rigs[0]
				view(a.position+Vector3(0,2.18,-4.1),Vector3(-8.07,1.56+t*.93,1.35+t*1.7))
			else:
				frame_camera("pump",t)
		"showroom":
			view(g.players[0].position+Vector3(.73,1.1,-.83),Vector3(4.11,2.46,4.51))
		"cart":
			var point: Vector3 = r.to_global(Vector3(0,.89,.33))
			var eye: Vector3 = r.to_global(Vector3(1.56,1.67,2.66))
			if frame<77:
				view(point,(eye-point).rotated(Y,-.44*t)*(1.+.71*t))
			else:
				view(Vector3(-109.77,1.35,114.73),Vector3(3.31-4.8*t,3.68,12.73))
		"span":
			view(r.position+Y*1.23-local.z*1.4,local*Vector3(4.36-5.34*t,3.4+1.13*t,8.94))
		"valley":
			view(r.position+Y*3.4-local.z*11.,Vector3(-9.-51.*t,24.+33.*t,46.))
		"pines":
			view(r.position+Y*1.35-local.z*1.56,local*Vector3(-3.9+1.4*t,2.78+.82*t,8.23))
		"gulch","trail":
			view(r.position+Y*1.21-local.z*1.71,local*Vector3(4.62-1.21*t,3.11+.83*t,8.9))
		"wind","light":
			var aim := anchor.lerp(r.position,.54)+side*6.+Y*(5.62 if action=="light" else 3.36)
			view(aim,(-side+forward*(.45-.31*t))*25.7+Y*(7.+2.7*t))
		"camp":
			var aim := anchor+side*14.11+Y*1.14
			view(aim,-side*(17.1-6.81*t)+Y*(6.2-3.81*t)-forward*(7.66-4.38*t))
		"together":
			var aim: Vector3 = (g.players[0].position+g.players[1].position)*.5+Y*1.03
			view(aim,-side*5.06+Y*(.73+.96*t)+forward*(-1.39+2.67*t))

func step():
	if out:
		return
	if sequence==SHOTS.size():
		out = true
		g.sound.stop_all()
		g.online = false
		g.started = false
		print("PASS drive film %d physics frames"%total if not errors else "FAIL drive film "+str(errors))
		quit(mini(1,errors))
		return
	var action: String = SHOTS[sequence][0]
	var ticks: int = SHOTS[sequence][1]
	if frame==0:
		prepare(action)
	control(action)
	g.tick(DT)
	g._process(DT)
	lens(action,frame/float(ticks))
	if frame+1==ticks:
		if not road.is_empty():
			check(g.seat==[true,true] and r.speed>5. and not r.broken and g.site.state[0]==g.site.CARGO,"ride and cargo "+action)
			print(action," end ",r.position," speed ",r.speed)
		sequence += 1
		frame = 0
	else:
		frame += 1
	total += 1
