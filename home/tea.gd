extends "res://home/props.gd"

func sculpt(k: int):
	match k:
		61: whale()
		62: shortcake()
		63: toast()
		64: crescent()
		65: lemonade()
		66: dutch_oven()
		67: biscuit_cat()
		68: fruit()
		69: stack()
		70: cups()

func whale():
	c(Y*.029,.249,.059,CREAM)
	o(Y*.213,.487,.356,.414,fabric)
	o(Vector3(.012,.136,.077),.407,.188,.312,FROST)
	hoop(Vector3(-.219,.221,0),.227,.343,.259,fabric,X*PI*.5)
	rod(Vector3(.15,.213,0),Vector3(.299,.349,0),.103,fabric)
	c(Vector3(.302,.353,.0),.111,.039,FROST,Z*(-.527))
	c(Vector3(.309,.37,0),.071,.013,INK,Z*(-.527))
	for sign0 in [-1.,1.]:
		o(Vector3(-.12,.169,sign0*.183),.167,.071,.082,fabric,Z*.4)
		dot(Vector3(.141,.237,.167*sign0),.045,INK)
		dot(Vector3(.134,.244,.183*sign0),.011,CREAM)
		o(Vector3(.121,.205,.173*sign0),.071,.024,.023,PINK)
	c(Y*.361,.243,.031,BRASS)
	o(Y*.386,.243,.069,.243,fabric)
	dot(Y*.44,.064,HONEY)

func shortcake():
	c(Y*.016,.346,.032,fabric)
	c(Y*.079,.11,.117,fabric)
	c(Y*.144,.588,.046,LINEN)
	for j in 3:
		c(Y*(.193+.079*j),.498,.059,"d8a566")
		c(Y*(.228+.079*j),.509,.036,fabric if j==0 else CREAM)
	c(Y*.388,.539,.058,"fff6e8")
	for j in 14:
		var a := TAU*j/14.
		var p := X.rotated(Y,a)*.224
		o(p+Y*.398,.101,.099,.096,LINEN)
		o(p*1.12+Y*.36,.055,.092+.063*sin(j*1.55),.058,LINEN)
		if j%2:
			continue
		p *= .769
		o(p+Y*.48,.104,.14,.11,"d94342",Vector3(.25,a,.27))
		for side in [-1.,1.]:
			leaf(p+Y*.526,p+X*side*.053+Y*.548,.035,MOSS)
			dot(p+Y*.465+Vector3(.019*side,0,.05),.012,CREAM)
	for s in [-1.,1.]:
		o(Vector3(s*.033,.456,0),.097,.098,.123,GRAPE)
		dot(Vector3(s*.033,.497,.019),.023,PURPLE)

func toast():
	slab(0,.04,0,.514,.078,.295,BLACK,true)
	slab(0,.176,0,.56,.257,.339,fabric,true)
	for i in [-1.,1.]:
		var z: float = i*.075
		slab(0,.302,z,.403,.022,.096,COCOA,true)
		slab(0,.346,z,.289,.137,.056,WOOD,true)
		slab(0,.341,z+.007,.256,.14,.058,"ffdea4",true)
		for d in [-1.,1.]:
			o(Vector3(.061*d,.4,z),.201,.097,.058,MAPLE)
			o(Vector3(.061*d,.4,z+.008),.17,.071,.059,"ffdea4")
	rod(Vector3(.27,.101,0),Vector3(.27,.261,0),.024,BLACK)
	slab(.275,.213,0,.053,.041,.142,LINEN)
	disk(.149,.162,.166,.115,.048,BRASS)
	for n in 4:
		disk(-.164+n*.041,.139,.169,.019,.013,CREAM)
	heart(Vector3(-.097,.212,.163),.108,LINEN)

func crescent():
	slab(0,.123,0,.662,.237,.441,WOOD,true)
	for j in 4:
		slab(0,.049+j*.055,0,.677,.028,.452,"e3b46c",true)
	for s in [-1.,1.]:
		for j in 9:
			slab((j-4)*.068,.133,s*.225,.018,.183,.013,LATTE)
	slab(0,.211,0,.674,.051,.452,fabric,true)
	for n in 3:
		slab(.049*n-.05,.124,.231,.025,.21,.011,fabric if n!=1 else CREAM)
	for i in 3:
		var center := Vector3((i-1)*.204,.293,.016*cos(i*PI))
		for j in range(-3,4):
			var f := j/3.
			var p := center+Vector3(.07*f*f,.022*(1.-f*f),.056*j)
			o(p,.183-.096*absf(f),.147-.089*absf(f),.105,MAPLE if j%2 else "f3b65a",Y*(.73*f))
			o(p+Y*(.059-.033*absf(f)),.112-.051*absf(f),.027,.041,"fbe09c",Y*(.73*f))

func lemonade():
	slab(0,.031,0,.711,.061,.449,WOOD,true)
	slab(0,.058,0,.682,.031,.422,fabric,true)
	var p := Vector3(-.146,.071,0)
	hoop(p+Vector3(-.113,.202,0),.162,.354,.196,FROST,X*PI*.5)
	c(p+Y*.175,.249,.333,"ffbc32")
	c(p+Y*.221,.255,.133,"ffdc6a")
	c(p+Y*.404,.26,.03,CREAM)
	hoop(p+Y*.429,.264,.055,.264,FROST)
	glassware(p+Y*.213,Vector3(.271,.429,.271),false)
	for j in 2:
		var q := Vector3(.151+j*.067,.068,.099-j*.207)
		c(q+Y*.124,.173,.248,FROST)
		c(q+Y*.147,.182,.171,"ffd268")
		c(q+Y*.25,.152,.012,"ffd861")
		rod(q+Y*.176,q+Vector3(.055,.372,0),.016,fabric)
		disk(q.x-.049,.33,q.z+.045,.111,.023,ORANGE)
		disk(q.x-.049,.33,q.z+.056,.091,.014,LINEN)
		disk(q.x-.049,.33,q.z+.063,.067,.011,HONEY)

func dutch_oven():
	c(Y*.129,.467,.251,fabric)
	c(Y*.244,.509,.043,BLACK)
	c(Y*.274,.517,.032,fabric)
	o(Y*.279,.491,.091,.494,fabric)
	for j in 3:
		hoop(Y*(.313+j*.004),.411-.1*j,.086,.411-.1*j,fabric)
	c(Y*.341,.059,.054,BRASS)
	c(Y*.371,.119,.046,BLACK)
	for side in [-1.,1.]:
		hoop(Vector3(.264*side,.221,.0),.213,.217,.147,fabric)
	disk(0,.128,.235,.091,.018,LINEN)
	heart(Vector3(0,.135,.247),.068,ROSE)

func biscuit_cat():
	c(Y*.161,.327,.321,fabric)
	c(Y*.31,.352,.036,BRASS)
	o(Y*.385,.372,.225,.346,fabric)
	for s in [-1.,1.]:
		c(Vector3(s*.123,.48,.0),.128,.181,fabric,Z*(-s*.316),CONE)
		o(Vector3(s*.124,.504,.031),.047,.085,.029,PINK,Z*(-s*.316))
		o(Vector3(s*.097,.208,.145),.09,.114,.052,LINEN)
		for i in 3:
			dot(Vector3(s*.098+(i-1)*.022,.233,.165),.018,ROSE)
	o(Vector3(0,.395,.143),.246,.113,.06,CREAM)
	grin(Vector3(0,.414,.173),.251)
	heart(Vector3(0,.113,.162),.109,LATTE)

func fruit():
	c(Y*.041,.285,.081,fabric)
	c(Y*.134,.566,.182,fabric,Vector3.ZERO,WEDGE)
	c(Y*.227,.584,.034,CREAM)
	for j in 7:
		var p := X.rotated(Y,TAU*j/7.)*.179+Y*(.26+.028*(j%2))
		dot(p,.192,[ORANGE,"bd4f36","98bb4d"][j%3])
		rod(p+Y*.058,p+Vector3(.023,.119,0),.016,BEAM)
		leaf(p+Y*.096,p+Vector3(-.089,.124,0),.051,OLIVE)
	for i in 7:
		var p := Vector3((i-3)*.044,.345+.047*pow((i-3)/3.,2),-.003)
		o(p,.084,.063,.079,HONEY)

func stack():
	saucer(Vector3.ZERO,.597,fabric)
	for i in 4:
		var y := .096+.048*i
		c(Y*y,.377,.052,"e7a04e")
		c(Y*(y+.017),.389,.031,"f7ce7a")
	c(Y*.266,.353,.013,"b96c31")
	for i in 6:
		var d := Z.rotated(Y,i*TAU/6.)
		rod(Y*.265+d*.119,Y*.267+d*.198,.052,"bd6631")
		o(Y*.224+d*.19,.055,.111+.043*cos(i*2.),.049,"bd6631")
	slab(.012,.301,.019,.109,.045,.084,"ffea9d",true)
	for i in 3:
		dot(Vector3(i*.071-.083,.11,.217),.084,GRAPE)

func cups():
	c(Y*.026,.355,.052,WOOD)
	c(Y*.335,.051,.607,BEAM)
	dot(Y*.619,.078,BRASS)
	for n in 4:
		var side := 1. if n%2 else -1.
		var y := .259 if n<2 else .524
		rod(Y*y,Vector3(.19*side,y+.046,0),.034,WOOD)
		var p := Vector3(.133*side,y-.182,0)
		mini_mug(p,.159,[fabric,ROSE,SEAFOAM,HONEY][n],side,false)
		heart(p+Vector3(0,.077,.077),.069,CREAM)
