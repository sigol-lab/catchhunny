extends RefCounted
## Short culling cells share the rails, sleepers and riveted girders. Their
## visuals never add a concrete collision wall to a road or to a job site.
const S = preload("res://valley/shape.gd")
const Track = preload("res://valley/branch_line.gd")
const Coast = preload("res://village/coast.gd")
const Clock = preload("res://valley/heirloom_art.gd")
const OX := "275250"
const LEAF := "418377"
const PALE := "f6dfaa"
const BRASS := "d9a057"
const STONE := "776f65"
const BEAM := "404754"
const RUST := "ad5442"
const STEEL := "adb2ae"
const TEA := "896147"
const NIGHT := "273a47"
const ON := "96fbd1"
const WARM := "ffcf77"
const RED := "ef715b"
const GREEN := "66ca90"
const INTERVAL := 112.
const SWITCH := Vector2(-703.,-1046.51)
const CHECK := Vector2(-701.,-1049.)
const ARMS := [Vector2(-621.6,-998.66),Vector2(-606.4,-1007.34)]
const JACK := [Vector3(-7.87,.26,-5.2),Vector3(-7.87,.26,5.2)]
const BELL := Vector3(-2.99,Track.BOARD,4.8)
const TICKET := Vector3(-6.67,Track.BOARD,-2.164)
const MOTOR := 10.47
const CELL_BOX := Vector3.ONE
var cells := {}
var stations := [{},{}]
var gate := []
var toggle := {}
var train := {}
var wagons := []
var chain := []

static func ground(at: Vector2,raise0:=0.) -> Vector3:
	return Vector3(at.x,Track.B.elevation(at)+raise0,at.y)

static func bar(seq: Dictionary,c: String,tr: Transform3D,pos: Vector3,size: Vector3):
	if not seq.has(c): seq[c] = []
	seq[c].append(Transform3D(tr.basis.scaled_local(size),tr*pos))

static func batch(g,root: Node3D,seq: Dictionary):
	for c in seq:
		var ob := MultiMeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = CELL_BOX
		mesh.material = g.paint(c)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = seq[c].size()
		for i in seq[c].size(): multi.set_instance_transform(i,seq[c][i])
		ob.multimesh = multi
		ob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ob.visibility_range_end = 287.
		ob.visibility_range_end_margin = 27.
		root.add_child(ob)

func spans(g,n,line,k: int):
	var seq := {}
	var base := k*INTERVAL
	var n0 = g.group(n)
	var size := minf(INTERVAL,line.length-base)
	var reach := ceili(size/3.5)
	for j in reach:
		var from: float = base+j*3.5
		var to := minf(base+size,from+3.5)
		var a: Vector3 = line.point_at(from)
		var b: Vector3 = line.point_at(to)
		var tr := Transform3D(Basis.looking_at(b-a,Vector3.UP,true),(a+b)*.5)
		var len0 := a.distance_to(b)
		var here := Vector2(tr.origin.x,tr.origin.z)
		var h: float = tr.origin.y-Track.B.elevation(here)
		var near_road: bool = absf(from-line.crossing)<12.83
		for side in [-1.,1.]:
			var x: float = side*Track.GAUGE*.5
			bar(seq,STEEL,tr,Vector3(x,-.019,0),Vector3(.119,.11,len0+.022))
			bar(seq,BEAM,tr,Vector3(x,-.092,0),Vector3(.18,.084,len0+.036))
			if h>.61:
				bar(seq,OX,tr,Vector3(side*1.63,-.468,0),Vector3(.178,.648,len0+.048))
				bar(seq,LEAF,tr,Vector3(side*1.639,-.209,0),Vector3(.246,.087,len0+.055))
		if not near_road:
			bar(seq,STONE,tr,Vector3(.0,-.391,.0),Vector3(3.338,.337,len0+.099))
			for i in 4: bar(seq,TEA,tr,Vector3(0,-.158,((i+.5)*.25-.5)*len0),Vector3(2.81,.183,.311))
		else:
			bar(seq,STONE,tr,Vector3(.0,-.135,.0),Vector3(3.3,.218,len0+.046))
		if j%6 or h<1.04 or near_road or Coast.near_lane(here,4.4): continue
		var free := true
		for plot in g.village.index.fixed:
			if (here-plot[0]).abs().x<plot[1].x+1.38 and (here-plot[0]).abs().y<plot[1].y+1.38:
				free = false
				break
		if not free: continue
		var body := Transform3D(Basis(Vector3.UP,tr.basis.get_euler().y),tr.origin)
		bar(seq,STONE,body,Vector3(0,-h*.5-.28,0),Vector3(1.372,h-.31,1.27))
		bar(seq,OX,body,Vector3(0,-.883,0),Vector3(3.464,.59,1.61))
		bar(seq,BEAM,body,Vector3(0,-h+.26,0),Vector3(2.021,.65,2.132))
		if h>3.:
			for a0 in [-1.,1.]:
				var brace := body*Transform3D(Basis(Vector3.BACK,-.48*a0),Vector3(a0*1.11,-1.918,0))
				bar(seq,LEAF,brace,Vector3.ZERO,Vector3(.451,2.389,.621))
	batch(g,n0,seq)
	cells[k] = n0

func stream(r):
	var keep := {}
	var path = r.path
	# The track, switch and station trim are purely visual. Stream by
	# this camera's character. Platform colliders, crossings, timetable
	# and the deck still depend on both players at any distance.
	var p: int = r.game.my
	var at := r.where(p) as Vector3
	if r.here(p).is_finite():
		var d: float = path.curve.get_closest_offset(at)
		if at.distance_squared_to(path.point_at(d))<=80000.:
			for k in range(maxi(0,int((d-249.)/INTERVAL)),mini(ceili(path.length/INTERVAL),ceili((d+249.)/INTERVAL))):
				keep[k] = true
	for k in cells.keys():
		if not keep.has(k):
			S.drop(cells[k])
			cells.erase(k)
	# Limit first approach work. Fill the cell under the train first.
	var chosen := -1
	var dist := INF
	for k in keep:
		if cells.has(k): continue
		var centre: Vector3 = path.point_at((k+.5)*INTERVAL)
		var gap := at.distance_squared_to(centre)
		if gap<dist:
			dist = gap
			chosen = k
	if chosen>=0: spans(r.game,r.area,path,chosen)

static func platform(r,i: int):
	var g = r.game
	var b = S.fixed(r.area)
	b.transform = r.path.stops[i]
	S.part(g,b,Vector3(-5.125,.375,0),Vector3(5.96,.97,17.86),STONE,.053)
	# A wheelchair slope meets the gravel. No lip in front of the coach.
	var drop := .96
	for across in [-1.79,0.,1.79]:
		var foot: Vector3 = b.transform*Vector3(-12.69,.86,across)
		drop = maxf(drop,foot.y-Track.B.elevation(Vector2(foot.x,foot.z))+.116)
	var ramp := atan2(drop,4.65)
	S.part(g,b,Vector3(-10.367,.771-drop*.5,0),Vector3(Vector2(4.69,drop).length(),.168,3.74),TEA,.02,Vector3(0,0,ramp))
	for a in [-1.,1.]:
		g.box(b,Vector3(-10.367,.887-drop*.5,a*1.76),Vector3(Vector2(4.69,drop).length(),.037,.115),BRASS,.013).rotation.z = ramp
	g.box(b,Vector3(-2.394,.865,0),Vector3(.228,.019,17.71),BRASS,.005)
	b.name = "Platform_"+str(i)

static func lamp(g,n: Node3D,at: Vector3,r: float,c: String):
	var v = g.ball(n,at,Vector3.ONE*r,c,12)
	v.material_override = g.lens(c,.52)
	return v

func hall(r,i: int):
	var g = r.game
	var n = g.group(r.area)
	n.transform = r.path.stops[i]
	var data := {"n":n,"pins":[],"sign":null,"owner":"","clock":null}
	stations[i] = data
	var seq := {}
	for j in 36:
		var z := (j-17.5)*.492
		bar(seq,TEA if j%3 else "93684d",Transform3D.IDENTITY,Vector3(-5.35,.871,z),Vector3(5.31,.035,.48))
	for j in [-1.,1.]:
		for x in [-7.69,-3.29]:
			var foot := Vector3(x,0,j*7.324)
			g.box(n,foot+Vector3.UP*2.73,Vector3(.218,3.75,.202),OX,.041)
			g.box(n,foot+Vector3.UP*1.18,Vector3(.308,.588,.32),BRASS,.032)
			g.box(n,Vector3(x,4.562,0),Vector3(.308,.276,16.48),LEAF,.035)
		var at := Vector3(-5.5,4.59,7.34*j)
		S.beam(g,n,at+Vector3.LEFT*2.75,at+Vector3.RIGHT*2.75,.199,OX,.254)
		g.box(n,Vector3(-5.5+j*1.51,4.971,0),Vector3(3.257,.205,16.632),LEAF,.091).rotation.z = -j*.241
		for v in 21:
			var top := Transform3D(Basis(Vector3.BACK,-j*.241),Vector3(-5.5+j*1.51,5.083,(v-10)*.802))
			bar(seq,OX,top,Vector3.ZERO,Vector3(3.27,.056,.065))
		for d in [-1.,1.]:
			var rest := Vector3(-7.294,1.13,j*4.963+d*.86)
			g.box(n,rest,Vector3(.34,.56,.159),NIGHT,.037)
		g.box(n,Vector3(-7.293,1.418,j*4.963),Vector3(.84,.131,2.241),TEA,.031)
		g.box(n,Vector3(-7.499,1.858,j*4.963),Vector3(.093,.511,2.241),RUST,.038)
		lamp(g,n,Vector3(-4.95,4.261,j*3.64),.207,WARM)
		var pin = g.group(n,Vector3(-8.233,.12,j*5.2))
		data.pins.append(pin)
		g.box(pin,Vector3.UP*.23,Vector3(.435,.641,.551),LEAF)
		g.cylinder(pin,Vector3.UP*.63,.126,.392,BRASS)
		g.box(pin,Vector3.UP*.938,Vector3(.542,.237,.57),RUST)
	g.box(n,Vector3(-5.5,5.347,0),Vector3(.218,.185,16.739),BRASS,.092)
	g.box(n,Vector3(-5.5,4.28,0),Vector3(.135,.618,.136),OX)
	g.box(n,BELL+Vector3.UP*.671,Vector3(.241,1.342,.267),LEAF)
	g.cylinder(n,BELL+Vector3.UP*1.541,.212,.436,BRASS)
	g.cylinder(n,BELL+Vector3.UP*1.339,.286,.091,BRASS)
	lamp(g,n,BELL+Vector3.UP*1.196,.083,WARM)
	S.plaque(g.street(),n,BELL+Vector3(.03,.884,-.143),"출발",.944,.349,OX,PI)
	batch(g,n,seq)
	data.keeper = r.visitor(n,TICKET,["반장 다솜","강지기 하늘"][i],["cat","otter"][i],i+2,not r.ready())

func station_update(r,i: int):
	var g = r.game
	var data: Dictionary = stations[i]
	if not r.near(r.game.my,r.end_pos(i),155. if data else 143.):
		if data:
			S.drop(data.n)
			stations[i] = {}
		return
	if not data:
		hall(r,i)
		data = stations[i]
	if r.ready() and data.keeper.get_child_count()>0:
		for item in data.keeper.get_children():
			if item is Label3D and item.text=="!": item.hide()
	var caption: String = r.station_name(i)
	if caption!=data.owner:
		if is_instance_valid(data.sign): S.drop(data.sign)
		data.owner = caption
		data.sign = S.plaque(g.street(),data.n,Vector3(-5.535,3.481,.0),caption,4.112,.858,OX,PI*.5)
	for j in 2:
		data.pins[j].position.y = .136 if r.repaired(2) or (int(r.sheet().jack)&(1<<j)) else -.219
	if i or not r.has_clock() or is_instance_valid(data.clock): return
	data.clock = g.group(data.n,Vector3(-5.548,3.418,-3.097))
	data.clock.rotation.y = PI*.5
	data.clock.scale = Vector3.ONE*.763
	Clock.dial(g,data.clock)
	g.box(data.n,Vector3(-5.548,4.236,-3.097),Vector3(.131,.698,.121),BRASS)
	r.visitor(data.n,Vector3(-6.873,.866,2.593),"시계공 토리","bear",1,false)

func crossing_update(r):
	var g = r.game
	var by: bool = r.near(r.game.my,Track.CROSS,140.)
	if not by and not gate.is_empty():
		for unit in gate: S.drop(unit.n)
		gate.clear()
	if by and gate.is_empty():
		for j in 2:
			var n = g.group(r.area,ground(ARMS[j]))
			n.rotation.y = PI*j
			g.box(n,Vector3.UP*.562,Vector3(.544,1.241,.604),OX,.062)
			g.box(n,Vector3.UP*1.265,Vector3(.68,.51,.664),BRASS,.067)
			g.cylinder(n,Vector3.UP*1.94,.118,1.265,NIGHT)
			for d in [-1.,1.]: g.box(n,Vector3.UP*2.625,Vector3(1.714,.175,.105),PALE,.044).rotation.z = d*.59
			var stick = g.group(n,Vector3(0,1.321,.443))
			stick.rotation.z = PI*.5
			g.box(stick,Vector3(4.16,0,0),Vector3(8.41,.158,.134),PALE,.043)
			for q in 8: g.box(stick,Vector3(q+.3,0,0),Vector3(.425,.17,.152),RUST,.037)
			g.box(stick,Vector3(-.245,0,0),Vector3(.579,.321,.28),TEA)
			gate.append({"n":n,"stick":stick,"lens":lamp(g,n,Vector3(.0,1.842,.317),.227,RED)})
	by = r.near(r.game.my,SWITCH,114.)
	if not by and toggle:
		S.drop(toggle.n)
		toggle = {}
	if by and not toggle:
		var n = g.group(r.area,ground(SWITCH))
		g.box(n,Vector3.UP*.179,Vector3(1.33,.338,.558),OX)
		var handle = g.group(n,Vector3.UP*.26)
		g.cylinder(handle,Vector3.UP*.524,.069,1.125,BEAM)
		g.ball(handle,Vector3.UP*1.116,Vector3.ONE*.237,BRASS,12)
		toggle = {"n":n,"handle":handle,"eye":lamp(g,n,Vector3(.0,.436,.213),.105,RED)}
		for d in [-1.,1.]:
			S.beam(g,n,Vector3(-1.783,0,d*.9-2.465),Vector3(11.45,-.03,7.41+d*.91),.094,STEEL)
		S.plaque(g.street(),n,Vector3(2.,.487,-1.16),"검차",1.11,.396,OX)

func build_motor(r):
	var g = r.game
	var n = g.group(r.area)
	if not r.authority(): n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	train = {"n":n,"axles":[],"detail":preload("res://valley/engine_detail.gd").new()}
	var seq := {}
	g.box(n,Vector3(0,.639,0),Vector3(1.635,.535,6.861),NIGHT,.157)
	g.box(n,Vector3(0,.848,0),Vector3(3.271,.152,6.834),NIGHT,.071)
	g.box(n,Vector3(0,.572,-3.71),Vector3(.531,.265,.883),BEAM,.09)
	g.box(n,Vector3(0,1.026,0),Vector3(3.354,.311,6.79),RUST,.099)
	g.box(n,Vector3(0,1.361,-.581),Vector3(3.114,.497,5.652),LEAF,.127)
	g.cylinder(n,Vector3(0,2.042,.914),1.114,4.741,OX).rotation.x = PI*.5
	for k in 5: g.cylinder(n,Vector3(0,2.042,3.18-k*.92),1.143,.102,BRASS if k==0 else NIGHT).rotation.x = PI*.5
	g.box(n,Vector3(0,2.654,-2.13),Vector3(3.348,2.987,2.638),LEAF,.217)
	g.box(n,Vector3(0,4.24,-2.13),Vector3(3.623,.298,3.061),NIGHT,.143)
	g.box(n,Vector3(0,4.112,-2.13),Vector3(3.512,.16,2.928),BRASS,.069)
	for d in [-1.,1.]:
		g.box(n,Vector3(d*1.682,3.02,-2.12),Vector3(.094,1.523,1.689),PALE,.038)
		g.box(n,Vector3(d*1.714,3.02,-2.12),Vector3(.058,1.368,1.597),"477780",.029)
		g.box(n,Vector3(d*1.748,3.02,-2.12),Vector3(.046,1.368,.086),PALE,.026)
		g.box(n,Vector3(d*.993,3.457,-.804),Vector3(.934,.786,.089),NIGHT,.041)
		for j in 3:
			bar(seq,TEA,Transform3D.IDENTITY,Vector3(d*1.632,.441+j*.238,-2.174),Vector3(.294,.098,1.171))
		for j in 4:
			var wheel = g.group(n,Vector3(.986*d,.561,2.424-j*1.548))
			train.axles.append(wheel)
			g.cylinder(wheel,Vector3.ZERO,.568,.261,BEAM).rotation.z = PI*.5
			g.cylinder(wheel,Vector3(.147*d,0,0),.464,.066,RUST).rotation.z = PI*.5
			g.cylinder(wheel,Vector3(.224*d,0,0),.168,.125,BRASS).rotation.z = PI*.5
			for a in 3: g.box(wheel,Vector3(.193*d,0,0),Vector3(.039,.087,.916),TEA,.021).rotation.x = a*PI/3.
		g.cylinder(n,Vector3(d*.947,1.343,3.447),.199,.167,BEAM).rotation.x = PI*.5
		lamp(g,n,Vector3(d*.947,1.34,3.552),.135,WARM)
		g.box(n,Vector3(1.198*d,1.84,.961),Vector3(.093,.116,4.461),BRASS)
	for y in [3.034,3.823]:
		g.cylinder(n,Vector3(0,y,2.601),.544,.193,BRASS)
	g.cylinder(n,Vector3(0,3.463,2.601),.413,.754,NIGHT)
	g.cylinder(n,Vector3(0,3.184,.445),.519,.623,LEAF)
	g.ball(n,Vector3(0,3.51,.445),Vector3(.487,.253,.487),BRASS,12)
	g.cylinder(n,Vector3(0,2.052,3.364),.567,.23,BEAM).rotation.x = PI*.5
	lamp(g,n,Vector3(0,2.052,3.458),.369,WARM)
	train.detail.build(g,n,self,seq)
	batch(g,n,seq)
	g.detail_ranges(n)

func update(r):
	stream(r)
	crossing_update(r)
	for i in 2: station_update(r,i)
	var visible0: bool = r.ready() and r.near(r.game.my,r.loc(),158.)
	if visible0 and not train: build_motor(r)
	if not visible0 and train:
		S.drop(train.n)
		train = {}

func animate(r,dt: float):
	if gate:
		for j in 2:
			var shut: bool = r.gate_down() and not r.obstructed
			var fixed0: bool = (int(r.sheet().bar)&(1<<j))!=0
			var arm: Node3D = gate[j].stick
			var target := .0 if shut else PI*.499 if fixed0 else 1.188
			arm.rotation.z = move_toward(arm.rotation.z,target,dt*1.188)
			var flash: bool = fmod(r.game.life.pulse,.88)<.44
			var hue: String = (RED if flash else WARM) if shut or r.obstructed else ON if fixed0 else RED
			gate[j].lens.material_override = r.game.lens(hue,.553)
	if toggle:
		toggle.handle.rotation.z = move_toward(toggle.handle.rotation.z,-.695 if r.sheet().switch0 else .696,dt*3.5)
		toggle.eye.material_override = r.game.lens(ON if r.repaired(0) else WARM if r.sheet().switch0 else RED,.58)
	if stations[0] and is_instance_valid(stations[0].clock):
		Clock.hands(stations[0].clock,r.game.calendar.offset()*.6)
	if train:
		train.n.transform = r.path.frame_at(r.meters+MOTOR)
		train.detail.turn(r,train.axles,train.n)
