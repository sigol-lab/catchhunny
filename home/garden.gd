extends "res://home/props.gd"

func sculpt(k: int):
	match k:
		81: sunflower()
		82: cacti()
		83: tulips()
		84: can()
		85: nursery()
		86: monstera()
		87: citrus()
		88: bonsai()
		89: ladder()
		90: wheelbarrow()

func sunflower():
	pot(Vector3.ZERO,.329,.245,fabric)
	rod(Y*.204,Vector3(0,.627,-.042),.027,MOSS)
	for s in [-1.,1.]:
		leaf(Vector3(0,.386+s*.046,-.025),Vector3(s*.207,.443+s*.046,-.002),.091,OLIVE)
	var p:=Vector3(0,.596,-.008)
	blossom(p,.179,HONEY,BEAM,0.,14)
	disk(0,.595,.019,.201,.063,"754929")
	for j in 17:
		var q:=p+X.rotated(Z,j*2.41)*(.017*sqrt(j))+Z*.071
		dot(q,.023,BRASS if j%3 else COCOA)

func cacti():
	slab(0,.055,0,.641,.11,.306,fabric,true)
	for i in 3:
		var p:=Vector3((i-1)*.205,.106,0)
		pot(p,.184,.112,LATTE)
		var h:=.191+.054*cos(i*5.)
		var mid:=p+Y*(.096+h*.45)
		o(mid,.14,h,.128,MOSS if i!=1 else PEAR)
		for s in [-1.,1.]:
			o(mid+Vector3(s*.061,.024+s*.019,0),.06,.143,.067,OLIVE,Z*(-s*.47))
		for j in 3:
			dot(mid+Vector3(sin(j*3.92)*.032,.062*j-.048,.057),.016,CREAM)
		blossom(mid+Y*(h*.45),.033,[PINK,ORANGE,ROSE][i])

func tulips():
	o(Y*.168,.315,.344,.318,fabric)
	c(Y*.288,.137,.143,fabric)
	c(Y*.356,.161,.034,BRASS)
	c(Y*.027,.188,.052,CREAM)
	for i in 6:
		var h:=.532+.053*sin(i*4.38)
		var tip:=Vector3(sin(i*2.45)*.143,h,cos(i*2.45)*.122)
		rod(Y*.309,tip,.014,MOSS)
		var hue: String = [HONEY,PINK,ROSE][i%3]
		for j in 3:
			var a:=j*TAU/3.
			o(tip+Vector3(.026*sin(a),0,.021*cos(a)),.062,.142,.059,hue,Vector3(.23,a,.0))
		leaf(Y*.331,tip*Vector3(1.32,.89,1.36),.047,OLIVE)

func can():
	var p:=Vector3(-.051,0,0)
	hoop(p+Vector3(-.164,.194,0),.261,.287,.239,fabric,X*PI*.5)
	hoop(p+Y*.286,.269,.105,.23,fabric,X*PI*.5)
	o(p+Y*.153,.393,.307,.284,fabric)
	c(p+Y*.029,.274,.055,BRASS)
	c(p+Y*.284,.174,.061,fabric)
	c(p+Y*.315,.146,.012,INK)
	rod(Vector3(.069,.1,0),Vector3(.296,.308,0),.057,fabric)
	c(Vector3(.29,.302,0),.151,.095,BRASS,Z*(-.84),WEDGE)
	c(Vector3(.323,.33,0),.141,.02,LATTE,Z*(-.84))
	for n in 6:
		dot(Vector3(.336+.028*cos(n*1.047),.346-.027*cos(n*1.047),.041*sin(n*1.047)),.012,BLACK)
	leaf(Vector3(-.053,.113,.141),Vector3(.009,.217,.134),.055,LINEN)
	leaf(Vector3(-.053,.113,.141),Vector3(-.124,.188,.133),.056,PEAR)

func nursery():
	slab(0,.055,0,.691,.107,.449,fabric)
	slab(0,.1,0,.632,.06,.376,COCOA)
	for side in [-1.,1.]:
		for back in [-1.,1.]:
			rod(Vector3(.319*side,.064,.194*back),Vector3(.319*side,.419,.194*back),.036,fabric)
			rod(Vector3(.319*side,.419,.194*back),Vector3(0,.629,.194*back),.031,fabric)
		glassware(Vector3(0,.255,.189*side),Vector3(.635,.316,.018),false)
		glassware(Vector3(.317*side,.246,.0),Vector3(.013,.296,.369),false)
		glassware(Vector3(.154*side,.523,0),Vector3(.387,.022,.402),false,-side*.588)
		slab(.316*side,.419,0,.026,.032,.449,fabric)
	slab(0,.626,0,.041,.038,.434,BRASS)
	for j in 5:
		var p:=Vector3((j-2)*.12,.136,.085*cos(j*PI))
		var top:=p+Y*(.129+.119*absf(sin(j)))
		rod(p,top,.011,MOSS)
		for s in [-1.,1.]:
			leaf(p,top+Vector3(.06*s,-.047,.036),.054,PEAR if j%2 else OLIVE)
		blossom(top,.051,[ROSE,CREAM,HONEY][j%3])

func monstera():
	pot(Vector3.ZERO,.614,.527,fabric)
	for i in 8:
		var a:=i*2.391
		var axis:=Vector3(sin(a),0,cos(a))
		var cross:=axis.cross(Y)
		var end:=Y*(.806+i*.062)+axis*(.281-.017*i)
		rod(Y*.464,end,.027,MOSS)
		var edge:=end+axis*.262+Y*(.047*i-.217)
		var hue:=["4c8050","37765b","75994c"][i%3] as String
		leaf(end-Y*.035,edge,.196,hue)
		for n in 3:
			var t:=float(n)/3.
			var p:=end.lerp(edge,t)
			for s in [-1.,1.]:
				leaf(p,p+cross*s*(.179-.029*n)+axis*.101-Y*.047,.102,hue)
		rod(end+Y*.022,edge,.011,PEAR)

func citrus():
	pot(Vector3.ZERO,.639,.49,fabric)
	rod(Y*.419,Y*.921,.101,BEAM)
	for i in 13:
		var a:=2.4*i
		var radius:=.287 if i<8 else .176
		var normal:=X.rotated(Y,a)
		var q:=Y*(.807+i*.048)+normal*radius
		rod(Y*.763,q,.044,DARK)
		o(q,.363,.331,.341,OLIVE if i%3 else "4c8655")
		leaf(q,q+Y*.205+normal*.132,.121,PEAR)
		var tip:=q+normal*.172-Y*.068
		dot(tip,.146,"ffa01b" if i%3 else "f47a21")
		leaf(tip+Y*.061,tip+Y*.111+Z*.071,.039,MOSS)

func bonsai():
	slab(0,.072,0,.683,.132,.381,fabric,true)
	slab(0,.138,0,.696,.046,.387,fabric,true)
	slab(0,.144,0,.635,.054,.334,COCOA,true)
	o(Vector3(-.131,.178,.006),.355,.09,.287,OLIVE)
	for i in 6:
		dot(Vector3(.196*cos(i*2.4),.183,.136*sin(i*2.4)),.068,"b9b1a0")
	var pts:=[Vector3(-.161,.164,0),Vector3(-.026,.285,0),Vector3(-.122,.396,0),Vector3(.086,.471,0),Vector3(.04,.583,0)]
	for i in 4:
		rod(pts[i],pts[i+1],.094-.015*i,BEAM)
		dot(pts[i],.107-i*.016,BEAM)
	for j in 4:
		var tip: Vector3 = [Vector3(.183,.37,.004),Vector3(-.245,.446,.003),Vector3(.214,.519,0),Vector3(.012,.629,.007)][j]
		rod(pts[j+1],tip,.044,BEAM)
		for n in 5:
			o(tip+Vector3(.082*cos(n*2.4),n*.009,.066*sin(n*2.4)),.165,.106,.149,MOSS if n%2 else OLIVE)

func ladder():
	for sign0 in [-1.,1.]:
		rod(Vector3(.541*sign0,.037,.338),Vector3(.541*sign0,1.179,-.312),.072,fabric)
		rod(Vector3(.541*sign0,.033,-.329),Vector3(.541*sign0,1.179,-.312),.073,fabric)
	for level in 3:
		var p:=Vector3(0,.141+.381*level,.234-.239*level)
		slab(0,p.y,p.z,1.275,.072,.301,WOOD)
		for i in 3:
			var q:=p+X*(i-1)*.379+Y*.035
			pot(q,.212,.179,[LATTE,CREAM,fabric][(i+level)%3])
			rod(q+Y*.136,q+Y*.312,.016,OLIVE)
			for s in [-1.,1.]:
				leaf(q+Y*.161,q+X*(.112*s)+Y*.286,.075,MOSS)
			blossom(q+Y*.31,.068,[HONEY,PINK,ROSE,PURPLE][(i+level*3)%4])

func wheelbarrow():
	var wheel:=Vector3(-.531,.21,0)
	disk(wheel.x,wheel.y,0,.416,.134,BLACK)
	for s in [-1.,1.]:
		disk(wheel.x,wheel.y,.071*s,.267,.032,BRASS)
		disk(wheel.x,wheel.y,.091*s,.08,.027,IRON)
		var p: Vector3 = wheel+Z*s*.109
		var grip:=Vector3(.745,.637,.33*s)
		rod(p,grip,.069,BEAM)
		rod(grip,grip+Vector3(-.222,-.081,-.043*s),.083,IRON)
		rod(Vector3(.301,.035,.244*s),Vector3(.231,.47,.234*s),.064,IRON)
	slab(-.164,.44,0,.811,.162,.604,fabric,true)
	slab(-.164,.548,0,.918,.218,.711,fabric,true)
	slab(-.164,.654,0,.998,.073,.765,fabric)
	slab(-.164,.676,0,.915,.067,.684,COCOA,true)
	for j in 22:
		var a:=2.39*j
		var q:=Vector3(-.164+.383*cos(a),.796+.046*sin(j*4.51),.27*sin(a))
		rod(q-Y*.142,q,.018,MOSS)
		leaf(q-Y*.089,q+X*.124,.095,OLIVE)
		blossom(q,.094,[PINK,HONEY,CREAM,ROSE,PURPLE][j%5],BRASS,-1.02,5)
