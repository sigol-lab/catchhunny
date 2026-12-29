extends RefCounted
## Back wall reliefs, wash deck and inspection bay. The frontmost point
## of the wall pieces is behind the interior planner's rear boundary.
const S = preload("res://valley/shape.gd")
const PARCHMENT := "fff2cc"
const BRONZE := "c18542"
const METAL := "afbdbd"
const DARK := "34434a"
const OAK := "754930"
const MOSS := "386154"
const TEAL := "328893"
var g
var frame: Node3D

func bar(pos: Vector2,w: float,h: float,tone: String,z:=.12,twist:=.0,deep:=.034):
	var item = g.box(frame,Vector3(pos.x,pos.y,z),Vector3(w,h,deep),tone,.014)
	item.rotation.z = twist
	return item

func dial(p: Vector2,r: float,tone: String,z:=.132):
	var item = g.cylinder(frame,Vector3(p.x,p.y,z),r,.026,tone)
	item.rotation.x = PI*.5
	return item

func board(k: int):
	var tone: String = [MOSS,"c29665",DARK,"20626e"][k]
	S.patina(g,bar(Vector2.ZERO,5.739,1.719,OAK,.0,.0,.137),OAK,3,3)
	bar(Vector2.ZERO,5.55,1.544,tone,.075)
	bar(Vector2(0.,-.859),5.939,.116,"cc935e",.154,.0,.221)
	for side in [-1.,1.]:
		for level in [-.694,.694]:
			dial(Vector2(side*2.69,level),.042,BRONZE,.11)
	match k:
		0: coffee()
		1: vintage()
		2: motors()
		3: bubbles()

func coffee():
	# A glazed cup in relief and a little chalk menu.
	dial(Vector2(-1.33,-.174),.226,PARCHMENT)
	dial(Vector2(-1.33,-.174),.143,MOSS,.158)
	bar(Vector2(-1.779,-.186),.851,.506,PARCHMENT,.202)
	bar(Vector2(-1.779,.016),.763,.061,"975136",.228)
	bar(Vector2(-1.779,-.526),1.21,.074,BRONZE,.18)
	for j in 3:
		bar(Vector2(-1.989+j*.207,.334),.047,.292,PARCHMENT,.135,.189*sin(j+2.))
	for j in 4:
		var h := .514-j*.341
		dial(Vector2(-.682,h),.070,"e99565")
		bar(Vector2(.412,h),1.83-j*.197,.068,PARCHMENT)
		bar(Vector2(1.995,h),.507,.065,"efc588")
		bar(Vector2(2.359,h),.063,.065,"efc588")

func vintage():
	# Fabric samples hanging beside a little silhouette of a settee.
	for i in 6:
		var x := .162+i*.419
		var h := .824+.187*cos(i*1.56)
		bar(Vector2(x,.414-h*.5),.368,h,["4c677b","dadbb8","ba604d","824637","365b53","e9b442"][i])
		dial(Vector2(x,.401),.039,BRONZE,.165)
	for side in [-1.,1.]:
		bar(Vector2(-1.49+side*.685,-.44),.13,.289,OAK)
		bar(Vector2(-1.49+side*.453,.131),.898,.859,"426d62")
		bar(Vector2(-1.49+side*.869,-.013),.243,.601,MOSS,.197)
		for j in 3: dial(Vector2(-1.49+side*(.178+j*.286),.199),.034,PARCHMENT,.154)
	bar(Vector2(-1.49,-.26),1.712,.237,MOSS,.17)

func motors():
	for i in 5:
		var x := -2.119+i*.559
		var h := .917-i*.078
		bar(Vector2(x,.341-h*.5),.116,h,METAL,.145,-.142)
		var center := Vector2(x+.062,.357)
		dial(center,.178,METAL,.152)
		bar(center+Vector2.UP*.083,.171,.235,DARK,.191)
		dial(Vector2(x-.064,.341-h),.097,"cf6043",.172)
	for i in 2:
		var p := Vector2(1.03+i*1.035,.04)
		dial(p,.46,"707b80")
		dial(p,.382,PARCHMENT,.164)
		for j in 7:
			var a := PI*j/6.
			bar(p+Vector2.from_angle(-a)*.278,.086,.027,DARK,.189,-a)
		bar(p+Vector2(-.074+i*.134,.065),.251,.049,"c74533",.216,.702+i*1.697)
		dial(p,.079,DARK,.229)

func bubbles():
	for i in 15:
		var x := -2.231+i*.314
		var p := Vector2(x,.438*sin(i*2.514))
		var r := .144+.113*cos(float(i))*.59
		dial(p,r,"97def1")
		dial(p,r*.746,TEAL,.169)
		dial(p+Vector2(-.044,.048),r*.231,PARCHMENT,.201)
	for i in 7:
		var a := (i-3)*.147
		bar(Vector2(1.27,.514)+Vector2(sin(a),-cos(a))*.514,.048,.911,PARCHMENT,.198,a)

func install(site,root: Node3D,k: int,colour: String):
	g = site.game
	frame = g.group(root,Vector3(-3.791,2.16,-4.858))
	board(k)
	g.batch_props(frame)
	var wall = g.group(root)
	for y in [.152,3.414]:
		g.box(wall,Vector3(-2.,y,-4.882),Vector3(9.971,.216,.146),colour,.031)
	for i in 25:
		var pos := Vector3(-6.756+i*.397,.638,-4.904)
		g.box(wall,pos,Vector3(.358,.827,.079),"986344" if i%2 else "ac7451",.016)
	# Leave the pedestrian path, pallet target and shop grid unobstructed.
	var bay := Vector3(5.9,.028,-1.009)
	var paint := "a69582" if k<2 else "748181"
	S.patina(g,g.box(wall,bay,Vector3(5.346,.065,7.674),paint,.026),paint,1)
	for side in [-1.,1.]:
		g.box(wall,bay+Vector3(side*2.151,.044,.0),Vector3(.105,.013,6.954),"ffe7b0",.003)
		for j in 5:
			var foot := bay+Vector3(side*(1.276+.19*j),.046,3.55)
			g.box(wall,foot,Vector3(.079,.014,.367),"f0bc54",.006).rotation.y = side*.57
		for z in [-4.528,2.587]:
			var leg := Vector3(5.9+side*2.601,.313,z)
			g.box(wall,leg,Vector3(.346,.592,.346),DARK,.062)
			g.box(wall,leg+Vector3.UP*.149,Vector3(.364,.109,.364),BRONZE,.032)
			g.box(wall,leg+Vector3.UP*3.11,Vector3(.351,.345,.351),colour,.051)
	if k==3:
		g.box(wall,bay+Vector3(0.,.038,2.86),Vector3(3.208,.009,.357),DARK,.003)
		for j in 30:
			g.box(wall,bay+Vector3((j-14.5)*.105,.047,2.86),Vector3(.052,.017,.354),METAL,.006)
	g.batch_props(wall)
