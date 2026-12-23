extends "res://home/props.gd"

func sculpt(k: int):
	match k:
		91: teddy()
		92: kitten()
		93: rocket()
		94: snow_globe()
		95: carousel()
		96: sail()
		97: television()
		98: engine()
		99: mushroom()
		100: candles()

func teddy():
	o(Y*.228,.348,.374,.288,LATTE)
	o(Vector3(0,.21,.132),.184,.211,.061,LINEN)
	o(Y*.445,.428,.358,.343,LATTE)
	for s in [-1.,1.]:
		dot(Vector3(.15*s,.573,.014),.153,LATTE)
		dot(Vector3(.151*s,.582,.072),.083,PINK)
		o(Vector3(.19*s,.217,.025),.13,.243,.127,LATTE,Z*s*.43)
		o(Vector3(.122*s,.097,.099),.194,.193,.23,LATTE)
		o(Vector3(.122*s,.101,.193),.112,.102,.042,CREAM)
		o(Vector3(.062*s,.307,.131),.119,.086,.052,fabric,Z*.213*s)
	dot(Vector3(0,.309,.152),.061,fabric)
	o(Vector3(0,.41,.155),.191,.112,.048,CREAM)
	grin(Vector3(0,.459,.165),.293)
	o(Vector3(0,.432,.188),.057,.038,.026,COCOA)

func kitten():
	o(Y*.105,.94,.206,.724,fabric)
	hoop(Y*.125,.912,.381,.693,fabric)
	o(Vector3(.083,.242,-.044),.574,.254,.414,"edab58")
	o(Vector3(-.184,.297,.072),.353,.286,.31,LINEN)
	for sign0 in [-1.,1.]:
		c(Vector3(-.175+.111*sign0,.394,.082),.12,.139,LATTE,Z*(-sign0*.341),CONE)
		o(Vector3(-.184+sign0*.065,.279,.218),.061,.016,.015,INK)
		o(Vector3(-.181+.068*sign0,.195,.199),.095,.069,.114,CREAM)
	dot(Vector3(-.184,.245,.222),.021,ROSE)
	for i in 3:
		o(Vector3(.042+i*.094,.332,-.064),.04,.085,.262,LATTE,X*.285)
	for i in 12:
		var a:=.221+.157*i
		dot(Vector3(.016+.346*cos(a),.218,.204*sin(a)),.119,LINEN if i>8 else MAPLE)

func rocket():
	o(Y*.438,.275,.615,.28,LINEN)
	c(Y*.709,.196,.185,fabric,Vector3.ZERO,CONE)
	c(Y*.188,.194,.161,IRON)
	c(Y*.223,.269,.057,BRASS)
	for i in 3:
		var off:=X.rotated(Y,i*TAU/3.+.352)
		rod(Y*.252+off*.076,Y*.079+off*.173,.075,fabric)
		c(Y*.049+off*.172,.087,.091,BEAM)
	disk(0,.453,.129,.151,.051,fabric)
	disk(0,.453,.157,.117,.021,NAVY)
	disk(-.017,.473,.172,.036,.01,FROST)
	dot(Y*.792,.031,BRASS)

func snow_globe():
	c(Y*.073,.416,.143,fabric)
	c(Y*.026,.451,.041,BRASS)
	c(Y*.148,.436,.038,BRASS)
	o(Y*.202,.422,.117,.41,CREAM)
	for j in 3:
		c(Vector3(-.086,.293+j*.079,-.025),.188-.037*j,.179,OLIVE if j%2 else MOSS,Vector3.ZERO,CONE)
		c(Vector3(-.086,.326+j*.079,-.025),.151-.034*j,.144,FROST,Vector3.ZERO,CONE)
	for i in 2:
		dot(Vector3(.061,.299+i*.096,.022),.15-i*.038,LINEN)
	c(Vector3(.061,.362,.022),.126,.026,ROSE)
	for side in [-1.,1.]:
		dot(Vector3(.061+side*.022,.413,.073),.013,INK)
	dot(Vector3(.061,.39,.083),.02,ORANGE)
	c(Vector3(.061,.456,.022),.116,.029,BLACK)
	c(Vector3(.061,.482,.022),.073,.067,BLACK)
	disk(0,.079,.205,.065,.012,CREAM)
	glassware(Y*.409,Vector3.ONE*.54)
	var snow:=moving("Motion",Y*.386)
	for j in 25:
		var a:=j*2.399
		var off:=Vector3(.185*cos(a),.132*sin(j*.751),.185*sin(a))
		dot(Y*.386+off,.011+.009*(j%3)*.5,CREAM,true)
	compile(snow)

func carousel():
	c(Y*.067,.552,.132,fabric)
	c(Y*.024,.583,.039,BRASS)
	c(Y*.137,.579,.038,LINEN)
	c(Y*.368,.09,.454,MAPLE)
	for i in 13:
		dot(Vector3(.276*cos(.483*i),.081,.276*sin(.483*i)),.026,HONEY,true)
	var ride:=moving("Motion",Vector3.ZERO)
	for i in 4:
		var a:=i*PI*.5+.314
		var pos:=Z.rotated(Y,a)*.192
		var along:=X.rotated(Y,a)
		var horse:=pos+Y*(.279+.104*(i%2))
		rod(pos+Y*.146,pos+Y*.61,.018,BRASS)
		o(horse,.218,.091,.086,CREAM,Y*a)
		rod(horse+along*.057,horse+along*.106+Y*.079,.059,LINEN)
		o(horse+along*.117+Y*.089,.084,.067,.067,CREAM,Y*a)
		for s in [-1.,1.]:
			rod(horse+along*(.056*s),horse+along*(.079*s)-Y*.081,.023,LINEN)
		o(horse+Y*.039,.093,.039,.092,fabric if i%2 else MINT)
	c(Y*.591,.618,.069,BRASS)
	c(Y*.711,.657,.21,fabric,Vector3.ZERO,CONE)
	for i in 12:
		var p:=X.rotated(Y,i*TAU/12.)*.288
		rod(Y*.807,Y*.629+p,.015,LINEN)
		dot(p+Y*.574,.069,LINEN if i%2 else fabric)
	dot(Y*.817,.054,HONEY,true)
	compile(ride)

func sail():
	slab(0,.037,0,.388,.071,.181,LATTE,true)
	o(Y*.118,.682,.168,.226,fabric)
	slab(0,.163,0,.694,.043,.222,LINEN,true)
	rod(Vector3(-.018,.15,0),Vector3(-.018,.657,0),.024,BEAM)
	for s in [-1.,1.]:
		for j in 14:
			var step:=1.-j/14.
			var w: float = (.227 if s<0 else .284)*step
			slab(-.017+s*(.026+.5*w),.232+j*.026*(.863 if s<0 else 1.),.0,w,.029,.048,LINEN if s>0 or j%5>1 else fabric)
	slab(.051,.631,0,.142,.064,.042,RED)
	for j in 4:
		disk((j-1.5)*.106,.115,.108,.039,.016,BRASS)

func television():
	for s in [-1.,1.]:
		slab(s*.243,.042,0,.143,.08,.289,BEAM,true)
		rod(Vector3(0,.551,0),Vector3(.221*s,.796,-.037),.013,IRON)
		dot(Vector3(.221*s,.796,-.037),.031,BRASS)
	slab(0,.31,0,.793,.491,.434,fabric,true)
	slab(-.086,.314,.198,.548,.412,.093,BLACK,true)
	slab(-.087,.312,.239,.493,.354,.042,NAVY,true)
	disk(.286,.424,.213,.088,.058,CREAM)
	disk(.286,.318,.213,.071,.058,IRON)
	for j in 4:
		slab(.289,.167+j*.023,.219,.123,.008,.009,INK)
	# The screen shows the crew in blue and yellow.
	for j in 2:
		var p:=Vector3(-.194+j*.217,.294,.268)
		var t:= "5fa2de" if not j else "ffce56"
		for side in [-1.,1.]:
			o(p+X*.059*side+Y*.074,.052,.123 if j else .056,.027,t)
		o(p,.189,.169,.037,t)
		o(p+Z*.018-Y*.012,.155,.116,.027,CREAM)
		grin(p+Z*.032,.141)

func engine():
	for i in 3:
		var x:=.289*(i-1)
		var t: String=[fabric,MINT,HONEY][i]
		slab(x,.087,0,.291,.062,.201,COCOA)
		if i==0:
			slab(x+.061,.173,0,.125,.189,.196,t)
			slab(x+.052,.286,0,.176,.047,.223,fabric)
			c(Vector3(x-.054,.162,0),.161,.169,fabric,Z*PI*.5)
			c(Vector3(x-.083,.262,0),.054,.115,BLACK)
			c(Vector3(x-.083,.326,0),.095,.036,BLACK)
			slab(x+.061,.216,.102,.076,.068,.014,AQUA)
		else:
			slab(x,.169,0,.239,.146,.2,t)
			for j in 3:
				dot(Vector3(x+.074*(j-1),.243,0),.107,[PEAR,ROSE,MAPLE][(i+j)%3])
		for j in [-1.,1.]:
			for s in [-1.,1.]:
				disk(x+.086*s,.071,.105*j,.139,.046,IRON)
				disk(x+.086*s,.071,.127*j,.06,.017,BRASS)

func mushroom():
	c(Y*.033,.301,.06,WOOD)
	o(Y*.215,.248,.376,.239,CREAM)
	o(Y*.378,.459,.34,.439,fabric)
	o(Y*.315,.431,.139,.422,"ffe2a2",Vector3.ZERO,true)
	for i in 14:
		var a:=i*2.4
		var h:=.012+i*.0101
		var v:=sqrt(1.-pow(h/.166,2))
		dot(Vector3(.214*v*cos(a),.379+h,.21*v*sin(a)),.064 if i%3 else .078,LINEN)
	grin(Vector3(0,.193,.119),.192)

func candles():
	slab(0,.04,0,.582,.078,.437,fabric,true)
	slab(0,.063,0,.566,.042,.406,LINEN,true)
	for i in 2:
		var p:=Vector3(.242*i-.126,.075,.041-i*.078)
		var h:=.23+.123*i
		c(p+Y*(h*.5),.19,h,fabric if i==0 else "f4d7a9")
		c(p+Y*(h*.5),.197,.06,BRASS)
		c(p+Y*h,.17,.021,"fff8d7")
		rod(p+Y*h,p+Y*(h+.061),.013,BLACK)
		var candle:=Fire.new()
		candle.ignite(root,p+Y*(h+.016),.071,.151,i*.661,true)
	for j in 5:
		leaf(Vector3(.028,.092,.141),Vector3(.189+j*.01,.119,.158-j*.046),.034,MOSS)
	blossom(Vector3(.083,.127,.134),.059,ROSE,HONEY,-1.)
