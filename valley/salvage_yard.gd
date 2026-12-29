extends RefCounted
const S = preload("res://valley/shape.gd")
const Folk = preload("res://village/resident.gd")
const A = preload("res://valley/antiques.gd")
const SHOP := Vector2(-84,-36)
const OWNER := Vector2(5.65,3.15)
const TOOLS := [Vector2(-5.5,1.95),Vector2(-5.5,-1.37),Vector2(-3.8,-4.5),Vector2(0,-4.5),Vector2(3.8,-4.5)]
const WORK := ["세척","연마","용접","도색","부품 교체"]
const HUES := ["398bb6","708886","c8633d","c89245","4d8d62"]
const MARKS := ["집수리 골목","먼지 다락방","노을 창고","강변 견인장","옥빛 우체국","갈대 오두막"]
const SETS := [Vector2(-42,-156),Vector2(-222,18),Vector2(222,30),Vector2(-420,192),Vector2(414,-150),Vector2(138,-414)]
const HOMES := [1,0,0,2,2,5,3,3,4,4,5,1]
const LOC := [Vector3(0,3.22,0),Vector3(-2.2,.08,-1),Vector3(1.78,.08,-2.08),Vector3(2.16,.08,-.38),Vector3(-1.99,.08,-1.83),Vector3(1.97,.08,-1.12),Vector3(-2.,.08,.16),Vector3(1.47,.08,-.72),Vector3(-2.,.08,-1.12),Vector3(1.93,.08,-.65),Vector3(-2.1,.08,-2.6),Vector3(-1.4,.12,-1.68)]

static func p(v: Vector2,y:=0.) -> Vector3:
	return Vector3(v.x,y,v.y)

static func beam(g,base,at: Vector3,size: Vector3,tone: String):
	return g.box(base,at,size,tone,.045)

static func setting(s,n: Node3D,t:int,store:=false):
	var g = s.game
	var w := 7.27 if store else 4.23
	var d := 5.82 if store else 4.38
	var h := 6.52 if t==1 and not store else (4.48 if store else 3.88)
	var trim: String = "2a6560" if store else ["6f6257","735146","755040","8e553c","496662","776454"][t]
	var paint: String = "c96446" if store else ["815341","506d6f","814438","485662","68856d","66534e"][t]
	var body := S.fixed(n)
	# Purlins, layered fascia and warm, distance-faded work lamps.
	for j in [-1.,1.]:
		beam(g,n,Vector3(0,h-.239,d*j),Vector3(w*2+.072,.111,.259),"efd5aa")
		var peak := Vector3(0,h+1.26,d*j)
		S.beam(g,n,peak,Vector3(0,h-.19,d*j),.154,trim)
		for side in [-1.,1.]:
			var a := Vector3(side*w,h-.15,d*j)
			S.beam(g,n,peak,a,.2,trim)
			S.beam(g,n,a+Vector3.DOWN*.971,a+Vector3.LEFT*side*1.11,.145,trim)
		var lamp := Vector3(j*w*.502,h-.44,.77)
		g.cylinder(n,lamp+Vector3.UP*.248,.032,.59,"464649")
		g.cylinder(n,lamp,.239,.106,"725842")
		g.ball(n,lamp-Vector3.UP*.029,Vector3(.334,.226,.334),"fff0bc").material_override = g.lens("ffd592",1.55)
	S.light(n,Vector3(0,3.05,.43),7.4,"ffdaaa",1.21 if store else .74)
	for q in [-1,1]:
		for z in [-1,1]:
			var pt := Vector3(w*q,0,d*z)
			S.part(g,body,pt+Vector3.UP*(h*.5),Vector3(.23,h,.23),trim,.043)
			beam(g,n,pt+Vector3.UP*.32,Vector3(.371,.63,.371),"666358")
			beam(g,n,pt+Vector3.UP*(h-.21),Vector3(.354,.438,.354),"dbc792")
		beam(g,n,Vector3(w*q,h-.165,0),Vector3(.184,.284,d*2+.31),trim)
		S.beam(g,n,Vector3(w*q,h-1.23,-d),Vector3((w-1.27)*q,h,-d),.14,trim)
		var side := Vector3(w*.5*q,h+.644,0)
		var roof = g.box(n,side,Vector3(w+.82,.168,d*2+.94),paint,.054)
		roof.rotation.z = -atan2(1.56,w)*q
		for j in 17:
			var lip = g.box(n,side+Vector3(0,.089,(d+.31)*(j-8)*.125),Vector3(w+.79,.071,.059),trim,.022)
			lip.rotation.z = roof.rotation.z
		var gutter = g.cylinder(n,Vector3((w+.338)*q,h-.148,0),.094,d*2+.75,"494a48")
		gutter.rotation.x = PI/2
	beam(g,n,Vector3(0,h+1.472,0),Vector3(.218,.217,d*2+1.07),trim)
	beam(g,n,Vector3(0,h-.216,d),Vector3(w*2+.49,.21,.319),trim)
	if store:
		for j in 12:
			var at := Vector3((j-5.5)*1.18,-.045,0)
			var tone := "978776" if j%3 else "897d72"
			S.patina(g,beam(g,n,at,Vector3(1.168,.105,d*2.04),tone),tone,3,4)
		for k in 2:
			var rack := Vector3(-6.781+float(k)*13.52,0,-3.091)
			for r in [-1.,1.]:
				beam(g,n,rack+Vector3(0,1.449,r*1.64),Vector3(.099,2.941,.154),"354447")
			for j in 4:
				var shelf := rack+Vector3(0,j*.753+.253,0)
				beam(g,n,shelf,Vector3(.654,.111,3.38),"6d5849")
				for i in 4:
					var bin0 := shelf+Vector3(0,.287,(i-1.5)*.795)
					beam(g,n,bin0,Vector3(.547,.436,.765),["bd844d","917253","586669"][(i+2*j+k)%3])
					beam(g,n,bin0+Vector3(.281*(1-k*2),.035,0),Vector3(.026,.146,.269),"e8c995")
	S.part(g,body,Vector3(0,h*.5,-d),Vector3(w*2,.992*h,.135),"b5875d",.023)
	for i in 19:
		if not store and i%8==0: continue
		var board := "996948" if i%3 else "a97754"
		S.patina(g,beam(g,n,Vector3(w*(i-9)*.105,h*.5,-d+.082),Vector3(w*.102,h-.2,.05),board),board,3,2)
	for i in 3: beam(g,n,Vector3(0,h*(.09+.4*i),-d+.19),Vector3(2*w,.135,.104),trim)
	if not store and t!=3:
		for q in [-1,1]:
			S.part(g,body,Vector3(w*q,h*.5,-d*.285),Vector3(.127,h,d*1.412),trim,.04)
			for i in 7:
				beam(g,n,Vector3((w+.08)*q,h*.5,-d+.526+i*.851),Vector3(.1,h-.21,.824),"9d755a" if i%2 else "846044")
	if not store and t==1:
		# Open right staircase, opening beneath the removable landing, and
		# the front pane all work without changing any player or item state.
		for q in [-1.,1.]:
			S.part(g,body,Vector3(q*2.743,3.043,0),Vector3(2.95,.231,8.52),"b58657")
			S.part(g,body,Vector3(0,3.043,q*2.75),Vector3(2.62,.231,3.005),"906546")
			if q<0: S.part(g,body,Vector3(2.85*q,4.746,d),Vector3(2.74,3.08,.167),trim)
			beam(g,n,Vector3(1.54*q,4.678,d+.118),Vector3(.158,3.13,.243),"dab484")
		# East ramp approaches the front landing from +Z.
		var run := 6.55
		var rise := 3.15
		var slope := atan2(rise,run)
		S.part(g,body,Vector3(2.72,rise*.5-.113,d+run*.5),Vector3(2.02,.2,sqrt(run*run+rise*rise)+.36),"8e6747",.012,Vector3(slope,0,0))
		for j in 15:
			var x := j/15.
			beam(g,n,Vector3(2.72,rise*(1.-x)-.074,d+run*x+.12),Vector3(1.976,.13,.341),"ac7e54")
	S.plaque(s,n,Vector3(0,h-.42,d+.201),"꽃비 고물상" if store else MARKS[t],4.36,.747,"316360" if store else "625540")
	g.batch_props(n)
	g.batch_props(body)
	g.detail_ranges(n)

static func hatch(s,n):
	var a := S.fixed(n,Vector3(0,3.052,0))
	S.shape(a,Vector3.ZERO,Vector3(2.566,.217,2.48))
	for i in 6:
		s.box(a,Vector3((i-2.5)*.421,0,0),Vector3(.418,.221,2.468),"c18d5d" if i%2 else "b9784c")
	for side in [-1.,1.]:
		for x in [-1.,1.]: s.box(a,Vector3(.986*x,.116,side*1.04),Vector3(.247,.084,.25),"d9a544")
	return a

static func pane(s,n):
	var a := S.fixed(n,Vector3(0,4.672,4.388))
	S.shape(a,Vector3.ZERO,Vector3(2.957,3.17,.119))
	var glass: MeshInstance3D = s.box(a,Vector3.ZERO,Vector3(2.933,3.01,.09),"9bc6cd",.02)
	var mat: StandardMaterial3D = glass.material_override.duplicate()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = .45
	glass.material_override = mat
	for j in [-1,0,1]:
		s.box(a,Vector3(j*.718,0,.058),Vector3(.065,3.1,.104),"7f5134")
	s.box(a,Vector3(0,.13,.056),Vector3(2.967,.091,.114),"7f5134")
	S.beam(s.game,a,Vector3(-1.,.287,.132),Vector3(.11,-.224,.132),.035,"d7f3ee")
	return a

static func store(s,area: Node3D) -> Dictionary:
	var n = s.group(p(SHOP),area)
	setting(s,n,0,true)
	var g = s.game
	var body := S.fixed(n)
	S.pad(s,n,Vector3.ZERO,5.62,5.89,"526363","f8c871",4)
	for side in [-1.,1.]:
		beam(g,n,Vector3(1.697*side,.123,0),Vector3(.24,.18,4.901),"9c8e67")
	var tools := []
	for i in 5:
		var base := p(TOOLS[i])
		var prop = s.group(base,n)
		S.shape(body,base+Vector3.UP*.48,Vector3(1.34,.96,1.15))
		beam(g,prop,Vector3.UP*.43,Vector3(1.325,.84,1.116),HUES[i])
		S.patina(g,beam(g,prop,Vector3.UP*.877,Vector3(1.446,.118,1.22),"edcf9b"),"edcf9b")
		for r in 3:
			beam(g,prop,Vector3(0,.189+.252*r,.566),Vector3(1.224,.192,.088),"354958")
			beam(g,prop,Vector3(0,.221+.252*r,.635),Vector3(.464,.056,.054),"eed1a0")
		if i==0:
			for j in range(6):
				var start := Vector3(-.3,1.09,.15)
				S.beam(g,prop,start+Vector3(.25*cos(j*PI/3),.21*sin(j*PI/3),0),start+Vector3(.25*cos((j+1)*PI/3),.21*sin((j+1)*PI/3),0),.041,"283746")
			S.beam(g,prop,Vector3(.08,1.03,0),Vector3(.51,1.388,0),.073,"637d8c")
			s.box(prop,Vector3(.02,1.016,0),Vector3(.32,.165,.134),"3381b2")
		elif i==2:
			for q in [-1,1]:
				S.surface(g,s.post(prop,Vector3(q*.204,1.289,0),.145,.664,HUES[2] if q==1 else "376672"),"b56342" if q==1 else "337485",.52,.34)
				s.post(prop,Vector3(q*.204,1.65,0),.056,.096,"e8ae54")
		elif i==4:
			for j in 3:
				var gear := Vector3((j-1)*.36,1.132,0)
				S.surface(g,s.post(prop,gear,.151,.139,"687586"),"75878a",.61,.37).rotation.x = PI*.5
				for q in 6:
					s.box(prop,gear+Vector3(sin(q*PI/3),cos(q*PI/3),0)*.142,Vector3(.079,.073,.147),"49595d").rotation.z = -q*PI/3
		elif i==1:
			s.post(prop,Vector3(0,1.09,0),.246,.587,HUES[i]).rotation.x = PI*.5
			s.post(prop,Vector3(0,1.09,.316),.19,.108,"34434b").rotation.x = PI*.5
			s.orb(prop,Vector3(.369,1.02,.3),Vector3(.241,.178,.201),"e3b143")
		else:
			for j in 3: s.post(prop,Vector3((j-1)*.376,1.102,0),.154,.379,A.DYE[(j+i)%8])
		s.sign_at(prop,Vector3(0,1.82,0),WORK[i],HUES[i],.0063)
		var glow = s.box(prop,Vector3(0,.948,.464),Vector3(.93,.04,.08),"fff0bc")
		glow.material_override = g.lens("fff4a1",2.)
		tools.append(glow)
	var keeper = Folk.new()
	n.add_child(keeper)
	keeper.create(s,7,["꽃비","고물상",OWNER,1,"bear",[],"shed"])
	keeper.rotation.y = -.72
	for t in [-1,1]:
		var x = 5.58+t*.568
		beam(g,n,Vector3(x,.535,1.953),Vector3(1.061,1.042,.94),"99623f")
		beam(g,n,Vector3(x,1.086,1.953),Vector3(1.156,.084,1.036),"dfb677")
	g.detail_ranges(n)
	return {"node":n,"lights":tools,"keeper":keeper}
