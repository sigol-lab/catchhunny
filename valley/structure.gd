extends "res://valley/kit_builder.gd"
## Doors, walls, glazing, deck sections, rails and appliances are full-
## scale. A door is a real moving leaf rather than a toggled whole wall.
func build():
	if k<10: wall()
	elif k<20: opening()
	elif k<30: platform()
	elif k<40: upper()
	elif k<50: garage()
	else: garden()

func wall():
	var mid := Vector3.UP*h*.5
	var size := Vector3(w,h,d)
	var f := d*.5
	if k==8:
		for side in [-1.,1.]:
			metal(mid+Vector3.BACK*.155*side,Vector3(w,h,.057),ink)
			for a in [.136,h-.137]: metal(Vector3(0,a,0),Vector3(w+.035,.132,d+.025),SLATE)
		metal(mid,Vector3(.069,h,d),ink)
		collide(mid,size)
		return
	if k==9:
		bulk(mid,size,ink)
		for y in [.164,h-.185]: metal(Vector3.UP*y,Vector3(w+.022,.139,d+.022),BRASS)
		plank(Vector3(0,h-.608,0),Vector3(.583,h-.091,0),.167,ink)
		plank(Vector3(0,h-.608,0),Vector3(-.583,h-.091,0),.167,ink)
		return
	if k==4:
		pane(mid,size*Vector3(.97,.97,.302))
		collide(mid,size)
	elif k in [6,7,1]:
		if k!=7: box(mid,Vector3(w-.08,h-.11,d*.578),CREAM if k==1 else ink,.027)
		collide(mid,size)
	else:
		bulk(mid,size,ink)
	if k in [2,5]:
		var count := clampi(ceili(h/(.363 if k==5 else .199)),2,18)
		var pitch := h/count
		for j in count:
			var y := (j+.5)*pitch
			var m := clampi(ceili(w/(.725 if k==5 else .43))+(j%2),1,23)
			var width := w/m
			for i in m:
				var shade := ink if (i+j*3)%5 else (Color(ink)*.881).to_html(false)
				box(Vector3((i+.5)*width-w*.5,y,0),Vector3(width-.015,pitch-.018,d+.052),shade,.026)
		box(Vector3.UP*(h-.048),Vector3(w+.043,.102,d+.107),CREAM if k==5 else NUT)
	elif k==3:
		var count := clampi(ceili(w/.288),2,33)
		for j in count:
			var x := (j+.5)*w/count-w*.5
			box(mid+Vector3.RIGHT*x,Vector3(w/count-.012,h,d+.043),ink,.014)
			if j%2==0:
				for y in [.124,h-.124]: cylinder(Vector3(x,y,f+.032),.023,.026,NUT,2)
	elif k in [1,4,6,7]:
		var count := clampi(ceili(w/(1.107 if k==4 else .312 if k==7 else .521)),1,28)
		for j in range(1,count): box(mid+Vector3.RIGHT*w*(j/float(count)-.5),Vector3(.044,h,d+.028),ink if k!=4 else SLATE,.013)
		if k!=4:
			var lines := clampi(ceili(h/(.086 if k==6 else .373)),2,32)
			for j in range(1,lines): box(Vector3.UP*h*j/lines,Vector3(w,.042,d+.025),WOOD if k==6 else ink,.014)
		frame(mid,w,h,d+.069,SLATE if k==4 else NUT,.079)
	else:
		for side in [-1.,1.]:
			box(mid+Vector3.UP*side*(h-.119)*.5,Vector3(w,.115,d+.041),CREAM if side>0 else NUT)
			box(mid+Vector3.RIGHT*side*(w-.075)*.5,Vector3(.08,h,d+.027),ink)

func opening():
	var window := k>=15
	var shutter := k==12
	var bottom := minf(h-1.,[.848,.984,.706,1.161,.83][k-15]) if window else .0
	var wide := minf(w-.183,3.85 if shutter else (3.1 if window or k in [11,13] else 1.394))
	var high := h-.14-bottom if window or shutter or k==14 else minf(h-.126,2.581)
	var lip := bottom+high
	var sill := Vector3.UP*(bottom+.5*high)
	for side in [-1.,1.]:
		bulk(Vector3(side*(w+wide)*.25,.5*h,0),Vector3((w-wide)*.5,h,d),ink)
		box(Vector3(side*wide*.5,bottom+.5*high,0),Vector3(.092,high+.117,d+.067),NUT if not shutter else SLATE)
	bulk(Vector3.UP*(h+lip)*.5,Vector3(wide,h-lip,d),ink)
	if window:
		bulk(Vector3.UP*bottom*.5,Vector3(wide,bottom,d),ink)
		box(Vector3.UP*bottom,Vector3(wide+.126,.097,d+(.451 if k==16 else .169)),WOOD if k!=18 else STEEL)
	box(Vector3.UP*lip,Vector3(wide+.109,.096,d+.152),BRASS if k!=12 else GOLD)
	var split := k in [11,13,15,18]
	var count := 2 if split else 1
	var size := wide/count-.022
	if shutter:
		cylinder(Vector3(0,lip,d*.596),.143,wide+.128,SLATE,0)
		var slats := clampi(ceili(high/.173),7,28)
		# Rolled sections disappear into a drum in sequence, remaining
		# independently solid until they reach the upper rail.
		for j in slats:
			var p := (j+.5)*high/slats
			hinge(Vector3.UP*p,Vector3.UP*(lip-p),Vector3.ZERO)
			bulk(Vector3.ZERO,Vector3(wide-.047,high/slats,.102),ink if j else GOLD)
			metal(Vector3(0,.04,.045),Vector3(wide-.078,.029,.039),SLATE,.009)
			rec.joints.back().roll = high/(lip-p)
		node = root
		return
	for i in count:
		var side := 1. if i else -1.
		var x := .25*wide*side if split else 0.
		var v := sill+Vector3.RIGHT*x
		var center := Vector3.ZERO
		if k in [13,18]:
			# Overlapping sliding leaves travel in separate tracks.
			if i==0: hinge(v+Vector3.BACK*d*.279*side,Vector3.RIGHT*(size-.115)*.987)
			else:
				node = S.fixed(root,v+Vector3.BACK*d*.279*side,0 if preview else 1)
				node.set_meta("studio",id)
		elif k in [15,16,19]:
			hinge(v+Vector3.UP*high*.5,Vector3.ZERO,Vector3(-1.366,.0,.0))
			center.y = -high*.5
		else:
			hinge(v+Vector3.RIGHT*(size*.5)*side,Vector3.ZERO,Vector3(.0,side*1.562,.0))
			center.x = -size*.5*side
		var size3 := Vector3(size,high-.036,.081)
		if window and k!=19 or k==11:
			collide(center,size3)
			pane(center,size3*.982)
			frame(center,size,high,.104,NUT if k==15 else ink,.078)
			if k==17:
				var last := Vector3.ZERO
				for j in 14:
					var a := PI*j/13.
					var next := center+Vector3(cos(a)*size*.486,high*(.106+sin(a)*.366),.047)
					if j: plank(last,next,.069,CREAM)
					if j in [3,6,10]: plank(center+Vector3(0,high*.102,.047),next,.043,NUT)
					last = next
			if k!=16:
				box(center,Vector3(.061,high,.103),ink)
				box(center+Vector3.UP*high*.106,Vector3(size,.046,.101),ink)
		else:
			collide(center,size3)
			frame(center,size,high,.111,ink,.093)
			if k==19:
				var pieces := ceili(high/.131)
				for j in pieces: box(center+Vector3.UP*((j+.5)/pieces-.5)*high,Vector3(size,.128,.084),WOOD,.013,Vector3(.802,0,0))
			elif k==14:
				var pieces := ceili(size/.163)
				for j in pieces: box(center+Vector3.RIGHT*((j+.5)/pieces-.5)*size,Vector3(size/pieces-.019,high*.99,.079),ink,.027)
				plank(center+Vector3(-.421*size,-.371*high,.052),center+Vector3(.421*size,.371*high,.052),.124,CREAM)
			else:
				box(center,size3,ink)
				for j in 3:
					var z := high*(j-1)*.306
					frame(center+Vector3.UP*z,size*.833,high*.278,.111,WOOD if k==13 else NUT,.044)
		if k==11:
			for z in [-1.,1.]:
				metal(center+Vector3(-side*size*.35,-.06,.108*z),Vector3(.061,.681,.068),BRASS)
		else: knob(center+Vector3(-side*size*.373,-high*.164,.068))
		node = root
	if k==13:
		metal(Vector3(0,lip+.059,d*.947),Vector3(wide+.17,.071,.071),SLATE)
		for side in [-1.,1.]: cylinder(Vector3(side*wide*.36,lip+.042,d*1.102),.091,.041,STEEL,2)

func platform():
	var y := .049 if lvl==0 else -.037
	if lvl>0: y = -.013
	var deep := .064 if lvl<=0 else h
	var base := Vector3(0,y-deep*.5,0)
	box(base,Vector3(w,deep,d),ink,.016)
	if lvl>0: collide(base,Vector3(w,deep,d))
	var count := clampi(ceili(w/.432),2,24)
	var lines := clampi(ceili(d/.513),2,18)
	if k in [20,24,29]:
		var along := k==24
		var n := lines if along else count if k==20 else 3
		for j in n:
			var q := (j+.5)/n-.5
			box(Vector3(0 if along else w*q,y+.011,d*q if along else 0),Vector3(w if along else w/n-.014,.033,d/n-.017 if along else d),ink,.009)
			if k==29:
				box(Vector3(w*(q+.5/n),y+.033,0),Vector3(.041,.01,d),VINE)
				box(Vector3(0,y+.031,d*q),Vector3(w,.012,.037),VINE)
			elif j%2==0:
				for side in [-1.,1.]:
					cylinder(Vector3(w*(side*.436 if along else q),y+.029,d*(q if along else side*.432)),.026,.014,NUT)
	elif k in [21,22,25]:
		count = mini(count,9)
		lines = mini(lines,8)
		for z in lines:
			var n := count+(z%2 if k==21 else 0)
			for i in n:
				var v := Vector3(((i+.5)/n-.5)*w,y+.009,((z+.5)/lines-.5)*d)
				var paint := ink if (z+i)%2==0 or k==21 else CREAM if k==22 else TEA
				box(v,Vector3(w/n-.013,.043,d/lines-.013),paint,.055 if k==25 else .008)
	else:
		for j in range(1,ceili(w/1.289)): box(Vector3(j*1.289-w*.5,y+.008,0),Vector3(.023,.013,d),BRASS if k==26 else DARK)
		for j in range(1,ceili(d/1.256)): box(Vector3(0,y+.009,j*1.256-d*.5),Vector3(w,.013,.022),BRASS if k==26 else DARK)
		if k in [27,28]:
			for j in mini(84,count*lines):
				var p := Vector3(((j%count+.5)/count-.5)*w,y+.018,((floorf(j/float(count))+.5)/lines-.5)*d)
				if k==27: metal(p,Vector3(.209,.029,.047),SLATE,.012,Vector3(.0,.716*signf(1.-(j%2)*2.),0.))
				else: cylinder(p,.07,.016,DARK)
		elif k==26:
			for j in 43: cylinder(Vector3(w*rand0.randf_range(-.47,.47),y+.017,d*rand0.randf_range(-.47,.47)),rand0.randf_range(.02,.051),.016,[CREAM,COPPER,SALT][j%3])

func upper():
	if k in K.STEPS or k==39:
		var rise := K.floor_y(lvl+1)-K.floor_y(lvl) if k in K.STEPS else h
		var length := sqrt(d*d+rise*rise)
		var angle := atan2(rise,d)
		var u := Vector3(.0,rise*.5-.123,.0)
		var slope := Vector3(angle,.0,.0)
		var down := Vector3(.0,-rise*.5,d*.5)
		# Slanted solid under the treads avoids snagging feet on risers.
		box(u,Vector3(w,.183,length),SLATE if k==31 else ink,.029,slope)
		if not preview:
			var slab := S.fixed(root,Vector3.ZERO,WALK)
			S.shape(slab,u+Vector3.UP*.023,Vector3(w,.183,length),slope)
		if k!=39:
			var count := ceili(rise/.218)
			for j in count:
				var v := Vector3(0,(j+.529)*rise/count,d*.5-(j+.5)*d/count)
				box(v,Vector3(w+.017,.093,d/count+.026),ink,.023)
				box(v+Vector3(0,.043,d/count*.416),Vector3(w,.019,.031),BRASS if k==30 else GOLD,.009)
		for side in [-1.,1.]:
			var rail = u+Vector3.RIGHT*(w*.5-.047)*side
			if k==39:
				bulk(rail+Vector3.UP*.12,Vector3(.112,.394,length),SLATE,.029,slope)
				continue
			collide(rail+Vector3.UP*.584,Vector3(.096,.976,length),slope)
			var t := WOOD if k==30 else GOLD
			var start0 = rail+down+Vector3.UP*1.087
			var end0 = rail-down+Vector3.UP*1.087
			plank(start0,end0,.098,t)
			for j in 7:
				var post = start0.lerp(end0,j/6.)
				box(post-Vector3.UP*.54,Vector3(.077,1.103,.079),ink)
				if k==30: ball(post,Vector3.ONE*.146,BRASS,11)
			if k==31: plank(start0-Vector3.UP*.465,end0-Vector3.UP*.465,.055,STEEL)
		return
	if k==32:
		var top := .088 if lvl==0 else .024
		bulk(Vector3.UP*(top-h*.5),Vector3(w,h,d),ink)
		for j in 11:
			box(Vector3(0,top+.005,d*(j-5)/11.),Vector3(w,.042,d/11.-.011),WOOD,.011)
		for side in [-1.,1.]:
			var v := Vector3(side*(w-.1)*.5,.561,0)
			bulk(v+Vector3.UP*.47,Vector3(.114,.121,d),ink)
			collide(v,Vector3(.092,.93,d))
			for i in 6: box(v+Vector3.BACK*d*(i-2.5)*.19,Vector3(.073,1.06,.071),SALT)
		for j in 10: box(Vector3((j-4.5)*(w-.113)/9.,.555,(d-.1)*.5),Vector3(.084,1.056,.085),ink)
		box(Vector3(0,1.063,d*.5),Vector3(w,.114,.142),ink)
		collide(Vector3(0,.533,d*.5),Vector3(w,1.01,.103))
	elif k in [33,34]:
		collide(Vector3.UP*.5*h,Vector3(w,h,d))
		box(Vector3.UP*(h-.048),Vector3(w,.105,d),ink)
		var count := ceili(w/(.363 if k==33 else 1.588))
		for j in count+1: metal(Vector3((j/float(count)-.5)*(w-.061),h*.5,0.),Vector3(.064,h,.074),SLATE)
		if k==34: pane(Vector3.UP*h*.507,Vector3(w-.046,h*.814,.032))
		else: metal(Vector3.UP*.264,Vector3(w,.052,.061))
	elif k in [35,36]:
		if k==35:
			var slant := atan2(h,w*.5)
			var length := sqrt(h*h+w*w*.25)
			for side in [-1.,1.]:
				var rot := Vector3(.0,.0,-side*slant)
				var v := Vector3(side*w*.25,3.347+h*.5,0.)
				bulk(v,Vector3(length,.136,d),ink,.032,rot)
				var count := clampi(ceili(d/.319),2,32)
				for j in count: box(v+Vector3(0,.067,d*((j+.5)/count-.5)),Vector3(length,.109,.089),RED,.035,rot)
			cylinder(Vector3.UP*(h+3.36),.117,d,BRASS,2)
		else:
			var length := sqrt(h*h+d*d)
			var rot := Vector3(atan2(h,d),0.,0.)
			var v := Vector3.UP*(3.319+h*.5)
			collide(v,Vector3(w,.113,length),rot)
			var count := clampi(ceili(w/1.027),1,13)
			for j in count:
				var a := v+Vector3.RIGHT*((j+.5)/count-.5)*w
				pane(a,Vector3(w/count-.063,.091,length)).rotation = rot
				metal(a+Vector3.RIGHT*w*.5/count,Vector3(.082,.167,length),ink,.031,rot)
	else:
		if k==37:
			for x in [-1.,1.]:
				for z in [-1.,1.]:
					var v := Vector3((w-.19)*.5*x,h*.5,(d-.19)*.5*z)
					bulk(v,Vector3(.154,h,.154),ink,.027)
				box(Vector3(x*(w-.19)*.5,h,0),Vector3(.191,.22,d),NUT)
			for i in 9: box(Vector3(0,h+.093,(i-4)*(d-.13)/8.),Vector3(w,.151,.142),ink)
		else:
			var pitch := Vector3(.281,0.,0.)
			collide(Vector3(0,h-.19,0),Vector3(w,.091,d),pitch)
			for i in 11:
				var col := SALT if i%2 else ink
				box(Vector3((i-5)*w/11.,h-.19,0),Vector3(w/11.+.013,.055,d),col,.012,pitch)
				box(Vector3((i-5)*w/11.,h-.19-d*.136-.098,d*.461),Vector3(w/11.+.001,.238,.067),col,.032)
			for x in [-1.,1.]: plank(Vector3(x*w*.451,h-.812,-d*.391),Vector3(x*w*.451,h-.381,d*.421),.068,STEEL)

func garage():
	if k in K.MARKS:
		if k==48:
			metal(Vector3.UP*.09,Vector3(w,.035,d),DARK)
			for j in 26: metal(Vector3((j-12.5)*w/26.,.12,0),Vector3(.062,.038,d),ink)
		elif k==49:
			box(Vector3(0,.113,.38),Vector3(.271,.013,d*.651),ink,.005)
			for side in [-1.,1.]: box(Vector3(.311*side,.116,-.51),Vector3(.241,.012,1.36),ink,.005,Vector3(0,.571*side,0))
		else:
			for side in [-1.,1.]:
				box(Vector3(side*(w-.113)*.5,.106,0),Vector3(.107,.019,d),ink,.005)
			box(Vector3(0,.106,(-d+.112)*.5),Vector3(w,.019,.105),ink,.004)
			if k==44:
				for i in 6: box(Vector3(0,.116,-.37*d+i*.126*d),Vector3(w*.732,.016,.066),ink,.005,Vector3(0,-.32,.0))
			else:
				box(Vector3(0,.121,-.193*d),Vector3(.104,.022,1.27),ink,.005)
				for v in [0.,.52]: box(Vector3(.286,.121,-.193*d-.54+v),Vector3(.619,.022,.103),ink,.005)
				box(Vector3(.547,.121,-.193*d-.274),Vector3(.105,.022,.59),ink,.005)
		return
	if k==K.DECK:
		for x in [-1.,1.]:
			for z in [-1.,1.]:
				var p := Vector3(x*(w-.18)*.5,-2.091,z*(d-.182)*.5)
				metal(p,Vector3(.18,4.317,.181),STEEL)
				metal(p,Vector3(.063,4.294,.219),ink)
			# Place call buttons at the tail end, outside the line between the two cab doors.
			var pad := Vector3(x*(w-.38)*.5,.0,d*.351)
			for y in [.0,-4.25]:
				var pos := pad+Vector3(0,y,.0)
				bulk(pos+Vector3.UP*.518,Vector3(.183,1.141,.317),DARK)
				metal(pos+Vector3.UP*1.031,Vector3(.243,.316,.374),ink)
				ball(pos+Vector3(-x*.117,1.049,.03),Vector3(.08,.143,.143),TEA,9)
		node = S.fixed(root,Vector3.ZERO,0 if preview else WALK)
		rec.deck = node
		rec.moving.append(node)
		bulk(Vector3.DOWN*.083,Vector3(w-.052,.211,d-.047),SLATE,.036)
		metal(Vector3.UP*.038,Vector3(w-.437,.046,d-.317),STEEL)
		for side in [-1.,1.]:
			box(Vector3(side*1.177,.063,0),Vector3(.674,.029,d-.28),DARK)
			for j in 18:
				var v := Vector3((w-.722)*side*.5,.081,(j-8.5)*(d-.46)/18.)
				box(v,Vector3(.301,.027,.167),ink,.009,Vector3(.0,-.519*side,0))
		node = root
	elif k==K.LIFT:
		for x in [-1.,1.]:
			var p := Vector3(x*(w-.377)*.5,h*.5,0.)
			bulk(p,Vector3(.294,h,.641),ink,.052)
			metal(p+Vector3(-x*.15,-.137,0),Vector3(.058,h-.375,.317),STEEL)
			metal(p+Vector3(0,-h*.5+.047,0),Vector3(.615,.119,.983),SLATE)
			box(p+Vector3(.0,-.631,.326),Vector3(.234,.392,.082),GOLD)
		node = S.fixed(root,Vector3.ZERO,0 if preview else WALK)
		rec.deck = node
		rec.moving.append(node)
		for side in [-1.,1.]:
			metal(Vector3((w*.5-.407)*side,.248,.0),Vector3(.308,.541,.736),GOLD)
			bulk(Vector3(1.016*side,.059,0),Vector3(.637,.119,5.141),ink)
			for z in [-1.,1.]:
				plank(Vector3(1.079*side,.101,z*1.646),Vector3(1.722*side,.214,z*.217),.218,GOLD)
				cylinder(Vector3(.876*side,.148,z*1.603),.16,.145,DARK)
		node = root
	elif k==K.CRANE:
		for side in [-1.,1.]:
			for a in [-1.,1.]:
				var pos := Vector3(side*(w-.235)*.5,h*.5,a*(d-.235)*.5)
				bulk(pos,Vector3(.228,h,.225),SLATE)
				for z in 4:
					box(pos+Vector3.UP*(.268+z*.249-h*.5),Vector3(.236,.148,.231),ink,.016)
			bulk(Vector3(side*(w-.239)*.5,h-.22,0),Vector3(.234,.317,d),ink)
		metal(Vector3(0,h-.229,0),Vector3(w,.222,.164),ink)
		var carriage = pivot(Vector3.UP*(h-.493))
		rec.cart = carriage
		metal(Vector3.ZERO,Vector3(.809,.437,.733),ink,.059)
		for a in [-1.,1.]: cylinder(Vector3(.0,.223,.214*a),.137,.457,STEEL,0)
		rec.cable = g.box(carriage,Vector3.DOWN*.437,Vector3(.044,1.,.048),BLACK,.011)
		var hook = g.group(carriage,Vector3.DOWN)
		rec.hook = hook
		node = hook
		cylinder(Vector3.ZERO,.157,.223,GOLD,2)
		ring(Vector3.DOWN*.19,.188,SLATE,2,.065)
		for i in [-1.,1.]: box(Vector3(i*.07,.0,.122),Vector3(.051,.225,.025),DARK,.012,Vector3(0,0,.457))
		node = root
	elif k==45:
		bulk(Vector3.UP*.084,Vector3(w,h,d),ink,.059)
		for x in [-1.,1.]: box(Vector3(x*.571,.154,.039),Vector3(.357,.027,d+.026),GOLD)
	elif k==46:
		bulk(Vector3(-w*.412,h*.5,0),Vector3(.414,h,.41),GOLD,.059)
		hinge(Vector3(-w*.402,h*.818,.07),Vector3.ZERO,Vector3(0,0,1.46))
		bulk(Vector3(w*.432,0,0),Vector3(w*.877,.145,.167),SALT)
		for j in 6: box(Vector3(.292+j*w*.138,0,.0),Vector3(.262,.15,.179),RED,.012)
		node = root
	else:
		bulk(Vector3.UP*h*.5,Vector3(w,h,d),ink,.113)
		metal(Vector3(0,h*.717,d*.51),Vector3(.47,.451,.053),DARK)
		box(Vector3(0,h*.717,d*.56),Vector3(.342,.203,.026),COLD)
		ring(Vector3(w*.526,h*.483,.0),.315,DARK,0)
		box(Vector3(.321,.947,.149),Vector3(.109,.411,.159),GOLD,.033,Vector3(-.214,0,0))

func pool_surface(pos: Vector3,width: float,depth: float):
	var top = pane(pos,Vector3(width,.034,depth),"53b9d5" if k!=51 else "89b5b5")
	if not preview:
		var material := ShaderMaterial.new()
		material.shader = preload("res://valley/bath.gdshader")
		material.set_shader_parameter("grain",preload("res://village/surfaces.gd").noise_texture())
		material.set_shader_parameter("steamy",k in [51,52])
		top.material_override = material

func garden():
	if k in K.WELLS:
		var rough := WOOD if k==51 else SALT
		var base := Vector3.UP*.058
		box(base,Vector3(w,.114,d),ink,.07)
		bulk(Vector3(-w*.5+.081,h*.5,0),Vector3(.162,h,d),ink,.044)
		bulk(Vector3(w*.5-.081,h*.5,0),Vector3(.162,h,d),ink,.044)
		bulk(Vector3(0,h*.5,-d*.5+.081),Vector3(w-.314,h,.166),ink,.044)
		# One lowered entry with stone steps instead of a closed box.
		var half := minf(w*.314,.835)
		for side in [-1.,1.]:
			var v := Vector3(side*(w*.25+.5*half),h*.5,d*.5-.081)
			bulk(v,Vector3(w*.5-half,h,.163),ink,.04)
			box(v+Vector3.UP*h*.5,Vector3(w*.5-half+.021,.082,.214),rough)
			box(Vector3(side*(w-.164)*.5,h,0),Vector3(.237,.082,d),rough)
		box(Vector3(.0,h,-(d-.161)*.5),Vector3(w,.083,.236),rough)
		# The shallow entry has two opposing ramps inside the footprint.
		# A 1.18 m sheer step would be taller than the normal jump.
		var reach := minf(d*.45,1.687)
		var threshold := minf(h*.64,reach*.292)
		var count := 6
		for j in count:
			var dz := reach/count
			var y := threshold*(1.-absf((j+.5)*2./count-1.))+.033
			box(Vector3(0,.5*y,d*.5-dz*(j+.5)),Vector3(2.*half,y,dz+.006),rough)
		for side in [-1.,1.]:
			var slope = side*atan2(threshold,reach*.5)
			collide(Vector3(0,threshold*.5-.047,d*.5-reach*.5+side*reach*.25),Vector3(half*2.,.083,Vector2(reach*.5,threshold).length()),Vector3(slope,0,0))
		if h>.64:
			pane(Vector3(0,h*.5,d*.5-.077),Vector3(2.*half,h-.111,.052),COLD)
		for j in 6: box(Vector3(-w*.29+j*w*.116,.125,-.041*d),Vector3(.041,.014,d*.819),rough,.004)
		pool_surface(Vector3.UP*(h-.104),w-.268,d-.263)
		rec.bathe = h-.088
		if k==50:
			for side in [-1.,1.]:
				for j in 14:
					cylinder(Vector3(side*w*.192,h-.081,d*(j-6.5)/16.),.056,d*.053,RED if j%2 else SALT,2)
		elif k in [51,52]:
			for side in [-1.,1.]:
				bulk(Vector3(side*w*.371,h*.214,0),Vector3(.294,.366*h,d-.371),CREAM)
				light(Vector3(side*.32,h-.218,-d*.31),2.31,"89e8f4",.86)
			for i in 26:
				var a := 2.363*i
				ball(Vector3(w*.329*cos(a),h-.093,d*.293*sin(a)),Vector3(.121,.057,.118),COLD,9)
		return
	match k:
		54:
			for j in 5:
				var v := Vector3(0,.199+j*.33,-j*.131+.211)
				box(v,Vector3(1.682-j*.107,.541,.68),SLATE if j%2 else STEEL,.159)
				pool_surface(v+Vector3(0,.272,.25),1.17-.147*j,.262)
				for i in 5: box(v+Vector3((i-2)*.153,.086,.386),Vector3(.115,.421,.076),SKY,.031)
			leaves(Vector3(-.61,1.312,-.227),.487,7,true)
		55:
			cylinder(Vector3.UP*.539,.091,1.081,ink)
			cylinder(Vector3(0,1.087,.137),.087,.338,BRASS,2)
			cylinder(Vector3(0,.981,.266),.086,.195,BRASS)
			box(Vector3(0,1.196,0),Vector3(.289,.081,.072),RED)
		56:
			bulk(Vector3.UP*.064,Vector3(w,.128,d),ink)
			bulk(Vector3(0,h*.47,-d*.426),Vector3(w,h*.942,.111),ink)
			for i in 8: box(Vector3((i-3.5)*.134,1.077,-.428),Vector3(.126,2.047,.041),WOOD)
			cylinder(Vector3(0,1.27,-.305),.042,1.933,STEEL)
			cylinder(Vector3(0,2.194,-.075),.051,.476,STEEL,2)
			cylinder(Vector3(0,2.137,.13),.182,.049,STEEL)
			knob(Vector3(0,.939,-.263))
			return
		57:
			cylinder(Vector3.UP*.171,.943,.342,ink)
			cylinder(Vector3.UP*.355,.871,.046,SKY)
			cylinder(Vector3.UP*.691,.196,1.143,ink)
			cylinder(Vector3.UP*1.115,.552,.144,ink)
			ball(Vector3.UP*1.441,Vector3.ONE*.326,BRASS)
			for i in 8:
				var v := Vector3(sin(i*PI*.25),0,cos(i*PI*.25))
				plank(Vector3.UP*1.123+v*.506,Vector3.UP*.389+v*.642,.046,SKY)
		58:
			cylinder(Vector3.UP*1.203,.047,2.418,WOOD)
			cylinder(Vector3.UP*.077,.328,.154,DARK)
			for j in 5: cylinder(Vector3.UP*(2.251+j*.081),1.293-j*.244,.097,ink if j%2==0 else SALT)
			collide(Vector3.UP*1.121,Vector3(.133,2.23,.137))
			return
		59:
			feet(w,1.112,d,STEEL,.051)
			for j in 2:
				cylinder(Vector3(0,1.092-j*.297,(j-.5)*.397),.028,.947,STEEL,0)
				box(Vector3((j-.5)*.362,.729-j*.174,(j-.5)*.391),Vector3(.436,.694,.105),RED if j else SALT,.041)
	collide(Vector3.UP*h*.5,Vector3(w,h,d))
