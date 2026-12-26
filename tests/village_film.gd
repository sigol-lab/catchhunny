extends "res://tests/drive_film.gd"
## One real game, no login, payments or live saves. Cameras, weather and
## starting positions are chosen for the reel. Driving, boxes and vehicles
## use the same solver and inputs as the village. 60 ticks per second.
const Views = preload("res://tests/gallery.gd")
const CUTS := [
	["plaza",214],["house_row",176],["cafe",164],["warehouse",163],
	["road",200],["zebra",145],["bridge",158],["river",159],
	["span",264],["pines",242],["mill",152],["snow",173],
	["rain",177],["dusk",152],["ponies",158],["lamps",211],
	["evening",209],["trail",240],["camp",232],["together",200]]
const EXTRA := {"plaza":.168,"river":-.101,"cafe":-.122,"warehouse":.086,"house_row":-.146,
	"lamps":.142,"ponies":-.11,"bridge":.09,"mill":.156,"road":-.049,"rain":.06,"evening":-.168}
var wants: PackedStringArray
var clip := []
var mark: Vector3
var focus: Vector3
var field: float
var angle: float

func start():
	super.start()
	wants = OS.get_cmdline_user_args()
	for row in CUTS:
		if wants.is_empty() or row[0] in wants:
			clip.append(row)
	scene(41)
	g.ui.hide()
	check(not clip.is_empty() and g.book.memory_only and not g.cloud and not g.link.active,"isolated shoot")
	g.cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.cam.near = .093

func take(key: String):
	g.ui.hide()
	if key not in Views.SHOTS or key=="camp":
		prepare(key)
		return
	if not road.is_empty():
		scene(41)
		road = PackedVector2Array()
	g.cam.start_view()
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	var data: Array = Views.SHOTS[key]
	mark = data[0]
	focus = data[1]
	field = data[2]
	angle = EXTRA.get(key,.073)
	var moment: float = data[3] if data.size()>3 else 30.
	if moment<0.:
		for slot in range(310,371):
			moment = 480.*slot+52.
			if fmod(moment,2400.)>1630.: continue
			g.calendar.restore(moment)
			if g.calendar.weather()==g.calendar.RAIN: break
	if key=="river": moment = 1305.
	g.calendar.restore(moment)
	g.calendar.light(g)
	match key:
		"plaza","evening":
			place(-2.3,3.65)
			g.decide(0,"pose/13" if key=="evening" else "pose/3")
		"warehouse":
			place(34.,3.3)
		"road","rain","bridge":
			place(3.,-6.1)
		"lamps","ponies":
			place(117.4,-51.38)
		_:
			place(-1.,5.)
	print("Village take ",key," frame ",total," time ",moment)

func step():
	if out: return
	if sequence>=clip.size():
		out = true
		g.sound.stop_all()
		g.online = false
		g.started = false
		print("PASS village reel %d physics steps"%total if not errors else "FAIL village reel "+str(errors))
		quit(mini(1,errors))
		return
	var key: String = clip[sequence][0]
	var ticks: int = clip[sequence][1]
	if not frame: take(key)
	control(key)
	g.tick(DT)
	g._process(DT)
	g.ui.hide()
	var progress := (frame+.5)/ticks
	if key in Views.SHOTS and key!="camp":
		var w := lerpf(progress,smoothstep(0.,1.,progress),.455)-.5
		var arm := (mark-focus).rotated(Y,w*angle*1.48)*(1.-.137*w)
		g.cam.fov = field
		view(focus,arm-Y*w*minf(.87,mark.distance_to(focus)*.039))
	else:
		lens(key,progress)
	if frame+1==ticks:
		if not road.is_empty():
			check(g.seat==[true,true] and r.speed>5. and not r.broken and g.site.state[0]==g.site.CARGO,"ride and cargo "+key)
			print(key," end ",r.position," speed ",r.speed)
		if key=="rain": check(g.calendar.weather()==g.calendar.RAIN,"rain")
		if key=="snow": check(g.calendar.weather()==g.calendar.SNOW,"snow")
		sequence += 1
		frame = 0
	else:
		frame += 1
	total += 1
