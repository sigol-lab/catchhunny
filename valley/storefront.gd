extends RefCounted
const S = preload("res://valley/shape.gd")
const Folk = preload("res://village/resident.gd")
const House = preload("res://valley/caravan.gd")
const TITLES := ["작은 카페","중고 가구점","자동차 정비소","손 세차장"]
const DEFAULT := ["볕 드는 오후","앵두의 가구점","농로 모터스","물빛 세차"]
const STAFF := ["바닐라","미소","오일","자두"]
const COATS := ["c36f51","4a815f","566b87","3d91a0","a2799f","b58643"]
const PIECES := [
	["카페 탁자",95,95,"edc476"],["등나무 의자",45,45,"d0aa75"],["화분",51,51,"9fba87"],
	["긴 소파",136,67,"e7a680"],["전시 선반",141,52,"bc976f"],["유리 진열대",143,63,"98cec8"],
	["도구 벽",160,50,"a7b7c5"],["원두 분쇄기",60,59,"ab8772"],["냉장고",55,58,"b2cdc3"],
	["바닥 조명",28,28,"e3cb75"],["기다림 벤치",180,51,"b49569"],["음반장",84,50,"dea384"]]
const ORIGIN := Vector3(-3.44,.112,-2.17)
const AREA := Vector2(620,474)
const CENTER := Vector3(.39,.064,2.782)
const PLOTTED := [Vector2(-60,150),Vector2(-38,150),Vector2(12,150),Vector2(116,150)]
const STRIP := Vector2(-150,-30)
const PAD := Vector2(6.,5.76)

static func actor(s,parent: Node3D,index: int,label: String,where: Vector3) -> Node3D:
	var person = Folk.new()
	parent.add_child(person)
	person.create(s,-1,[label,"마을 이웃",Vector2.ZERO,index%5,["bear","fox","hound","duck","otter","bunny","cat"][index%7]])
	person.position = where
	person.scale = Vector3.ONE*.931
	return person

static func wood(g,parent: Node3D,pos: Vector3,size: Vector3,warm:=true):
	var col := "bb8457" if warm else "77604f"
	return S.surface(g,g.box(parent,pos,size,col,.026),col,.03,.69)

static func front(s,parent: Node3D,k: int) -> Dictionary:
	var g = s.game
	# Batch repeated floorboards and window frames before entering
	# the tree. Hidden staff and the collision shell remain distinct.
	var n := Node3D.new()
	n.position = Vector3(PLOTTED[k].x,0,PLOTTED[k].y)
	var walls := S.fixed(n)
	var roof = g.group(n)
	var beams = g.group(n)
	var glass = g.group(n)
	var shade: String = COATS[k]
	var outer := "edcda1" if k<2 else "d8ddd5"
	# Roaming traffic and the pedestrian approach remain outside the solid shell.
	S.pad(s,n,Vector3(-2.,.014,.27),10.34,10.9,"c79668","efddba")
	S.pad(s,n,Vector3(PAD.x,.018,PAD.y),4.94,3.82,"708482","f2cf80",4)
	preload("res://valley/shop_fittings.gd").new().install(s,n,k,shade)
	for j in 31:
		var oak: String = ["cf9b65","dfa86f","e3b379"][j%3]
		S.patina(g,g.box(beams,Vector3(-2.,.061,-4.855+.341*j),Vector3(9.969,.03,.333),oak,.006),oak)
	S.part(g,walls,Vector3(-2.,1.94,-5.036),Vector3(10.22,3.86,.17),outer)
	for x in [-7.,3.]:
		S.part(g,walls,Vector3(x,.524,.133),Vector3(.159,1.,10.12),outer)
		S.part(g,walls,Vector3(x,3.277,.133),Vector3(.157,1.177,10.12),outer)
		S.shape(walls,Vector3(x,1.86,.133),Vector3(.116,1.69,10.12))
		for j in 7:
			wood(g,beams,Vector3(x,1.814,j*1.62-4.743),Vector3(.236,1.86,.102),false)
		g.box(roof,Vector3(x,3.827,.11),Vector3(.427,.173,10.917),"514d48",.059)
		for z in [-4.86,5.18]: S.part(g,walls,Vector3(x,1.977,z),Vector3(.268,3.952,.298),"664839")
	# A wide cart opening. The low display wall and mullions are physical.
	S.part(g,walls,Vector3(-3.739,.452,5.089),Vector3(6.41,.85,.169),shade)
	S.shape(walls,Vector3(-3.739,1.885,5.089),Vector3(6.41,2.06,.124))
	for j in 5:
		g.box(glass,Vector3(-6.859+1.554*j,1.927,5.089),Vector3(.141,2.381,.177),"fff4d8",.027)
	g.box(glass,Vector3(-3.72,.932,5.11),Vector3(6.483,.157,.383),"f6ecd3",.044)
	for x in [-6.016,-4.172,-2.35]:
		g.box(beams,Vector3(x,.631,5.37),Vector3(1.416,.398,.357),"87583b",.064)
		for j in 7:
			var base := Vector3(x+cos(j*2.43)*.531,.93+.04*sin(j*4.),5.421+sin(j*3.01)*.13)
			g.ball(beams,base,Vector3(.393,.396,.227),"6e9158" if j%2 else "577a48",12)
			g.ball(beams,base+Vector3.UP*.159,Vector3(.193,.183,.162),"ffda88" if j%3 else "f29379",10)
	S.part(g,walls,CENTER+Vector3.UP*.505,Vector3(2.524,1.011,.874),shade,.069)
	S.part(g,walls,CENTER+Vector3.UP*1.034,Vector3(2.612,.12,.957),"6c5442",.045)
	for j in 19: wood(g,beams,CENTER+Vector3(-1.16+j*.13,.508,.439),Vector3(.101,.849,.049))
	S.part(g,walls,Vector3(-3.667,.292,3.296),Vector3(3.774,.518,2.307),"986842",.076)
	g.box(beams,Vector3(-3.667,.578,3.296),Vector3(3.887,.096,2.341),"e9be82",.034)
	for a in [-1.,1.]:
		S.part(g,walls,Vector3(5.9+2.601*a,1.923,-4.528),Vector3(.211,3.853,.211),"797563")
		S.part(g,walls,Vector3(5.9+2.601*a,1.923,2.587),Vector3(.211,3.853,.211),"797563")
		g.box(roof if k>=2 else n,Vector3(5.9+2.601*a,3.679,-1.03),Vector3(.211,.274,7.36),shade,.048)
		g.box(roof,Vector3(-2.,4.45,.05+2.774*a),Vector3(10.81,.208,5.793),shade,.078).rotation.x = a*.17
		for j in 18:
			g.box(roof,Vector3(-7.044+j*.595,4.596,.05+2.774*a),Vector3(.069,.084,5.812),shade,.018).rotation.x = a*.17
		g.box(roof if k>=2 else n,Vector3(5.88+1.21*a,3.829,-1.02),Vector3(3.01,.142,7.765),"8e9d97",.04)
	g.box(roof,Vector3(-2.,4.996,.05),Vector3(10.99,.184,.205),"655645",.05)
	if k<2:
		for j in 3:
			var loc := Vector3(-5.63+3.62*j,3.596,-1.353)
			g.cylinder(roof,loc,.056,.917,"3c443e")
			g.cylinder(roof,loc-Vector3.UP*.497,.376,.163,"e1be78")
			S.light(n,loc-Vector3.UP*.56,4.85,"ffd89a",.824)
	else:
		for j in 2:
			g.box(roof,Vector3(5.88,3.621,-3.+j*3.9),Vector3(3.77,.087,.133),"eef9ef",.028)
		S.light(n,Vector3(5.91,3.198,-.951),5.12,"d3ecff",1.011)
	var panel = g.group(n)
	var goods = g.group(n)
	var staff = actor(s,n,k+1,STAFF[k],Vector3(.39,.09,1.484))
	staff.hide()
	for ob in [roof,beams,glass,panel,goods]: g.batch_props(ob)
	g.detail_ranges(n)
	parent.add_child(n)
	return {"root":n,"roof":roof,"glass":glass,"staff":staff,"panel":panel,"goods":goods,"plan":null,"style":[],"stock":[],"layout":[],"cut":false,"within":false}

static func signboard(s,store: Dictionary,k: int,hue: int,title: String,status: int):
	S.drop(store.panel)
	var g = s.game
	var n := Node3D.new()
	store.panel = n
	var awning = g.group(n)
	store.awning = awning
	var pigment: String = COATS[hue]
	for j in 20:
		var shade: String = pigment if j%2==0 else "fff1d4"
		var x := -6.767+j*.5
		g.box(awning,Vector3(x,3.094,5.575),Vector3(.501,.101,1.382),shade,.019).rotation.x = .255
		g.box(awning,Vector3(x,2.852,6.23),Vector3(.495,.242,.097),shade,.046)
	S.plaque(s,awning,Vector3(-2.,3.815,5.477),title if status>=0 else TITLES[k]+"  ·  매매",7.79,.914,pigment if status>=0 else "78624e")
	S.plaque(s,n,Vector3(2.329,1.69,5.341),["준비 중","영업 중","빈 상가"][status if status>=0 else 2],1.21,.447,"38845b" if status==1 else "8d513a")
	if status>=0:
		g.box(n,CENTER+Vector3(.66,1.156,.037),Vector3(.46,.172,.37),"313e46",.058)
		g.box(n,CENTER+Vector3(.66,1.345,.122),Vector3(.393,.262,.074),"8ebabe",.032).rotation.x = .238
		g.cylinder(n,CENTER+Vector3(-.821,1.125,.11),.147,.059,"394247")
		g.ball(n,CENTER+Vector3(-.821,1.195,.11),Vector3(.209,.165,.209),"eba944",14)
		if k>=2:
			for side in [-1.,1.]:
				g.box(n,Vector3(5.89+side*1.026,.112,-.69),Vector3(.535,.193,5.546),"6d7778",.051)
				if k==2:
					g.box(n,Vector3(5.89+side*1.918,1.55,-.693),Vector3(.467,3.1,.473),"d8ab48",.067)
				else:
					g.cylinder(n,Vector3(5.89+side*1.82,1.163,-.693),.533,2.313,"63aab2")
					for j in 7: g.cylinder(n,Vector3(5.89+side*1.82,.224+.28*j,-.693),.58,.141,"d4ecec")
		else:
			for j in 3:
				wood(g,n,Vector3(1.316,.595+j*.779,-4.488),Vector3(2.74,.12,.697))
				for x in 6:
					var a := Vector3(.246+x*.391,.844+j*.779,-4.48)
					g.cylinder(n,a,.138,.41,["f1ccb2","8a6041","a17254"][(x+j)%3])
					g.cylinder(n,a+Vector3.UP*.213,.143,.064,"553c35")
	else:
		for j in 5:
			g.box(n,Vector3(-4.297+j*.582,.538+.042*(j%2),3.138),Vector3(.56,.821,.811),"b8925e",.023)
	g.batch_props(awning)
	g.batch_props(n)
	g.detail_ranges(n)
	store.root.add_child(n)

static func order_case(g,n: Node3D,k: int):
	g.box(n,Vector3.ZERO,Vector3(1.147,.886,.845),"a4734f",.052)
	for sign0 in [-1.,1.]:
		for j in 4:
			wood(g,n,Vector3(0,-.296+j*.201,sign0*.425),Vector3(1.146,.168,.055))
		g.box(n,Vector3(sign0*.401,0,0),Vector3(.079,.958,.941),COATS[k],.021)
		g.box(n,Vector3(0,.05,.461*sign0),Vector3(.58,.358,.031),"fff1d1",.015)
		for j in k+1: g.box(n,Vector3((j-k*.5)*.097,.05,.48*sign0),Vector3(.047,.231,.018),COATS[k],.006)
	g.batch_props(n)

static func shelf(g,n: Node3D,k: int):
	if k in [3,8,9]:
		House.furniture(g,n,{3:2,8:1,9:3}[k])
		return
	var w: float = PIECES[k][1]*.01
	var z: float = PIECES[k][2]*.01
	var tone: String = PIECES[k][3]
	match k:
		0:
			g.cylinder(n,Vector3(0,.057,0),.261,.097,"5b4741")
			g.cylinder(n,Vector3(0,.425,0),.073,.812,"8b725b")
			g.cylinder(n,Vector3(0,.817,0),.473,.085,tone)
			g.cylinder(n,Vector3(0,.917,0),.071,.149,"da674e")
			for j in 6:
				g.ball(n,Vector3(.074*cos(j*2.),1.+.077*sin(j*2.),.052*sin(j*2.)),Vector3(.1,.15,.085),"5c9767",12)
		1,10:
			for x in [-1.,1.]:
				for y in [-1.,1.]:
					wood(g,n,Vector3(x*(w*.5-.068),.242,y*.163),Vector3(.066,.482,.056),false)
			g.box(n,Vector3(0,.463,0),Vector3(w,.109,z),tone,.048)
			for j in 4: wood(g,n,Vector3(0,.579+j*.093,-.189),Vector3(w,.068,.059))
		2:
			g.cylinder(n,Vector3(0,.198,0),.203,.395,"b36948")
			g.cylinder(n,Vector3(0,.379,0),.235,.091,"805d4b")
			for j in 8:
				var p := Vector3(.151*cos(j*2.5),.821+.266*sin(j),.141*sin(j*2.5))
				S.beam(g,n,Vector3(0,.383,0),p,.027,"638657")
				g.ball(n,p,Vector3(.177,.332,.148),"94b561" if j%3 else "597851",14).rotation.z = cos(j)*.582
		7:
			g.box(n,Vector3(0,.424,0),Vector3(w,.813,z),tone,.039)
			g.box(n,Vector3(0,1.021,-.089),Vector3(w-.063,.398,.314),"383d44",.051)
			g.cylinder(n,Vector3(0,1.363,-.069),.197,.273,"73513d")
			for a in [-1.,1.]: g.cylinder(n,Vector3(a*.126,.936,.179),.079,.186,"fcf3df")
		_:
			var height := 1.091 if k==5 else 1.744
			for side in [-1.,1.]:
				g.box(n,Vector3(side*(w*.5-.039),.5*height,0),Vector3(.075,height,z),tone,.025)
			for j in 4:
				var y := .094+j*(height-.115)/3.
				g.box(n,Vector3(0,y,0),Vector3(w,.083,z),tone,.036)
				if j==3: continue
				for a in 5:
					var at := Vector3((a-2)*w*.163,y+.141,-.028)
					var hue: String = COATS[(j+a)%6]
					if k==6:
						g.cylinder(n,at,.088,.221,hue)
						g.cylinder(n,at+Vector3.UP*.123,.057,.048,"524f47")
					else:
						g.box(n,at,Vector3(w*.147,.1932,.248),hue,.018)
						g.box(n,at+Vector3.BACK*.122,Vector3(w*.08,.071,.027),"e8d798",.011)
	g.batch_props(n)

static func layout(g,store: Dictionary,rows: Array):
	if is_instance_valid(store.plan):
		store.plan.collision_layer = 0
		S.drop(store.plan)
	var body := S.fixed(store.root,ORIGIN)
	store.plan = body
	for row in rows:
		var i: int = row[0]
		var pivot := Vector3(row[1]*.01,0,row[2]*.01)
		var rot: float = row[3]*PI*.5
		var child = g.group(body,pivot)
		child.rotation.y = rot
		shelf(g,child,i)
		var h: float = [.841,.871,1.,.818,1.74,1.11,1.74,1.44,1.446,1.297,.857,1.735][i]
		S.shape(body,pivot+Vector3.UP*h*.5,Vector3(PIECES[i][1]*.01,h,PIECES[i][2]*.01),Vector3.UP*rot)
	g.detail_ranges(body)

static func wholesale(s,node: Node3D):
	var g = s.game
	var walls := S.fixed(node)
	S.pad(s,node,Vector3.ZERO,17.8,11.56,"9d8c74","fcd87f")
	for j in 4:
		var z := -3.43+j*.371
		g.box(node,Vector3(0,3.625,z),Vector3(17.79,.127,.374),"637975" if j%2 else "9bad96",.038)
		var x := -5.4+j*3.6
		S.plaque(s,node,Vector3(x,2.614,-.37),TITLES[j],2.848,.637,COATS[j])
		for a in [-1.,1.]:
			S.part(g,walls,Vector3(x+a*1.53,1.735,-.68),Vector3(.218,3.472,.224),"5e584c")
		for k in 2:
			var crate = g.group(node,Vector3(x+(k*2-1)*.68,.559,-1.585))
			order_case(g,crate,j)
		S.part(g,walls,Vector3(x,.545,-1.585),Vector3(2.54,1.024,.895),"875939")
		g.box(node,Vector3(x,.097,2.159),Vector3(2.96,.081,3.917),COATS[j],.032)
	S.plaque(s,node,Vector3(0,3.958,-1.069),"들녘 도매 창고",6.83,1.05,"525428")
	g.box(node,Vector3(0,3.593,-1.628),Vector3(17.853,.14,1.729),"687a69",.052)
	g.batch_props(node)
	g.detail_ranges(node)

static func demo_car(g,n: Node3D,k: int) -> Dictionary:
	var body = g.group(n,Vector3(5.87,.21,-.69))
	var model = g.group(body)
	var art = preload("res://jobs/fleet_model.gd").new()
	if art.load_model(0,model):
		art.set_finish(Color("b75e48") if k==2 else Color("42758f"))
	else:
		g.box(model,Vector3(0,.83,0),Vector3(1.935,.993,3.38),"527986",.211)
	var bubbles = g.group(body)
	for j in 18:
		g.ball(bubbles,Vector3((j%2*2-1)*.973,.67+.533*cos(j*7.23),-1.277+.323*(j/2)),Vector3(.228,.38,.293),"e9fafe" if k==3 else "8f956a",12)
	return {"body":body,"foam":bubbles,"model":model,"art":art}
