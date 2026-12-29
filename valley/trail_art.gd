extends RefCounted
## One group per stop for distance streaming. Keep moving equipment out of
## static batches. Positions are relative to the baked terrain, even for
## the cave and the garage roof.
const B = preload("res://village/backroads.gd")
const M = preload("res://valley/range_map.gd")
const S = preload("res://valley/shape.gd")
const Fleet = preload("res://jobs/fleet_model.gd")
const WALK = preload("res://jobs/footing.gd").DECK
const FIR := "6d4435"
const WOOD := "a27042"
const PLANK := "c69960"
const IRON := "41515c"
const MOSS := "46694e"
const BEIGE := "ffe0a6"
const RUST := "a35036"
const WHITE := "ffefd7"
const DEEP := "25484e"
const TURQ := "2b8384"
const GOLD := "eda134"
const LAMP := "ffcc5e"
const SALT := "d5c7a2"
var g
var s
var n: Node3D
var rock: StaticBody3D
var record := {}
var k := -1
var base: Vector3
var seed0 := RandomNumberGenerator.new()

func at(point: Vector2,offset:=.0) -> Vector3:
	var p := point+Vector2(base.x,base.z)
	return Vector3(point.x,B.elevation(p)-base.y+offset,point.y)

func build(street,where: Node3D,index: int) -> Dictionary:
	k = index
	s = street
	g = s.game
	var anchor: Vector2 = M.SPOTS[k]
	base = Vector3(anchor.x,B.elevation(anchor),anchor.y)
	seed0.seed = 421879+k
	n = g.group(where,base)
	rock = S.fixed(n)
	n.name = "Wild_%d"%index
	record = {"root":n,"stop":k,"lamp":[],"doors":[],"discover":null,"model":null,"machine":null,"detail":null,"state":-1,"path":anchor}
	match index:
		M.BOG: marsh()
		M.FORD: stream()
		M.MINE: mine()
		M.FAIR: fair()
		M.WORKS: mill()
		M.VALLEY,M.RIDGE: station()
		M.STATION: railway()
		M.CAPE: shore()
		M.SHED: depot()
	if k!=M.RIDGE:
		var v: Vector2 = M.ENTRY[k]-anchor
		var foot := v-v.normalized()*7.62
		var t := atan2(v.x,v.y)
		var turn := Vector3(sin(t),0.,cos(t))
		var panel := at(foot+Vector2(turn.z,-turn.x)*4.2)
		var post = g.group(n,panel)
		post.rotation.y = t
		for v0 in [-1.,1.]:
			g.box(post,Vector3(1.1*v0,1.137,0),Vector3(.142,2.62,.15),FIR,.035)
		S.plaque(s,post,Vector3(0,2.218,.1),M.CAPTIONS[k] if k!=M.SHED else "막다른 길",3.9,.765,DEEP)
		for i in 3:
			g.box(post,Vector3((i-1)*.39,1.393,.059),Vector3(.173,.569,.107),GOLD,.025).rotation.z = -.213
	g.batch_props(n)
	g.detail_ranges(n)
	return record

func lamp(where: Vector3,paint:=LAMP,radius:=6.12,watts:=1.33):
	g.box(n,where+Vector3.UP*.142,Vector3(.466,.129,.45),IRON,.041)
	g.ball(n,where,Vector3(.329,.242,.393),paint,14)
	var light = S.light(n,where-Vector3.UP*.189,radius,paint,watts)
	record.lamp.append(light)

func tin(where: Vector3,size: Vector3,color: String,metal:=.5,rgh:=.51):
	var item = g.box(n,where,size,color,.039)
	S.surface(g,item,color,metal,rgh)
	return item

func pole(where: Vector3,h: float,color:=WOOD):
	g.cylinder(n,where+Vector3.UP*h*.5,.104,h,color)
	for d in [h*.123,h-.182]: g.cylinder(n,where+Vector3.UP*d,.119,.125,IRON)

func crate(where: Vector3,size:=Vector3.ONE):
	S.shape(rock,where+Vector3.UP*size.y*.49,size)
	g.box(n,where+Vector3.UP*size.y*.5,size,WOOD,.03)
	for side in [-1.,1.]:
		for h in [.093,.907]:
			g.box(n,where+Vector3(side*.42,h,0)*size,Vector3(.143,.131,1.06)*size,PLANK,.025)
			g.box(n,where+Vector3(0,h,side*.48)*size,Vector3(.872,.119,.1)*size,PLANK,.025)
		S.beam(g,n,where+Vector3(-.392,.12,.515*side)*size,where+Vector3(.392,.88,.515*side)*size,.084,PLANK)

# Individual strips break on the same terrain samples as the road mesh.
# Leave the physical heightfield in charge of player and vehicle contacts.
func facing(x: float,w: float,z0: float,z1: float,tone: String,finish: int):
	if DisplayServer.get_name()=="headless": return
	var a := at(Vector2(x,z0),.028)
	var b := at(Vector2(x,z1),.028)
	var plane := PlaneMesh.new()
	plane.size = Vector2(w,a.distance_to(b))
	var ob := MeshInstance3D.new()
	ob.mesh = plane
	ob.position = a.lerp(b,.5)
	ob.rotation.x = -atan2(b.y-a.y,z1-z0)
	ob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://valley/groundwear.gdshader")
	mat.set_shader_parameter("grain",preload("res://village/surfaces.gd").noise_texture())
	mat.set_shader_parameter("pigment",Color(tone))
	mat.set_shader_parameter("material",finish)
	ob.material_override = mat
	n.add_child(ob)

func marsh():
	for side in [-1.,1.]:
		for i in 10:
			var p := Vector2((i-4.5)*5.81,side*(9.612+seed0.randf_range(0.,1.76)))
			var v := at(p)
			pole(v,.944)
			g.box(n,v+Vector3.UP*.672,Vector3(.23,.124,.241),GOLD,.023)
	for j in 43:
		var v := at(Vector2(seed0.randf_range(-34.,34.),seed0.randf_range(11.,17.)*(-1 if j%2 else 1)))
		for side in [-1.,1.]: S.beam(g,n,v,v+Vector3(.129*side,.627+j%5*.067,.257),.089,"827534")
		g.cylinder(n,v+Vector3.UP*.81,.063,.449,"b78955")
	S.plaque(s,n,Vector3(26.,1.6,7.478),"늪갈대 실습장",4.39,.853,RUST,PI*.5)
	for side in [-1.,1.]: pole(Vector3(26.,0,7.478+side*1.88),1.76)
	for j in 3: crate(Vector3(-32+j*1.277,0,10.38))

func stream():
	var water := MeshInstance3D.new()
	var plate := PlaneMesh.new()
	plate.size = Vector2(36.,136.)
	plate.subdivide_width = 29
	plate.subdivide_depth = 146
	water.position.y = M.FORD_SURFACE-base.y
	water.mesh = plate
	n.add_child(water)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://valley/runoff.gdshader")
	mat.set_shader_parameter("noise_map",preload("res://village/surfaces.gd").noise_texture())
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.,1.]:
		for mark in [-1.,1.]:
			for i in 3:
				var p := Vector2(side*(4.71+5.1*i),mark*5.84)
				var v := at(p)
				pole(v,1.797)
				for t in 5: g.cylinder(n,v+Vector3.UP*(1.027+t*.119),.135,.118,WHITE if t%2 else RUST)
		for i in 45:
			var z := seed0.randf_range(-55.,55.)
			var b := at(Vector2(side*seed0.randf_range(5.,13.)+M.stream(z),z))
			if absf(z)<7.6: continue
			var a := seed0.randf_range(.231,1.378)
			g.ball(n,b+Vector3.UP*.051,Vector3(a,.67*a,a*1.159),SALT if i%3 else "8c8983",12)
			for j in 2:
				var v := Vector3(.107*j,.056,0.)
				S.beam(g,n,b+v,b+v+Vector3(.318,.886,.228*j),.083,MOSS)
			if i%6==0: S.shape(rock,b,Vector3.ONE*a*.55)
	for j in 7:
		var b := at(Vector2((j-3)*2.197,-21.6))
		g.ball(n,b+Vector3.UP*.241,Vector3(1.153,1.181,1.08),"a69e89",14)
		S.shape(rock,b+Vector3.UP*.259,Vector3(.97,1.136,.971))

func cross_ties(a: Vector3,b: Vector3,span: float):
	var axis := a.direction_to(b)
	var normal := Vector3(axis.z,0,-axis.x).normalized()
	var count := ceili(a.distance_to(b)/1.19)
	for j in count:
		var v := a.lerp(b,(j+.5)/count)
		S.beam(g,n,v-normal*span*.71,v+normal*span*.71,.167,WOOD,.118)
		for side in [-1.,1.]:
			g.box(n,v+normal*span*.5*side+Vector3.UP*.085,Vector3(.218,.062,.205),IRON,.022)
	for side in [-1.,1.]:
		var delta = normal*span*.5*side+Vector3.UP*.151
		S.beam(g,n,a+delta,b+delta,.116,"706e68",.152)
		S.beam(g,n,a+delta+Vector3.UP*.073,b+delta+Vector3.UP*.073,.142,"a69f8d",.038)

func mine():
	# Active heightfield runs under the arch all the way down into a
	# chamber. The arch, gallery and rock shells are separate obstacles.
	for z in [-10,0,10,20,30]:
		facing(0,8.76,z,z+10,"775741",0)
	facing(0,21.717,-35,-10,"695141",0)
	var oak := "9c6440"
	for j in 13:
		var z := 35.-j*3.686
		var v := at(Vector2(0.,z))
		var w := 3.48+.27*sin(j*1.257)
		for side in [-1.,1.]:
			var u := v+Vector3(side*w,.0,0)
			S.part(g,rock,u+Vector3.UP*1.961,Vector3(.334,4.132,.366),oak,.047)
			for h in [1.025,3.71]: g.box(n,u+Vector3.UP*h,Vector3(.381,.211,.384),IRON,.03)
			S.beam(g,n,u+Vector3.UP*2.981,u-Vector3(side*1.053,-1.175,0),.206,PLANK)
			var p := u+Vector3(side*2.604,2.222,-1.09)
			S.shape(rock,p,Vector3(4.591,5.794,3.773))
			for j0 in 2:
				var b0 = g.ball(n,p+Vector3(.166,.49-j0*.97,0),Vector3(4.991,4.267,5.991),"594941" if j0 else "6f6559",13)
				b0.rotation.y = seed0.randf_range(-.294,.294)
		S.part(g,rock,v+Vector3.UP*4.21,Vector3(2*w+.729,.33,.453),WOOD,.051)
		var roof := v+Vector3(0,5.881,-.637)
		S.shape(rock,roof,Vector3(9.94,2.844,4.639))
		g.ball(n,roof+Vector3.UP*.923,Vector3(15.574,5.284,7.105),"655a52",16)
		if j%3==0: lamp(v+Vector3(.0,3.846,.076),LAMP,7.52,1.67)
	cross_ties(at(Vector2(0,36),.045),at(Vector2(0,10),.045),1.331)
	cross_ties(at(Vector2(0,10),.045),at(Vector2(0,-19),.045),1.331)
	var portal := at(Vector2(0.,35.),3.871)
	S.plaque(s,n,portal+Vector3.BACK*.524,M.CAPTIONS[k],4.199,.731,"6b392a")
	for side in [-1.,1.]:
		var a := Vector3(side*4.,.096,-21.6)
		g.box(n,a+Vector3.UP*.517,Vector3(2.33,.985,1.343),RUST,.125)
		for m in [-1.,1.]:
			var wheel = g.cylinder(n,a+Vector3(m*.78,.127,.65),.242,.16,IRON)
			wheel.rotation.x = PI/2
		S.shape(rock,a+Vector3.UP*.466,Vector3(2.33,1.,1.341))
		for t in 7:
			g.ball(n,a+Vector3(.897*cos(t),1.181,.416*sin(t)),Vector3(.517,.451,.421),"5c6461",11)
	for i in 23:
		var angle := .373+float(i)/22.*(TAU-.746)
		var wall := Vector3(11.934*sin(angle),2.49,-23.776+11.41*cos(angle))
		var radius := seed0.randf_range(3.9,5.26)
		g.ball(n,wall,Vector3(radius,7.91,5.071),"574c4a" if i%3 else "695e58",14)
		S.shape(rock,wall,Vector3(3.624,7.,3.528))
		if i%3!=0: continue
		var v := wall-Vector3(2.8*sin(angle),2.178,2.8*cos(angle))
		for m in 4:
			var h := seed0.randf_range(.71,1.587)
			var crystal = g.cylinder(n,v+Vector3(m*.217,h*.5,.132*cos(m)),.107,h,"66c9cb" if m%2 else "8c93db")
			crystal.rotation.z = (m-2)*.147
			g.ball(n,crystal.position+crystal.basis.y*h*.48,Vector3(.203,.305,.197),"ceecea",9)
		if i%6==0: S.light(n,v+Vector3.UP*1.88,7.82,"61bbff",1.829)
	var lid := Vector3(0,6.771,-23.74)
	S.shape(rock,lid,Vector3(23.21,2.012,20.912))
	g.ball(n,lid+Vector3.UP*1.778,Vector3(34.1,6.067,31.84),"6a6259",18)
	for j in 16:
		g.ball(n,Vector3(6.318*sin(2.*j),5.97,-23.5+7.044*cos(2.*j)),Vector3(2.,1.97+1.51*sin(j),2.026),"574c4a",11)
	# A walk-around from the floor on the right of the skip, narrow
	# enough that a vehicle has to stay in the main gallery.
	for i in 3:
		var p := Vector3(2.03+3.072*i,1.947,-24.442)
		g.ball(n,p,Vector3(2.253,5.519,2.375),"665351",14)
		S.shape(rock,p,Vector3(2.093,3.942,2.144))
	record.discover = g.group(n,Vector3(5.97,.093,M.CAVE_Z))
	for q in 7:
		var w = g.box(record.discover,Vector3(.365*sin(q*.898),.657,.52*cos(q*.898)),Vector3(.183,1.442,.197),"77c8e8",.085)
		w.rotation = Vector3(sin(q)*.214,.87,cos(q)*.198)
	S.light(record.discover,Vector3.UP*1.467,6.2,"a0efef",1.97)

func breaker(v: Vector3,shade:=TURQ):
	S.shape(rock,v+Vector3.UP*.642,Vector3(1.006,1.5,.638))
	tin(v+Vector3.UP*.642,Vector3(1.014,1.5,.64),shade,.525,.419)
	g.box(n,v+Vector3(0,1.468,0),Vector3(1.182,.159,.768),IRON,.044)
	var switch0 = g.group(n,v+Vector3(.0,.847,.361))
	g.box(switch0,Vector3(0,.23,0),Vector3(.146,.471,.115),GOLD,.036)
	g.box(switch0,Vector3(0,.423,.039),Vector3(.448,.133,.172),RUST,.048)
	record.doors.append(switch0)
	for j in 4: g.box(n,v+Vector3(0,.23+.11*j,.314),Vector3(.721,.056,.081),IRON,.016)

func fair():
	facing(-6.,17.95,-18.21,2.191,"a89979",1)
	var mid := Vector3(-6.,0,-7.981)
	var rotor = g.group(n,mid)
	record.machine = rotor
	g.cylinder(rotor,Vector3.UP*.196,5.238,.392,"995444")
	g.cylinder(rotor,Vector3.UP*.427,5.124,.087,"d69755")
	g.cylinder(rotor,Vector3.UP*2.611,.394,5.127,RUST)
	for h in [4.62,4.972,5.33,5.695]:
		g.cylinder(rotor,Vector3.UP*h,5.593-(h-4.62)*2.47,.378,RUST if h<4.69 or h>5.1 and h<5.4 else BEIGE)
	g.ball(rotor,Vector3.UP*6.016,Vector3(5.831,1.325,5.831),TURQ,24)
	g.ball(rotor,Vector3.UP*7.057,Vector3(1.,1.,1.),LAMP,14)
	for i in 8:
		var a := i*PI*.25
		var saddle = g.group(rotor,Vector3(sin(a)*3.681,0,cos(a)*3.681))
		saddle.rotation.y = a
		g.cylinder(saddle,Vector3.UP*2.451,.077,4.024,GOLD)
		var horse = g.group(saddle,Vector3.UP*1.37)
		var coat := ["d59254","b98b79","c6cab6","fcdfa7"][i%4] as String
		g.ball(horse,Vector3.ZERO,Vector3(1.753,.649,.872),coat,16)
		g.ball(horse,Vector3(.667,.506,.0),Vector3(.481,.95,.651),coat,14).rotation.z = -.364
		g.ball(horse,Vector3(1.037,.871,.0),Vector3(.756,.475,.547),coat,14)
		g.box(horse,Vector3(0,.241,0),Vector3(.732,.213,.937),RUST,.099)
		for side in [-1.,1.]:
			g.ball(horse,Vector3(1.073,.931,.236*side),Vector3(.118,.126,.103),IRON,9)
			g.ball(horse,Vector3(.72,1.233,.135*side),Vector3(.176,.439,.143),coat,10)
			for aa in [-1.,1.]:
				S.beam(g,horse,Vector3(.53*aa,.00,.25*side),Vector3(.664*aa,-.76,.267*side),.162,coat)
		g.ball(rotor,Vector3(sin(a)*5.427,4.423,cos(a)*5.427),Vector3.ONE*.47,BEIGE,14)
		record.lamp.append(S.light(saddle,Vector3.UP*3.671,5.01,LAMP,1.04))
	S.shape(rock,mid+Vector3.UP*2.57,Vector3(.844,4.931,.846))
	var slab := S.fixed(n,Vector3.ZERO,WALK)
	S.shape(slab,mid+Vector3.UP*.197,Vector3(7.517,.454,7.518))
	breaker(Vector3(-15.,0.,1.))
	breaker(Vector3(9.,0.,-13.),RUST)
	# Rusting coaster and the broken track terminate well clear of the
	# entrance, with alternating braces and a few missing cross-ties.
	var before := Vector3.ZERO
	for i in 22:
		var v := Vector3(22.+6.35*sin(i*.314),4.54+2.36*cos(i*.65)+.153*i,-24.+i*2.04)
		if i%3==0:
			pole(Vector3(v.x,.0,v.z),v.y,IRON)
			S.beam(g,n,v,v+Vector3(-1.967,-v.y,-.974),.198,RUST)
		if i and i not in [6,15]:
			for side in [-1.,1.]:
				var f := Vector3(side,0.,0)
				S.beam(g,n,before+f,v+f,.159,RUST)
			S.beam(g,n,v-Vector3.LEFT*1.266,v+Vector3.LEFT*1.266,.237,WOOD)
		before = v
	for x in [-19.,-11.,8.,16.]:
		var v := Vector3(x,0,15.794)
		S.part(g,rock,v+Vector3.UP*.53,Vector3(4.714,1.151,2.66),TURQ if x>0 else "945144",.082)
		for j in [-1.,1.]: pole(v+Vector3(2.11*j,0,1.),3.23,FIR)
		for i in 8: g.box(n,v+Vector3(.637*(i-3.5),3.026,0.),Vector3(.646,.196,3.089),WHITE if i%2 else "9b7158",.057).rotation.x = -.164
	S.plaque(s,n,Vector3(-5.62,5.416,-21.42),M.CAPTIONS[k],9.63,1.463,TURQ,PI)
	for x in [-10.,-1.1]: pole(Vector3(x,.0,-21.42),5.78,RUST)

func barn_haul(where: Vector3,id: int):
	var lift = g.group(n,where)
	var model = Fleet.new()
	if model.load_model(id,lift):
		model.set_finish(Color("d1a661" if id==M.CAR else "758b67"))
		record.model = model
		var hood = model.part("hood")
		if hood: hood.rotation.x = -.361
	else:
		g.box(lift,Vector3.UP*.768,Vector3(1.88,1.019,3.175),RUST,.171)
	for i in 13:
		var p := Vector3(.924*cos(i*2.51),.084,1.878*sin(i*.73))
		g.ball(lift,p,Vector3(.57,.144,.45),FIR,11)
	S.shape(S.fixed(lift),Vector3(0,.84,0),Vector3(1.861,1.687,3.251))
	record.discover = lift

func girder(pos: Vector3,height: float):
	var v := pos+Vector3.UP*height*.5
	S.shape(rock,v,Vector3(.627,height,.672))
	tin(v,Vector3(.243,height,.57),IRON)
	for i in [-1.,1.]:
		tin(v+Vector3(0,0,.283*i),Vector3(.617,height,.102),RUST)
	for j in 4:
		g.box(n,pos+Vector3.UP*(.28+.211*j),Vector3(.644,.161,.729),GOLD if j%2 else IRON,.026)

func mill():
	# A cast slab sits above a six-space deck. Road grade comes from the
	# same heightfield as town traffic, including the vehicle ramp.
	facing(0,39.287,-10.,30.621,"7f7971",1)
	facing(0,15.238,-40.,-10.,"858282",1)
	var ceiling := M.GARAGE
	var slab := Vector3(0,ceiling-.243,10.23)
	S.part(g,rock,slab,Vector3(39.7,.51,41.26),"848383",.078)
	S.part(g,rock,Vector3(-19.586,2.53,10.3),Vector3(.464,5.122,40.761),"827871")
	S.part(g,rock,Vector3(0,2.58,30.67),Vector3(39.226,5.671,.412),"9b9084")
	for side in [-1.,1.]:
		for i in 5:
			var pos := Vector3(side*7.663,0,-9.95+9.662*i)
			girder(pos,ceiling-.37)
			g.box(n,pos+Vector3(0,5.016,0),Vector3(.593,.686,1.063),"a7a494",.022)
			lamp(pos+Vector3(-side,.0,.0)+Vector3.UP*4.62,"fff2ce",9.,2.34)
			if i<4:
				var m := pos+Vector3(4.62*side,0.,4.61)
				S.pad(s,n,m,5.844,7.887,"5e6268","c9aa68")
				g.box(n,m+Vector3(0,.089,2.812),Vector3(2.316,.139,.335),"eed7b3",.043)
		for z0 in [-10.,30.]:
			girder(Vector3(19.491*side,.0,z0),ceiling+6.78)
			girder(Vector3(6.247*side,ceiling,z0),6.916)
		for j in 5:
			var p := Vector3(19.393*side,ceiling+1.649,-5.712+j*8.)
			S.part(g,rock,p,Vector3(.45,3.282,7.881),"975541",.029)
			for t in 10: g.box(n,p+Vector3(.227*side,(t-4.5)*.308,0.),Vector3(.051,.036,7.784),"6a4e48",.009)
			for a in 6:
				if j==3 and a in [2,3]: continue
				var pane := p+Vector3(0,3.011,(a-2.5)*1.321)
				tin(pane,Vector3(.19,2.21,1.147),"609498",.421,.142)
				for m in 2: g.box(n,pane+Vector3(side*.105,(m-.5)*.981,0),Vector3(.048,.089,1.28),"7c6d5d",.01)
		g.box(n,Vector3(0,12.445,-9.88 if side<0 else 30.06),Vector3(39.712,1.056,.694),IRON,.087)
	for i in 10:
		var pos := Vector3(0,13.851,-7.92+i*4.128)
		if i in [2,6]: continue
		tin(pos,Vector3(39.994,.293,4.333),"876e67").rotation.x = -.197
		g.box(n,pos-Vector3.UP*.583,Vector3(40.019,.218,.197),RUST,.033)
	var ramp := at(Vector2(0,-33.),.042)
	for j in 6:
		var d := at(Vector2(.0,-34+j*4.24),.083)
		for side in [-1.,1.]:
			g.box(n,d+Vector3(3.293*side,0.,.0),Vector3(.128,.029,2.174),GOLD,.01).rotation.x = atan(M.GARAGE/30.)
			g.box(n,d+Vector3(.271*side,-.01,0),Vector3(.826,.037,.155),WHITE,.025).rotation = Vector3(atan(M.GARAGE/30.),-.635*side,0.)
	for x in [-6.381,6.381]: pole(ramp+Vector3.RIGHT*x,5.99,IRON)
	S.plaque(s,n,ramp+Vector3.UP*5.58,"방직 공장  ·  B1",12.431,1.39,"865342",PI)
	for j in 4: crate(Vector3(-15.71+3.11*j,ceiling,12.),Vector3(2.104,1.849,2.268))
	for z0 in [4.,13.]:
		for x in [-7.,8.]:
			var v := Vector3(x,ceiling,z0)
			tin(v+Vector3.UP*.589,Vector3(6.66,1.18,1.741),TURQ,.46)
			for j in 12: g.cylinder(n,v+Vector3((j-5.5)*.51,1.692,0),.175,1.23,BEIGE if j%2 else WHITE)
			S.shape(rock,v+Vector3.UP*.926,Vector3(6.734,1.833,1.732))
	for i in 2:
		var chimney := Vector3(16.+i*7.,ceiling,34.)
		g.cylinder(n,chimney+Vector3.UP*11.,1.78,25.5,"995747")
		for t in 6: g.cylinder(n,chimney+Vector3.UP*(7.+t*3.1),1.823,.296,"614d40")
		for t in 3: g.cylinder(n,chimney+Vector3.UP*(21.581+t*.866),1.865,.671,WHITE)
		S.shape(rock,chimney+Vector3.UP*10.,Vector3(3.,26.,3.))
	barn_haul(Vector3(-12.31,.062,14.),8)
	breaker(Vector3(-14.42,.043,8.),GOLD)

func station():
	var yz := M.LANDING.y
	for side in [-1.,1.]:
		var v := Vector3(3.482*side,0.,yz)
		girder(v,5.869)
		S.beam(g,n,v+Vector3.UP*4.324,v+Vector3(-side*2.046,5.395,0.),.274,GOLD)
		var d := v+Vector3(-1.054*side,.133,.0)
		g.box(n,d,Vector3(1.459,.262,9.428),WOOD,.063)
		var slab := S.fixed(n,Vector3.ZERO,WALK)
		S.shape(slab,d,Vector3(1.459,.262,9.428))
		for i in 12:
			var toe := d+Vector3(-.549*side,.148,(i-5.5)*.78)
			g.box(n,toe,Vector3(.195,.04,.589),GOLD,.014)
		for rot in [-1.,1.]:
			var f := v+Vector3(.0,.0,rot*4.716)
			pole(f,1.176,IRON)
			for h in [.78,1.12]: g.box(n,f+Vector3(0,h,-rot*1.72),Vector3(.105,.099,3.42),GOLD,.032)
		tin(v+Vector3(0,3.861,0),Vector3(.762,.28,5.373),TURQ,.46)
	tin(Vector3(0,5.592,yz),Vector3(7.348,.592,.919),TURQ)
	for j in [-1.,1.]:
		var wheel = g.cylinder(n,Vector3(0,5.137,yz+j*.618),.531,.568,IRON)
		wheel.rotation.z = PI*.5
	var hut := Vector3(-8.967,0,yz-.315)
	S.part(g,rock,hut+Vector3.UP*.738,Vector3(6.655,1.479,6.268),WOOD,.056)
	for i in 8: g.box(n,hut+Vector3.UP*(.176*i+.107),Vector3(6.706,.047,6.294),FIR,.012)
	for i in 3:
		var p := hut+Vector3((i-1)*2.185,2.305,0.)
		tin(p,Vector3(2.063,1.65,6.017),"598790",.4,.136)
		for side in [-1.,1.]:
			g.box(n,p+Vector3(.0,.0,3.081*side),Vector3(.12,1.852,.12),BEIGE,.023)
	for a in [-1.,1.]:
		tin(hut+Vector3(1.711*a,3.661,0),Vector3(3.854,.244,7.074),RUST).rotation.z = -.241*a
		S.plaque(s,n,hut+Vector3(0,3.347,3.393*a),M.CAPTIONS[k],5.591,.983,DEEP,PI if a<0. else .0)
		lamp(hut+Vector3(2.991,2.84,3.421*a))
	for j in 2:
		var d := Vector3(7.534+j*4.221,.0,11.85)
		for i in 5: g.box(n,d+Vector3(.0,.642,(i-2)*.209),Vector3(3.416,.139,.195),PLANK,.032)
		for i in [-1.,1.]:
			g.box(n,d+Vector3(i*1.24,.364,.0),Vector3(.28,.724,.772),IRON,.073)
		S.shape(rock,d+Vector3.UP*.35,Vector3(3.414,.712,1.041))
	if k==M.RIDGE:
		for j in 3:
			var b := Vector3(-7.372+j*6.124,0,15.783)
			pole(b,1.372,IRON)
			var scope := b+Vector3.UP*1.492
			g.cylinder(n,scope,.197,1.334,TURQ).rotation.x = PI*.5+.29
			g.cylinder(n,scope+Vector3(0,-.19,.654),.268,.193,GOLD).rotation.x = PI*.5+.29

static func aerial(game,parent: Node3D) -> Dictionary:
	var root: Node3D = game.group(parent)
	var v := Vector3.UP*4.489
	for i in range(1,M.LINE.size()-1):
		var top := M.cable_stop(i)+v
		var ground := B.elevation(Vector2(top.x,top.z))
		var leg := top-Vector3(3.33,top.y-ground,.0)
		var height := top.y-ground
		var body := S.fixed(root,leg)
		var cap := leg+Vector3.UP*(height+.583)
		S.shape(body,Vector3.UP*height*.5,Vector3(1.074,height,1.038))
		game.box(body,Vector3.UP*height*.5,Vector3(1.044,height+1.689,1.),"70766c",.053)
		game.box(body,Vector3.UP*.55,Vector3(2.08,1.529,1.965),"928e7f",.13)
		game.box(root,top+Vector3(-1.,.66,0),Vector3(6.181,.585,1.094),RUST,.048)
		S.beam(game,root,cap-Vector3.UP*3.38,cap+Vector3.RIGHT*2.018,.262,IRON)
		for delta in [-1.,1.]:
			var w = game.cylinder(root,top+Vector3(0,.41,.473*delta),.415,.48,DEEP)
			w.rotation.z = PI*.5
		for h in 3: game.box(body,Vector3.UP*(height-1.-h*.61),Vector3(1.059,.279,1.019),WHITE,.025)
	var prev := M.cable(0.)
	for j in range(1,73):
		var next := M.cable(j/72.)
		for side in [-1.,1.]:
			var d := v+Vector3(.158*side,0.,0.)
			S.beam(game,root,prev+d,next+d,.069,"332f2a")
		prev = next
	var booth: Node3D = game.group(root,M.cable(.0))
	game.box(booth,Vector3.DOWN*.138,Vector3(3.231,.298,3.097),IRON,.111)
	game.box(booth,Vector3.UP*2.737,Vector3(3.182,.361,3.207),RUST,.152)
	game.box(booth,Vector3.UP*2.529,Vector3(3.199,.112,3.156),GOLD,.047)
	game.box(booth,Vector3.UP*3.556,Vector3(.421,1.789,.336),DEEP,.036)
	game.box(booth,v,Vector3(.626,.263,1.119),IRON,.064)
	for side in [-1.,1.]:
		var z = side*1.411
		game.box(booth,Vector3(0,.411,z),Vector3(3.014,.863,.197),RUST,.094)
		game.box(booth,Vector3(0,.89,z),Vector3(3.075,.141,.239),GOLD,.045)
		game.box(booth,Vector3(0,1.82,z),Vector3(.063,1.665,.09),IRON,.022)
		for i in [-1.,1.]: game.box(booth,Vector3(i*1.431,1.246,z),Vector3(.147,2.592,.178),RUST,.048)
		for band in [.681,.261]: game.box(booth,Vector3(0,band,1.515*side),Vector3(2.887,.06,.039),BEIGE,.015)
		var bench := Vector3(1.073*side,.49,0)
		game.box(booth,bench,Vector3(.781,.196,2.412),"436865",.085)
		game.box(booth,bench+Vector3(.367*side,.324,0),Vector3(.138,.766,2.442),TURQ,.061)
		game.box(booth,bench-Vector3.UP*.229,Vector3(.552,.516,2.373),WOOD,.054)
	S.light(booth,Vector3.UP*2.46,4.1,BEIGE,1.03)
	game.batch_props(root)
	return {"node":root,"car":booth}

func railway():
	facing(0.,102.461,-.892,2.914,"827d74",0)
	facing(2.,59.128,-9.32,-5.507,"837865",0)
	var v := Vector3(0,0,1.01)
	cross_ties(v-Vector3.RIGHT*51.,v+Vector3.RIGHT*51.,1.856)
	cross_ties(v+Vector3(-27.,0,-8.44),v+Vector3(31.,0,-8.44),1.856)
	for side in [-1.,1.]:
		for j in [-1.,1.]: pole(v+Vector3(49.341*side,0,j*1.173),1.229,IRON)
		tin(v+Vector3(49.341*side,.973,.0),Vector3(.221,.431,3.027),RUST)
		S.shape(rock,v+Vector3(49.341*side,.538,.0),Vector3(.441,1.092,3.047))
	var train := v+Vector3(-7.,0,-8.44)
	S.shape(rock,train+Vector3.UP*2.118,Vector3(14.361,4.361,3.22))
	tin(train+Vector3.UP*1.711,Vector3(14.551,.776,3.146),RUST)
	for side in [-1.,1.]:
		for j in 5:
			var wheel := train+Vector3((j-2)*2.71,1.028,1.16*side)
			g.cylinder(n,wheel,.976,.456,"323e49").rotation.x = PI*.5
			g.cylinder(n,wheel+Vector3(0,0,.248*side),.729,.065,RUST).rotation.x = PI*.5
			g.cylinder(n,wheel+Vector3(0,0,.311*side),.214,.229,GOLD).rotation.x = PI*.5
		tin(train+Vector3(.0,.919,1.582*side),Vector3(11.085,.136,.162),IRON)
	g.cylinder(n,train+Vector3(2.116,3.265,0),1.352,10.493,DEEP).rotation.z = PI*.5
	for j in 5: g.cylinder(n,train+Vector3(-1.68+1.764*j,3.265,0),1.415,.21,IRON).rotation.z = PI*.5
	tin(train+Vector3(-4.642,3.71,.0),Vector3(4.438,3.086,3.229),MOSS)
	tin(train+Vector3(-4.642,5.462,.0),Vector3(4.853,.39,3.477),IRON)
	tin(train+Vector3(-4.642,4.331,.0),Vector3(2.165,1.336,3.246),"426970",.471,.121)
	g.cylinder(n,train+Vector3(5.916,4.885,.0),.562,2.838,IRON)
	g.cylinder(n,train+Vector3(5.916,6.13,.0),.669,.482,RUST)
	g.ball(n,train+Vector3(7.261,3.279,.0),Vector3(.684,.911,.911),LAMP,15)
	var post := v+Vector3(-24.,0,9.038)
	S.part(g,rock,post+Vector3.UP*1.986,Vector3(12.69,4.021,6.78),WOOD,.086)
	for i in [-1.,1.]:
		tin(post+Vector3(3.318*i,4.726,0),Vector3(7.027,.277,7.981),TURQ,.26).rotation.z = -.196*i
		for j in 3:
			var pane := post+Vector3(i*(1.821+j*1.566),2.214,-3.397)
			g.box(n,pane,Vector3(1.236,1.697,.079),"315258",.037)
			g.box(n,pane,Vector3(.099,1.743,.135),SALT,.016)
	S.plaque(s,n,post+Vector3(0,3.517,-3.59),M.CAPTIONS[k],6.671,.953,DEEP,PI)
	lamp(post+Vector3(0,3.527,-4.11))
	for i in 5:
		var d := v+Vector3(-5.+i*8.911,0,5.371)
		pole(d,4.72,IRON)
		if i: S.beam(g,n,d+Vector3.UP*4.537,d+Vector3(-8.911,4.537,.0),.056,DEEP)
	var cart = g.group(n,v-Vector3.RIGHT*M.RAIL)
	record.machine = cart
	g.box(cart,Vector3.UP*.494,Vector3(2.869,.282,2.516),RUST,.051)
	for side in [-1.,1.]:
		for edge in [-1.,1.]:
			g.cylinder(cart,Vector3(1.107*side,.344,.934*edge),.269,.207,DEEP).rotation.x = PI*.5
		g.box(cart,Vector3(.0,.686,.548*side),Vector3(2.792,.137,1.011),PLANK,.051)
	g.box(cart,Vector3.UP*1.239,Vector3(.21,1.264,.226),IRON,.047)
	var pump = g.group(cart,Vector3.UP*1.975)
	record.detail = pump
	g.box(pump,Vector3.ZERO,Vector3(2.31,.164,.174),GOLD,.071)
	for side in [-1.,1.]: g.box(pump,Vector3(side*.999,0,0),Vector3(.138,.147,1.311),WOOD,.059)

func shore():
	var light := Vector3(10.089,0,-10.116)
	for i in 7:
		g.cylinder(n,light+Vector3.UP*(i+.5)*1.836,2.645-.176*i,1.849,WHITE if i%2==0 else RUST)
	g.cylinder(n,light+Vector3.UP*12.711,2.323,.402,IRON)
	g.cylinder(n,light+Vector3.UP*13.774,1.192,2.,BEIGE)
	g.cylinder(n,light+Vector3.UP*14.814,1.602,.307,DEEP)
	g.ball(n,light+Vector3.UP*14.908,Vector3(3.22,1.81,3.226),RUST,24)
	for j in 12:
		var a := j*TAU/12.
		var v := Vector3(sin(a),0,cos(a))
		g.cylinder(n,light+Vector3.UP*13.703+v*1.197,.056,2.218,IRON)
		g.cylinder(n,light+Vector3.UP*13.269+v*2.217,.048,1.098,IRON)
		if j%3==0: S.light(n,light+Vector3.UP*13.42+v*2.21,16.8,LAMP,3.019)
	S.shape(rock,light+Vector3.UP*6.473,Vector3(4.832,12.94,4.732))
	for i in 18:
		var v := Vector2(-17.071+i*2.03,8.16-i*.77)
		var p := at(v)
		g.box(n,p+Vector3.UP*.069,Vector3(.536,.108,2.784),WOOD,.048).rotation.y = .366
		for side in [-1.,1.]:
			var d = p+Vector3(.541,0,1.392)*side
			pole(d,1.106)
			if i:
				S.beam(g,n,d+Vector3.UP*.83,d+Vector3(-2.03,.83,.77),.071,BEIGE)
			if i%3==1 and i<=13:
				var off = d+Vector3(1.376,0,1.531)*side
				g.ball(n,off,Vector3(2.114,2.787,2.633),"7d7766",13)
				S.shape(rock,off,Vector3(1.735,2.283,2.113))
	# The split in the cliff is narrow. Boulders leave a winding footway
	# and a ledge under the eastern shelf where the eggs can be seen.
	var start := Vector2(18.169,-5.136)
	var end := M.offset(M.NEST)
	var prev := Vector3.INF
	for i in 19:
		var t := i/18.
		var z := start.lerp(end,t)
		var next := at(z,.18)
		if prev.is_finite():
			var mid := (prev+next)*.5
			var delta := next-prev
			var euler := Vector3(-atan2(delta.y,Vector2(delta.x,delta.z).length()),atan2(delta.x,delta.z),0)
			var size := Vector3(1.449,.256,delta.length()+.116)
			S.part(g,S.fixed(n,Vector3.ZERO,WALK),mid,size,PLANK,.033,euler)
			g.box(n,mid+Vector3.UP*.147,Vector3(1.417,.037,.052),WOOD,.015).rotation = euler
		if i%2==0:
			var post := next+Vector3(.633,0,-.428)
			pole(post-Vector3.UP*2.036,3.211)
			if i<15:
				var v := next+Vector3(-1.484,-.351,1.064)
				g.ball(n,v,Vector3(2.239,3.596,2.125),"817b70",13)
				S.shape(rock,v,Vector3(1.536,2.586,1.44))
		prev = next
	var nest := at(end+Vector2(.126,1.363),.405)
	g.ball(n,nest,Vector3(2.34,1.715,2.564),"74665a",15)
	S.shape(rock,nest,Vector3(1.713,1.236,1.614))
	for i in 16:
		var angle := i*TAU/16.
		g.box(n,nest+Vector3(.464*sin(angle),.902+.032*cos(i*4.),.466*cos(angle)),Vector3(.516,.11,.092),WOOD if i%2 else PLANK,.041).rotation.y = angle
	for i in 3:
		var turn := i*TAU/3.
		g.ball(n,nest+Vector3(.197*sin(turn),.967,.164*cos(turn)),Vector3(.287,.39,.299),"f9e5be",13)
	for j in 7:
		var x := 31.+j*.957
		var p := at(Vector2(x,9.652-j*5.74))
		g.ball(n,p,Vector3(5.71,6.331+j*.58,4.855),"7f7768",16)

func depot():
	facing(0,15.216,-5.93,6.05,WOOD,2)
	for j in 13:
		g.box(n,Vector3((j-6)*1.203,2.664,-5.693),Vector3(.196,5.48,.274),FIR,.038)
	for a in [-1.,1.]:
		S.beam(g,n,Vector3(0.,.11,-5.526),Vector3(6.99*a,4.821,-5.526),.21,PLANK)
		for j in 3: g.box(n,Vector3(5.056*a,1.254+j*1.173,-4.338),Vector3(3.738,.185,1.947),FIR,.034)
		for j in 2: pole(Vector3((3.364+j*3.147)*a,.0,-3.478),4.353)
		for j in 11: g.box(n,Vector3(a*5.276,4.213+j*.096,6.161),Vector3(5.017,.043,.105),FIR,.013)
	for side in [-1.,1.]:
		var wall := Vector3(side*7.771,2.599,0)
		S.part(g,rock,wall,Vector3(.416,5.271,12.183),WOOD,.044)
		S.part(g,rock,Vector3(side*5.093,2.599,6.),Vector3(5.401,5.27,.294),WOOD,.031)
		for j in 17:
			tin(wall+Vector3(.199*side,0,(j-8)*.719),Vector3(.172,5.196,.148),FIR,.147)
		tin(Vector3(4.046*side,6.009,0),Vector3(8.701,.268,13.316),MOSS).rotation.z = -.218*side
		for j in 4: crate(Vector3(6.684*side,.0,-4.377+1.591*j),Vector3(1.441,1.226,1.362))
	S.part(g,rock,Vector3(0,2.614,-5.971),Vector3(15.433,5.26,.331),WOOD,.046)
	S.part(g,rock,Vector3(0,4.844,6.),Vector3(4.929,1.059,.383),FIR,.053)
	S.plaque(s,n,Vector3(0,5.039,6.235),M.CAPTIONS[k],6.041,.903,DEEP)
	var door := S.fixed(n,Vector3(0,0,6.))
	record.detail = door
	for j in 13: g.box(door,Vector3(0,.183+j*.334,0),Vector3(4.771,.329,.343),"748880" if j>0 else GOLD,.043)
	S.shape(door,Vector3(0,2.158,0),Vector3(4.743,4.301,.363))
	tin(Vector3(0,5.224,0),Vector3(15.171,.183,.218),IRON)
	lamp(Vector3(.0,4.881,0.),BEIGE,9.3,1.822)
	lamp(Vector3(-3.13,3.55,6.573))
	breaker(Vector3(-3.177,.0,6.67))
	barn_haul(Vector3(-2.,.062,.32),M.CAR)
	for j in 7:
		var pos := Vector3(4.314,.0+(j%3)*.362,-3.+floorf(j/3.)*1.447)
		g.cylinder(n,pos+Vector3.UP*.193,.656,.372,DEEP)
		g.cylinder(n,pos+Vector3.UP*.342,.382,.139,IRON)
	S.shape(rock,Vector3(4.314,.358,-1.553),Vector3(1.286,.951,4.089))
