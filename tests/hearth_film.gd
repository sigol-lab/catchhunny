extends "res://tests/drive_film.gd"
## Game footage. Fresh temporary account, deterministic camera marks and inputs.
## First visit the home with all 50 additions, then use the real pump controls.
const L = preload("res://home/layout.gd")
const TAKES := [
	["tea",202],["study",212],["snow",164],["play",174],
	["garden",230],["design",265],["camp",211],["stove",182],["keys",234],
	["pump",600],["dinner",181],["evening",213],["goodnight",186]]
var props := {}
var picture := false

func start():
	g.args.append("--tour")
	super.start()
	picture = "--stills" in g.args

func add_piece(k: int,x: float,z: float,turn:=0,dye:=0):
	var rev: int = g.home.layout.rev
	g.decide(0,"home/set,0,%d,%d,%d,%d,%d,1,%d"%[k,roundi(x*100),roundi(z*100),posmod(turn,24),dye,rev])
	check(g.home.layout.rev==rev+1,"placement "+str([k,x,z])+" "+g.planner.message.text)
	if k>60 and g.home.layout.rev==rev+1:
		props[k] = g.home.layout.rows.size()

func tabletop(table: int,x: float,z: float,items: Array):
	add_piece(table,x,z)
	var gap := .052
	var w := gap*(items.size()-1)
	for k in items:
		w += L.extent(k).x
	var pos := x-w*.5
	for k in items:
		var width := L.extent(k).x
		add_piece(k,pos+.5*width,z)
		var row: Array = g.home.layout.rows.back()
		check(L.support(g.home.layout,row).size()>0,"tabletop "+L.title(k))
		pos += gap+width

func decorate():
	g.calendar.restore(366.)
	var base := L.initial()
	base.rows = base.rows.slice(0,8)
	g.book.data.plot = base
	for j in 6:
		g.book.record(j%2,-1,3)
	scene(6)
	for k in 3:
		add_piece(20,-11.5,-7.41+2*k,6)
	tabletop(10,-9.9,-7.63,[62,100,61])
	tabletop(5,-7.34,-7.64,[71,72,79])
	tabletop(1,-4.8,-7.67,[91,95,94])
	tabletop(1,-2.27,-7.67,[73,97,99])
	tabletop(5,.26,-7.64,[75,78,80])
	add_piece(44,2.88,-7.84)
	tabletop(10,-9.9,-4.28,[63,69,64])
	tabletop(10,-7.34,-4.28,[65,67,70])
	tabletop(10,-4.8,-4.28,[66,68,83])
	tabletop(5,-2.27,-4.28,[76,77,74])
	tabletop(5,.26,-4.28,[93,98,96])
	tabletop(1,2.82,-4.28,[81,88,82])
	tabletop(107,-6.18,-2.05,[85,84])
	add_piece(89,-8.89,-2.01)
	add_piece(86,-10.37,-2.09)
	add_piece(87,-7.69,-2.10)
	add_piece(90,-4.03,-1.68,-2)
	add_piece(92,2.23,-6.24,1)
	add_piece(103,3.55,-6.14,-1)
	add_piece(45,2.8,-6.14)
	add_piece(108,-4.,3.71)
	add_piece(110,-4.,3.07)
	add_piece(106,-6.31,4.73,5)
	add_piece(105,-4.,5.34)
	add_piece(109,.33,6.9,-4)
	tabletop(104,-2.03,4.83,[101,102])
	for i in 2:
		var s := 1. if i else -1.
		add_piece(39,-4.+s*3.53,1.74)
		add_piece(39,-4.+s*5.23,4.64)
		add_piece(37,-4.+s*2.26,6.21)
		add_piece(37,-4.+s*3.91,5.57)
		add_piece(36,-4.+s*4.53,1.27)
	for j in 3:
		add_piece(35,-6.+2*j,2.14)
	check(props.size()==50,"all fifty accepted "+str(props.size()))
	g.work_ui()
	g.cam.fov = 45.
	place(-7.48,-1.84)

func set_up_take(action: String):
	print("Scene ",action," ",total)
	g.acting=[false,false]
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.cam.fov = 44.
	g.cam.start_view()
	match action:
		"tea": decorate()
		"study": g.calendar.restore(1087.)
		"snow":
			g.decide(0,"home/night")
			g.cam.fov = 39.
		"play": g.cam.fov = 42.
		"garden":
			g.decide(0,"home/night")
			place(-6.4,2.98)
			g.calendar.restore(1586.)
		"design":
			g.planner.open()
			g.planner.zoom=8.33
			g.planner.center=Vector2(-7.54,-5.88)
			g.planner.camera()
			g.planner.category(8)
			g.planner.select(g.home.layout.rows[props[79]-1])
		"camp":
			g.planner.clear_selection()
			g.planner.close()
			scene(41)
			place(33.89,-120.1,2.58)
			g.calendar.restore(2007.)
			g.cam.fov=46.
		"stove":
			scene(6)
			place(1.34,-5.2)
			g.calendar.restore(2048.)
			g.cam.fov=43.
		"keys":
			g.hud.show()
			g.work_ui()
			g.binds.open()
			check(g.binds.visible(),"keyboard panel visible")
		"pump":
			g.binds.close()
			shot("pump")
			caption.hide()
			g.calendar.restore(722.)
		"dinner":
			scene(6)
			g.calendar.restore(1861.)
			g.cam.fov=41.
			place(-8.03,-5.86)
		"evening":
			place(-4.,4.27,1.05)
			for pn in 2:
				g.decide(pn,"grab")
			check(g.home.seated==[props[110],props[110]],"pair seated")
			g.calendar.restore(1826.)
			g.cam.fov=52.
		"goodnight":
			g.cam.fov=44.
			g.calendar.restore(2051.)
	g.calendar.light(g)

func pose_camera(action: String,t: float):
	var f := smoothstep(.0,1.,t)
	match action:
		"tea","dinner":
			var day := action=="tea"
			var eye := Vector3(.93,1.07,2.18) if day else Vector3(-.47,.457,1.72)
			view(Vector3(-9.9,1.323,-7.63),eye.rotated(Y,(-.695 if day else .53)*f))
		"study":
			view(Vector3(-7.74+.76*f,1.33,-7.64),Vector3(.534-.81*f,.674,1.67))
		"snow":
			view(Vector3(-4.74+.57*f,1.211,-7.67),Vector3(-.517+.79*f,.345,1.427))
		"play":
			view(Vector3(-2.31,1.265,-7.67),Vector3(.39-.6*f,.51,1.648+.445*f))
		"garden":
			view(Vector3(-8.81+3.81*f,.912,-2.01),Vector3(.92-1.32*f,1.28,2.52))
		"camp":
			view(Vector3(34,.947,-119.28),Vector3(-1.87,.897,3.128).rotated(Y,.175*f))
		"stove","keys":
			view(Vector3(2.88,.991,-7.37),Vector3(.95-.86*f,.61,2.325+.35*f))
		"pump":
			if frame<106:
				view(g.site.hotspot(6)+Y*1.47,Vector3(3.21-.015*frame,1.826,5.841))
			elif frame<268:
				frame_camera("pump",(frame-106.)/162.)
			else:
				var u := (frame-268.)/332.
				view(g.site.hotspot(6)+Y*1.238,Vector3(3.5-.90*u,2.43-.417*u,6.247-.66*u))
		"evening":
			view(Vector3(-4,1.13,4.24),Vector3(2.76,2.1,5.057).rotated(Y,-.37*f))
		"goodnight":
			view(Vector3(-4.03,1.15,4.22),Vector3(-1.856-.355*f,.654+.33*f,3.564+.472*f))

func step():
	if out:
		return
	if sequence==TAKES.size():
		out = true
		g.sound.stop_all()
		g.online = false
		g.started = false
		OS.delay_msec(110)
		g.queue_free()
		await process_frame
		await process_frame
		print("PASS hearth film %d ticks, 50 props, steam after two jets"%total if not errors else "FAIL shots "+str(errors))
		quit(mini(1,errors))
		return
	var action: String = TAKES[sequence][0]
	var ticks: int = TAKES[sequence][1]
	if frame==0:
		set_up_take(action)
	if action=="pump":
		g.acting = [frame>=120 and frame<482,frame>=131 and frame<482]
		if frame==130:
			check(g.site.spray_time[6]==0.,"single hose blocked")
		if frame==477:
			print("Active jets ",g.site.hit_by," heat ",g.site.spray_time[6])
			check(g.site.spray_time[6]>=1.,"cool down")
		if frame==598:
			check(not g.site.ashes[6].visible,"steam cleared")
	if action=="design":
		var f := smoothstep(.1,.57,frame/float(ticks))
		g.planner.pointer=g.cam.unproject_position(Vector3(-7.3+f*.688,1.116,-5.96-1.68*f))
		if frame==174:
			g.planner.place()
		if frame==201:
			g.planner.category(7)
	g.calendar.advance(DT)
	g.tick(DT)
	g._process(DT)
	pose_camera(action,frame/float(ticks))
	if picture and (frame in [40,134] or (action=="pump" and frame in [396,447,491,573])):
		still(action+"_"+str(frame))
	frame+=1
	total+=1
	if frame==ticks:
		sequence += 1
		frame = 0

func still(label: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tests/take21_"+label+".png")
