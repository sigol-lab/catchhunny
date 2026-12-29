extends RefCounted
const S = preload("res://valley/shape.gd")
const OAK := "a66643"
const COPPER := "cb8544"
const GREEN := "275956"
const LINEN := "fff0c9"
const INK := "314048"

static func disc(g,n,pos: Vector3,r: float,d: float,c: String):
	var m = g.cylinder(n,pos,r,d,c)
	m.rotation.x = PI*.5
	return m

static func dial(g,n):
	var ring = disc(g,n,Vector3.ZERO,.88,.34,COPPER)
	S.surface(g,ring,COPPER,.65,.33)
	for side in [1.,-1.]:
		var face = g.group(n,Vector3(0,0,side*.177))
		if side<0: face.rotation.y = PI
		disc(g,face,Vector3.ZERO,.82,.034,GREEN)
		disc(g,face,Vector3(0,0,.022),.756,.025,LINEN)
		for j in 12:
			var t := j*TAU/12.
			g.box(face,Vector3(.666*sin(t),.666*cos(t),.045),Vector3(.035,.13 if j%3==0 else .07,.016),INK,.006).rotation.z = -t
		var spindle = g.group(face,Vector3(0,0,.076))
		g.box(spindle,Vector3(0,.218,0),Vector3(.043,.58,.025),GREEN,.012)
		var hour = g.group(face,Vector3(0,0,.053))
		g.box(hour,Vector3(0,.149,0),Vector3(.061,.417,.026),INK,.012)
		disc(g,face,Vector3(0,0,.092),.06,.042,COPPER)
		if side>0:
			n.set_meta("minute",spindle)
			n.set_meta("hour",hour)
		else:
			n.set_meta("back_minute",spindle)
			n.set_meta("back_hour",hour)
	for k in [-1.,1.]:
		g.box(n,Vector3(k*.49,-.77,0),Vector3(.18,.34,.36),GREEN,.041)
		g.box(n,Vector3(k*.935,0,0),Vector3(.23,.34,.24),COPPER,.042)
	g.box(n,Vector3(0,-.913,0),Vector3(1.62,.112,.449),OAK,.03)

static func hands(n,t: float):
	for prefix in ["","back_"]:
		n.get_meta(prefix+"minute").rotation.z = -t/60.*TAU
		n.get_meta(prefix+"hour").rotation.z = -t/720.*TAU-PI*.5

static func spinner(g,n):
	g.box(n,Vector3(0,-.504,-.15),Vector3(.24,1.36,.26),OAK,.05)
	g.box(n,Vector3(0,-1.036,0),Vector3(1.12,.18,.68),GREEN,.04)
	for k in [-1.,1.]:
		S.beam(g,n,Vector3(.42*k,-1.,-.12),Vector3(0,-.25,-.12),.105,COPPER)
	var rotor = g.group(n,Vector3(0,.09,.09))
	n.set_meta("rotor",rotor)
	for k in 6:
		var blade = g.group(rotor)
		blade.rotation.z = float(k)*TAU/6
		g.box(blade,Vector3(0,.56,0),Vector3(.078,.84,.08),OAK,.026)
		g.box(blade,Vector3(.093,.68,.05),Vector3(.29,.597,.065),"e96c48" if k%2==0 else "64b2af",.042).rotation.y = .58
		g.box(blade,Vector3(.093,.91,.05),Vector3(.31,.045,.084),LINEN,.02).rotation.y = .58
	disc(g,rotor,Vector3(0,0,.07),.23,.23,COPPER)
	disc(g,rotor,Vector3(0,0,.205),.136,.07,LINEN)

static func cistern(g,n):
	g.box(n,Vector3(0,-.683,0),Vector3(1.56,.135,1.14),INK,.04)
	for k in [-1,1]:
		g.box(n,Vector3(k*.677,-.06,0),Vector3(.08,1.26,1.08),GREEN)
		g.box(n,Vector3(0,-.06,k*.521),Vector3(1.4,1.24,.042),"80bbc1",.012).material_override = glass(g)
		for j in [-1,0,1]:
			g.box(n,Vector3(k*.68,-.49+j*.495+.43,0),Vector3(.129,.06,1.119),COPPER,.016)
	var fluid = g.group(n)
	n.set_meta("water",fluid)
	g.box(fluid,Vector3.ZERO,Vector3(1.29,1,.96),"3b93b9",.064)
	g.box(fluid,Vector3(0,.48,0),Vector3(1.28,.055,.98),"9ed7e9",.018)
	g.box(n,Vector3(0,.623,0),Vector3(1.53,.156,1.14),GREEN,.062)
	g.cylinder(n,Vector3(0,.711,0),.27,.09,COPPER)
	disc(g,n,Vector3(0,-.415,.58),.093,.167,COPPER)
	for j in 5: g.box(n,Vector3(.48,j*.205-.431,.566),Vector3(.16 if j%2==0 else .09,.028,.022),LINEN,.006)

static func glass(g):
	if not g.mats.has("heirloom_glass"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color("a9fafb57")
		m.roughness = .14
		g.mats["heirloom_glass"] = m
	return g.mats["heirloom_glass"]

static func build(g,n,k: int):
	match k:
		0: dial(g,n)
		1: spinner(g,n)
		2: cistern(g,n)
	var fault = g.group(n)
	var z: float = [.28,.36,.621][k]
	var base := Vector3(0.,-.4 if k==2 else 0.,z)
	S.beam(g,fault,base+Vector3(-.165,.23,0),base+Vector3(0,.03,0),.051,"a93822")
	S.beam(g,fault,base+Vector3(.135,.062,0),base+Vector3(0,.03,0),.042,"a93822")
	S.beam(g,fault,base+Vector3(.135,.062,0),base+Vector3(.045,-.132,0),.049,"a93822")
	fault.visible = false
	n.set_meta("fault",fault)

static func hall(g,n):
	var s = g.street()
	var hull := S.fixed(n)
	S.part(g,hull,Vector3(0,.087,0),Vector3(11.2,.174,8.4),"c29362")
	# A narrow foot entrance, a 3.2 m loading ramp and a real open window.
	for sign0 in [-1.,1.]:
		S.part(g,hull,Vector3(3.19*sign0,1.96,4.06),Vector3(4.73,3.84,.26),"e5c191")
		S.part(g,hull,Vector3(3.66*sign0,1.94,-4.06),Vector3(3.82,3.84,.26),"d3a879")
		for side in [-1.,1.]:
			var v := Vector3(5.52*sign0,1.91,side*2.94)
			S.part(g,hull,v,Vector3(.23,3.81,2.29),"e8be8a")
			g.box(n,Vector3(5.68*sign0,1.94,side*3.92),Vector3(.21,3.89,.2),GREEN)
			g.box(n,Vector3(2.86*sign0,1.92,4.214),Vector3(2.27,1.93,.11),GREEN)
			for j in [-1.,1.]:
				g.box(n,Vector3(2.86*sign0+j*.535,1.92+side*.41,4.28),Vector3(.98,.75,.058),"83b0b2")
		S.part(g,hull,Vector3(5.52*sign0,.465,0),Vector3(.23,.94,3.64),"daad74")
		S.part(g,hull,Vector3(5.52*sign0,3.63,0),Vector3(.23,.5,3.64),GREEN)
		g.box(n,Vector3(5.52*sign0,.955,0),Vector3(.48,.105,3.72),OAK)
		for j in [-1.,1.]:
			g.box(n,Vector3(sign0*.837,1.69,4.068),Vector3(.121,3.14,.362),GREEN)
			g.box(n,Vector3(5.52*sign0,2.18,1.83*j),Vector3(.381,2.48,.145),GREEN)
		for j in 6: g.box(n,Vector3(sign0*3.23,.48+j*.14,4.201),Vector3(4.5,.026,.055),COPPER,.005)
		# A pair of beams above each open bay for a block and tackle.
		S.part(g,hull,Vector3(5.66*sign0,3.76,0),Vector3(3.1,.21,.26),OAK)
		g.box(n,Vector3(3.05*sign0,4.04,0),Vector3(6.18,.18,9.69),GREEN).rotation.z = -sign0*.11
		for j in 12:
			g.box(n,Vector3(3.05*sign0,4.15,j*.79-4.34),Vector3(6.21,.055,.063),"4d847b",.009).rotation.z = -sign0*.11
		S.light(n,Vector3(2.45*sign0,3.18,0),5.9,"ffdf96",1.28)
	S.part(g,hull,Vector3(0,3.58,4.06),Vector3(1.73,.61,.28),OAK)
	S.part(g,hull,Vector3(0,.05,5.17),Vector3(2.15,.09,2.2),"bd844a",.025,Vector3(.079,0,0))
	S.part(g,hull,Vector3(0,.05,-6.39),Vector3(3.46,.089,4.72),"b68456",.022,Vector3(-.038,0,0))
	S.plaque(s,n,Vector3(0,3.574,4.28),"바람골 전시실",3.72,.622,GREEN)
	S.part(g,hull,Vector3(0,.267,0),Vector3(2.98,.19,1.62),GREEN)
	g.box(n,Vector3(0,.28,.817),Vector3(2.86,.043,.045),COPPER)
	# A person backing up with the dial blocks both hands. Keep the front
	# and rear approach rollable, including the last 19 cm of the plinth.
	for side in [1.,-1.]:
		S.part(g,hull,Vector3(0,.227,side*1.51),Vector3(2.93,.079,1.47),"b08257",.01,Vector3(side*.14,0,0))
		for sign0 in [1.,-1.]:
			g.box(n,Vector3(sign0*1.38,.273,side*1.51),Vector3(.078,.026,1.47),COPPER,.006).rotation.x = side*.14
	# Outdoor plinth and the teahouse water inlet.
	for k in [-1.,1.]:
		S.part(g,hull,Vector3(k*8.,.083,.76),Vector3(2.7,.16,2.24),GREEN)
		S.plaque(s,n,Vector3(k*8.,.42,-.58),"물결 공방" if k<0 else "찻집 급수관",2.16,.53,GREEN)
	g.cylinder(n,Vector3(9.53,.695,.76),.13,1.39,COPPER)
	S.beam(g,n,Vector3(9.53,1.33,.76),Vector3(9.12,1.33,.76),.19,COPPER)
	g.detail_ranges(n)
