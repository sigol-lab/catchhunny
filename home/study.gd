extends "res://home/props.gd"

func sculpt(k: int):
	match k:
		71: bankers_lamp()
		72: alarm()
		73: snapshot()
		74: letters()
		75: world()
		76: wireless()
		77: telephone()
		78: novel()
		79: date_card()
		80: reading()

func bankers_lamp():
	c(Y*.027,.327,.054,COCOA)
	c(Y*.053,.281,.041,BRASS)
	rod(Vector3(0,.06,0),Vector3(0,.409,-.082),.033,BRASS)
	c(Vector3(0,.129,-.015),.08,.143,BRASS)
	for i in [-1.,1.]:
		var a:= Vector3(.261*i,.381,-.076)
		rod(Vector3(0,.327,-.067),a,.024,BRASS)
		rod(a,Vector3(i*.263,.532,0),.024,BRASS)
		dot(Vector3(i*.258,.53,0),.049,HONEY)
	slab(0,.51,0,.518,.188,.296,fabric,true)
	slab(0,.422,0,.487,.043,.274,"fff192",true)
	o(Vector3(0,.421,.041),.312,.071,.127,"ffeb97",Vector3.ZERO,true)
	rod(Vector3(.146,.499,.103),Vector3(.146,.245,.103),.009,BRASS)
	dot(Vector3(.146,.23,.103),.033,BRASS)

func alarm():
	var pivot := Y*.243
	for s in [-1.,1.]:
		rod(Vector3(s*.131,.083,0),Vector3(s*.145,.01,.028),.048,BRASS)
		rod(pivot+X*s*.103+Y*.12,Vector3(s*.154,.445,0),.026,BRASS)
		o(Vector3(s*.146,.437,0),.179,.113,.177,fabric,Z*(-s*.571))
		dot(Vector3(s*.175,.493,0),.039,BRASS)
	hoop(Y*.432,.158,.143,.172,BRASS,X*PI*.5)
	disk(0,.243,0,.419,.177,fabric)
	disk(0,.243,.087,.37,.034,BRASS)
	disk(0,.243,.106,.345,.016,CREAM)
	for i in 12:
		var v:=Y.rotated(Z,i*TAU/12.)
		rod(pivot+v*.149+Z*.116,pivot+v*(.118 if i%3==0 else .134)+Z*.116,.013,NAVY)
	dot(pivot+Z*.133,.036,ROSE)
	var minute:=moving("Motion",pivot)
	rod(pivot+Z*.129,pivot+Y*.14+Z*.129,.012,RED)
	compile(minute)
	var hour:=moving("Hour",pivot)
	rod(pivot+Z*.12,pivot+Y*.096+Z*.12,.021,BLACK)
	compile(hour)

func snapshot():
	slab(0,.18,0,.496,.33,.209,fabric,true)
	slab(0,.072,.027,.514,.143,.241,NAVY,true)
	slab(0,.059,.151,.356,.039,.021,BLACK)
	slab(0,.342,-.008,.443,.125,.173,CREAM,true)
	slab(.141,.348,.081,.108,.053,.026,IRON)
	slab(-.12,.348,.084,.146,.061,.026,FROST)
	for i in 3:
		slab((i-1)*.033,.278,.109,.036,.097,.011,[ROSE,HONEY,MINT][i])
	c(Vector3(.15,.412,0),.063,.029,RED)
	disk(.0,.219,.113,.194,.09,CREAM)
	disk(.0,.219,.159,.154,.049,INK)
	disk(.0,.219,.185,.119,.027,NAVY)
	disk(-.019,.241,.202,.038,.009,AQUA)
	disk(-.174,.219,.113,.058,.029,ROSE)

func letters():
	for i in 3:
		b(Vector3(-.074,.019+i*.019,.029),.392,.018,.28,LINEN if i==2 else [PINK,BLUSH][i],Y*(.111*i-.222))
	for s in [-1.,1.]:
		rod(Vector3(-.074+s*.196,.066,-.107),Vector3(-.074,.066,.056),.006,LATTE)
	c(Vector3(-.073,.077,.056),.091,.019,RED)
	c(Vector3(-.073,.088,.056),.056,.007,"aa332b")
	var p := Vector3(.203,.0,-.022)
	o(p+Y*.078,.198,.158,.184,NAVY)
	c(p+Y*.164,.119,.071,BRASS)
	c(p+Y*.193,.097,.031,INK)
	var t := Vector3(.002,.514,-.069)
	rod(p+Y*.189,t,.01,CREAM)
	for i in 9:
		var q := (p+Y*.203).lerp(t,.218+.084*i)
		for side in [-1.,1.]:
			var tip := q+Vector3(-.023+side*.05,.057+side*.026,0)*(1.-i*.059)
			leaf(q,tip,.042,fabric if i%2 else SEAFOAM)

func world():
	c(Y*.023,.243,.046,COCOA)
	c(Y*.068,.119,.077,BRASS)
	var p:=Y*.386
	for j in 22:
		rod(p+Y.rotated(Z,j*PI/22.)*.252,p+Y.rotated(Z,(j+1)*PI/22.)*.252,.019,BRASS)
	rod(Y*.083,Y*.659,.023,BRASS)
	dot(Y*.66,.038,HONEY)
	var earth:=moving("Motion",p)
	dot(p,.449,fabric)
	for j in 36:
		var a:=j*2.4
		var lat:=asin(2.*(j+.5)/36.-1.)
		var n:=Z.rotated(X,lat).rotated(Y,a)
		var color:=LINEN if absf(n.y)>.898 else "99c578" if j%3 else PEAR
		if j%3 or absf(n.y)>.898:
			o(p+n*.217,.123+sin(j)*.036,.116+.055*cos(j),.054,color,Vector3(lat,a,0))
	hoop(p,.457,.042,.457,BRASS,Z*.22)
	compile(earth)

func wireless():
	for side in [-1.,1.]:
		slab(side*.189,.027,0,.084,.055,.214,BEAM)
	slab(0,.209,0,.657,.327,.274,fabric,true)
	slab(-.117,.21,.133,.361,.231,.042,LATTE,true)
	for n in 10:
		slab((n-4.5)*.032-.117,.214,.156,.013,.18,.013,COCOA,true)
	slab(.196,.267,.142,.186,.083,.023,CREAM)
	for n in 7:
		slab(.131+n*.021,.267,.158,.006,.029 if n%2 else .043,.008,RED if n==3 else IRON)
	for i in 2:
		disk(.148+.094*i,.152,.155,.071,.051,BRASS if i else CREAM)
	rod(Vector3(.222,.351,-.047),Vector3(-.146,.513,-.065),.012,IRON)
	dot(Vector3(-.146,.513,-.065),.027,BRASS)

func telephone():
	slab(0,.074,0,.483,.149,.437,fabric,true)
	b(Vector3(0,.157,.0),.448,.144,.381,fabric,X*.244,SOFT)
	c(Vector3(0,.211,.063),.251,.059,CREAM,X*.244)
	c(Vector3(0,.23,.062),.193,.049,BRASS,X*.244)
	for j in 10:
		var a:=j*TAU/10.
		c(Vector3(0,.247,.073)+Vector3(cos(a),0,sin(a)).rotated(X,.244)*.089,.038,.026,COCOA,X*.244)
	c(Vector3(0,.26,.073),.091,.024,LINEN,X*.244)
	slab(0,.307,-.091,.453,.082,.083,INK,true)
	for side in [-1.,1.]:
		o(Vector3(.207*side,.292,-.091),.154,.135,.169,BLACK)
		c(Vector3(.208*side,.243,-.094),.148,.054,INK)
	for j in 8:
		hoop(Vector3(-.243,.092+j*.019,-.071+.025*sin(j)),.068,.041,.065,BLACK)

func novel():
	for side in [-1.,1.]:
		var p:=Vector3(side*.153,.04,.0)
		b(p,.317,.031,.414,fabric,Z*(-side*.133),ROUND)
		for j in 3:
			b(p+Y*(.023+.018*j),.289,.019,.389,LINEN if j%2==0 else "e9d4a3",Z*(-side*(.125+.021*j)),ROUND)
		for j in 5:
			b(p+Vector3(.012,.069,.031*j-.117),.216-.032*(j%3),.006,.008,"b3a691",Z*(-side*.167),ROUND)
		hoop(Vector3(.079*side,.136,.092),.142,.071,.142,COCOA)
	rod(Vector3(-.025,.14,.083),Vector3(.025,.14,.083),.011,BEAM)
	rod(Vector3(.136,.132,.099),Vector3(.271,.097,-.09),.01,BEAM)
	slab(.016,.117,.138,.026,.011,.164,RED)

func date_card():
	for s in [-1.,1.]:
		b(Vector3(0,.187,s*.056),.501,.379,.039,fabric,X*(-s*.265),ROUND)
	slab(0,.018,0,.53,.036,.259,BEAM,true)
	b(Vector3(0,.184,.086),.466,.291,.032,CREAM,-X*.26)
	b(Vector3(0,.294,.065),.468,.083,.038,fabric,-X*.26)
	for i in 6:
		hoop(Vector3((i-2.5)*.075,.364,.0),.119,.104,.127,BRASS,Z*PI*.5)
	var label:=Label3D.new()
	label.name="Motion"
	label.pixel_size=.00179
	label.font_size=38
	label.modulate=Color("57423c")
	label.outline_size=0
	label.text="1월 1일"
	label.position=Vector3(0,.152,.12)
	label.rotation.x=-.26
	label.double_sided=false
	root.add_child(label)

func reading():
	slab(0,.021,0,.746,.041,.348,BRASS)
	for s in [-1.,1.]:
		slab(s*.232,.166,0,.032,.281,.326,BEAM)
		o(Vector3(s*.289,.153,.036),.16,.19,.254,fabric)
		o(Vector3(s*.286,.093,.069),.171,.079,.207,FROST)
		dot(Vector3(s*.303,.166,.158),.021,INK)
		for j in [-1.,1.]:
			o(Vector3(s*.289+j*.047,.247,-.071),.075,.134,.052,fabric,Z*(-j*.67))
	for i in 5:
		var h:=.297+.049*((i*3)%4)
		var x:=(i-2)*.084
		slab(x,.04+h*.5,0,.079,h,.254,[LATTE,ROSE,NAVY,PEAR,ORANGE][i])
		for n in [0.,.047]:
			slab(x,.02+h-.052-n,.127,.077,.016,.011,LINEN)
