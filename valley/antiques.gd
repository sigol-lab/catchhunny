extends RefCounted
const Fleet = preload("res://jobs/fleet_model.gd")
const S = preload("res://valley/shape.gd")
const IRON := "374b56"
const OAK := "8c4d31"
const IVORY := "fae5b4"
const BRASS := "e4a94c"
const DYE := ["50a49d","bc6542","748dc0","f0b842","608856","d59973","9474a7","e16872"]
const COLORS := ["청록","벽돌","바다","개나리","풀잎","살구","포도","딸기"]
const LABEL := ["월광 금고","나팔 축음기","마호가니 탁자","다이얼 텔레비전","추시계","청자 항아리","녹슨 경차","멈춘 지게차","약방 서랍장","우편 자전거","황금 도토리","발틀 재봉기"]
# Name, collision size, mass, material, value, repair bitmask, rarity.
const SIZE := [
	Vector3(1.48,1.52,1.17),Vector3(.83,.98,.74),Vector3(1.84,.89,.93),Vector3(1.08,.82,.73),
	Vector3(.65,2.08,.51),Vector3(.75,.87,.75),Vector3(2.08,1.83,3.37),Vector3(1.95,2.74,3.88),
	Vector3(1.53,1.45,.63),Vector3(1.79,1.28,.58),Vector3(.49,.64,.49),Vector3(1.2,1.27,.71)]
const KG := [300,26,69,49,61,31,685,865,124,20,42,97]
const FABRIC := [1,1,0,1,0,3,1,1,0,1,1,1]
const VALUE := [2100,830,540,780,980,1230,3680,4150,1010,680,2280,885]
const TASKS := [31,27,11,29,27,11,31,31,27,31,3,23]
const STARS := [3,2,1,1,2,3,3,3,2,1,4,2]
const CLEAN := 1
const RUB := 2
const JOIN := 4
const COAT := 8
const SWAP := 16

static func dirt(i: int) -> int:
	return 45+(i*13)%56

static func wear(i: int) -> int:
	return 21+(KG[i]*7)%76

static func paint(g,n,i: int,flags: int):
	var d: Vector3 = SIZE[i]
	var p = g.group(n,Vector3.DOWN*d.y*.5)
	var bits := flags&31
	var color: String = DYE[(flags>>5)&7] if bits&COAT else ("7a664d" if not bits&RUB else "967559")
	var trim: String = BRASS if bits&RUB or not TASKS[i]&RUB else "8b5733"
	var metal: String = "68828d" if bits&JOIN or not TASKS[i]&JOIN else "674434"
	var ready = (bits&SWAP)!=0 or not (TASKS[i]&SWAP)
	var half := d*.5
	match i:
		0:
			S.surface(g,g.box(p,half*Vector3.UP,d-Vector3(.04,.04,.1),color,.12),color,.4,.31 if bits&COAT else .74)
			for j in [-1.,1.]:
				for side in [-1.,1.]:
					g.box(p,Vector3(side*.689,half.y,-.513*j),Vector3(.115,d.y-.11,.098),metal,.039)
				g.box(p,Vector3(0,half.y+j*.638,-.539),Vector3(1.351,.103,.074),metal,.025)
				g.box(p,Vector3(0,half.y+j*.694,0),Vector3(1.452,.036,1.102),trim,.017)
			g.box(p,Vector3(0,.827,-.54),Vector3(.396,.175,.073),trim,.031)
			for j in 4:
				g.box(p,Vector3(0,.39+j*.053,-.539),Vector3(.414,.034,.058),IRON,.012)
			g.box(p,Vector3(0,half.y,.51),Vector3(1.32,1.38,.14),IRON,.073)
			var door = g.group(p,Vector3(0,half.y,.58))
			g.box(door,Vector3.ZERO,Vector3(1.17,1.21,.06),metal,.048)
			for side in [-1.,1.]:
				for sy in [-1.,1.]: g.ball(door,Vector3(side*.48,sy*.48,.052),Vector3(.077,.077,.049),trim)
				g.box(door,Vector3(.621,side*.365,.03),Vector3(.102,.249,.133),trim,.04)
			if ready:
				for v in [0.,PI/3,PI*2/3]: g.box(door,Vector3(.05,0,.105),Vector3(.46,.046,.056),trim).rotation.z = v
				g.cylinder(door,Vector3(.05,0,.12),.102,.095,IRON).rotation.x = PI*.5
				g.ball(door,Vector3(-.36,.24,.11),Vector3(.192,.192,.116),trim)
		1:
			g.box(p,Vector3(0,.175,0),Vector3(.79,.32,.69),color,.06)
			g.cylinder(p,Vector3(.076,.35,.03),.227,.045,IRON)
			g.cylinder(p,Vector3(.076,.38,.03),.06,.032,trim)
			g.cylinder(p,Vector3(-.278,.52,-.23),.048,.51,trim)
			for j in 7:
				g.cylinder(p,Vector3(j*.05-.265,.728,j*.057-.212),.063+j*j*.0052,.101,trim).rotation = Vector3(1.57,.72,0.)
			if ready: g.cylinder(p,Vector3(.071,.728,.18),.252,.024,OAK).rotation = Vector3(1.57,.72,0.)
		2,8,11:
			var h := d.y if i!=11 else .79
			for q in [-1.,1.]:
				for z in [-1.,1.]:
					g.box(p,Vector3((half.x-.1)*q,h*.5,(half.z-.1)*z),Vector3(.104,h-.01,.102),OAK if i!=11 else metal)
			g.box(p,Vector3(0,h-.066,0),Vector3(d.x,.136,d.z),color,.047)
			if i==2:
				g.box(p,Vector3(0,.694,0),Vector3(1.62,.155,.8),OAK)
				g.box(p,Vector3(0,.21,0),Vector3(1.56,.094,.099),trim)
			if i==8:
				g.box(p,Vector3(0,.697,0),Vector3(1.37,1.26,.53),OAK)
				for v in 12:
					if v==7 and not ready: continue
					var c := Vector3((v%3-1)*.44,.274+(v/3)*.277,.29)
					g.box(p,c,Vector3(.409,.248,.086),color)
					g.ball(p,c+Vector3.BACK*.065,Vector3(.073,.058,.074),trim,12)
			if i==11:
				g.box(p,Vector3(.32,.978,0),Vector3(.224,.432,.282),metal,.077)
				g.box(p,Vector3(.014,1.16,0),Vector3(.819,.177,.234),IRON,.086)
				g.box(p,Vector3(-.323,1.089,0),Vector3(.147,.248,.165),IRON,.055)
				if ready:
					g.cylinder(p,Vector3(.449,1.06,0),.188,.058,trim).rotation.z = PI*.5
					g.box(p,Vector3(0,.205,0),Vector3(.74,.056,.32),metal).rotation.x = -.22
		3:
			g.box(p,Vector3(0,.398,0),Vector3(1.05,.736,.62),color,.116)
			g.box(p,Vector3(-.063,.389,.281),Vector3(.748,.6,.168),IRON,.084)
			g.box(p,Vector3(-.063,.389,.323),Vector3(.643,.491,.115),"90cac5" if ready else "67706d",.092)
			for j in 2: g.cylinder(p,Vector3(.396,.523-j*.208,.33),.081,.104,trim).rotation.x = PI*.5
			for a in [-1.,1.]: g.box(p,Vector3(.39*a,.067,0),Vector3(.109,.125,.55),OAK)
		4:
			g.box(p,Vector3(0,.875,0),Vector3(.503,1.75,.409),color)
			g.box(p,Vector3(0,.121,0),Vector3(.626,.234,.51),OAK)
			g.box(p,Vector3(0,.76,.195),Vector3(.409,.96,.042),IRON)
			if ready:
				g.box(p,Vector3(0,.825,.219),Vector3(.029,.726,.04),trim)
				g.ball(p,Vector3(0,.497,.228),Vector3(.272,.272,.065),trim)
			g.cylinder(p,Vector3(0,1.746,0),.318,.479,OAK).rotation.x = PI*.5
			g.cylinder(p,Vector3(0,1.746,.252),.254,.045,IVORY).rotation.x = PI*.5
			for j in 12: g.ball(p,Vector3(sin(j*PI/6)*.208,1.746+cos(j*PI/6)*.208,.282),Vector3(.032,.032,.033),OAK,12)
			for az in [-.95,.72]: S.beam(g,p,Vector3(0,1.746,.29),Vector3(sin(az)*.166,1.746+cos(az)*.166,.29),.023,IRON)
		5,10:
			var jar := i==5
			g.ball(p,Vector3(0,d.y*.45,0),Vector3(d.x,d.y*.835,d.z),color if jar else trim)
			for j in 6:
				var y := (.59+.05*j)*d.y
				g.cylinder(p,Vector3(0,y,0),d.x*(.49-absf(j-2)*.051),d.y*.066,trim if jar else OAK)
			g.cylinder(p,Vector3(0,d.y*.922,0),d.x*(.293 if jar else .093),d.y*.146,color if jar else OAK)
			g.cylinder(p,Vector3(0,.039,0),d.x*.324,.075,OAK)
		6,7:
			var frame = g.group(p,Vector3(0,0,.54 if i==7 else 0.))
			var old := Fleet.new()
			if old.load_model(0 if i==6 else 3,frame):
				old.set_finish(Color(color))
			if not ready:
				for side in [-1.,1.]:
					g.box(frame,Vector3(.61*side,.81,-1.62 if i==6 else -1.05),Vector3(.28,.33,.143),OAK)
		9:
			for side in [-1.,1.]:
				var at := Vector3(side*.568,.311,0)
				var rim := MeshInstance3D.new()
				var tube := TorusMesh.new()
				tube.inner_radius = .237
				tube.outer_radius = .307
				tube.rings = 24
				tube.ring_segments = 8
				rim.mesh = tube
				rim.material_override = g.paint(IRON)
				p.add_child(rim)
				rim.position = at
				rim.rotation.x = PI*.5
				for j in 6:
					var e := Vector3(.264*cos(j*PI/6),.264*sin(j*PI/6),0.)
					S.beam(g,p,at-e,at+e,.014,trim)
				for to in [Vector3(-.156,.907,0),Vector3(-.029,.367,0)]:
					S.beam(g,p,at,to,.052,color)
			S.beam(g,p,Vector3(.568,.311,0),Vector3(.382,1.19,0),.074,color)
			S.beam(g,p,Vector3(.382,1.095,0),Vector3(-.155,.893,0),.059,color)
			g.box(p,Vector3(.38,1.18,0),Vector3(.077,.067,.572),trim)
			if ready: g.box(p,Vector3(-.18,.941,0),Vector3(.304,.099,.167),OAK)
	if not bits&CLEAN:
		for j in 4+int(dirt(i)*.139):
			var v := Vector3(.34*sin(j*81.),.15+.7*absf(cos(j)),.465 if j%3 else -.483)
			if i in [6,7]: v.y *= .63
			g.ball(p,v*d,Vector3(.146,.093,.098)*minf(1.66,d.x),"765039" if j%2 else "9c744e",12)
	if not bits&RUB and TASKS[i]&RUB and i in [0,2,3,4,8]:
		for j in 2+int(wear(i)*.08):
			var v := Vector3(.33*cos(j*3.77),.14+.7*absf(sin(j*3.14+1.3)),.499)
			g.box(p,v*d,Vector3(.12+.08*absf(cos(j)),.011,.022),"d59b67",.003).rotation.z = .48*sin(j)
	if i not in [6,7]:
		for child in p.get_children():
			if not child is MeshInstance3D: continue
			if child.material_override==g.paint(trim): S.surface(g,child,trim,.61,.28 if bits&RUB else .56)
			elif child.material_override==g.paint(IRON): S.surface(g,child,IRON,.43,.41)
			elif bits&COAT and child.material_override==g.paint(color): S.surface(g,child,color,.15,.27)
		g.batch_props(p)
