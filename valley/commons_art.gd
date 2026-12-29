extends "res://valley/kit_builder.gd"
## Shared geometry for the walkable streets and the two photograph views.
## Static shells, interior fittings, the cut-away roof and the people have
## separate roots so that a paint change never replaces a collision floor.
const C = preload("res://valley/commons_plan.gd")
const Resident = preload("res://village/resident.gd")
const Shop = preload("res://valley/storefront.gd")
const DUST := "968672"
const BARK := "655545"
const TRIM := "edddbd"
const SOOT := "494845"
const GREEN := "668655"
const VERY := "e9b35a"
const ROSE := "d06153"
const BLUE := "496583"
const LAKE := "51a29c"
const SILVER := "9dabad"
const BREAD := "d89d4c"
const MASON := "a5654b"
# Keep the forecourt open even before the shops can be restored. Residents,
# loaned goods and stalls are on the street side (+Z), from z = 11.0 out.
# Use the same fence line for the permanent hull and the streamed panels.
const SITE_FENCE_Z := 8.84
const COBBLE := "b3a892"
const REDS := ["d66f54","db9d49","5b9697","597282","dfad80","794447"]
const GRAYS := ["9f9484","92826f","a49379","857966"]
const PIER := Vector3(5.981,2.071,-1.344)
const EAVES := "3a4c50"
var field
var plan: Dictionary
var mask: int
var done := false
var worn := true

func connect_to(game,parent: Node3D):
	g = game
	field = g.street()
	root = parent
	node = parent

func hull(parent: Node3D,n: int) -> Dictionary:
	var floor0 := S.fixed(parent)
	floor0.name = "Quarter_"+str(n)
	var rail := S.fixed(parent)
	for j in 2:
		var corner: Vector3 = C.DOORS[j]
		for side in [-1.,1.]:
			S.shape(floor0,corner+Vector3(side*5.982,2.041,-1.361),Vector3(.292,4.112,8.227))
			S.shape(floor0,corner+Vector3(side*4.179,1.976,2.617),Vector3(3.818,4.011,.239))
			S.shape(floor0,corner+Vector3(side*5.659,.498,3.388),Vector3(.595,.961,.988))
		S.shape(floor0,corner+Vector3(.0,2.043,-5.367),Vector3(12.092,4.116,.281))
		S.shape(floor0,corner+Vector3(.0,3.697,2.639),Vector3(4.737,.647,.264))
		S.shape(floor0,corner+Vector3(.0,4.116,-1.47),Vector3(12.414,.192,8.976))
		S.shape(floor0,corner+Vector3(.0,.041,-1.321),Vector3(11.946,.079,7.961))
		# Even a ruined shop has a counter and a footprint to protect
		# against players or vehicles getting trapped when it reopens.
		S.shape(floor0,corner+Vector3(1.37,.578,-1.616),Vector3(4.111,1.13,1.269))
		S.shape(floor0,corner+Vector3(4.914,1.429,-4.351),Vector3(1.771,2.817,1.132))
		S.shape(floor0,corner+Vector3(-4.947,.683,-1.307),Vector3(1.506,1.238,2.652))
	for side in [-1.,1.]:
		S.shape(floor0,Vector3(17.41*side,.492,.0),Vector3(.212,.984,29.287))
		for z in [-13.413,3.956,13.116]: S.shape(floor0,Vector3(15.839*side,1.756,z),Vector3(.473,3.512,.477))
	S.shape(floor0,Vector3(0.,.492,-14.53),Vector3(34.91,.984,.226))
	S.shape(rail,Vector3(.0,1.186,SITE_FENCE_Z),Vector3(35.016,2.404,.287))
	S.shape(rail,Vector3(.0,1.132,-14.53),Vector3(35.016,2.35,.237))
	for side in [-1.,1.]: S.shape(rail,Vector3(17.41*side,1.132,.0),Vector3(.226,2.35,29.683))
	return {"ground":floor0,"lock":rail}

func street(game,parent: Node3D,n: int,unlocked: bool) -> Node3D:
	connect_to(game,parent)
	ink = C.TONES[n*2]
	var region: String = ["c7ac84","bc9779","a29890"][n]
	box(Vector3(0,.007,-.034),Vector3(34.611,.029,29.461),region,.013)
	for j in 27:
		var z := 13.499-j*1.057
		for i in 6:
			var x := (i-2.5)*1.036
			box(Vector3(x,.028,z),Vector3(1.012,.032,1.033),GRAYS[(i+j)%4] if not unlocked else "d4b992" if (j+i)%4==0 else "dfc6a2",.016)
	for side in [-1.,1.]:
		for z in [-13.413,3.956,13.116]:
			lamp_post(Vector3(side*15.839,.0,z),unlocked)
		for j in 30:
			var pos := Vector3(side*17.41,.493,14.12-j*.975)
			box(pos,Vector3(.155,.95,.813),WOOD if unlocked else BARK,.042)
			if not unlocked: box(pos+Vector3.UP*1.135,Vector3(.145,1.414,.827),BARK,.018)
		for h0 in [.246,.769]:
			box(Vector3(side*17.362,h0,.0),Vector3(.154,.143,29.126),NUT)
		for j in 6:
			var pos := Vector3(side*(4.571+j*2.073),.025,5.187)
			box(pos,Vector3(2.033,.027,10.196),"cfb28f" if j%2 else "d5b893",.009)
		for j in 7:
			var point0 := Vector3(side*(4.498+j*1.798),.183,10.51)
			if unlocked:
				box(point0,Vector3(1.632,.269,.567),NUT)
				plant(point0+Vector3.UP*.144,ink,j%3)
			else:
				ball(point0,Vector3(.577,.376,.534),DUST,8)
	for j in 36:
		var pos := Vector3((j-17.5)*.966,.498,-14.53)
		box(pos,Vector3(.882,.965,.149),WOOD if unlocked else BARK)
		if not unlocked: box(pos+Vector3.UP*1.124,Vector3(.882,1.417,.163),DUST)
	var gate := S.plaque(field,parent,Vector3(0.,4.554,14.283),C.DISTRICTS[n] if unlocked else C.DISTRICTS[n]+" · 복구 대기",6.45,1.113,ink if unlocked else BARK)
	for side in [-1.,1.]:
		var p := Vector3(15.847*side,4.031,13.152)
		plank(p,Vector3(0.,4.596,14.29),.054,SLATE)
		for t in 8:
			var v := p.lerp(Vector3(0.,4.596,14.29),.042+t*.093)
			box(v-Vector3.UP*.169,Vector3(.341,.429,.055),TRIM if t%2 else ink,.033,Vector3(0.,.0,.132*side))
	if not unlocked:
		for j in 17:
			var v := Vector3((j-8)*2.062,1.168,SITE_FENCE_Z)
			metal(v,Vector3(2.017,2.316,.153),SOOT,.039)
			for z in range(-3,4): metal(v+Vector3(z*.252,.0,.092),Vector3(.077,2.321,.054),BARK)
		for side in [-1.,1.]: box(Vector3(side*1.026,1.158,SITE_FENCE_Z+.177),Vector3(5.13,.323,.087),VERY,.014,Vector3(0.,.0,side*.456))
		S.plaque(field,parent,Vector3(0.,1.671,SITE_FENCE_Z+.252),"마을 별 %d개"%[n*4],4.88,.638,BARK)
	g.batch_props(node)
	g.detail_ranges(node)
	return gate

func plant(c: Vector3,paint: String,v: int):
	for j in 5:
		var a := j*TAU/5.+v
		var m := c+Vector3(cos(a)*.385,.133+absf(sin(a*3.))*.145,sin(a)*.133)
		ball(m,Vector3(.373,.279,.258),GREEN if j%2 else VINE,8)
		if (j+v)%3==0: ball(m+Vector3.UP*.131,Vector3(.129,.147,.111),paint,8)

func lamp_post(at: Vector3,hot: bool):
	cylinder(at+Vector3.UP*.232,.236,.461,SLATE)
	cylinder(at+Vector3.UP*1.975,.095,3.73,SLATE)
	for y in [.65,3.436,3.799]:
		cylinder(at+Vector3.UP*y,.158,.139,BRASS)
	box(at+Vector3.UP*3.882,Vector3(.57,.135,.57),DARK)
	box(at+Vector3.UP*4.231,Vector3(.454,.648,.454),LAMP if hot else STEEL,.092)
	cylinder(at+Vector3.UP*4.606,.417,.115,EAVES)
	cylinder(at+Vector3.UP*4.735,.196,.143,BRASS)
	if hot: S.light(node,at+Vector3.UP*4.311,7.6,"ffd392",1.52)

func create(game,parent: Node3D,shop_id: int,data: Array,people:=true) -> Dictionary:
	connect_to(game,parent)
	id = shop_id
	mask = data[C.FLAGS]
	ink = C.TONES[data[C.COLOR0]]
	done = mask==C.COMPLETE
	worn = not done and not mask&1
	plan = {"roof":g.group(root),"sign":null,"owner":null,"customer":null,"bag":null,"cash":null,"special":null}
	facade(data)
	ceiling()
	if done:
		wares(data)
		if people: locals(data)
	else:
		repairs()
	g.batch_props(root)
	g.batch_props(plan.roof)
	g.detail_ranges(root)
	return plan

func facade(data: Array):
	var fade: String = [SALT,"eed4a2","e1eee0","fbdfc9","ece9db","efe7ba"][id]
	var light0 := fade if mask&8 else "a2937f"
	var trim := ink if mask&2 else BARK
	var glazing := COLD if mask&16 else "697979"
	for k0 in 21:
		var x := (k0-10)*.567
		box(Vector3(x,.046,-1.36),Vector3(.558,.091,7.836),WOOD if done and k0%3 else "bf916a" if done else GRAYS[k0%4],.017)
	box(Vector3(0,2.021,-5.367),Vector3(12.094,4.123,.266),light0)
	for side in [-1.,1.]:
		var x = 5.981*side
		var frame0 := Vector3(x,2.041,-1.361)
		if id==2:
			pane(frame0,Vector3(.217,4.087,8.127),glazing)
			for j in 8: metal(frame0+Vector3(0.,0.,(j-3.5)*1.026),Vector3(.268,4.124,.09),trim)
		else:
			box(frame0,Vector3(.21,4.087,8.139),light0)
		for j in 5:
			var pos := Vector3(x,1.955,-5.336+j*1.969)
			box(pos,Vector3(.31,4.322,.244),trim)
		for y in [.317,2.867,3.684]: box(Vector3(x,y,-1.311),Vector3(.28,.106,8.114),trim)
		var c := Vector3(side*4.206,1.978,2.617)
		box(c,Vector3(3.822,4.038,.193),light0)
		box(c+Vector3(0.,.078,.145),Vector3(3.276,2.316,.177),trim,.066)
		box(c+Vector3(0.,.073,.227),Vector3(3.073,2.119,.11),glazing)
		for t in 5:
			box(c+Vector3((t-2)*.61,.066,.295),Vector3(.062,2.109,.057),trim)
		box(c+Vector3(.0,.439,.302),Vector3(3.211,.081,.074),trim)
		if not mask&16:
			for i in range(2+(id+1)%3):
				var plank0 := c+Vector3(0.,(i-1.5)*.517,.394+.043*i)
				box(plank0,Vector3(3.439,.216,.071),GRAYS[(id+i)%4],.018,Vector3(.0,.0,.227*side if i%2==0 else -.348*side))
		for j in 6: box(c+Vector3(.0,-1.866+j*.125,.162),Vector3(3.778,.105,.143),trim)
		box(c+Vector3(.0,-1.221,.338),Vector3(3.569,.176,.551),COPPER if done else DUST,.033)
		var door := Vector3(side*2.324,1.704,2.721)
		box(door,Vector3(.195,3.414,.299),trim)
		metal(door+Vector3.UP*1.336+Vector3.BACK*.223,Vector3(.316,.392,.332),BRASS if done else SOOT,.051)
		box(door+Vector3.UP*1.058+Vector3.BACK*.21,Vector3(.263,.247,.288),LAMP if done else STEEL,.068)
		var tub := Vector3(side*5.659,.561,3.388)
		cylinder(tub,.473,.792,NUT)
		for y0 in [-.267,.267]: cylinder(tub+Vector3.UP*y0,.485,.071,SLATE)
		if done: plant(tub+Vector3.UP*.443,ROSE if id%2==0 else VERY,id)
		else: plank(tub,tub+Vector3(side*.469,1.16,.0),.195,WOOD)
		if worn:
			for n in 9:
				var grime := c+Vector3(cos(n*3.056)*1.41,(n%4)*.212-1.777,.281)
				ball(grime,Vector3(.221,.255,.095),BARK,9)
		if done:
			metal(c+Vector3(0.,1.262,.216),Vector3(3.631,.162,.377),BRASS,.067)
			for j in 7:
				var v := c+Vector3((j-3)*.461,1.367,.357)
				box(v,Vector3(.451,.29,.209),[SALT,ink][j%2],.074)
	var previous := node
	node = plan.roof
	box(Vector3(0,3.677,2.619),Vector3(4.732,.663,.266),trim)
	plan.sign = S.plaque(field,node,Vector3(0.,3.751,4.757) if done else Vector3(0.,3.682,2.91),C.STORES[id] if done else C.ABANDONED[id],4.776,.735,ink if done else BARK)
	node = previous
	if done and data[C.LICENSE]:
		S.plaque(field,node,Vector3(-4.067,1.177,3.241),C.BRANDS[id],2.844,.408,ink)
	var bench := Vector3(1.371,.645,-1.616)
	box(bench,Vector3(4.116,1.087,1.237),trim)
	box(bench+Vector3.UP*.558,Vector3(4.238,.145,1.32),WOOD if done else DUST,.069)
	for j in 13: box(bench+Vector3((j-6)*.304,.0,.612),Vector3(.254,.915,.058),NUT if not done else ink)
	box(Vector3(4.914,1.492,-4.351),Vector3(1.771,2.842,1.113),NUT)
	for y0 in [.481,1.139,1.796,2.45]:
		box(Vector3(4.914,y0,-3.857),Vector3(1.64,.519,.183),SLATE if not done else DARK)
		box(Vector3(4.914,y0-.273,-3.69),Vector3(1.784,.081,.394),WOOD)
		if done:
			for i in 5: box(Vector3(4.914+(i-2)*.302,y0-.036,-3.677),Vector3(.243,.396,.303),[LAKE,BRASS,TRIM,MASON,BLUE][i])
	box(Vector3(-4.947,.683,-1.307),Vector3(1.465,1.158,2.556),SLATE if not done else trim)
	box(Vector3(-4.947,1.271,-1.307),Vector3(1.539,.157,2.707),WOOD)
	if mask&4: S.light(node,Vector3(.0,3.061,-1.872),8.731,"ffdda7",2.47)

func ceiling():
	var save := node
	node = plan.roof
	var tidy := done or mask&8
	var tone: String = [TEA,MASON,SKY,"a7463c",SLATE,VINE][id] if tidy else DUST
	var over := 2.91 if id in [0,1,5] else 1.814
	var steep := atan2(over,6.566)
	var length := Vector2(6.566,over).length()
	if id in [0,1,2,5]:
		for side in [-1.,1.]:
			var p := Vector3(3.281*side,4.169+over*.5,-1.342)
			var rot := Vector3(.0,.0,-steep*side)
			if id==2 and tidy: pane(p,Vector3(length+.08,.195,9.76),COLD).rotation = rot
			else: box(p,Vector3(length+.08,.276,9.76),tone,.037,rot)
			for z in 12:
				var rib := p+Vector3(.0,.158,(z-5.5)*.881)
				box(rib,Vector3(length+.074,.161,.133),EAVES if tidy else BARK,.035,rot)
			for m in 10:
				var t := (m+.5)*.1
				var v := Vector3(side*6.566*t,4.178+over*(1.-t),-1.321)
				if id!=2: box(v+Vector3.UP*.115,Vector3(length*.114,.143,9.698),tone,.029,rot)
				for j in [-1.,1.]:
					var height := over*(1.-t)
					box(Vector3(v.x,4.051+height*.5,-1.342+j*4.207),Vector3(.676,height+.19,.227),TRIM if tidy else BARK)
			metal(p+Vector3(side*3.278,-over*.5-.123,0.),Vector3(.214,.21,9.842),SLATE,.061)
		cylinder(Vector3(0.,4.348+over,-1.36),.231,9.925,EAVES,2)
		var p := Vector3(.0,5.184,3.097)
		cylinder(p,.775,.201,NUT,2)
		cylinder(p+Vector3.BACK*.138,.688,.079,COLD if tidy else STEEL,2)
		for j in 4: box(p+Vector3.BACK*.181,Vector3(1.343,.063,.048),EAVES,.021,Vector3(.0,.0,j*PI*.25))
	else:
		box(Vector3(.0,4.307,-1.33),Vector3(12.836,.507,8.966),tone,.072)
		if id==4:
			cylinder(Vector3(.0,4.613,-1.27),3.341,.391,STEEL)
			ball(Vector3(.0,4.642,-1.27),Vector3(6.346,5.04,6.346),tone,28)
			for j in 11:
				var theta := .144*j
				var r := maxf(.19,cos(theta)*3.164)
				cylinder(Vector3(0.,4.641+sin(theta)*2.57,-1.27),r,.056,BRASS)
			var aim := Vector3(0.,.628,.779)
			var p := Vector3(.0,6.117,.009)
			for j in 4:
				var tube = cylinder(p+aim*j*.79,.59-j*.053,1.037,[BRASS,DARK,STEEL,BRASS][j],2)
				tube.rotation.x = -.679
			cylinder(p+aim*2.918,.363,.086,SKY,2).rotation.x = -.679
		else:
			for side in [-1.,1.]:
				var x = 6.136*side
				box(Vector3(x,4.754,-1.34),Vector3(.256,.61,8.992),MASON)
				for z in 11: box(Vector3(x,5.073,-5.438+z*.809),Vector3(.435,.093,.768),ink if tidy else BARK)
			for i in 3:
				var pos := Vector3((i-1)*3.71,4.96,-1.59)
				box(pos,Vector3(3.301,.88,5.576),EAVES)
				for j in 6: box(pos+Vector3(0.,.475,(j-2.5)*.87),Vector3(3.174,.086,.79),gloss(tidy))
	if not tidy:
		for j in 7:
			var rot := Vector3(.117*(j%3),j*.226,.046*(j-4))
			box(Vector3((j-3)*.629,4.899 if id in [3,4] else 6.765,-.43+j*.496),Vector3(1.988,.171,.497),BARK,.038,rot)
	elif id==1 or id==5:
		var x := 4.286
		box(Vector3(x,6.091,-3.747),Vector3(1.012,3.176,1.113),MASON)
		for j in 7: box(Vector3(x,6.09+.261*j,-3.747),Vector3(1.035,.054,1.142),TRIM)
		metal(Vector3(x,7.778,-3.747),Vector3(1.221,.259,1.237),EAVES)
	if done:
		for j in 25:
			var x := (j-12)*.447
			var c := TRIM if j%2 else ink
			box(Vector3(x,3.897,3.697),Vector3(.448,.112,1.928),c,.032,Vector3(.218,0.,.0))
			box(Vector3(x,3.519,4.59),Vector3(.448,.367,.126),c,.062)
	node = save

func gloss(tidy) -> String:
	return SKY if tidy else DUST

func repairs():
	for j in 3:
		var pos: Vector3 = C.WORK[j]
		if mask&(1<<j):
			box(pos+Vector3.UP*.118,Vector3(.79,.035,.197),GREEN)
			continue
		match j:
			0:
				for i in 9:
					var rot := Vector3(.0,.1*i,.036*i)
					var v := pos+Vector3(cos(i*35.94)*.661,.207+i*.031,-sin(i*.893)*.511)
					box(v,Vector3(.877,.186,.498),GRAYS[i%4],.039,rot)
			1:
				for i in 3:
					box(pos+Vector3((i-1)*.322,.662,.0),Vector3(.173,1.624,.216),NUT,.022,Vector3(.235,.0,(i-1)*.662))
				metal(pos+Vector3.UP*.891,Vector3(1.543,.277,.219),BRASS)
			2:
				var q := pos+Vector3.UP*.691
				metal(q,Vector3(.984,1.214,.549),STEEL)
				box(q+Vector3.BACK*.241,Vector3(.821,.989,.152),EAVES)
				for axis in [-1.,1.]:
					box(q+Vector3(axis*.179,.0,.335),Vector3(.221,.658,.109),VERY if axis<0 else ROSE)
				cylinder(q+Vector3.UP*.691,.144,.244,ROSE)
		box(pos+Vector3.UP*.135,Vector3(1.188,.029,.087),GOLD)
		box(pos+Vector3.UP*.135,Vector3(.089,.033,1.057),GOLD)
	var pad := C.INLET
	S.pad(field,node,pad,4.913,3.434,SLATE,ink)
	for j in 3:
		var v := pad+Vector3((j-1)*.79,.09,.0)
		box(v,Vector3(.714,.067,.747),GREEN if mask&(8<<j) else VERY)
		box(v+Vector3.UP*.045,Vector3(.069,.022,.473),TRIM)
		box(v+Vector3.UP*.043,Vector3(.451,.032,.062),TRIM)
	if mask&32:
		for j in 3: box(Vector3(.347+j*.947,1.562,-1.651),Vector3(.893,.531,.77),NUT)
	else:
		for j in 4: box(Vector3(.782+j*.52,1.33,-1.654),Vector3(.472,.11,.727),GRAYS[j%4])

func clockwork():
	var p := Vector3(-.039,2.549,-5.099)
	box(p,Vector3(5.953,1.86,.159),NUT)
	box(p+Vector3.BACK*.118,Vector3(5.681,1.696,.121),EAVES)
	S.plaque(field,node,p+Vector3(0,.229,.296),C.ROLES[id]+" "+C.PEOPLE[id],3.97,.571,ink)
	for j in 5: box(p+Vector3((j-2)*.669,-.423,.196),Vector3(.522,.061,.066),SALT)
	for j in 3:
		var light0 := Vector3((j-1)*3.729,3.312,-1.548)
		cylinder(light0+Vector3.UP*.47,.021,.791,STEEL)
		cylinder(light0+Vector3.UP*.09,.182,.166,BRASS)
		cylinder(light0,.439,.208,ink)
		ball(light0-Vector3.UP*.109,Vector3(.41,.313,.427),LAMP)
	var r := Vector3(2.858,1.466,-1.511)
	metal(r,Vector3(.667,.29,.51),SLATE)
	box(r+Vector3(.0,.246,-.182),Vector3(.593,.383,.12),DARK,.033,Vector3(-.297,0.,0.))
	box(r+Vector3(.0,.259,-.121),Vector3(.528,.277,.023),COLD,.015,Vector3(-.297,0.,0.))
	for j in 6: box(r+Vector3((j%3-1)*.108,.156,int(j/3)*.098),Vector3(.089,.037,.082),VERY if j==5 else SALT)

func wares(data: Array):
	clockwork()
	var c := Vector3(.567,1.324,-1.498)
	var bench := Vector3(-4.932,1.385,-1.277)
	match id:
		0:
			for j in 3:
				var p := bench+Vector3(0.,.727*j,0.)
				box(p,Vector3(1.52,.085,2.611),NUT)
				for i in 12:
					var size := .359+.038*((j+2*i)%7)
					box(p+Vector3(.234,.05+size*.5,(i-5.5)*.207),Vector3(.437,size,.157),REDS[(i+j)%6],.012)
			for j in 5:
				box(c+Vector3(.0,.097+j*.144,.0),Vector3(.764,.142,.546),REDS[j],.022,Vector3(.0,j*.207,.0))
		1:
			metal(bench+Vector3.UP*.725,Vector3(1.462,1.423,2.44),STEEL,.098)
			for m in 2:
				var p := bench+Vector3(.729,.405+m*.662,.0)
				box(p,Vector3(.12,.491,2.221),DARK)
				box(p+Vector3.RIGHT*.066,Vector3(.038,.393,2.072),COPPER)
				metal(p+Vector3(.133,.077,.0),Vector3(.114,.098,1.655),DARK)
			for j in 4:
				var v := c+Vector3((j-1.5)*.462,.166,.0)
				ball(v,Vector3(.437,.424,.773),BREAD)
				for i in 3: box(v+Vector3(.0,.198,(i-1)*.135),Vector3(.245,.039,.067),CREAM,.017,Vector3(.0,.37,.0))
		2:
			for j in 8:
				var at := c+Vector3((j%4-1.5)*.413,.0,(int(j/4)-.5)*.521)
				var tone: String = [LAKE,BLUE,SKY,TRIM][j%4]
				ball(at+Vector3.UP*.224,Vector3(.326,.467,.352),tone)
				cylinder(at+Vector3.UP*.456,.087,.196,tone)
				cylinder(at+Vector3.UP*.549,.099,.057,BRASS)
			for i in 5: pane(bench+Vector3(0.,.887,(i-2)*.387),Vector3(1.287,1.757,.077),[COLD,TEA][i%2])
		3:
			for i in 6: cylinder(bench+Vector3(.0,.273,(i-2.5)*.416),.182,1.263,REDS[i],0)
			sewing(c)
		4:
			metal(c+Vector3.UP*.331,Vector3(.962,.692,.577),DARK,.089)
			cylinder(c+Vector3(0.,.329,.448),.282,.416,SLATE,2)
			cylinder(c+Vector3(0.,.329,.662),.253,.043,BRASS,2)
			cylinder(c+Vector3(0.,.329,.687),.216,.04,BLUE,2)
			box(c+Vector3(.251,.735,.0),Vector3(.354,.137,.356),STEEL)
			for j in 3:
				box(bench+Vector3(.0,.577,(j-1)*.784),Vector3(.267,1.029,.714),NUT)
				box(bench+Vector3(.15,.577,(j-1)*.784),Vector3(.078,.837,.577),REDS[j*2])
		5:
			for i in 4:
				var pos := c+Vector3((i-1.5)*.497,0.,.0)
				cylinder(pos+Vector3.UP*.053,.211,.051,TRIM)
				cylinder(pos+Vector3.UP*.192,.156,.236,ink)
				cylinder(pos+Vector3.UP*.313,.153,.024,BARK)
			for j in 4:
				var p := bench+Vector3(.0,.289,(j-1.5)*.568)
				ball(p,Vector3(.52,.574,.519),TRIM)
				cylinder(p+Vector3.UP*.276,.156,.079,BRASS)
				cylinder(p+Vector3(.296,.063,.0),.067,.311,TRIM).rotation.z = -.917
	if data[C.FAVOUR]:
		var spot := Vector3(-3.951,2.131,3.147)
		var badge: String = BRASS if int(data[C.ANSWERS])&4 else TRIM
		cylinder(spot,.459,.098,badge,2)
		cylinder(spot+Vector3.BACK*.052,.368,.072,ink,2)
		for j in 3: box(spot+Vector3.BACK*.112,Vector3(.544,.073,.022),LAMP,.021,Vector3(0.,0.,j*PI/3.))

func sewing(c: Vector3):
	box(c+Vector3.UP*.094,Vector3(1.129,.143,.586),NUT)
	metal(c+Vector3(-.431,.473,.0),Vector3(.247,.71,.329),SLATE,.069)
	metal(c+Vector3(.0,.787,.0),Vector3(1.123,.261,.348),SLATE,.076)
	metal(c+Vector3(.431,.571,.0),Vector3(.229,.241,.329),BRASS)
	cylinder(c+Vector3(.417,.306,.0),.019,.316,SILVER)
	cylinder(c+Vector3(-.643,.622,.0),.31,.188,SLATE,0)

func locals(data: Array):
	var actor := Resident.new()
	node.add_child(actor)
	actor.create(field,-1,[C.PEOPLE[id],C.ROLES[id],Vector2.ZERO,C.HUES[id],C.TYPES[id]])
	actor.position = Vector3(1.416,.113,-3.072)
	actor.scale = Vector3.ONE*.957
	plan.owner = actor
	var tool = g.group(actor.hands[0],Vector3(.035,-.17,.143))
	if id in [0,2,3,4]:
		g.box(tool,Vector3.ZERO,Vector3(.287,.357,.129),ink,.037)
		g.box(tool,Vector3(.0,.034,.071),Vector3(.227,.157,.028),TRIM,.007)
	else: g.cylinder(tool,Vector3.ZERO,.118,.227,BRASS)
	plan.special = tool
	if data[C.LICENSE]:
		var visitor = Shop.actor(field,node,id+3,"손님",Vector3(.0,.0,10.381))
		plan.customer = visitor
		var bag = g.group(visitor.hands[1],Vector3(.0,-.237,.096))
		g.box(bag,Vector3(0.,-.089,.0),Vector3(.453,.427,.227),ink,.036)
		for side in [-1.,1.]: g.box(bag,Vector3(.117*side,.198,.0),Vector3(.043,.172,.05),BRASS,.019)
		g.box(bag,Vector3(0.,.285,.0),Vector3(.267,.059,.047),NUT)
		plan.bag = bag
		visitor.hide()
		bag.hide()

func supplies(game,parent: Node3D,model: int,paint: int):
	connect_to(game,parent)
	var data: Array = C.CRATES[model]
	var dim: Vector3 = data[1]
	var color: String = C.TONES[paint%8]
	if model==0:
		for j in 6:
			var row0 := j/3
			var pos := Vector3(.0,(row0-.5)*.341,(j%3-1)*.252)
			box(pos,Vector3(dim.x,.331,.248),NUT if j%2 else WOOD)
			for side in [-1.,1.]: box(pos+Vector3.RIGHT*side*(dim.x*.5),Vector3(.027,.283,.204),CREAM)
	elif model==1:
		for m in 8:
			metal(Vector3(0.,(m-3.5)*.094,0.),Vector3(dim.x,.082,dim.z),STEEL if m%2 else SLATE)
		for j in 7:
			metal(Vector3(.0,.379,(j-3)*.172),Vector3(dim.x,.056,.044),COLD)
	else:
		for n in 5:
			var v := Vector3(.0,(n-2)*dim.y*.197,.0)
			box(v,Vector3(dim.x-.094,dim.y*.19,dim.z-.073),color if model>2 else NUT)
		for side in [-1.,1.]:
			for j in [-1.,1.]:
				box(Vector3((dim.x*.5-.057)*side,.0,(dim.z*.5-.049)*j),Vector3(.115,dim.y,.102),BRASS)
		box(Vector3(.0,dim.y*.5-.074,.0),Vector3(dim.x-.047,.145,dim.z-.081),CREAM)
	for side in [-1.,1.]:
		var x = dim.x*.351*side
		metal(Vector3(x,.0,.0),Vector3(.081,dim.y+.031,dim.z+.023),SLATE)
		metal(Vector3(x,.0,dim.z*.5+.021),Vector3(.146,.177,.071),BRASS)
		var label := Vector3(.0,.0,side*(dim.z*.5+.021))
		box(label,Vector3(.476,.269,.076),TRIM,.029)
		for j in mini(3,model+1):
			box(label+Vector3((j-1)*.103,.0,side*.04),Vector3(.059,.165,.021),color,.007)
	g.batch_props(parent)
	g.detail_ranges(parent)
