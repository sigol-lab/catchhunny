extends "res://valley/kit_builder.gd"
## These are skins. The haul component owns the measured mass, collision
## hull, pressure response, support exception, straps and carry handles.
const T = preload("res://valley/ticket.gd")

func load_model(game,where: Node3D,model: int,look: int):
	g = game
	node = where
	root = where
	preview = false
	k = model
	var data: Array = T.LOADS[k]
	var size: Vector3 = data[T.SIZE]
	w = size.x
	h = size.y
	d = size.z
	ink = data[T.FINISH]
	if k<6: prized()
	elif k<12: trade()
	elif k<17: industry()
	else: stage()
	var label: String = T.TINTS[look%2]
	var p := Vector3(-w*.189,h*.034,d*.494)
	box(p,Vector3(minf(.366,w*.41),.162,.027),label,.008)
	for j in (1+look%2):
		box(p+Vector3(-.094+j*.08,0,.018),Vector3(.042,.088,.012),SALT,.005)
	if look&2:
		for j in 18:
			var q := Vector3(sin(j*21.37)*.408,cos(j*9.31)*.389,.468)*size
			ball(q,Vector3(.156,.182,.075),"745743" if j%3 else "91784f",8)
	g.batch_props(where)

func prized():
	match k:
		0:
			box(Vector3(0,.023,-.129),Vector3(w-.046,h-.084,d*.647),ink,.084)
			box(Vector3(0,.619,-.113),Vector3(w,.112,d*.704),NUT,.029)
			box(Vector3(.0,.061,.19),Vector3(w,.149,.451),NUT)
			box(Vector3(0,.261,.166),Vector3(w*.824,.228,.071),ink,.036)
			for j in 32:
				var pos := Vector3((j-15.5)*.051,.151,.282)
				box(pos,Vector3(.049,.046,.226),SALT,.006)
				if j%7 not in [2,6]: box(pos+Vector3(.023,.034,-.056),Vector3(.025,.043,.137),BLACK,.004)
			for j in 3: metal(Vector3(.093*(j-1),-.569,.196),Vector3(.067,.069,.263),BRASS)
			for side in [-1.,1.]:
				cylinder(Vector3(side*.784,-.312,.235),.054,.613,NUT)
				box(Vector3(side*.811,-.585,0),Vector3(.142,.124,d*.94),ink)
				for z in [-.298,.298]: cylinder(Vector3(side*.811,-.616,z),.061,.118,DARK,0)
		1:
			var panel := Vector3(w-.061,h-.255,d-.071)
			pane(Vector3.ZERO,panel,"7dd0ce")
			box(Vector3(0,.0,-d*.466),Vector3(w,.961,.072),ink,.012)
			for side in [-1.,1.]:
				metal(Vector3(0,side*h*.426,0),Vector3(w,.154,d),SLATE)
				for x in [-1.,1.]: metal(Vector3(.481*w*x,0,d*side*.454),Vector3(.063,h,.063),BRASS)
			box(Vector3(0,-.397,0),Vector3(w,.08,.812),CREAM)
			for j in 13:
				var p := Vector3((j-6)*.135,-.313,.123*sin(j*7.81))
				ball(p,Vector3(.139,.156,.148),TEA if j%2 else COPPER,11)
				cylinder(p+Vector3.UP*.064,.04,.209,MOSS).rotation.z = cos(j*13.5)*.63
			for j in 6:
				var p := Vector3(.587*cos(j*7.413),.211*sin(j*9.7),.138*sin(j))
				ball(p,Vector3(.237,.121,.114),GOLD if j%3 else RED,11)
				ball(p-Vector3.RIGHT*.106,Vector3(.13,.156,.05),COPPER,9)
				ball(p+Vector3(.064,.019,.057),Vector3.ONE*.024,DARK,9)
		2:
			metal(Vector3.ZERO,Vector3(w,h,d),ink,.112)
			metal(Vector3.BACK*.492,Vector3(w-.128,h-.12,.109),DARK,.051)
			metal(Vector3.BACK*.536,Vector3(w-.196,h-.191,.054),STEEL,.036)
			cylinder(Vector3(.187,.249,.591),.147,.069,BLACK,2)
			cylinder(Vector3(.187,.249,.634),.096,.054,BRASS,2)
			for j in 6:
				var a := j*PI/3.
				metal(Vector3(-.154+.121*cos(a),-.132+.121*sin(a),.607),Vector3(.274,.061,.092),SLATE).rotation.z = a
			for v in [-.379,.379]: cylinder(Vector3(.539,v,.561),.049,.253,BRASS)
		3:
			box(Vector3(0,-h*.448,0),Vector3(w,.139,d),DARK,.058)
			for side in [-1.,1.]:
				cylinder(Vector3(side*.431,-.457,0),.057,.566,BRASS)
				ball(Vector3(.347,-.087,.41*side),Vector3(.66,.157,.372),COPPER).rotation.y = side*.56
				ball(Vector3(-.916,.456,side*.193),Vector3(.355,.13,.575),ink).rotation.x = side*.617
			ball(Vector3(.266,.123,0),Vector3(1.703,1.046,.952),ink,24)
			ball(Vector3(-.502,.173,.0),Vector3(1.1,.536,.473),ink,17).rotation.z = -.416
			ball(Vector3(.596,-.097,0),Vector3(1.011,.439,.847),SALT,18)
			for side in [-1.,1.]: ball(Vector3(.773,.228,.363*side),Vector3.ONE*.091,DARK)
		4,5:
			box(Vector3(0,-h*.086,-.035),Vector3(w,.239,d*.942),ink,.115)
			var count := 1 if k==5 else 3
			for j in count:
				var t := Vector3(w*((j+.5)/count-.5),.257,-d*.356)
				box(t,Vector3(w/count-.009,.443,d*.24),ink,.108).rotation.x = -.14
				if k==4: ball(t+Vector3.BACK*.109,Vector3.ONE*.049,CREAM,9)
			for x in [-1.,1.]:
				for z in [-1.,1.]: cylinder(Vector3(x*w*.414,-.273,d*z*.368),.044,h*.407,NUT)
				box(Vector3(x*w*.449,.031,0),Vector3(.161,.324,d*.946),ink,.078)
				if k==5: box(Vector3(x*w*.412,-.514,.012),Vector3(.068,.096,d),NUT)

func trade():
	match k:
		6:
			metal(Vector3.UP*.015,Vector3(.983,.797,.749),ink,.085)
			for x in [-1.,1.]:
				for i in 5:
					var v := Vector3(.41*x,.069,(i-2)*.19)
					cylinder(v,.093,.616,SLATE).rotation.z = -.599*x
					box(v+Vector3(x*.097,.277,.0),Vector3(.227,.093,.183),RED)
				for z in [-1.,1.]:
					cylinder(Vector3(x*.279,-.331,z*.423),.132,.216,STEEL,2)
			for z in [-1.,1.]:
				cylinder(Vector3(.0,.024,z*.409),.237,.151,DARK,2)
				cylinder(Vector3(.0,.024,z*.52),.127,.052,STEEL,2)
			box(Vector3.DOWN*.468,Vector3(w,.111,d),NUT)
		7:
			metal(Vector3.DOWN*.414,Vector3(w,.111,d),DARK)
			for x in [-1.,1.]:
				cylinder(Vector3(.356*x,.061,.0),.404,.069,ink,0)
				metal(Vector3(.417*x,-.164,.0),Vector3(.07,.48,.116),SLATE)
				cylinder(Vector3(.428*x,.061,.0),.087,.152,DARK,0)
			for i in 10: cylinder(Vector3(.067*(i-4.5),.061,.0),.338,.06,WOOD,0)
			cylinder(Vector3(.0,-.113,.304),.081,.46,BRASS,0)
		8:
			for x in [-.541,.541]:
				metal(Vector3(x,-.071,.0),Vector3(.115,.92,.133),DARK)
				box(Vector3(x,-.503,.0),Vector3(.374,.125,d),BLACK)
			metal(Vector3(0,.23,.0),Vector3(w,.618,.163),ink)
			for i in 6: box(Vector3((i-2.5)*.251,.236,.092),Vector3(.122,.535,.036),SALT).rotation.z = .354
		9:
			box(Vector3(0,-.132,0),Vector3(w,.628,d),ink,.092)
			for j in 5:
				for i in 4:
					var p := Vector3((j-2)*.186,.215,(i-1.5)*.202)
					cylinder(p,.071,.293,TEA if (i+j)%2 else VINE)
					cylinder(p+Vector3.UP*.149,.035,.133,MOSS)
					cylinder(p+Vector3.UP*.218,.039,.031,BRASS)
		10,11:
			var bundle := k==10
			for i in 9:
				var pos := Vector3(sin(i*1.77)*.023,h*(i-4)/9.,0)
				var v := Vector3(w-.054,h/9.-.004,d-.063)
				if bundle: metal(pos,v,ink if i%3 else SLATE).rotation.y = .024*cos(i)
				else:
					box(pos,v,CREAM,.012)
					box(pos+Vector3(0,.01,d*.433),Vector3(w-.041,h/9.-.01,.076),[ink,DARK,RED,MOSS][i%4])
			for x in [-1.,1.]:
				box(Vector3(w*.33*x,0,.0),Vector3(.045,h,d),GOLD,.015)

func industry():
	match k:
		12:
			box(Vector3.ZERO,Vector3(.672,h-.112,.562),ink,.063)
			box(Vector3(.0,-.325,.279),Vector3(.428,.992,.045),BLACK)
			cylinder(Vector3(0,.57,.242),.321,.097,BRASS,2)
			cylinder(Vector3(0,.57,.303),.279,.069,SALT,2)
			for j in 12:
				var t := j*PI/6.
				box(Vector3(.228*cos(t),.57+.228*sin(t),.35),Vector3(.057,.021,.031),NUT,.006).rotation.z = t
			for t in [.484,2.431]:
				metal(Vector3(.081*cos(t),.57+.081*sin(t),.372),Vector3(.198,.026,.025),DARK).rotation.z = t
			cylinder(Vector3(0,-.241,.317),.021,.71,BRASS)
			cylinder(Vector3(0,-.607,.326),.155,.056,BRASS,2)
			for side in [-1.,1.]: box(Vector3(0,side*.912,0),Vector3(w,.11,d),NUT)
		13:
			metal(Vector3(0,-.161,0),Vector3(w,.926,d),ink,.076)
			for i in 4:
				var p := Vector3(.0,.127-i*.186,.416)
				metal(p,Vector3(.717,.114,.057),DARK)
				for j in 4:
					ball(p+Vector3(.152+j*.047,.0,.048),Vector3.ONE*.037,GOLD if i==j else MOSS,8)
			for side in [-1.,1.]: cylinder(Vector3(side*.324,.424,0),.025,.43,SLATE)
		14:
			frame(Vector3.ZERO,w,h,d,ink,.102)
			pane(Vector3.ZERO,Vector3(w-.105,h-.074,.06),SKY)
			for sign0 in [-1.,1.]: box(Vector3(0,.0,.135*sign0),Vector3(.075,h*.943,.033),NUT).rotation.z = sign0*.647
		15,16:
			box(Vector3.DOWN*(h-.113)*.5,Vector3(w,.116,d),NUT)
			for i in (5 if k==15 else 3):
				var rows := 5 if k==15 else 3
				for j in rows:
					var p := Vector3(.0,-h*.5+.112+(.5+j)*(h-.127)/rows,d*((i+.5)/rows-.5))
					box(p,Vector3(w-.034,(h-.138)/rows,d/rows-.009),ink if (i+j)%3 else NUT,.034)
			for side in [-1.,1.]: box(Vector3(side*w*.302,.0,0),Vector3(.064,h,d),DARK)

func stage():
	match k:
		17,18:
			cylinder(Vector3(0,-h*.323,0),w*.367,h*.343,COPPER)
			cylinder(Vector3(0,-h*.17,0),w*.402,.106,WOOD)
			cylinder(Vector3(0,-.231,0),.081,.777,NUT)
			for i in 17:
				var p := Vector3(.321*cos(i*2.398),h*(.022+i*.018),d*.347*sin(i*2.398))
				ball(p,Vector3(.465,.431,.363),ink if i%2 else MOSS,12)
				if k==17 and i%2: ball(p+Vector3(.175*cos(i*2.398),-.086,.171*sin(i*2.398)),Vector3.ONE*.156,GOLD,10)
		19:
			box(Vector3.ZERO,Vector3(w,h,d-.103),BLACK,.064)
			for v in [[.39,.239],[-.274,.352]]:
				var pos := Vector3(0,v[0],d*.432)
				cylinder(pos,v[1],.09,SLATE,2)
				cylinder(pos+Vector3.BACK*.038,v[1]*.861,.075,ink,2)
				cylinder(pos+Vector3.BACK*.07,v[1]*.53,.06,DARK,2)
		20:
			cylinder(Vector3.ZERO,.576,d-.066,ink,2)
			for side in [-1.,1.]:
				cylinder(Vector3(0,0,side*(d-.113)*.5),.591,.083,CREAM,2)
				cylinder(Vector3(0,0,side*(d-.074)*.5),.324,.076,RED,2)
			for i in 14:
				var a := i*PI/7.
				var v := Vector3(.588*cos(a),.588*sin(a),0)
				cylinder(v,.018,d,BRASS,2)
				for side in [-1.,1.]: cylinder(v+Vector3.BACK*(side*.431),.045,.113,BRASS,2)
		21:
			ball(Vector3.UP*.094,Vector3(w,h*.692,d),GOLD,20)
			for side in [-1.,1.]:
				cylinder(Vector3.UP*(.095+side*.492),.237,.088,RED)
			for j in 12:
				var a := j*PI/6.
				plank(Vector3.ZERO,Vector3(.391*cos(a),.0,.391*sin(a)),.026,NUT)
			cylinder(Vector3.DOWN*.55,.082,.355,ink)
		22:
			for x in [-1.,1.]:
				for z in [-1.,1.]:
					metal(Vector3(.628*x,0,.356*z),Vector3(.062,h,.071),DARK)
					metal(Vector3(0,.459*x,.356*z),Vector3(w,.071,.072),BRASS)
				cylinder(Vector3(.321*x,0,0),.324,.667,ink,2)
				cylinder(Vector3(.321*x,0,.267),.151,.271,SLATE,2)
		23:
			box(Vector3.DOWN*.042,Vector3(w,.713,d),ink,.088)
			box(Vector3.UP*.343,Vector3(w,.138,d),CREAM,.041)
			for j in [-1.,1.]:
				metal(Vector3(w*.276*j,.193,.402),Vector3(.136,.211,.067),STEEL)
				box(Vector3(.476*j,.172,.0),Vector3(.063,.093,.396),DARK)
