extends "res://valley/room_kit.gd"
## Artisan equipment and neighborhood decorations, each built in its own
## frame, with no texture or palette variants counted as extra pieces.
func build():
	if k<100: return super.build()
	if k in [140,150,153,154]:
		for side in [-1.,1.]: collide(Vector3(side*(w-.139)*.5,h*.49,0),Vector3(.138,h*.98,d*.767))
	elif k!=139:
		collide(Vector3.UP*h*.47,Vector3(w*.929,h*.937,d*.907))
	if k<110: tools()
	elif k<120: hobby()
	elif k<130: lamp()
	elif k<140: comfort()
	elif k<150: plants()
	else: festival()

func tools():
	match k:
		100:
			stand(w,.966,d,ink,SLATE)
			for x in [-.321,.171]:
				metal(Vector3(x,1.137,.126),Vector3(.213,.34,.472),TEA)
				metal(Vector3(x,1.322,.126),Vector3(.232,.059,.487),STEEL)
			cylinder(Vector3(.147,1.119,.192),.071,1.132,DARK,0)
			cylinder(Vector3(.702,1.124,.192),.039,.417,BRASS)
			for j in 5: box(Vector3((j-2)*.262,.468,-.342),Vector3(.137,.618,.107),NUT)
		101:
			metal(Vector3.UP*.096,Vector3(w,.159,d),SLATE)
			cylinder(Vector3(0,.873,-.247),.091,1.49,STEEL)
			box(Vector3(0,1.504,0),Vector3(.647,.372,.739),ink,.082)
			cylinder(Vector3(0,1.198,.157),.116,.274,DARK)
			cylinder(Vector3(0,.952,.157),.041,.371,STEEL)
			metal(Vector3(0,.619,.06),Vector3(w*.816,.116,d*.772),SLATE)
			ring(Vector3(.328,1.473,.0),.206,BRASS,0,.038)
		102:
			feet(w*.93,.785,d*.92,SLATE,.177)
			metal(Vector3.UP*.764,Vector3(w,.187,d),ink)
			for x in [-1.,1.]:
				metal(Vector3(.681*x,1.051,.0),Vector3(.432,.451,.647),ink)
				cylinder(Vector3(x*.474,1.123,.025),.19,.164,SLATE,0)
			cylinder(Vector3(0,1.118,.012),.118,.926,STEEL,0)
			ring(Vector3(.242,.715,.453),.156,GOLD,2)
		103:
			feet(w*.849,.638,d*.86,DARK)
			box(Vector3.UP*.621,Vector3(w,.145,d),ink)
			cylinder(Vector3(-.217,.848,.0),.323,.069,STEEL,0)
			cylinder(Vector3(-.217,.848,.0),.088,.147,RED,0)
			box(Vector3(.16,.767,-.31),Vector3(w*.66,.214,.117),SLATE)
		104:
			feet(w*.682,.244,d*.486,DARK)
			ball(Vector3.UP*.497,Vector3(1.489,.832,.861),ink,18)
			box(Vector3.UP*.944,Vector3(.939,.148,.521),SLATE)
			for j in 2:
				cylinder(Vector3((j-.5)*.398,1.141,.0),.193,.427,STEEL)
				for z in 4: cylinder(Vector3((j-.5)*.398,1.057+.08*z,.0),.221,.041,DARK)
			ring(Vector3(.63,.866,.0),.188,BRASS,2)
		105:
			metal(Vector3.UP*.212,Vector3(w,.16,d),DARK)
			for j in [-1.,1.]:
				cylinder(Vector3(0,.209,.316*j),.206,.114,DARK,2)
				cylinder(Vector3(0,.209,.38*j),.068,.089,STEEL,2)
			cylinder(Vector3(-.312,.757,0),.185,.957,TEA)
			cylinder(Vector3(-.312,1.262,0),.126,.18,BRASS)
			box(Vector3(.179,.621,.0),Vector3(.509,.659,.604),ink,.049)
			for i in 6: metal(Vector3(.174,.421+.051*i,.31),Vector3(.38,.026,.039),DARK)
			ring(Vector3(.141,.617,.367),.227,DARK,2)
		106:
			feet(w,h,d*.827,ink,.095)
			for j in 2:
				box(Vector3.UP*(.138+j*.916),Vector3(w,.109,d),SLATE)
				for x in 5:
					var v := Vector3((x-2)*.321,.582+j*.916,.0)
					ring(v,.393,DARK,0,.186)
					for i in [-1.,1.]: ring(v+Vector3.RIGHT*i*.064,.389,BLACK,0,.15)
		107:
			feet(w,.68,d*.949,SLATE,.103)
			for side in [-1.,1.]: metal(Vector3(side*(w*.5-.07),.682,0),Vector3(.141,.183,d),ink)
			for i in 8: cylinder(Vector3(.0,.782,(i-3.5)*.151),.071,w-.164,STEEL,0)
		108:
			trunk(Vector3.UP*h*.5,Vector3(w,h,d),ink,3)
			for i in 12:
				var v := Vector3((i%3-1)*.404,.224+floorf(i/3.)*.343,.151)
				box(v,Vector3(.367,.211,.247),TEA if i%2 else GOLD)
				box(v+Vector3.BACK*.128,Vector3(.144,.079,.023),SALT)
		109:
			feet(w,.226,d,DARK)
			box(Vector3(0,1.044,-.051),Vector3(w,h-.16,.132),ink)
			for j in 5:
				var x := (j-2)*.334
				plank(Vector3(x,1.294,.131),Vector3(x+.115,.412+j*.074,.13),.066,WOOD)
				if j%2: metal(Vector3(x,1.321,.139),Vector3(.253,.157,.112),DARK)
				else: ring(Vector3(x,1.293,.113),.109,STEEL,2,.047)
			box(Vector3(0,1.764,.059),Vector3(w,.11,.34),SLATE)

func hobby():
	match k:
		110:
			stand(w,.754,d,NUT)
			box(Vector3(0,.936,-.028),Vector3(1.307,.373,.596),ink,.074)
			for i in [-1.,1.]:
				cylinder(Vector3(.484*i,.955,.295),.146,.059,SLATE,2)
				ring(Vector3(.484*i,.955,.336),.131,BRASS,2)
			box(Vector3(0,1.041,.303),Vector3(.521,.107,.095),SKY)
			for j in 5: knob(Vector3((j-2)*.094,.882,.281),.033)
			plank(Vector3(-.491,1.086,0),Vector3(.371,1.36,0),.022,STEEL)
		111:
			cylinder(Vector3.UP*.238,.038,.476,DARK)
			cylinder(Vector3.UP*.05,.231,.091,SLATE)
			for j in 2: ball(Vector3(0,.527+j*.423,.0),Vector3(.647-j*.144,.617,.412),ink)
			box(Vector3(0,1.149,.111),Vector3(.148,.986,.131),NUT)
			for i in 4: plank(Vector3(.023*(i-1.5),.322,.211),Vector3(.022*(i-1.5),1.601,.206),.012,SALT)
			for side in [-1.,1.]: cylinder(Vector3(.101*side,1.552,.123),.053,.139,DARK,0)
		112:
			cylinder(Vector3(0,.467,.0),.426,.53,ink,2)
			cylinder(Vector3(0,.467,.285),.394,.053,CREAM,2)
			for side in [-1.,1.]:
				var q := Vector3(side*.542,.754,.039)
				cylinder(q,.264,.334,ink)
				cylinder(q+Vector3.UP*.182,.265,.054,SALT)
				cylinder(Vector3(.681*side,.633,-.212),.038,1.266,STEEL)
				cylinder(Vector3(.681*side,1.282,-.212),.246,.031,BRASS)
		113:
			box(Vector3.UP*.379,Vector3(w,h-.075,d),ink,.064)
			for i in 10: box(Vector3((i-4.5)*.051,.384,0),Vector3(.021,.712,d+.049),BLACK)
			for j in 10:
				box(Vector3(.363,.088+j*.063,d*.511),Vector3(.172,.061,.043),SALT)
				if j%3: box(Vector3(.408,.122+j*.063,d*.579),Vector3(.087,.029,.045),DARK)
			for j in 4: knob(Vector3(-.38,.176+j*.108,.231),.038)
		114:
			feet(w,h,d,NUT,.07)
			box(Vector3.UP*1.61,Vector3(w,.094,d),WOOD)
			for j in 4:
				var a := Vector3((j-1.5)*.264,.996,.0)
				cylinder(a,.051,1.147-j*.139,BRASS)
				for i in 3: cylinder(a-Vector3.UP*(.503-j*.069-.045*i),.121-i*.029,.061,ink)
				for i in 4: cylinder(a+Vector3(0,.054*i,.081),.017,.124,SALT,2)
		115:
			feet(w,.671,d,NUT,.086)
			box(Vector3.UP*.66,Vector3(w,.116,d),ink)
			cylinder(Vector3.UP*.288,.343,.089,NUT)
			cylinder(Vector3.UP*.763,.376,.086,CREAM)
			ball(Vector3.UP*.935,Vector3(.33,.292,.289),COPPER)
			ring(Vector3.UP*1.047,.139,WOOD)
		116:
			feet(w,h,d,ink,.114)
			for y in [.399,1.016,1.833]: cylinder(Vector3.UP*y,.072,w,WOOD,0)
			for i in 21: plank(Vector3((i-10)*.057,.378,.056),Vector3((i-10)*.057,1.849,-.046),.018,[TEA,GOLD,RED,CREAM][i%4])
			for j in 9: box(Vector3(0,.467+.052*j,.067),Vector3(1.201,.048,.038),TEA if j%4 else SALT)
		117:
			for i in 3: plank(Vector3(0,1.363,.0),Vector3(sin(i*TAU/3.)*.44,.016,cos(i*TAU/3.)*.396),.064,STEEL)
			box(Vector3(0,1.562,-.113),Vector3(.652,.438,.412),ink,.056)
			cylinder(Vector3(0,1.583,.148),.188,.307,BLACK,2)
			cylinder(Vector3(0,1.583,.316),.134,.045,TEA,2)
			box(Vector3(-.171,1.811,-.098),Vector3(.184,.091,.106),SALT)
		118:
			stand(w,.899,d,NUT)
			box(Vector3(0,1.1,0),Vector3(w,.076,d),ink,.019,Vector3(.438,0,0))
			for j in 36:
				var z := (j%4-1.5)*.202
				box(Vector3((floorf(j/4.)-4)*.173,1.181-z*.47,z),Vector3(.158,.078,.187),BRASS if j%5==0 else NUT,.016,Vector3(.438,0,0))
		119:
			trunk(Vector3.UP*h*.5,Vector3(w,h,d),ink,2)
			for i in 9:
				var v := Vector3((i%3-1)*.374,.257+floorf(i/3.)*.554,.068)
				var tone: String = [CREAM,TEA,RED,SALT][i%4]
				ball(v,Vector3(.305,.395,.299),tone,14)
				ring(v+Vector3.UP*.163,.104,tone,1,.044)

func lamp():
	var glow := COLD if k in [120,122,125,126,129] else LAMP
	var pos := Vector3(0,h*.794,0)
	if k not in [124,127,128]:
		cylinder(Vector3.UP*.054,minf(w,d)*.458,.097,SLATE)
		cylinder(Vector3.UP*h*.46,.052,h*.899,ink)
	match k:
		120:
			for j in 5:
				var v := Vector3((j-2)*.228,1.912+.088*cos(j*3.),0)
				ball(v,Vector3(.469,.476,.51),COLD if j%2 else SALT,14)
			for j in 3:
				plank(Vector3((j-1)*.384,1.831,0),Vector3((j-1)*.384,1.356+.129*j,0),.018,ink)
				ball(Vector3((j-1)*.384,1.347+.131*j,0),Vector3.ONE*.089,GOLD,11)
		121:
			plank(Vector3.UP*1.129,Vector3(.198,1.525,-.129),.068,SLATE)
			cylinder(Vector3(.188,1.424,-.111),.177,.193,ink)
			ball(Vector3(.184,1.323,-.111),Vector3.ONE*.21,LAMP,14)
		122:
			cylinder(Vector3(0,1.835,0),.314,.167,ink,2)
			cylinder(Vector3(0,1.835,.098),.281,.049,SALT,2)
			for j in 12:
				var a := PI*j/6.
				box(Vector3(sin(a)*.236,1.834+.236*cos(a),.129),Vector3(.016,.049,.024),DARK,.005,Vector3(0,0,-a))
			plank(Vector3(0,1.834,.143),Vector3(.116,1.907,.143),.028,RED)
			plank(Vector3(0,1.837,.143),Vector3(.034,1.646,.143),.019,BLACK)
		123:
			cylinder(Vector3.UP*.554,.108,.572,ink)
			for j in 4: cylinder(Vector3.UP*(.333+j*.113),.115,.071,SALT)
			cylinder(Vector3.UP*.871,.191,.238,LAMP)
			cylinder(Vector3.UP*.979,.222,.066,ink)
		124:
			feet(w,h,d,ink,.051)
			box(Vector3.UP*.589,Vector3(w-.051,.979,d-.051),CREAM)
			for j in 5: box(Vector3.UP*(.137+j*.227),Vector3(w,.042,d),NUT)
		125:
			var v := Vector3(0,.241,0)
			for j in 23:
				var b := Vector3(.148*sin(j*.571),.264+j*.073,.157*cos(j*.571))
				plank(v,b,.061,ink if j%3 else SALT)
				v = b
		126:
			cylinder(pos,.267,.361,ink,2)
			cylinder(pos+Vector3.BACK*.183,.218,.038,COLD,2)
			for i in 5: metal(pos+Vector3((i-2)*.077,0,.212),Vector3(.017,.387,.032),DARK)
		127:
			trunk(Vector3.UP*.686,Vector3(w,1.247,d),ink)
			box(Vector3.UP*1.318,Vector3(w+.11,.166,d+.041),CREAM)
			cylinder(Vector3.UP*1.751,.223,.948,SLATE)
			for i in 7:
				ball(Vector3((i-3)*.138,.4+.063*(i%3),.17),Vector3(.146,.523,.186),GOLD if i%3 else COPPER)
			pos = Vector3(0,.646,.383)
		128:
			cylinder(Vector3.UP*.456,.382,.899,ink)
			cylinder(Vector3.UP*.582,.395,.418,GOLD)
			for j in 12:
				var a := j*TAU/12
				cylinder(Vector3(sin(a)*.398,.586,cos(a)*.398),.014,.536,DARK)
			cylinder(Vector3.UP*.962,.416,.108,SLATE)
		129:
			box(Vector3.UP*1.594,Vector3(1.336,.139,.138),SLATE)
			for a in [-1.,1.]:
				metal(Vector3(.371*a,1.822,0),Vector3(.616,.393,.211),ink,.049)
				box(Vector3(.371*a,1.823,.121),Vector3(.509,.334,.046),SALT)
				for j in 4: box(Vector3(.371*a+(j-1.5)*.11,1.821,.152),Vector3(.036,.316,.021),COLD)
	var bulb = ball(pos+Vector3.BACK*.061,Vector3.ONE*.114,glow,11)
	rec.bulb = bulb
	light(pos+Vector3.BACK*d*.437,6.413,glow,1.936)

func eyes(pos: Vector3,dist: float):
	for a in [-1.,1.]: ball(pos+Vector3.RIGHT*a*dist,Vector3(.053,.089,.053),DARK,11)
	ball(pos+Vector3(0,-.065,.012),Vector3(.079,.05,.075),NUT,11)

func comfort():
	match k:
		130:
			ball(Vector3.UP*.651,Vector3(w,1.079,d),ink,22)
			cylinder(Vector3.UP*1.127,.276,.376,TEA)
			for x in [-.37,.37]:
				ring(Vector3(x,.672,.521),.192,BRASS,2,.051)
				cylinder(Vector3(x,.672,.517),.143,.054,SKY,2)
			for j in [-1.,1.]: box(Vector3(j*.644,.237,-.116),Vector3(.297,.152,.766),RED)
		131:
			feet(w,h,d*.864,NUT)
			box(Vector3.UP*.471,Vector3(w,.898,d),ink)
			for j in 9:
				box(Vector3((j-4)*.172,1.637,.0),Vector3(.179,.221,d),ink if j%2 else CREAM)
			for j in 2:
				var v := Vector3((j-.5)*.561,1.231,.041)
				ball(v,Vector3(.316,.321,.328),GOLD if j else SALT)
				eyes(v+Vector3.BACK*.15,.076)
				box(v-Vector3.UP*.249,Vector3(.26,.217,.158),TEA if j else PETAL)
		132:
			cylinder(Vector3.UP*.331,.386,.662,ink)
			ball(Vector3.UP*.928,Vector3.ONE*.762,COLD,18)
			for j in 21:
				var a := j*2.4
				ball(Vector3(sin(a)*.272,.798+j*.013,cos(a)*.271),Vector3.ONE*.142,[GOLD,SALT,RED,TEA][j%4],10)
			cylinder(Vector3.UP*1.294,.259,.082,ink)
			knob(Vector3(.0,.414,.398),.092)
			box(Vector3(.0,.171,.394),Vector3(.298,.181,.067),BLACK)
		133:
			box(Vector3.UP*.314,Vector3(w,.57,d),ink,.179)
			pane(Vector3.UP*.603,Vector3(w-.148,.042,d-.11),SKY)
			for j in 11:
				ball(Vector3(.471*sin(j),.612+.17*sin(j*.72),.282*cos(j)),Vector3.ONE*.151,SALT)
			for side in [-1.,1.]: cylinder(Vector3(w*.49*side,.696,.0),.039,.211,STEEL)
		134:
			box(Vector3(0,h*.5,-.292),Vector3(w,h,.121),ink)
			for j in 5:
				var x := .366 if j%2 else -.366
				box(Vector3(x,.273+j*.415,.013),Vector3(.827,.119,d),CREAM)
				cylinder(Vector3(x,.139+j*.415,.115),.095,.286,NUT)
		135:
			feet(w*.821,1.416,d*.356,ink,.105,0.,Vector3(0,0,-.637))
			box(Vector3(0,1.41,-.781),Vector3(w*.934,.135,d*.331),GOLD)
			box(Vector3(0,.756,.312),Vector3(.911,.142,2.15),ink,.064,Vector3(.679,0,0))
			for j in 6: cylinder(Vector3(.0,.192+j*.247,-1.072),.047,1.107,[GOLD,TEA,RED][j%3],0)
		136:
			for side in [-1.,1.]:
				box(Vector3(.266*side,.113,.0),Vector3(.082,.094,1.341),NUT)
				for edge in [-1.,1.]: plank(Vector3(.266*side,.136,.442*edge),Vector3(0,.669,.283*edge),.099,ink)
			ball(Vector3.UP*.633,Vector3(.418,.391,1.041),ink)
			ball(Vector3(0,.944,.444),Vector3(.285,.411,.429),WOOD)
			cylinder(Vector3(.0,.856,.387),.052,.687,TEA,0)
		137:
			ball(Vector3.UP*.371,Vector3(w,.729,d),ink)
			ball(Vector3(0,.749,.115),Vector3(.837,.655,.76),SALT)
			for a in [-1.,1.]: ball(Vector3(.311*a,.948,.071),Vector3.ONE*.235,ink)
			eyes(Vector3(0,.765,.478),.127)
		138:
			cylinder(Vector3.UP*.924,.308,1.474,ink)
			for j in 4: cylinder(Vector3.UP*(1.628+j*.098),.333-.078*j,.121,RED)
			cylinder(Vector3(0,1.143,.297),.139,.101,TEA,2)
			ring(Vector3(0,1.143,.361),.159,BRASS,2)
			for a in [-1.,1.]: box(Vector3(.357*a,.358,.0),Vector3(.141,.697,.373),TEA,.061)
		139:
			chest()
			for i in [-1.,1.]:
				for side in [-1.,1.]: cylinder(Vector3(i*.446,.128,.373*side),.122,.095,DARK,2)

func plants():
	match k:
		140:
			for side in [-1.,1.]:
				var x = side*(w-.181)*.5
				for z in [-1.,1.]: box(Vector3(x,1.073,.326*z),Vector3(.102,2.258,.107),WOOD)
				for j in 7: box(Vector3(x,.324+j*.293,.0),Vector3(.082,.057,.757),NUT)
			box(Vector3.UP*2.256,Vector3(w,.162,.792),WOOD)
			for j in 9:
				var a := Vector3((j-4)*.295,2.344,.159*cos(j))
				leaves(a,.36,5)
				if j%2==0:
					for i in 3: ball(a+Vector3(.092*sin(i*3.1),-.182-i*.066,.291),Vector3(.179,.166,.168),"755387",9)
		141:
			stand(w,.281,d,NUT)
			for j in 3:
				var a := Vector3((j-1)*.523,.671,0)
				ball(a,Vector3(.513,.728,.612),ink)
				cylinder(a+Vector3.UP*.326,.177,.124,COPPER)
				cylinder(a+Vector3.UP*.411,.207,.067,NUT)
		142:
			for j in 3:
				var p := Vector3(0,.268+j*.363,(1-j)*.236)
				box(p*.5,Vector3(w,p.y,.251),WOOD)
				box(p,Vector3(w,.191,.264),ink)
				for i in 5: leaves(p+Vector3(.271*(i-2),.157,0),.216,4,j==2)
		143:
			box(Vector3.UP*.573,Vector3(.191,1.143,.153),NUT)
			box(Vector3.UP*1.196,Vector3(w,.453,d),ink,.099)
			box(Vector3(0,1.236,.337),Vector3(.431,.066,.049),BLACK)
			knob(Vector3(0,1.081,.341))
			plank(Vector3(.368,1.024,.07),Vector3(.368,1.51,.07),.041,BRASS)
			box(Vector3(.365,1.446,.15),Vector3(.036,.147,.228),GOLD)
		144:
			cylinder(Vector3.UP*.781,.109,1.549,NUT)
			box(Vector3.UP*1.456,Vector3(.791,.432,.622),ink)
			cylinder(Vector3(0,1.482,.325),.11,.053,BLACK,2)
			for a in [-1.,1.]: box(Vector3(a*.231,1.789,.0),Vector3(.559,.086,d),TEA,.027,Vector3(0,0,-a*.391))
			cylinder(Vector3(0,1.307,.397),.028,.264,WOOD,2)
		145:
			cylinder(Vector3.UP*.889,.154,1.781,NUT)
			cylinder(Vector3.UP*.413,1.061,.103,WOOD)
			for j in 13:
				var a := Vector3(.826*cos(j*2.4),2.324+.129*sin(j),.773*sin(j*2.4))
				ball(a,Vector3(.883,.827,.891),ink if j%3 else VINE)
				plank(Vector3.UP*1.496,a,.103,WOOD)
				plank(a,a-Vector3.UP*(.51+j%4*.164),.079,ink)
		146:
			box(Vector3.UP*.213,Vector3(w,.399,d),ink,.133)
			for i in 15:
				var stone := Vector3(.408*cos(i*2.11),.453+(i%3)*.098,.201*sin(i*1.713))
				ball(stone,Vector3(.359,.241,.263),[SLATE,STEEL,CREAM][i%3],11)
			ring(Vector3.UP*.486,.381,WOOD,2)
		147:
			ball(Vector3.UP*.217,Vector3(w,.319,d),ink)
			ball(Vector3(-.089,.471,.0),Vector3(.65,.617,.608),WOOD)
			ring(Vector3(-.087,.452,.246),.19,NUT,2)
			for side in [-1.,1.]:
				var eye := Vector3(.342,.752,.141*side)
				plank(Vector3(.299,.341,.0),eye,.064,ink)
				ball(eye,Vector3.ONE*.112,BLACK)
		148:
			stand(w,.416,d,WOOD)
			for side in [-1.,1.]:
				ring(Vector3(.0,1.031,side*.314),.701,ink,2,.141)
				box(Vector3(0,.693,side*.423),Vector3(.166,1.088,.141),NUT)
			for i in 12:
				var a := PI*i/6.
				var v := Vector3(.658*sin(a),1.031+.658*cos(a),0)
				box(v,Vector3(.262,.101,.761),WOOD,.014,Vector3(0,0,-a))
				plank(Vector3.UP*1.031,v,.072,NUT)
		149:
			box(Vector3.UP*.556,Vector3(w*.736,.417,.719),ink,.076)
			for side in [-1.,1.]:
				ring(Vector3(-.452,.321,side*.41),.311,NUT,2,.069)
				plank(Vector3(.0,.391,.302*side),Vector3(.942,.682,.358*side),.082,WOOD)
			for j in 5: leaves(Vector3(.202*(j-2),.836,.032),.298,4,true)

func festival():
	match k:
		150,151,154:
			bulk(Vector3.UP*.471,Vector3(w*.941,.916,d),ink)
			for a in [-1.,1.]:
				box(Vector3((w-.152)*a*.5,h*.5,0),Vector3(.132,h,.121),NUT)
				if k==151: ring(Vector3(.51*a,.306,d*.508),.304,SLATE,2,.083)
			box(Vector3.UP*.948,Vector3(w,.086,d),CREAM)
			if k==150:
				box(Vector3.UP*(h-.229),Vector3(w,.407,d),ink,.056)
				for j in 7: ball(Vector3((j-3)*.238,h-.187,d*.519),Vector3.ONE*.124,LAMP,11)
				frame(Vector3(0,1.592,.108),w*.73,1.081,.119,WOOD)
				metal(Vector3(.36,1.079,.249),Vector3(.317,.169,.373))
			else:
				for j in 9: box(Vector3((j-4)*w/9.,h-.146,.0),Vector3(w/9.+.009,.132,d+.144),SALT if j%2 else ink,.041,Vector3(.209,0.,0.))
				for j in 7:
					var v := Vector3((j-3)*.236,1.082,0.)
					if k==151:
						cylinder(v,.087,.172,TEA)
						ball(v+Vector3.UP*.102,Vector3.ONE*.174,PETAL if j%2 else SALT)
					else:
						box(v,Vector3(.206,.244,.312),[GOLD,VINE,RED][j%3])
		152:
			feet(w*.822,h,d*.408,NUT,.102)
			box(Vector3.UP*1.391,Vector3(w,1.312,.151),ink)
			frame(Vector3.UP*1.391,w,1.312,.194,WOOD,.086)
			for j in 6:
				var v := Vector3((j%3-1)*.634,1.117+floorf(j/3.)*.576,.09)
				box(v,Vector3(.503,.46,.021),SALT if j%2 else CREAM,.01,Vector3(0,0,sin(j)*.076))
				for a in 4: box(v+Vector3(0,(a-1.5)*.066,.016),Vector3(.306,.018,.01),TEA,.004)
				knob(v+Vector3.UP*.181,.031)
		153:
			frame(Vector3.UP*h*.5,w,h,.211,ink,.169)
			for side in [-1.,1.]:
				box(Vector3((w-.243)*.5*side,.082,0),Vector3(.33,.145,d),WOOD)
				for j in 7: ball(Vector3((w-.139)*.5*side,.258+j*.31,.121),Vector3.ONE*.091,LAMP,11)
			for j in 7: ball(Vector3((j-3)*.257,h,.047),Vector3(.351,.263,.284),PETAL if j%2 else SALT)
		155:
			for j in 3:
				var v := Vector3((j-1)*.472,.31+.1*j,0)
				box(v,Vector3(.44,v.y*2,d),ink)
				box(v*Vector3(1,2,1)+Vector3.UP*.128,Vector3(.322,.253,.33),[RED,TEA,GOLD][j])
				box(v*Vector3(1,2,1)+Vector3.UP*.129,Vector3(.048,.261,.343),CREAM)
		156:
			stand(w,.943,d,ink)
			for side in [-1.,1.]:
				var v := Vector3(side*.347,1.307,.0)
				cylinder(v,.214,.54,GOLD if side>0 else PETAL)
				cylinder(v+Vector3.UP*.284,.231,.086,SALT)
				knob(v+Vector3(0,-.129,.196))
				cylinder(v-Vector3.UP*.329,.241,.114,SLATE)
		157:
			for i in [-1.,1.]:
				var v := Vector3(0,.776,.17*i)
				box(v,Vector3(w,1.37,.101),ink,.041,Vector3(-.213*i,0.,0.))
				box(v+Vector3.BACK*(i*.064),Vector3(w-.124,1.206,.033),DARK,.014,Vector3(-.213*i,0.,0.))
				for j in 5: box(v+Vector3(.0,.362-.167*j,(.031+j*.037)*i),Vector3(.373+.11*sin(j),.042,.031),CREAM)
			cylinder(Vector3.UP*1.449,.067,w,BRASS,0)
		158:
			metal(Vector3.UP*.349,Vector3(.12,.71,.104),SLATE)
			cylinder(Vector3.UP*.059,.357,.119,DARK)
			box(Vector3.UP*1.225,Vector3(w,1.151,d),ink,.068)
			for j in 2:
				var v := Vector3(0,.979+j*.501,.377)
				cylinder(v,.249-.062*j,.089,BLACK,2)
				ring(v+Vector3.BACK*.049,.236-.056*j,BRASS,2,.036)
				cylinder(v+Vector3.BACK*.067,.084,.033,STEEL,2)
		159:
			cylinder(Vector3.UP*.373,.365,.745,ink)
			cylinder(Vector3.UP*.768,.618,.114,SALT)
			for j in 3:
				var v := Vector3.UP*(.926+j*.165)
				cylinder(v,.536-j*.118,.188,CREAM)
				cylinder(v+Vector3.UP*.041,.544-j*.118,.067,PETAL)
			for a in [-1.,1.]:
				cylinder(Vector3(.106*a,1.384,0),.032,.168,TEA)
				ball(Vector3(.106*a,1.503,0),Vector3(.051,.104,.061),GOLD,11)
			light(Vector3.UP*1.562,2.63,GOLD,.642)
