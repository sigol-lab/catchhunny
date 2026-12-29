extends RefCounted
## Only the donor's box and tail-lift are exchanged. The cab, tyre patches,
## damage nodes, attachments, steering and tint still belong to its road rig.
const S = preload("res://valley/shape.gd")
const NAMES := ["달빛 폐버스","염전 화물 밴","능선 대형 트럭"]
const TINT := ["448781","af794e","485f78"]
const LINING := ["e4af56","e8c89f","9f6647","648b87"]
const PIECES := [
	["침대",92,174,"c5dbc9",49],["냉장고",55,58,"a6c7c4",74],
	["소파",136,67,"e7a680",42],["등불",28,28,"edcb73",4],
	["싱크대",84,50,"b3ced2",66],["접이식 의자",38,43,"c39972",5],
	["서랍장",60,45,"c79e66",23],["라디오",32,23,"d37857",7]]
const OPTIONS := ["어닝","접이식 탁자","루프탑 텐트","자전거 거치대"]
const ORIGIN := Vector3(0,1.065,1.26)
const LIMIT := Vector2(270,384)

static func wreck(g,n: Node3D,i: int,status: int):
	var p = "925e45" if status<2 else TINT[i]
	g.box(n,Vector3(0,-.61,-.04),Vector3(2.1,.38,3.77),"464849",.14)
	g.box(n,Vector3(0,.19,0),Vector3(2.12,1.44,3.72),p,.172)
	g.box(n,Vector3(0,1.,0),Vector3(2.16,.19,3.77),"cfc0a1",.09)
	for sign0 in [-1,1]:
		for end0 in [-1,1]:
			var at := Vector3(sign0*.97,-.683,end0*1.16)
			var tire = g.cylinder(n,at,.385,.26,"323c3d")
			tire.rotation.z = PI*.5
			var hub = g.cylinder(n,at+Vector3.RIGHT*sign0*.127,.203,.033,"b0a383" if status>=2 else "7c4c37")
			hub.rotation.z = PI*.5
			g.ball(n,Vector3(.76*sign0,-.35,1.91*end0),Vector3(.28,.22,.092),"ddae4f" if end0<0 else "b94131",12)
		g.box(n,Vector3(0,.52,1.84*sign0),Vector3(1.88,.63,.09),"4b5856",.04)
		g.box(n,Vector3(0,-.63,1.88*sign0),Vector3(2.11,.15,.16),"9e8d7c",.058)
		for j in (4 if i==0 else 2 if i==1 else 1):
			g.box(n,Vector3(sign0*1.047,.52,-1.293+j*.84),Vector3(.092,.58,.719),"39494d",.047)
		for j in 9:
			g.ball(n,Vector3(sign0*1.058,-.22+sin(j*.8)*.155,-1.48+j*.37),Vector3(.043,.14+(j%3)*.05,.28),"704836" if status<2 else "d1bd7d",9)
	g.batch_props(n)

static func outer(g,n: Node3D,i: int,finish: int,walls: int) -> Dictionary:
	var pigment: String = TINT[i]
	var roof = g.group(n)
	var cover = g.group(n)
	var rear = g.group(n)
	g.box(n,Vector3(0,-.11,0),Vector3(2.96,.153,4.055),"494c4b",.062)
	for j in 18:
		var col := Color(LINING[finish]).lightened((j%4)*.024)
		g.box(n,Vector3(0,-.036,(j-8.5)*.22),Vector3(2.865,.072,.218),col.to_html(false),.007)
	for x in [-1.,1.]:
		var side = g.group(cover)
		var w := 5 if i==0 else 2 if i==2 else 3
		S.surface(g,g.box(side,Vector3(1.404*x,.41,0),Vector3(.129,.848,4.04),pigment,.049),pigment,.38,.31)
		g.box(side,Vector3(1.409*x,2.22,0),Vector3(.121,.415,4.03),"f6e8c8",.043)
		g.box(side,Vector3(x*1.47,.639,0),Vector3(.031,.115,3.97),"e8bf6a",.015)
		if i==2:
			for j in 13:
				g.box(side,Vector3(1.478*x,.3,-1.8+.3*j),Vector3(.055,.45,.09),"607785",.024)
		for j in w+1:
			g.box(side,Vector3(1.404*x,1.396,-1.93+3.86*j/w),Vector3(.136,1.32,.107 if i==0 else .16),"f5e4c6",.036)
		for j in w:
			var z := -1.93+3.86*(j+.5)/w
			for y in [.848,1.957]:
				g.box(side,Vector3(1.41*x,y,z),Vector3(.135,.071,3.88/w-.064),"385555",.021)
			if i==1 and j==1:
				g.box(side,Vector3(1.398*x,1.403,z),Vector3(.133,1.16,3.86/w-.04),"f0dcba",.026)
			else:
				for a in [-1,1]:
					g.box(side,Vector3(1.33*x,1.4,z+a*(1.92/w-.147)),Vector3(.115,1.133,.151),"cc9d70",.034)
		for z in [-1.97,1.97]:
			g.box(n,Vector3(x*1.32,.392,z),Vector3(.154,.73,.17),"735136",.042)
			g.box(cover,Vector3(x*1.313,1.523,z),Vector3(.146,1.82,.154),"eddfbe",.042)
			g.box(n,Vector3(x*1.143,.313,z),Vector3(.184,.33,.062),"d1543f",.03)
		for j in 3:
			g.ball(roof,Vector3(x*1.208,2.351,(1-j)*1.924),Vector3(.117,.125,.168),"e3a344",12)
		g.box(roof,Vector3(1.29*x,2.626,0),Vector3(.069,.115,3.677),"555b59",.025)
		g.batch_props(side)
	for end0 in [-1.,1.]:
		var screen = rear if end0>0 else n
		g.box(screen,Vector3(0,.42,1.97*end0),Vector3(2.66,.84,.095),pigment,.041)
		g.box(cover,Vector3(0,2.2,1.97*end0),Vector3(2.66,.46,.095),"f7ebce",.03)
		g.box(cover,Vector3(0,1.404,1.969*end0),Vector3(.118,1.19,.105),"f7ebce",.017)
		if end0>0:
			g.box(screen,Vector3(0,.641,2.037),Vector3(.751,.076,.088),"d6cdad",.018)
	for j in 2:
		if walls&(1<<j):
			g.box(n,Vector3((j*2-1)*.692,1.1,0),Vector3(1.314,2.212,.08),"ae835c",.019)
	g.box(roof,Vector3(0,2.47,0),Vector3(3,.224,4.09),"f4ead0",.107)
	for k in 6:
		g.box(roof,Vector3(0,2.576,-1.31+k*.517),Vector3(2.18,.067,.476),"456072",.031)
	for k in [-1.,1.]:
		g.box(roof,Vector3(k*.66,2.36,0),Vector3(.068,.09,3.4),"ffe5a2",.02)
	g.batch_props(roof)
	g.batch_props(n)
	return {"roof":roof,"cover":cover,"rear":rear}

static func furniture(g,n: Node3D,i: int):
	var d: Array = PIECES[i]
	var w: float = d[1]*.01
	var z: float = d[2]*.01
	var color: String = d[3]
	for sign0 in [-1.,1.]:
		if i in [0,2,4,5,6]:
			for side in [-1.,1.]:
				g.box(n,Vector3((w*.5-.054)*sign0,.114,(z*.5-.054)*side),Vector3(.068,.228,.069),"704b3e",.016)
	match i:
		0:
			g.box(n,Vector3(0,.225,0),Vector3(w,.16,z),"845e45",.032)
			g.box(n,Vector3(0,.421,0),Vector3(w,.268,z),"f7ebd5",.099)
			g.box(n,Vector3(0,.543,.276),Vector3(w+.015,.133,z-.542),color,.058)
			g.box(n,Vector3(0,.618,-.539),Vector3(.732,.173,.435),"fffaea",.086)
			for k in 3: g.box(n,Vector3(0,.614,-.195+.099*k),Vector3(.85,.017,.038),"628e83",.006)
		1:
			S.surface(g,g.box(n,Vector3(0,.74,-.03),Vector3(w,1.48,z-.06),color,.069),color,.34,.29)
			for j in 2:
				g.box(n,Vector3(0,[.518,1.266][j],.271),Vector3(w-.03,[1.02,.421][j],.071),color,.032)
				g.box(n,Vector3(-.164,[.816,1.238][j],.333),Vector3(.036,.259,.049),"986b3c",.016)
			S.part(g,n,Vector3(.109,1.271,.311),Vector3(.118,.138,.013),"ffecb4",.002,Vector3(0,0,.28))
		2:
			g.box(n,Vector3(0,.291,0),Vector3(w,.313,z),"985641",.077)
			g.box(n,Vector3(0,.578,-.241),Vector3(w,.73,.22),color,.089)
			for side in [-1.,1.]:
				g.box(n,Vector3(.279*side,.461,.079),Vector3(.537,.154,.478),"efb995",.067)
				g.box(n,Vector3(.61*side,.487,0),Vector3(.151,.398,z),color,.072)
				g.box(n,Vector3(.317*side,.733,-.132),Vector3(.431,.104,.077),"f8d3a6",.029)
		3:
			g.cylinder(n,Vector3(0,.074,0),.139,.147,"885633")
			g.cylinder(n,Vector3(0,.657,0),.027,1.18,"655340")
			g.cylinder(n,Vector3(0,1.226,0),.14,.283,"ffeab2")
			S.light(n,Vector3(0,1.11,0),2.95,"ffd193",1.15)
		4,6:
			g.box(n,Vector3(0,.543,0),Vector3(w,.812,z),color,.032)
			for k in 3:
				g.box(n,Vector3(0,.294+.251*k,z*.5),Vector3(w-.048,.23,.042),"d5ad7a",.016)
				g.box(n,Vector3(0,.303+.251*k,z*.5+.036),Vector3(.13,.039,.055),"664331",.016)
			if i==4:
				g.box(n,Vector3(0,.954,0),Vector3(.536,.044,.348),"5c7e86",.017)
				S.beam(g,n,Vector3(.283,.95,-.183),Vector3(.283,1.274,-.183),.062,"9faabd")
				S.beam(g,n,Vector3(.283,1.273,-.183),Vector3(.139,1.273,-.036),.056,"9faabd")
		5:
			g.box(n,Vector3(0,.242,0),Vector3(w,.115,z),color,.041)
			g.box(n,Vector3(0,.44,-.174),Vector3(w,.536,.067),"657e70",.03)
		7:
			g.box(n,Vector3(0,.156,0),Vector3(w,.303,z),color,.041)
			g.ball(n,Vector3(-.041,.143,.121),Vector3(.155,.155,.044),"4e433d",12)
			g.ball(n,Vector3(.092,.186,.128),Vector3(.057,.057,.05),"f3cf78",12)
			S.beam(g,n,Vector3(.089,.232,0),Vector3(.148,.551,0),.018,"617075")
	g.batch_props(n)

static func accessories(g,n: Node3D,bits: int,outside: int):
	if bits&1:
		var length := 2.581 if outside&1 else .138
		for j in 11:
			S.part(g,n,Vector3(1.41+length*.5,2.32,j*.323-1.615),Vector3(length,.061,.333),"e5ae63" if j%2 else "fff5d9",.025,Vector3(0,0,-.102))
		for sign0 in [-1.,1.]:
			if outside&1: S.beam(g,n,Vector3(1.41+length,-1.,sign0*1.63),Vector3(1.41+length,2.2,sign0*1.63),.051,"56535b")
		g.box(n,Vector3(length+1.41,2.2,0),Vector3(.075,.13,3.585),"987752",.03)
	if bits&2:
		var t = g.group(n,Vector3(2.866,-.349,.45) if outside&2 else Vector3(1.513,.275,.32))
		t.rotation.z = 0 if outside&2 else PI*.5
		g.box(t,Vector3.ZERO,Vector3(.854,.093,1.322),"d1a56f",.031)
		if outside&2:
			for j in [-.32,.32]:
				for v in [-1.,1.]:
					S.beam(g,t,Vector3(j,0,.391*v),Vector3(j,-.703,-.492*v),.048,"48514b")
				g.cylinder(t,Vector3(j,.14,.223),.077,.196,"e9efe0")
	if bits&4:
		g.box(n,Vector3(0,2.684,0),Vector3(2.22,.199,2.95),"506550",.082)
		if outside&4:
			for sign0 in [-1.,1.]:
				S.part(g,n,Vector3(sign0*.523,3.21,0),Vector3(1.445,.125,2.836),"d59b49",.047,Vector3(0,0,-sign0*.701))
				for j in 8:
					g.box(n,Vector3(0,2.78+j*.106,sign0*1.339),Vector3(2.011-j*.232,.122,.077),"c78246",.02)
				S.part(g,n,Vector3(-1.841,1.,sign0*.273),Vector3(.065,3.89,.058),"fcddac",.025,Vector3(0,0,-.44))
			for j in 9:
				g.box(n,Vector3(-2.626+j*.188,-.667+j*.4,0),Vector3(.06,.064,.555),"efd6af",.02)
			S.light(n,Vector3(0,3.,1.49),1.89,"ffbd6d",.95)
	if bits&8:
		g.box(n,Vector3(0,-.21,2.241),Vector3(2.13,.091,.431),"535250",.029)
		var bike = g.group(n,Vector3(0,.185,2.294))
		for j in [-.694,.694]:
			for k in 16:
				var a := PI*k/8.
				var b := PI*(k+1)/8.
				var pt := Vector3(.356*cos(a)+j,.356*sin(a),0)
				S.beam(g,bike,pt,Vector3(.356*cos(b)+j,.356*sin(b),0),.074,"3b4847")
				if k%2: S.beam(g,bike,pt,Vector3(j,0,0),.016,"b6b6a2")
			S.beam(g,bike,Vector3(j,0,0),Vector3(-.02,.509,0),.065,"ee7747")
			S.beam(g,bike,Vector3(j,0,0),Vector3(.047,.032,0),.05,"ee7747")
		S.beam(g,bike,Vector3(.694,0,0),Vector3(.464,.743,0),.064,"eac892")
		S.beam(g,bike,Vector3(.474,.652,0),Vector3(-.02,.509,0),.057,"ee7747")
		g.box(bike,Vector3(.472,.755,0),Vector3(.121,.081,.471),"453b33",.036)
		g.box(bike,Vector3(-.02,.547,0),Vector3(.312,.088,.149),"46362b",.041)
		g.batch_props(bike)
	g.batch_props(n)
