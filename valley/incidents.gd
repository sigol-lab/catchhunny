extends RefCounted
const S = preload("res://valley/shape.gd")
const Shop = preload("res://valley/storefront.gd")
const Fleet = preload("res://jobs/fleet_model.gd")
const TITLE := ["잠긴 도로","비탈길 산사태","고립된 눈길","태풍 지난 지붕","급커브 연쇄 추돌","작은 마을 정전","시장 돌풍","끊어진 도하교"]
const PAY := [470,710,635,725,850,560,615,810]
const TEXT := [
	"배수구 두 곳을 비우고 승용차를 물 밖으로 꺼내요.",
	"바위와 흙더미를 줄 바깥으로 밀어 통로를 열어요.",
	"눈더미를 치우고 이웃이 탄 썰매를 난로 곁에 옮겨요.",
	"기둥과 지붕을 색깔이 맞는 빈 받침으로 옮겨요.",
	"엉킨 자동차와 깨진 조각들을 차로에서 치워요.",
	"서쪽 발전차의 발전기와 두 배전함을 전력소로 보내요.",
	"강풍에 휩쓸리는 가판대를 차로 밖으로 옮겨 고정해요.",
	"널판을 틈에 걸친 뒤 동서로 건너 통행을 확인해요."]
const SITES := [Vector2(504,-162),Vector2(-414,-168),Vector2(-576,186),Vector2(420,420),Vector2(-342,-468),Vector2(582,6),Vector2(-354,456),Vector2(-300,6)]
const SUPPLY := [Vector2(450,-162),Vector2(-468,-162),Vector2(-630,186),Vector2(378,456),Vector2(-378,-468),Vector2(528,6),Vector2(-414,456),Vector2(-354,6)]
enum { LOG, CAR, STONE, DIRT, SNOW, SLED, POST, ROOF, GLASS, GENERATOR, BOX, TENT, BIN, TABLE, BOARD }
const LABEL := ["젖은 통나무","사고 차량","산돌","흙더미","굳은 눈","구조 썰매","송전 기둥","함석지붕","파편","임시 발전기","배전함","천막","빈 바구니","좌판","교량 널판"]
const DIMS := [
	Vector3(2.05,.57,.68),Vector3(2.05,1.63,3.51),Vector3(1.76,1.41,1.56),Vector3(1.59,.974,1.37),
	Vector3(1.91,.926,1.53),Vector3(1.41,1.593,1.43),Vector3(.476,.368,3.94),Vector3(2.142,.216,1.516),
	Vector3(.812,.23,.767),Vector3(1.39,1.37,.952),Vector3(.67,.859,.588),Vector3(1.799,.66,1.017),
	Vector3(.974,.72,.768),Vector3(1.673,.979,.917),Vector3(4.82,.249,1.677)]
const KG := [78,566,242,114,87,63,119,95,17,175,56,18,13,38,144]
const MATERIAL := [0,1,3,3,4,0,0,1,5,1,1,2,0,0,0]
const HUES := ["a26539","baa47f","69767a","a56e4c","fff9ec","d55a4c","be7844","6486b3","7ec5c8","e3ae49","618ae1","eab677","bc8368","779156","c49261"]
const OBJECTS := [
	[[LOG,-3.,-2.06],[LOG,3.,2.04],[CAR,0.,0.]],
	[[STONE,-4.,.94],[DIRT,-1.71,1.26],[STONE,.731,-.991],[DIRT,3.075,-1.41],[STONE,4.739,1.068],[DIRT,-1.681,-1.726]],
	[[SNOW,-4.72,.64],[SNOW,-2.233,-1.01],[SNOW,2.095,.224],[SNOW,4.637,-.45],[SLED,.042,-2.23]],
	[[POST,-5.77,.278],[ROOF,2.547,1.285],[POST,5.715,.3],[ROOF,-2.281,-1.461]],
	[[CAR,-1.206,-.205],[CAR,1.212,.175],[GLASS,-4.176,.962],[GLASS,-3.397,-1.526],[GLASS,4.337,-1.05],[GLASS,3.652,1.472]],
	[[GENERATOR,0.,0.],[BOX,-5.48,-2.81],[BOX,5.768,3.37]],
	[[TENT,3.569,-.86],[BIN,-1.45,-1.54],[TABLE,-4.441,1.836],[BIN,.723,.96],[TENT,5.763,1.74]],
	[[BOARD,-5.44,4.811],[BOARD,5.417,5.179],[BOARD,-5.437,-4.953]]]
const TARGETS := {
	2:[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2(4.81,5.84)],
	3:[Vector2(-5.6,5.47),Vector2(2.313,-5.661),Vector2(5.6,5.47),Vector2(-2.313,-5.661)],
	5:[Vector2(.15,-4.473),Vector2(-2.98,-4.473),Vector2(3.16,-4.473)],
	7:[Vector2(0,-1.755),Vector2(0,0),Vector2(0,1.755)]}

static func manifest(k: int) -> Array:
	return [LABEL[k],DIMS[k],KG[k],MATERIAL[k]] if k>=0 and k<DIMS.size() else []

static func shape(g,n: Node3D,k: int,look: int):
	var c: String = HUES[k]
	var size: Vector3 = DIMS[k]
	match k:
		CAR:
			var mesh = Fleet.new()
			if mesh.load_model(0,n):
				mesh.model.position.y -= size.y*.48
				mesh.set_finish(Color("729999" if look%2==0 else "da875e"))
				var hood = mesh.part("hood")
				if hood: hood.rotation.x = -.48
			else:
				g.box(n,Vector3(0,-.164,0),size*Vector3(1,.67,1),c,.291)
			for j in 6:
				g.box(n,Vector3((j-2.5)*.29,-.282,-1.702),Vector3(.13,.337,.091),"685954",.021).rotation.z = sin(j)*.518
		LOG,POST:
			var post := k==POST
			var length: float = size.z if post else size.x
			var beam = g.cylinder(n,Vector3.ZERO,.173 if post else .278,length,c)
			if post: beam.rotation.x = PI*.5
			else: beam.rotation.z = PI*.5
			for side in [1.,-1.]:
				var v := Vector3.BACK if post else Vector3.RIGHT
				var tip = g.cylinder(n,v*length*.501*side,.162 if post else .238,.037,"f5d297")
				tip.rotation = beam.rotation
				var band = g.cylinder(n,v*length*.364*side,.184 if post else .284,.14,"6f543c")
				band.rotation = beam.rotation
				if post: g.box(n,Vector3(0,.128,side*1.382),Vector3(.474,.121,.293),"5f6465",.032)
		STONE,DIRT,SNOW:
			for j in 11:
				var t := float(j)*2.28
				var v := Vector3(cos(t),-.543,sin(t))*size*(.23 if j<7 else .071)
				var factor := .39 if j<7 else .681
				var pigment := Color(c).lightened((j%4)*.031) if k!=SNOW else Color(c).lerp(Color("9bc9dc"),(j%5)*.072)
				g.ball(n,v,size*Vector3(factor,.697 if j<7 else .931,factor),pigment.to_html(false),10 if k==STONE else 16).rotation.z = .125*sin(t)
			if k!=SNOW:
				for j in 6:
					g.box(n,Vector3(sin(j)*.409,.188,cos(j)*.378),Vector3(.466,.338,.457),c,.102).rotation.y = j*.73
		SLED:
			g.box(n,Vector3(0,-.446,0),Vector3(1.27,.219,1.38),c,.085)
			for a in [-1.,1.]:
				g.box(n,Vector3(.46*a,-.693,0),Vector3(.141,.181,1.419),"686863",.073)
				g.box(n,Vector3(.56*a,-.175,0),Vector3(.127,.449,1.379),"f3c378",.036)
			var guest = Shop.actor(g.street(),n,5,"눈길 이웃",Vector3(0,-.384,-.16))
			guest.scale = Vector3.ONE*.684
			g.box(n,Vector3(0,-.034,.371),Vector3(.866,.474,.218),"d9e2c0",.075)
		ROOF,BOARD:
			g.box(n,Vector3.ZERO,size*.957,c,.044)
			for j in (12 if k==ROOF else 5):
				var p := Vector3((j-5.5)*.178,.072,0) if k==ROOF else Vector3(0,.112,(j-2)*.327)
				var ext := Vector3(.088,.098,size.z) if k==ROOF else Vector3(4.805,.072,.296)
				g.box(n,p,ext,c if k==ROOF else ["bc8557","cd9457"][j%2],.021)
			if k==BOARD:
				for side in [-1.,1.]:
					g.box(n,Vector3(side*1.794,.139,0),Vector3(.137,.037,1.632),"655b4a",.013)
		GLASS:
			for j in 9:
				var part = g.box(n,Vector3(.232*cos(j*2.26),.048*sin(j),.22*sin(j*1.399)),Vector3(.32,.066,.122),c,.015)
				part.rotation = Vector3(.349*cos(j),j*.92,.075)
				S.surface(g,part,"82a9a4" if j%2 else "cbe4dd",.38,.231)
		BOX,GENERATOR:
			S.surface(g,g.box(n,Vector3.ZERO,size*.912,c,.086),c,.389,.418)
			for y in [-1.,1.]:
				g.box(n,Vector3(0,size.y*.439*y,0),Vector3(size.x,.092,size.z),"405861",.041)
			for j in 4:
				g.box(n,Vector3(-.084,-.123+j*.066,size.z*.462),Vector3(size.x*.482,.037,.048),"495254",.016)
			g.ball(n,Vector3(size.x*.291,.163,size.z*.469),Vector3(.136,.136,.047),"8de797",12)
		TENT,BIN,TABLE:
			g.box(n,Vector3(0,size.y*.32,0),Vector3(size.x,.172,size.z),c,.054)
			for x in [-1.,1.]:
				for z in [-1.,1.]:
					g.box(n,Vector3(x*size.x*.406,-.07,z*size.z*.376),Vector3(.076,size.y*.854,.087),"71523e",.026)
				if k==BIN: g.box(n,Vector3(0,0,x*.33),Vector3(size.x,.675,.082),"dfa672",.034)
			if k==TENT:
				for j in 5:
					g.box(n,Vector3((j-2)*.351,.24,0),Vector3(.207,.066,.988),"fff0ce",.027)
	g.batch_props(n)

static func road(s,area: Node3D,at: Vector2,id: int) -> Dictionary:
	var g = s.game
	var n = g.group(area,Vector3(at.x,0,at.y))
	S.pad(s,n,Vector3.ZERO,18.82,7.586,"596771","d7b38a")
	for j in 8:
		g.box(n,Vector3((j-3.5)*2.268,.069,0),Vector3(1.235,.015,.091),"efddbe",.006)
	for side in [-1.,1.]:
		for j in 3:
			var p := Vector3(side*8.914,.159,(-2.876 if side>0 else 2.876)+side*j*.843)
			g.box(n,p,Vector3(.397,.159,.431),"b75b38",.022)
			for k in 3: g.cylinder(n,p+Vector3.UP*(.121+.176*k),.161-k*.044,.186,"ec8154" if k!=1 else "f3f3e3")
	var plaza = g.group(n)
	g.box(plaza,Vector3(-5.536,1.188,7.167),Vector3(.139,2.388,.14),"5e4e41",.034)
	S.plaque(s,plaza,Vector3(-5.536,2.041,7.212),TITLE[id],5.224,.823,"81402f")
	for side in [-1.,1.]:
		g.box(plaza,Vector3(-5.536+side*1.734,.628,7.163),Vector3(.139,1.236,.137),"795143",.026)
	g.box(plaza,Vector3(-5.536,.721,7.16),Vector3(4.22,.943,.182),"e8b06d",.051)
	for j in 6: g.box(plaza,Vector3(-7.238+.672*j,.721,7.268),Vector3(.328,.909,.038),"452e32",.013).rotation.z = -.261
	var medium = g.group(n)
	var fx = g.group(n)
	var anchors := []
	var icons := []
	if id in [0,7]:
		var width := 13.62 if id==0 else 4.29
		S.surface(g,g.box(medium,Vector3(0,0,0),Vector3(width,.082,7.14),"4e8c98",.037),"538d94",.26,.196)
		for j in 37:
			g.box(medium,Vector3(.445*width*cos(1.52*j),.039,3.318*sin(2.781*j)),Vector3(.293+.227*cos(j),.025,.071),"9ccbbe",.011)
		if id==7:
			var deck := S.fixed(n,Vector3.ZERO,preload("res://jobs/footing.gd").DECK)
			for side in [-1.,1.]:
				# Solid deck, two metre approach and striped expansion joints.
				# Walkers climb the exact profile used by each tyre contact.
				var turn := Vector3(0,0,-side*atan(.482/2.))
				S.part(g,deck,Vector3(4.466*side,.243,0),Vector3(4.566,.478,5.555),"93876c",.028)
				S.part(g,deck,Vector3(7.731*side,.175,0),Vector3(2.096,.14,5.555),"a49779",.015,turn)
				for mark in 8:
					var u := float(mark)/7.
					g.box(n,Vector3((6.925+1.645*u)*side,.465-u*.396,0),Vector3(.079,.052,5.17),"645e51",.017).rotation = turn
				for p in 11:
					g.box(n,Vector3((2.39+p*.418)*side,.486,0),Vector3(.021,.014,5.26),"74685d",.004)
				for j in [-1.,1.]:
					g.box(n,Vector3(4.634*side,.672,2.781*j),Vector3(4.72,.383,.179),"b36942",.052)
					for k in 4:
						var at1 := Vector3((2.421+k*1.47)*side,.589,2.851*j)
						g.box(n,at1,Vector3(.234,.847,.231),"6e4e38",.021)
						g.box(n,at1+Vector3.UP*.414,Vector3(.246,.082,.249),"f4cb83",.023)
						g.ball(n,at1+Vector3.UP*.139+Vector3.BACK*j*.106,Vector3(.067,.071,.055),"c2b7a3",9)
					for z in 3:
						g.box(n,Vector3((2.655+z*1.58)*side,.497,2.28*j),Vector3(.82,.016,.114),"efe1b5",.003)
		else:
			for j in [-1.,1.]:
				for b in 6: g.box(n,Vector3(3.*j+(b-2.5)*.083,.088,2.04*j),Vector3(.042,.037,.786),"283737",.008)
	elif id in [1,2]:
		for j in 35:
			var v := Vector3(6.48*sin(1.711*j),.038,2.918*cos(j*2.463))
			g.ball(medium,v,Vector3(2.93,.19,1.967),"dfedf0" if id==2 else "967053",14)
	elif id==5:
		for j in 2:
			var x := (-1 if j==0 else 1)*6.49
			g.box(n,Vector3(x,2.322,-6.718),Vector3(.239,4.718,.231),"766449",.06)
			g.box(n,Vector3(x,4.7,-6.448),Vector3(.593,.238,.819),"5b6566",.052)
			S.light(medium,Vector3(x,4.527,-6.301),7.71,"ffd3a1",1.667)
			g.box(medium,Vector3(x,4.543,-6.166),Vector3(.46,.074,.267),"fff6a2",.034)
		for j in 17:
			g.box(n,Vector3((j-8)*.738,.156,-6.549),Vector3(.677,.277,.541),"675d51",.038)
			g.ball(medium,Vector3((j-8)*.738,.33,-6.55),Vector3(.144,.174,.144),"ffbf61",10)
		medium.hide()
	if id==2:
		var hot := Vector3(6.64,.086,6.26)
		g.cylinder(n,hot,.58,.814,"9c4b32")
		for j in 7:
			g.ball(n,hot+Vector3(.272*cos(j),.546,.221*sin(j)),Vector3(.282,.521+.26*sin(j),.287),"ffac4a" if j%2 else "ffdf79",12)
		S.light(n,hot+Vector3.UP*.8,4.42,"ffa454",1.094)
	if TARGETS.has(id):
		for j in OBJECTS[id].size():
			if id==2 and j!=4: continue
			var goal: Vector2 = TARGETS[id][j]
			var pigment: String = HUES[OBJECTS[id][j][0]]
			var extent := Vector2(4.714,1.676) if id==7 else Vector2(2.511,2.661)
			var h := .178 if id==7 else .066
			var at0 := Vector3(goal.x,h,goal.y)
			S.pad(s,fx,at0,extent.x,extent.y,"726f5b",pigment)
			for u in [-1.,1.]:
				g.box(fx,at0+Vector3(extent.x*.448*u,.116,0),Vector3(.069,.065,extent.y*.916),pigment,.018)
	# Local weather is deliberately confined to the damaged road. Restoring
	# power or starting a shift elsewhere never changes the calendar seed.
	var weather = CPUParticles3D.new()
	n.add_child(weather)
	weather.position = Vector3.UP*6.45
	weather.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	weather.emission_box_extents = Vector3(10.,1.6,8.01)
	weather.lifetime = 1.62
	weather.amount = 280 if id in [0,2,3] else 59
	weather.direction = Vector3(.28,-1.,.14)
	weather.gravity = Vector3(2.,-4.,0.) if id!=6 else Vector3(9.3,-6.48,2.)
	weather.initial_velocity_min = 2.76
	weather.initial_velocity_max = 6.
	weather.spread = 21.
	var snow := id==2
	var drop := BoxMesh.new()
	drop.size = Vector3(.066,.067,.064) if snow else Vector3(.018,.246,.018)
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color("eaf6ff" if snow else "b3deed" if id in [0,3] else "dec393")
	drop.material = tint
	weather.mesh = drop
	weather.emitting = id in [0,2,3,6]
	weather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in [n,medium,fx,plaza]: g.batch_props(m)
	g.detail_ranges(n)
	return {"root":n,"weather":weather,"water":medium,"sites":fx,"finished":{},"prev":-1,"at":at}

static func repaired(g,root: Node3D,id: int,i: int,p: Vector3,t:=0.) -> Node3D:
	var model: int = OBJECTS[id][i][0]
	var n = g.group(root,p)
	n.rotation.y = t
	if model in [POST,ROOF]:
		if model==POST:
			n.position.y = 1.977
			n.rotation.x = PI*.5
		else:
			n.position.y = 3.233
			n.rotation.z = .141*(-1 if p.x>0 else 1)
			for j in [-1.,1.]: g.box(n,Vector3(.837*j,-1.615,0),Vector3(.146,3.188,.141),"966543",.024)
	if model==BOARD:
		n.position.y = .326
		S.shape(S.fixed(n,Vector3.ZERO,preload("res://jobs/footing.gd").DECK),Vector3(0,.04,0),Vector3(4.677,.24,1.773))
	if id==6:
		for side in [-1.,1.]:
			S.beam(g,n,Vector3(.277*side,.283,0),Vector3(1.33*side,-p.y,0),.06,"996e3b")
			g.ball(n,Vector3(1.338*side,-p.y+.085,0),Vector3(.21,.164,.19),"d0a05f",10)
	shape(g,n,model,i)
	g.detail_ranges(n)
	return n
