extends RefCounted
## Optional timber course on the east verge. Also gives two new players a
## place to find out how far they can throw without a fee or a contract.
const S = preload("res://valley/shape.gd")
const FIELD := Vector2(120,6)
const STEP := Vector2(-3.,-4.)
const SHELF := Vector2(-3.,-5.)
const ICE := Vector2(4.,4.)
const GEAR := [Vector2(-4.9,4.73),Vector2(-3.61,4.73),Vector2(-6.92,4.58),Vector2(6.512,-4.18)]
const PART := [["솜 보따리",Vector3(.48,.415,.417),4,2],["소포",Vector3(.589,.512,.417),7,0],["고무공",Vector3(.452,.452,.452),2,2],["구조 들것",Vector3(2.431,.296,.834),93,0]]

static func prop(g,n: Node3D,id: int):
	match id:
		0:
			g.ball(n,Vector3.ZERO,Vector3(.49,.396,.438),"e88e5b",20)
			for i in 4:
				var pos := Vector3(.078*cos(i*PI/2.),.183,.074*sin(i*PI/2.))
				g.ball(n,pos,Vector3(.131,.132,.156),"ffd8a1",14)
			g.cylinder(n,Vector3.UP*.145,.122,.047,"9d5143")
		1:
			g.box(n,Vector3.ZERO,Vector3(.582,.514,.404),"bb7748",.045)
			g.box(n,Vector3.ZERO,Vector3(.598,.52,.092),"ebc598",.028)
			g.box(n,Vector3.ZERO,Vector3(.066,.53,.408),"dcc18d",.026)
			g.box(n,Vector3(.159,.16,.204),Vector3(.203,.106,.021),"ffefd6",.008)
			for i in 5:
				g.box(n,Vector3(.103+i*.024,.167,.216),Vector3(.011,.061,.005),"614245",.002)
		2:
			g.ball(n,Vector3.ZERO,Vector3.ONE*.452,"44aaae",24)
			for side in [-1.,1.]:
				g.cylinder(n,Vector3.UP*side*.098,.211,.032,"f5d376")
				g.cylinder(n,Vector3.UP*side*.181,.144,.034,"f5d376")
		3:
			for side in [-1.,1.]:
				var rod = g.cylinder(n,Vector3(0,0,side*.36),.063,2.44,"d89a4f")
				rod.rotation.z = PI/2
				for tip in [-1.,1.]:
					var grip = g.cylinder(n,Vector3(tip*1.059,0,side*.36),.069,.32,"68493f")
					grip.rotation.z = PI/2
			g.box(n,Vector3.ZERO,Vector3(1.761,.217,.765),"3f817b",.077)
			g.box(n,Vector3(0,.111,0),Vector3(.087,.027,.341),"fcf6e9",.007)
			g.box(n,Vector3(0,.113,0),Vector3(.37,.027,.094),"fcf6e9",.008)
			for side in [-1.,1.]: g.box(n,Vector3(side*.678,0,0),Vector3(.101,.229,.761),"fa9d48",.016)

static func build(s,parent: Node3D) -> Node3D:
	var g = s.game
	var n = g.group(parent,Vector3(FIELD.x,0.,FIELD.y))
	var deck := S.fixed(n)
	var mid := Vector3(SHELF.x,0,SHELF.y)
	# Two distinct jump heights. A low slope behind the stage lets a single
	# character get into position to give the other one a hand.
	S.shape(deck,mid+Vector3(0,1.053,0),Vector3(6.72,2.106,3.481))
	for t in 18:
		var board := mid+Vector3((t-8.5)*.373,0,0)
		g.box(n,board+Vector3(0,2.029,0),Vector3(.367,.173,3.52),"cd934e" if t%3 else "c1784c",.023)
		g.box(n,board+Vector3(0,1.,1.727),Vector3(.356,1.946,.136),"b58259" if t%4 else "aa754a",.033)
		for top in [.212,1.808]: g.ball(n,board+Vector3(0,top,1.789),Vector3(.048,.056,.046),"755640",8)
	for sign0 in [-1.,1.]:
		for t in 6:
			var b := mid+Vector3(sign0*3.287,(t+.5)*.324,0)
			g.box(n,b,Vector3(.194,.318,3.46),"99603e",.025)
		for t in 4:
			g.box(n,mid+Vector3((t-1.5)*2.17,1.,sign0*1.63),Vector3(.199,2.087,.22),"7c5337",.025)
		g.box(n,mid+Vector3(3.314*sign0,2.103,0),Vector3(.191,.05,3.36),"f4cd7b",.023)
	for t in 6:
		g.box(n,mid+Vector3(0,(t+.5)*.324,-1.68),Vector3(6.65,.303,.162),"b57b46",.012)
	var slope := Vector3(0,0,-atan(2.106/4.192))
	S.part(g,deck,mid+Vector3(5.432,.973,0),Vector3(4.76,.153,2.863),"996d4d",.014,slope)
	for side in [-1.,1.]:
		g.box(n,mid+Vector3(5.432,.827,side*1.28),Vector3(4.56,.186,.176),"77513a",.019).rotation = slope
		for j in 3:
			var high := 1.536-.586*j
			g.box(n,mid+Vector3(3.851+j*1.168,high*.5,side*1.234),Vector3(.189,high,.162),"9e6441",.014)
	for j in 9:
		var x := j*.438
		g.box(n,mid+Vector3(3.59+x,2.017-.501*x,0),Vector3(.08,.071,2.806),"dfbc82",.026).rotation = slope
	var aim := Vector3(ICE.x,.04,ICE.y)
	var pane = g.box(n,aim,Vector3(6.951,.059,4.868),"81bdc5",.029)
	S.surface(g,pane,"71b5ba",.107,.204)
	for side in [-1.,1.]:
		g.box(n,aim+Vector3(0,.031,side*2.35),Vector3(6.954,.087,.165),"e5fbe9",.037)
		g.box(n,aim+Vector3(3.403*side,.031,0),Vector3(.161,.087,4.856),"e5fbe9",.033)
	for i in 17:
		g.box(n,aim+Vector3(sin(i*.925)*2.73,.03,cos(i*1.427)*1.898),Vector3(.57,.016,.03),"c9eded",.007).rotation.y = sin(float(i))
	var post := Vector3(-7.481,1.174,.957)
	g.box(n,post,Vector3(.163,2.319,.154),"86563d",.034)
	S.plaque(s,n,post+Vector3.UP*.558,"둘이서 놀이터",3.21,.71,"246c60",PI*.26)
	for pos in GEAR:
		for t in 4:
			var a := PI/2*t
			g.box(n,Vector3(pos.x+.613*sin(a),.038,pos.y+.613*cos(a)),Vector3(.573,.06,.062),"e3bf68",.03).rotation.y = a
	g.batch_props(n)
	g.detail_ranges(n)
	return n
