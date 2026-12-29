extends "res://valley/kit_builder.gd"
## Every chair has a companion contact and every cabinet a real moving leaf.
func build():
	if k<70: chair()
	elif k<80: bed()
	elif k<90: cupboard()
	elif k<95: fridge()
	else: kitchen()

func chair():
	var seat := .581 if k==63 else .484
	var count := 4 if k==68 else 3 if k==69 else 2 if k in [61,64] else 1
	var width := w/count
	var deep := d*.793 if k!=67 else 1.167
	var inset := .041 if k!=67 else .239
	if k in [60,63]:
		cylinder(Vector3.UP*.236,w*.077,.439,STEEL)
		cylinder(Vector3.UP*.053,w*.338,.086,SLATE)
		if k==63: ring(Vector3.UP*.243,.228,STEEL,1,.037)
		else:
			for i in 5:
				var v := Vector3(sin(i*1.257),0.,cos(i*1.257))
				plank(Vector3.UP*.141,Vector3.UP*.072+v*.368,.059,SLATE)
				ball(v*.357+Vector3.UP*.068,Vector3.ONE*.109,DARK,11)
	elif k in [62,69]:
		for x in [-1.,1.]:
			metal(Vector3(w*.403*x,.264,0),Vector3(.089,.527,d*.825),SLATE)
			if k==62: box(Vector3(x*w*.472,.64,-.042),Vector3(.074,.089,d*.751),NUT)
		metal(Vector3.UP*.336,Vector3(w,.078,.14),DARK)
	else:
		feet(w*.861,.36,d*.802,NUT,.089,.106 if k==65 else .018)
		box(Vector3.UP*.317,Vector3(w*.94,.152,d*.891),WOOD if k in [64,65] else ink,.067)
	collide(Vector3.UP*.5*seat,Vector3(w,seat,deep if k!=67 else d*.912))
	for i in count:
		var x := (i+.5-count*.5)*width
		if k==63:
			cylinder(Vector3.UP*(seat-.061),w*.485,.158,ink)
			cylinder(Vector3.UP*(seat-.127),w*.493,.037,BRASS)
			box(Vector3(0,.657,-.194),Vector3(.369,.142,.086),ink,.06)
			continue
		var pale := SALT if k==67 or (k in [61,69] and i%2) else ink
		box(Vector3(x,seat-.054,inset),Vector3(width-.028,.169,deep),pale,.079)
		if k==64:
			for j in 4:
				box(Vector3(x,.535,.069+(j-1.5)*.112),Vector3(width-.05,.051,.093),ink,.013)
			box(Vector3(x,.734,-.243),Vector3(width+.008,.133,.09),ink)
			for j in [-1.,1.]: box(Vector3(x+j*width*.365,.528,-.238),Vector3(.069,.451,.089),NUT)
		elif k==65:
			for j in 5: box(Vector3(x+(j-2)*.112,.685,-.252),Vector3(.045,.527,.061),ink,.018,Vector3(-.124,0.,0.))
			box(Vector3(x,.926,-.283),Vector3(width,.128,.081),WOOD,.036)
		else:
			var ang := -.815 if k==67 else -.157 if k==66 else -.041
			box(Vector3(x,.5*(seat+h)-.034,-d*.335),Vector3(width-.021,h-seat+.101,.167),ink,.078,Vector3(ang,0.,0.))
			if k!=67:
				for j in 3: ball(Vector3(x+(j-1)*width*.237,h*.774,-d*.338+.075),Vector3(.045,.047,.043),CREAM,9)
			if k in [60,66,67]:
				box(Vector3(0,h-.093,-d*.231),Vector3(w*.647,.185,.207),CREAM,.081)
		if k in [60,61,66,68]:
			for j in [-1.,1.]:
				if j>0. and i<count-1: continue
				box(Vector3(x+width*.456*j,.575,.072),Vector3(.119,.347,d*.71),ink,.054)
			if i==0 and k!=60: box(Vector3(x-width*.244,.719,.061),Vector3(.253,.382,.383),GOLD,.107,Vector3(-.12,.0,.232))
	if k!=63: collide(Vector3(0,(seat+h)*.5,-d*.385),Vector3(w-.052,h-seat,.12))

func quilt(y: float):
	box(Vector3.UP*y,Vector3(w*.92,.201,d*.891),SALT,.097)
	box(Vector3(w*.067,y+.106,0),Vector3(w*.738,.097,d*.887),ink,.038)
	for i in 3: box(Vector3(w*(.17+.074*i),y+.156,0),Vector3(.044,.024,d*.85),GOLD if i==1 else CREAM,.01)
	var count := 2 if d>1.62 else 1
	for j in count: box(Vector3(-w*.332,y+.151,(j-(count-1)*.5)*d*.386),Vector3(w*.207,.172,d*.811/count),CREAM,.083)

func bed():
	if k<75:
		var y := .151 if k==74 else .441 if k!=70 else .574
		if k!=74:
			feet(w,.4,d,NUT,.106)
			box(Vector3.UP*(y-.112),Vector3(w,.182,d),WOOD,.057)
		quilt(y)
		collide(Vector3.UP*(y+.09)*.5,Vector3(w,y+.085,d))
		match k:
			70:
				for side in [-1.,1.]:
					for j in 9: cylinder(Vector3((j-4)*w*.112,.79,d*.479*side),.026,.697,ink)
					box(Vector3(0,1.08,d*.469*side),Vector3(w,.108,.086),ink)
					bulk(Vector3(side*w*.463,.689,0),Vector3(.094,.879,d),ink)
				plank(Vector3(-.603,1.023,.0),Vector3(-.61,1.383,.0),.041,WOOD)
				ball(Vector3(-.59,1.303,.0),Vector3(.181,.194,.181),GOLD)
			71:
				bulk(Vector3(-w*.473,h*.622,.0),Vector3(.125,.65,d),NUT)
				for j in 6: box(Vector3((j-2.5)*.22,.221,d*.462),Vector3(.162,.224,.101),[TEA,RED,BRASS][j%3])
			72:
				feet(w,h,d,BRASS,.071)
				for j in [-1.,1.]:
					cylinder(Vector3(0,h,d*.469*j),.037,w,BRASS,0)
					box(Vector3((-w+.124)*.5,h*.64,j*d*.32),Vector3(.137,h*.735,.643),CREAM,.068)
				pane(Vector3.UP*h,Vector3(w,.047,d),PETAL)
			73:
				feet(w,h,d,ink,.09)
				bulk(Vector3.UP*1.531,Vector3(w,.156,d),NUT)
				quilt(1.659)
				for side in [-1.,1.]: box(Vector3(side*w*.452,1.97,0),Vector3(.095,.102,d),WOOD)
				for j in 7: box(Vector3(.677,.218+j*.222,d*.499),Vector3(.47,.068,.061),ink)
				for side in [-1.,1.]: box(Vector3(.677+.221*side,.861,d*.499),Vector3(.052,1.701,.071),ink)
			74: box(Vector3(0,.054,0),Vector3(w,.089,d),WOOD,.031)
		return
	if k==78:
		cylinder(Vector3.UP*.541,.097,1.082,STEEL)
		cylinder(Vector3.UP*.044,.301,.084,SLATE)
		cylinder(Vector3.UP*1.093,.47,.104,ink)
		ring(Vector3.UP*.37,.313,BRASS)
	elif k==77:
		feet(w*.96,.918,d*.944,SLATE)
		box(Vector3.UP*.964,Vector3(w,.089,d),ink,.037,Vector3(.483,0,0))
		box(Vector3(0,1.041,-.074),Vector3(w*.71,.017,d*.688),SALT,.007,Vector3(.483,0,0))
		for j in 5: box(Vector3((j-2)*.208,1.063,-.082),Vector3(.016,.017,.644),TEA,.008,Vector3(.483,0,0))
	else:
		stand(w,.833,d,ink)
		if k==75:
			for x in [-1.,1.]:
				box(Vector3(.832*x,.876,.061),Vector3(1.113,.026,.552),SLATE)
				box(Vector3(1.141*x,.685,.317),Vector3(.414,.156,.082),CREAM)
				knob(Vector3(1.141*x,.68,.369))
		elif k==76:
			ring(Vector3(0,1.311,-.211),.401,BRASS,2,.068)
			cylinder(Vector3(0,1.311,-.212),.374,.056,SKY,2)
			for j in 4: cylinder(Vector3((j-1.5)*.176,.926,.174),.063,.198,[PETAL,TEA,BRASS,SALT][j])
		elif k==79:
			box(Vector3(0,.876,0),Vector3(1.213,.068,.521),TEA)
			for j in 6: cylinder(Vector3((j-2.5)*.167,.971,-.133),.046,.193,[GOLD,PETAL,TEA][j%3])
	collide(Vector3.UP*.421,Vector3(w,.842,d))

func drawer(v: Vector3,length: float,height: float,face: String,flat:=false):
	hinge(v,Vector3.BACK*(d*.469))
	var space := d*.671
	bulk(Vector3.ZERO,Vector3(length,height,.068),face,.023)
	if not flat:
		box(Vector3(0,-.372*height,-.51*space),Vector3(length-.114,.057,space),NUT)
		for side in [-1.,1.]: box(Vector3(side*(length-.132)*.5,.0,-space*.5),Vector3(.051,.731*height,space),WOOD)
		box(Vector3(0,.0,-space),Vector3(length-.121,height*.791,.053),WOOD)
		for i in 3: box(Vector3(length*(i-1)*.196,.0,-d*.223),Vector3(.118,.371*height,d*.263),[SALT,COPPER,TEA][i])
	metal(Vector3(0,.0,.074),Vector3(length*.36,.057,.066),BRASS if k==80 else STEEL)
	node = root

func leaf(v: Vector3,width: float,height: float,right: bool,glass:=false):
	var side := 1. if right else -1.
	hinge(v+Vector3.RIGHT*width*.5*side,Vector3.ZERO,Vector3(.0,1.666*side,.0))
	var mid := Vector3.LEFT*width*.5*side
	if not glass: bulk(mid,Vector3(width-.018,height,.068),ink,.037)
	else:
		pane(mid,Vector3(width-.036,height-.055,.029),SKY)
		collide(mid,Vector3(width-.019,height,.046))
	frame(mid,width-.02,height,.077,WOOD if k==82 else ink,.054)
	metal(mid+Vector3(-side*width*.361,height*.047,.088),Vector3(.048,minf(.47,height*.43),.065),BRASS if k<90 else STEEL,.018)
	node = root

func lid():
	hinge(Vector3(0,h-.034,-d*.46),Vector3.ZERO,Vector3(-1.446,0.,0.))
	bulk(Vector3(0,0,d*.467),Vector3(w,.09,d),ink,.042)
	metal(Vector3(0,.068,d*.773),Vector3(w*.326,.063,.061),BRASS)
	node = root

func chest():
	var center := Vector3.UP*h*.475
	box(Vector3.UP*.066,Vector3(w,.125,d),NUT)
	for a in [-1.,1.]:
		box(center+Vector3.RIGHT*a*(w-.059)*.5,Vector3(.066,h-.079,d),ink)
		box(center+Vector3.BACK*a*(d-.065)*.5,Vector3(w,h-.082,.064),ink)
		metal(center+Vector3(a*w*.307,0,d*.492),Vector3(.093,h-.028,.049),STEEL)
	collide(center,Vector3(w,h-.14,d))
	for j in 6:
		var v := Vector3((j%3-1)*w*.256,h*.692,(j/3-.5)*d*.356)
		if k==92: box(v,Vector3(.208,.337,.187),SKY if j%2 else SALT)
		else: ball(v,Vector3(.213,.209,.201),GOLD if j%2 else RED)
	lid()

func cupboard():
	if k==87:
		chest()
		return
	var drawers := k in [80,81,83,85]
	var count := 0 if k==82 else 2 if k==80 else 3 if k==86 else 5 if k==85 else 1 if k==83 else 2
	var mug := k==86
	var base := .108
	feet(w*.935,.159,d*.9,NUT,.077)
	trunk(Vector3.UP*(h+base)*.5,Vector3(w,h-base,d),ink,count)
	collide(Vector3(0,h*.5,-.061),Vector3(w,h,d-.117))
	if drawers:
		var cols := 2 if k==81 else 1
		var dh := (h-base-.092)/(count+1.)
		for j in count+1:
			for i in cols:
				var v := Vector3((i-(cols-1)*.5)*(w-.097)/cols,base+.043+(j+.5)*dh,d*.447)
				drawer(v,(w-.116)/cols-.011,dh-.033,ink if j%2==0 or k not in [81,85] else SLATE)
		if k==83: box(Vector3.UP*h,Vector3(w,.103,d*.917),CREAM,.049)
	elif k==89:
		drawer(Vector3(0,.332,d*.471),w-.128,.329,ink)
		for j in 2:
			for t in 4:
				var v := Vector3((t-1.5)*w*.191,.646+j*.373,0.)
				cylinder(v,.084,d*.71,VINE if (t+j)%2 else RED,2)
				cylinder(v+Vector3.BACK*d*.371,.036,.142,BRASS,2)
	else:
		if k==82:
			cylinder(Vector3(0,h*.834,0),.035,w*.96,STEEL,0)
			for i in 7:
				var pos := Vector3((i-3)*.181,1.327,0)
				box(pos,Vector3(.087,.776,.483),[TEA,CREAM,NUT,PETAL][i%4],.039)
				plank(pos+Vector3.UP*.411,pos+Vector3.UP*.522,.042,STEEL)
		else:
			for j in count+1:
				var y := base+.137+j*(h-base)/(count+1.)
				for t in 3:
					var v := Vector3(w*(t-1)*.228,y,.041)
					if mug:
						cylinder(v,.111,.185,[CREAM,TEA,PETAL][t])
						ring(v+Vector3(.101,.0,.007),.079,CREAM,2,.026)
					else:
						box(v,Vector3(w*.181,.173,d*.584),[BRASS,SALT,TEA][t])
		var pair := k in [82,86]
		for i in (2 if pair else 1):
			leaf(Vector3((i-.5)*w*.464 if pair else 0.,(base+h)*.5,d*.489),(w-.071)*(.5 if pair else 1.),h-base-.088,i==1,mug)
			if k==84:
				node = rec.joints.back().node
				metal(Vector3((w-.071)*.5,.0,.046),Vector3(w-.182,h-.426,.019),SKY)
				node = root

func fridge():
	if k==92:
		chest()
		return
	trunk(Vector3.UP*h*.51,Vector3(w,h*.977,d),ink,3)
	collide(Vector3(0,h*.5,-.075),Vector3(w,h,d-.17))
	for j in 4:
		for i in 4:
			var v := Vector3(w*(i-1.5)*.189,.182+j*h*.243,d*.199)
			var paint: String = [SALT,SKY,RED,GOLD,TEA][(i+j)%5]
			if k==94:
				ball(v,Vector3(.191,.131,.272),WOOD if i%2==0 else COPPER)
			elif k==93:
				box(v,Vector3(.154,.286,.161),SALT)
				box(v+Vector3.UP*.153,Vector3(.161,.031,.071),TEA)
			else:
				cylinder(v,.082,.228,paint)
				cylinder(v+Vector3.UP*.139,.054,.089,CREAM)
	if k==94:
		hinge(Vector3(0,.095,d*.496),Vector3.ZERO,Vector3(1.31,0.,0.))
		var v := Vector3.UP*h*.367
		collide(v,Vector3(w-.041,h*.707,.087))
		pane(v,Vector3(w-.059,h*.69,.052),SLATE)
		frame(v,w-.048,h*.733,.094,ink,.116)
		metal(v+Vector3(0,.284,.096),Vector3(w*.791,.057,.065))
		node = root
		for j in 4: cylinder(Vector3((j-1.5)*.19,h-.124,d*.508),.047,.081,DARK,2)
		light(Vector3(0,.448,.186),1.871,GOLD,1.15)
	else:
		if k==91:
			for j in 2: leaf(Vector3((j-.5)*w*.49,h*.534,d*.488),w*.491,h*.896,j==1)
			node = rec.joints.front().node
			metal(Vector3(.246,.019,.049),Vector3(.263,.392,.057),DARK)
			box(Vector3(.245,.172,.081),Vector3(.19,.034,.017),COLD)
			node = root
		elif k==90:
			leaf(Vector3(0,h*.413,d*.488),w-.058,h*.663,false)
			leaf(Vector3(0,h*.862,d*.488),w-.058,h*.22,false)
		else: leaf(Vector3(0,h*.51,d*.477),w-.075,h*.876,false,true)
		light(Vector3(0,h*.749,.171),2.75,COLD,.891)

func kitchen():
	stand(w,.83,d,ink,NUT,.132)
	collide(Vector3.UP*.412,Vector3(w,.824,d))
	match k:
		95:
			for side in [-1.,1.]:
				var v := Vector3(side*w*.225,.836,.039)
				metal(v,Vector3(w*.413,.043,d*.677))
				box(v+Vector3.UP*.018,Vector3(w*.37,.036,d*.593),SLATE)
				cylinder(v+Vector3(0,.194,-.246),.033,.341,STEEL)
				cylinder(v+Vector3(0,.358,-.114),.029,.297,STEEL,2)
		96:
			metal(Vector3.UP*.845,Vector3(w*.921,.072,d*.893),SLATE)
			for j in 3:
				var v := Vector3((j-1)*.447,.903,.039)
				ring(v,.193,DARK)
				for a in 5: ball(v+Vector3(.103*sin(a*2.),.043,.081*cos(a*2.)),Vector3(.093,.086,.144),COPPER)
				cylinder(Vector3((j-1)*.439,.706,d*.476),.069,.135,STEEL,2)
		97:
			for i in 5: ball(Vector3((i-2)*.247,.866,-.189),Vector3(.246,.172,.317),CREAM)
			cylinder(Vector3(0,.947,.213),.082,w*.47,WOOD,0)
			cylinder(Vector3(0,.947,.213),.044,w*.718,NUT,0)
		98:
			for side in [-1.,1.]:
				for z in [-1.,1.]: cylinder(Vector3(.354*side,.064,.187*z),.072,.058,DARK,0)
			box(Vector3.UP*.258,Vector3(w,.079,d),WOOD)
			for i in 3: box(Vector3(0,.868+.065*i,.0),Vector3(.511,.069,.373),RED if i%2 else DARK)
		99:
			box(Vector3.UP*.917,Vector3(w*.973,.116,d*.926),DARK,.054)
			for x in [-1.,1.]: box(Vector3(x*w*.471,.654,.0),Vector3(.114,1.31,d*.932),WOOD)
			pane(Vector3.UP*1.341,Vector3(w,.041,d),COLD)
			for j in 6:
				cylinder(Vector3((j-2.5)*.371,.992,.132),.153,.039,TEA if j%2 else RED)
				ball(Vector3((j-2.5)*.371,1.052,.132),Vector3(.188,.125,.11),SALT)
				box(Vector3((j-2.5)*.371,1.095,.132),Vector3(.208,.047,.138),PETAL)
