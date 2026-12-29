extends RefCounted
## Centimetres in the shared plan and metres in the moving model. The
## centre aisle, hatch, desk, rack and two free chairs are permanent.
const S = preload("res://valley/shape.gd")
const R = preload("res://valley/rail_yard.gd")
const Van = preload("res://valley/caravan.gd")
const Motion = preload("res://valley/cabin_motion.gd")
const MODES := ["달빛 카페","파노라마 전망실","강바람 화물실"]
const COLOR := ["a95342","256962","416785"]
const SIZE := Vector2(4.21,12.66)
const SPAN := Vector2(374,1170)
const STOW := Vector3(1.172,.0,-4.321)
const MUG := Vector3(-1.484,.818,-1.817)
const BOX := Vector3(.0,.0,4.714)
const SEAT := [Vector3(-.928,.139,-3.248),Vector3(-.928,.139,-4.389),Vector3(.0,.126,4.43)]
const WING := [[0.,0.,95.,1170.,"통로"],[-120.,0.,145.,224.,"문"],[-122.,-344.,149.,485.,"창가"],[121.,-441.,148.,286.,"짐"],[0.,490.,380.,211.,"기관실"]]
const LIMIT := [[0,11],[-187,187],[-585,585],[0,3],[0,1]]
const GOODS := [["피크닉 방석",73,65,"df886b",2],["작은 찻상",76,56,"ad7345",10],["고리 달린 상자",75,73,"72a9ac",21],["커피 선반",118,58,"c59a64",39]]
const CATALOG := Van.PIECES+GOODS
const HEIGHT := [.55,1.47,.542,.228,.914,.548,.942,.278,.101,.692,.537,1.062]
var motion = Motion.new()
var shell: Node3D
var roof: Node3D
var hatch: Node3D
var walls := []
var axles := []
var frames := []
var solid := []
var straps := []
var lamps: Array[SpotLight3D] = []
var light_phase := -1
var latch: CollisionShape3D
var cup: Node3D
var wet: Node3D
var cup_at := Vector2.ZERO
var speed := Vector2.ZERO
var com := Vector2.ZERO
var sway := Vector2.ZERO
var roll := Vector2.ZERO
var wet0 := false
var slide := 1.
var edits := 0
var target_roll := Vector2.ZERO
var lead: Node3D

static func radius(row: Array) -> Vector2:
	var part: Array = CATALOG[int(row[0])]
	return Vector2(part[2],part[1])*.5 if int(row[3])%2 else Vector2(part[1],part[2])*.5

static func allowed(rows: Array) -> bool:
	for j in rows.size():
		var row: Array = rows[j]
		var pos := Vector2(row[1],row[2])
		var half := radius(row)
		if (pos.abs()+half).x>SPAN.x*.5 or (pos.abs()+half).y>SPAN.y*.5: return false
		for mask in WING:
			var gap := (pos-Vector2(mask[0],mask[1])).abs()-Vector2(mask[2],mask[3])*.5-half
			if gap.x<0. and gap.y<0.: return false
		for k in j:
			var v: Array = rows[k]
			var gap := (pos-Vector2(v[1],v[2])).abs()-radius(v)-half
			if gap.x<0. and gap.y<0.: return false
	return true

static func shade(ui):
	var font: Font = ui.ui.heading.get_theme_font("font")
	for item in WING:
		var dims: Vector2 = Vector2(item[2],item[3])*ui.scale_cm
		var cell := Rect2(ui.center+Vector2(item[0],item[1])*ui.scale_cm-dims*.5,dims)
		ui.canvas.draw_rect(cell,Color("79a79582"))
		ui.canvas.draw_string(font,cell.position+Vector2(0,cell.size.y*.5+5.),item[4],HORIZONTAL_ALIGNMENT_CENTER,cell.size.x,12,Color("295950"))

static func furnish(g,n: Node3D,k: int):
	if k<8:
		Van.furniture(g,n,k)
		return
	match k:
		8:
			g.box(n,Vector3.UP*.061,Vector3(.735,.122,.645),"f4c694",.059)
			g.box(n,Vector3.UP*.107,Vector3(.683,.091,.59),"dc7863",.044)
			for j in [-1,1]: g.ball(n,Vector3(j*.148,.162,.0),Vector3(.071,.027,.066),"f9e8bf")
		9:
			g.box(n,Vector3.UP*.64,Vector3(.76,.105,.56),"b87951",.039)
			g.cylinder(n,Vector3.UP*.318,.071,.617,R.BRASS)
			g.cylinder(n,Vector3.UP*.049,.242,.098,R.OX)
			g.cylinder(n,Vector3(.187,.803,.093),.061,.217,R.LEAF)
		10:
			g.box(n,Vector3.UP*.257,Vector3(.72,.505,.69),R.TEA,.052)
			g.box(n,Vector3.UP*.49,Vector3(.754,.081,.737),"cf9867",.029)
			for d in [-1.,1.]: g.box(n,Vector3(.215*d,.273,0),Vector3(.062,.548,.739),R.OX,.022)
		11:
			g.box(n,Vector3.UP*.473,Vector3(1.157,.922,.56),R.OX,.052)
			g.box(n,Vector3.UP*.953,Vector3(1.18,.095,.58),R.BRASS,.038)
			for d in [-1.,1.]: g.box(n,Vector3(.272*d,.484,.281),Vector3(.496,.743,.044),R.TEA,.021)
			g.cylinder(n,Vector3(-.311,1.216,0),.151,.476,R.NIGHT)
			for j in 3: g.cylinder(n,Vector3(.025+.165*j,1.074,.112),.067,.153,R.PALE)

func install(g,b):
	# The standing space and its moving parts are all children of one
	# physics body. No stack of independent rigid constraints can explode.
	for d in [-1.,1.]:
		S.shape(b,Vector3(0,1.692,d*6.304),Vector3(4.13,3.448,.123))
		S.shape(b,Vector3(-2.014,1.592,d*3.778),Vector3(.148,3.274,5.056))
	S.shape(b,Vector3(2.014,1.592,0),Vector3(.148,3.274,12.6))
	latch = S.shape(b,Vector3(-2.014,1.59,.0),Vector3(.169,3.268,2.54))
	latch.disabled = true
	S.shape(b,Vector3(.0,3.392,0),Vector3(4.14,.232,12.59))
	for v in SEAT:
		S.shape(b,Vector3(v.x,.24,v.z),Vector3(.694,.476,.723))
	S.shape(b,STOW+Vector3.UP*.115,Vector3(1.336,.23,2.384))
	S.shape(b,MUG-Vector3.UP*.409,Vector3(.749,.822,.852))
	S.shape(b,Vector3(0,.529,5.642),Vector3(3.61,1.021,.802))

func exterior(g,b,mode: int,name0: String):
	if is_instance_valid(shell): S.drop(shell)
	shell = g.group(b)
	roof = g.group(shell)
	walls.clear()
	straps.clear()
	lamps.clear()
	light_phase = -1
	axles.clear()
	var paint: String = COLOR[mode]
	var seq := {}
	var tr := Transform3D.IDENTITY
	g.box(shell,Vector3.DOWN*.286,Vector3(4.19,.404,12.634),R.NIGHT,.132)
	g.box(shell,Vector3.DOWN*.121,Vector3(4.211,.246,12.675),R.BRASS,.075)
	for i in 19:
		var x := (i-9)*.214
		R.bar(seq,["a97450","ab7851","bd885c"][i%3],tr,Vector3(x,.006,0),Vector3(.209,.031,12.557))
	g.box(roof,Vector3.UP*3.297,Vector3(4.378,.205,12.842),R.PALE,.098)
	g.box(roof,Vector3.UP*3.494,Vector3(4.251,.371,12.69),R.NIGHT,.181)
	g.box(roof,Vector3.UP*3.713,Vector3(3.369,.178,11.653),paint,.089)
	for j in 7:
		g.box(roof,Vector3(0,3.797,(j-3)*1.74),Vector3(3.39,.072,.095),R.OX)
		R.lamp(g,roof,Vector3(.0,3.119,(j-3)*1.719),.149,R.WARM)
		if j%2 and DisplayServer.get_name()!="headless":
			var pool := SpotLight3D.new()
			pool.position = Vector3(.0,2.981,(j-3)*1.719)
			pool.rotation.x = -PI*.5
			pool.light_color = Color("ffcb83")
			pool.spot_angle = 69.
			pool.spot_range = 4.93
			pool.light_energy = .0
			pool.shadow_enabled = false
			pool.distance_fade_enabled = true
			pool.distance_fade_begin = 47.
			pool.distance_fade_length = 17.
			pool.visible = false
			shell.add_child(pool)
			lamps.append(pool)
	for i in 2:
		var side := -1. if not i else 1.
		var wall0 = g.group(shell)
		walls.append(wall0)
		var panel := {}
		var x := 2.021*side
		for j in [-1.,1.]:
			var z: float = j*3.775
			g.box(wall0,Vector3(x,.476,z),Vector3(.162,1.075,5.067),paint,.071)
			g.box(wall0,Vector3(x,3.,z),Vector3(.162,.503,5.067),paint,.059)
			for y in [.195,.871,2.87]:
				R.bar(panel,R.BRASS,tr,Vector3(x,y,z),Vector3(.215,.066,5.08))
			for q in 4:
				# One broad pane frames both reservable seats, even with
				# hats on. The two outer bays keep their original width.
				var az: float = j*([1.287,2.573,5.034,6.21][q] if not i and j<0. else 1.287+q*1.641)
				R.bar(panel,R.TEA,tr,Vector3(x,1.856,az),Vector3(.178,1.869,.119))
				R.bar(panel,R.PALE,tr,Vector3(x,1.108,az),Vector3(.196,.135,.142))
			for h in [1.031,2.712]: R.bar(panel,R.PALE,tr,Vector3(x,h,z),Vector3(.207,.107,5.095))
		R.batch(g,wall0,panel)
		if i:
			g.box(wall0,Vector3(x,.474,.0),Vector3(.157,1.077,2.64),paint,.053)
			g.box(wall0,Vector3(x,3.,.0),Vector3(.166,.52,2.59),paint,.041)
			S.plaque(g.street(),wall0,Vector3(2.115,.55,0),name0,3.384,.61,R.OX,PI*.5)
			S.plaque(g.street(),wall0,Vector3(1.926,.548,0),MODES[mode],2.404,.609,R.OX,-PI*.5)
		else:
			g.box(wall0,Vector3(x,3.004,.0),Vector3(.176,.5,2.593),paint,.054)
			S.plaque(g.street(),wall0,Vector3(-2.118,3.019,0),name0,2.312,.452,R.OX,-PI*.5)
			hatch = g.group(wall0)
			for j in [-1.,1.]:
				var leaf = g.group(hatch,Vector3(x,.0,.614*j))
				g.box(leaf,Vector3.UP*.568,Vector3(.184,1.162,1.245),R.LEAF,.05)
				for z in [-.535,.535]: g.box(leaf,Vector3(0,1.95,z),Vector3(.193,1.725,.121),R.OX)
				g.box(leaf,Vector3.UP*2.64,Vector3(.197,.27,1.21),R.LEAF)
				g.box(leaf,Vector3(0,1.321,-.471*j),Vector3(.242,.37,.085),R.BRASS)
		var endwall = g.group(shell,Vector3(0,0,side*6.281))
		g.box(endwall,Vector3.UP*.552,Vector3(4.089,1.173,.192),paint,.07)
		g.box(endwall,Vector3.UP*2.939,Vector3(4.079,.636,.19),paint,.058)
		for x0 in [-1.93,-.756,.756,1.93]:
			g.box(endwall,Vector3(x0,1.871,0),Vector3(.186,1.574,.191),R.TEA)
		for x0 in [-1.32,1.32]:
			R.lamp(g,endwall,Vector3(x0,.686,side*.146),.114,R.RED)
		for q in [-.794,.794]:
			var pivot = g.group(shell,Vector3(0,-.445,4.291*side+q))
			axles.append(pivot)
			g.cylinder(pivot,Vector3.ZERO,.105,2.23,R.NIGHT).rotation.z = PI*.5
			for sign0 in [-1.,1.]:
				g.cylinder(pivot,Vector3(.934*sign0,0,0),.418,.237,R.BEAM).rotation.z = PI*.5
				g.cylinder(pivot,Vector3(1.085*sign0,0,0),.294,.092,R.TEA).rotation.z = PI*.5
				g.cylinder(pivot,Vector3(1.165*sign0,0,.124),.082,.118,R.BRASS).rotation.z = PI*.5
		g.box(shell,Vector3(0,-.273,side*6.491),Vector3(.332,.284,.912),R.BEAM)
	R.batch(g,shell,seq)
	for j in 3:
		var chair = g.group(shell,Vector3(SEAT[j].x,0,SEAT[j].z))
		if j!=2: chair.rotation.y = -PI*.5
		g.box(chair,Vector3.UP*.219,Vector3(.649,.396,.632),R.TEA,.078)
		g.box(chair,Vector3.UP*.459,Vector3(.736,.172,.617),cushion(mode),.083)
		g.box(chair,Vector3(.0,.757,-.313),Vector3(.738,.905,.196),cushion(mode),.097)
		g.box(chair,Vector3(.0,.982,-.199),Vector3(.599,.187,.069),R.PALE,.034)
		for x in [-.361,.361]: g.box(chair,Vector3(x,.535,.0),Vector3(.082,.322,.626),R.TEA)
	var ledge = g.group(shell,MUG)
	g.box(ledge,Vector3.DOWN*.049,Vector3(.785,.102,.911),R.BRASS,.046)
	g.cylinder(ledge,Vector3.DOWN*.409,.063,.812,R.OX)
	cup = g.group(ledge)
	g.cylinder(cup,Vector3.UP*.107,.096,.214,R.PALE)
	g.cylinder(cup,Vector3.UP*.214,.086,.014,"824939")
	g.box(cup,Vector3(.091,.114,0),Vector3(.159,.106,.035),R.PALE)
	wet = g.group(ledge)
	g.ball(wet,Vector3.UP*.011,Vector3(.265,.013,.173),"925634")
	for j in 3: g.ball(wet,Vector3(j*.06,.016,.16+j*.041),Vector3(.031,.009,.027),"b87759")
	g.box(shell,STOW+Vector3.UP*.117,Vector3(1.336,.232,2.443),R.TEA,.056)
	for j in [-.954,.954]:
		g.box(shell,STOW+Vector3.UP*.245+Vector3.BACK*j,Vector3(1.317,.055,.104),R.BRASS,.016)
	g.box(shell,Vector3(0,.476,5.681),Vector3(3.739,1.086,.796),R.OX,.069)
	g.box(shell,Vector3(0,1.052,5.63),Vector3(3.787,.139,.884),R.TEA,.059)
	for j in 3:
		g.cylinder(shell,Vector3(.428*j-.428,1.248,5.64),.176,.123,R.BRASS).rotation.x = PI*.37
		R.lamp(g,shell,Vector3(.428*j-.428,1.258,5.577),.124,[R.RED,R.ON,R.WARM][j])
	lead = g.group(shell,Vector3(.978,1.123,5.448))
	g.cylinder(lead,Vector3.UP*.211,.048,.432,R.NIGHT)
	g.ball(lead,Vector3.UP*.438,Vector3.ONE*.113,R.BRASS)
	g.box(shell,Vector3(.067,3.033,.0),Vector3(.066,.067,9.21),R.BRASS)
	for j in 7:
		var strap = g.group(shell,Vector3(.067,3.02,(j-3)*1.303))
		straps.append(strap)
		g.cylinder(strap,Vector3.DOWN*.22,.022,.433,R.TEA)
		g.box(strap,Vector3.DOWN*.552,Vector3(.312,.055,.065),R.PALE,.022)
		for d in [-1.,1.]: S.beam(g,strap,Vector3(.142*d,-.551,0),Vector3(0,-.332,0),.035,R.PALE)
	g.detail_ranges(shell)

static func cushion(mode: int) -> String:
	return ["ce6c53","4b9b90","7c97bd"][mode]

func plan(g,b,rows: Array):
	for v in frames: S.drop(v)
	for v in solid:
		if is_instance_valid(v):
			v.disabled = true
			v.queue_free()
	solid.clear()
	frames.clear()
	motion.bodies.clear()
	edits = rows.size()
	for row in rows:
		var k := int(row[0])
		var v = g.group(b,Vector3(row[1]*.01,0,row[2]*.01))
		v.rotation.y = row[3]*PI*.5
		furnish(g,v,k)
		frames.append(v)
		var size := radius(row)*.02
		var h: float = HEIGHT[k]
		var col := S.shape(b,v.position+Vector3.UP*h*.5,Vector3(size.x,h,size.y))
		solid.append(col)
		var here := Vector2(v.position.x,v.position.z)
		motion.bodies.append({"at":here,"to":here,"v":Vector2.ZERO,"radius":size*.5,"kg":float(CATALOG[k][4]),"pin":bool(row[4]),"k":k})
	for mask in WING:
		motion.bodies.append({"at":Vector2(mask[0],mask[1])*.01,"radius":Vector2(mask[2],mask[3])*.005,"pin":true,"k":99})

func loose(dt: float,load0: Vector2,host: bool):
	for j in edits:
		var s: Dictionary = motion.bodies[j]
		if s.pin: continue
		if host:
			s.v = (s.v+load0*dt).move_toward(Vector2.ZERO,(.411+s.kg*.008)*dt)
			for axis in 2: motion.sweep(j,axis,dt,SPAN*.005)
		else:
			s.at = s.at.lerp(s.to,1.-exp(-26.*dt))
		var v: Vector3 = Vector3(s.at.x,0,s.at.y)
		frames[j].position = v
		solid[j].position = v+Vector3.UP*HEIGHT[s.k]*.5

func physics(dt: float,b,host: bool,drive: bool):
	if not host:
		# A late position correction is not a braking event. Follow the
		# transmitted pendulum instead of differentiating playback twice.
		roll = roll.lerp(target_roll,1.-exp(-17.*dt))
		loose(dt,Vector2.ZERO,false)
		return
	var force: Vector3 = b.global_basis.inverse()*(Vector3.DOWN*9.81-b.acceleration)
	var pull := Vector2(force.x,force.z).limit_length(8.3) if drive else Vector2.ZERO
	# Suppress centimetre quantisation and centre the pendulums gradually.
	com = com.lerp(pull,1.-exp(-12.*dt))
	sway += (com*.078-roll)*20.8*dt
	sway *= exp(-3.45*dt)
	roll = (roll+sway*dt).limit_length(.58)
	loose(dt,com,host)
	if wet0 or not drive: return
	speed = (speed+com*dt*.89).move_toward(Vector2.ZERO,.621*dt)
	cup_at += speed*dt
	if absf(cup_at.x)>.297 or absf(cup_at.y)>.35:
		cup_at = cup_at.clamp(Vector2(-.27,-.28),Vector2(.27,.28))
		wet0 = true
		speed = Vector2.ZERO

func clean():
	cup_at = Vector2.ZERO
	speed = Vector2.ZERO
	wet0 = false

func animate(r,dt: float,inside: bool,eye: Vector3):
	var closed: bool = r.running
	if latch.disabled==closed: latch.disabled = not closed
	slide = move_toward(slide,.0 if closed else 1.,dt*1.57)
	if not is_instance_valid(shell): return
	# Keep the pools independent of the cutaway roof. No active light
	# during daylight. Only update the small dusk/dawn transition.
	if lamps:
		var phase := roundi(64.*r.game.calendar.darkness())
		if phase!=light_phase:
			light_phase = phase
			for lamp in lamps:
				lamp.light_energy = 2.1875*float(phase)/64.
				lamp.visible = phase>0
	roof.visible = not inside or eye.y<3.08
	for i in 2:
		var sign0 := 2.*i-1.
		walls[i].visible = not inside or sign0*eye.x<=1.9
		hatch.get_child(i).position.z = sign0*(.614+slide*1.3)
	hatch.visible = slide<.991
	wet.visible = wet0
	cup.position = Vector3(cup_at.x,.10 if wet0 else .0,cup_at.y)
	cup.rotation.z = PI*.5 if wet0 else .0
	for n in straps: n.rotation = Vector3(-roll.y,0,roll.x)
	for n in axles: n.rotation.x = fmod(r.meters/.418,TAU)
	lead.rotation.x = -.56 if r.brake else r.speed*.079

func offsets() -> Array:
	var a := []
	for j in edits:
		var s: Dictionary = motion.bodies[j]
		if not s.pin: a.append([j,roundi(s.at.x*100),roundi(s.at.y*100)])
	return a
