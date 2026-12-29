extends RefCounted
const S = preload("res://valley/shape.gd")
const HELM := Vector3(-1.42,.0,1.62)
const BLOCK := Vector3(1.27,.0,-2.18)
const MOOR := Vector3(-2.93,0,-1.96)
const BERTH := [Vector2(777,-183),Vector2(929,-183)]
const PIER := [Vector2(771,-183),Vector2(935,-183)]
const GAUGE := .584
const WIDTH := Vector2(8.,5.53)
const GOAL := [Vector2(765.,-183.),Vector2(941.,-183.)]
const HULL := "337174"
const BRASS := "dd9952"
const INK := "2a454d"
var flaps := []
var stays := []
var rope: MeshInstance3D
var wheel: Node3D
var cable: MeshInstance3D
var gantry: Node3D
var propellers := []
var rolling := .0

static func pier(g,parent: Node3D,j: int):
	var side := 1.-2.*j
	var end0: Vector2 = PIER[j]
	var len0 := 28. if j==0 else 33.
	var n := S.fixed(parent,Vector3(end0.x,0,end0.y))
	S.part(g,n,Vector3(-side*len0*.5,GAUGE-.24,0),Vector3(len0,.48,6.93),"ac7955",.048)
	var endx := -(len0+1.58)*side
	S.part(g,n,Vector3(endx,GAUGE*.5-.068,0),Vector3(3.38,.142,6.97),"bd906b",.025,Vector3(0,0,.174*side))
	# A row of timber bollards keeps normal vans off the narrow walkway.
	for z in [-2.94,-1.52,0.,1.52,2.94]:
		var post := Vector3(side*(.81-len0),GAUGE+.49,z)
		S.shape(n,post,Vector3(.251,1.04,.25))
		g.cylinder(n,post,.127,1.039,"d6ae66")
		g.cylinder(n,post+Vector3.UP*.38,.153,.112,"f1eed1")
	for z in [-1.,1.]:
		var mid := Vector3(-side*len0*.5,GAUGE+.61,3.325*z)
		S.part(g,n,mid,Vector3(len0,.079,.136),"73513e")
		for i in 10: g.cylinder(n,Vector3((-len0*i/9.)*side,.692,z*3.341),.108,1.416,"855a42")
		g.box(n,Vector3(-6.*side,GAUGE+.018,1.081*z),Vector3(3.487,.03,.076),"ffe28b",.01)
		g.box(n,Vector3((-6.+1.695*z)*side,GAUGE+.016,.0),Vector3(.074,.027,2.13),"ffe28b",.009)
	S.plaque(g.street(),n,Vector3(-6.04*side,1.792,-3.173),"인양품 접수",2.315,.505,"396e64")
	for i in 8:
		g.box(n,Vector3(-side*(i+.5)*len0/8.,GAUGE+.008,0),Vector3(.023,.024,6.68),"805737",.006)
	g.detail_ranges(n)

static func object(g,n: Node3D,k: int,repair: int):
	match k:
		0:
			g.box(n,Vector3.ZERO,Vector3(2.39,1.08,.302),"774c35",.077)
			for side in [-1.,1.]:
				S.plaque(g.street(),n,Vector3(0,.0,.184*side),"바람골 매표소",2.11,.703,"307070",PI if side<0 else .0)
				g.box(n,Vector3(.977*side,.0,.0),Vector3(.083,1.17,.39),"d3a16c",.021)
		1:
			g.box(n,Vector3(0,-.283,0),Vector3(1.85,.647,1.204),"aa7042",.081)
			for x in [-1.,1.]:
				g.cylinder(n,Vector3(.82*x,.0,-.52),.046,1.195,"785339")
			for j in 7:
				g.box(n,Vector3(-.796+j*.266,.543,0),Vector3(.269,.123,1.209),BRASS if j%2 else "fce8bc",.024)
		2:
			g.cylinder(n,Vector3(0,-.26,0),.529,.348,"b84433")
			g.cylinder(n,Vector3(0,.0,0),.297,.839,"e8cc8c")
			g.cylinder(n,Vector3(0,.383,0),.258,.37,"ffe58a" if repair else INK)
			g.cylinder(n,Vector3(0,.574,0),.334,.058,"b34a37")
			if repair: S.light(n,Vector3.UP*.465,5.4,"ffbb61",2.6)

func fit(g,n,parent: Node3D):
	for side in [-1.,1.]:
		g.box(n,Vector3(0,-.481,2.09*side),Vector3(7.93,.893,1.297),HULL,.358)
		g.box(n,Vector3(0,-.124,side*2.672),Vector3(8.056,.266,.147),INK,.049)
		g.box(n,Vector3(.0,-.02,side*2.722),Vector3(7.958,.11,.14),BRASS,.031)
		for i in 5:
			var p := Vector3(-3.33+1.66*i,-.196,2.755*side)
			g.cylinder(n,p,.267,.14,"333d42").rotation.x = PI*.5
			g.cylinder(n,p,.129,.15,HULL).rotation.x = PI*.5
		var end = g.group(n,Vector3(side*4.,-.048,0))
		g.box(end,Vector3(side*1.02,0,0),Vector3(2.04,.102,3.25),"7da098",.031)
		for i in 6:
			g.box(end,Vector3(side*(.12+i*.344),.049,0),Vector3(.087,.019,3.19),"f2bf57",.008)
		var hull := S.shape(n,Vector3.ZERO,Vector3(2.04,.102,3.25))
		flaps.append([end,hull,side])
		var rotor = g.group(n,Vector3(-3.992,-.42,side*1.54))
		propellers.append(rotor)
		for r in 3: g.box(rotor,Vector3.ZERO,Vector3(.11,.521,.119),"6b7774",.04).rotation.x = r*PI/3.
	g.box(n,Vector3(0,-.125,0),Vector3(8.,.235,5.37),"775539",.076)
	for i in 12:
		g.box(n,Vector3(0,-.029,-2.396+i*.435),Vector3(7.89,.061,.415),"cb9862" if i%2 else "c28e58",.016)
	for i in 2:
		var v := Vector3(HELM.x,.633,HELM.z+.32*i)
		S.part(g,n,v,Vector3(.813,1.265,.259),HULL)
	g.box(n,HELM+Vector3(.0,1.26,.132),Vector3(.927,.086,.71),"ddba80",.031)
	wheel = g.group(n,HELM+Vector3(-.483,1.298,.021))
	g.cylinder(wheel,Vector3.ZERO,.252,.068,INK).rotation.z = PI*.5
	g.cylinder(wheel,Vector3.ZERO,.17,.086,"e7c38d").rotation.z = PI*.5
	g.cylinder(wheel,Vector3(-.069,.16,.0),.044,.163,INK).rotation.z = PI*.5
	gantry = g.group(n,BLOCK)
	S.part(g,n,BLOCK+Vector3.UP*.873,Vector3(.38,1.746,.47),BRASS,.054)
	g.cylinder(gantry,Vector3(0,.772,0),.325,.708,INK).rotation.z = PI*.5
	g.cylinder(gantry,Vector3(0,1.99,0),.105,2.88,BRASS)
	S.beam(g,gantry,Vector3.UP*3.39,Vector3(0,3.324,-1.64),.167,"e19b3d")
	S.beam(g,gantry,Vector3.UP*2.424,Vector3(0,3.3,-1.45),.096,"dba361")
	g.cylinder(n,MOOR+Vector3.UP*.321,.151,.665,"354953")
	g.cylinder(n,MOOR+Vector3.UP*.61,.218,.092,"172830")
	rope = g.box(parent,Vector3.ZERO,Vector3.ONE,"cb9c5c",.0)
	cable = g.box(parent,Vector3.ZERO,Vector3.ONE,"302d27",.0)
	rope.hide()
	cable.hide()
	g.detail_ranges(n)

func animate(deck,dock: int,dropped: float,rpm: float,dt: float):
	for a in flaps:
		var fraction: float = dropped if a[2]==(dock*2.-1.) else 0.
		var hinge: Node3D = a[0]
		hinge.rotation.z = (1.-fraction)*1.49*a[2]
		a[1].transform = hinge.transform.translated_local(Vector3(1.02*a[2],0,0))
	rolling += rpm*dt*2.
	for r in propellers: r.rotation.x = rolling
	wheel.rotation.x = rpm*.155
	rope.visible = dock>=0
	if dock>=0:
		var at: Vector2 = PIER[dock]
		stretch(rope,deck.transform*(MOOR+Vector3.UP*.58),Vector3(at.x,1.29,at.y-3.31),.047)

static func stretch(n: Node3D,a: Vector3,b: Vector3,r: float):
	if a.distance_squared_to(b)<.0001:
		n.hide()
		return
	n.show()
	n.position = (a+b)*.5
	n.basis = Basis(Quaternion(Vector3.BACK,(b-a).normalized())).scaled_local(Vector3(r,r,b.distance_to(a)))
