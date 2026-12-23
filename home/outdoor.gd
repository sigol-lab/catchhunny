extends "res://home/props.gd"

func sculpt(k: int):
	match k:
		101: lantern()
		102: thermos()
		103: puppy()
		104: cooler()
		105: pit()
		106: folding_chair()
		107: trestle()
		108: gingham()
		109: telescope()
		110: bower()

func lantern():
	c(Y*.068,.34,.133,fabric)
	c(Y*.031,.359,.039,BRASS)
	c(Y*.154,.293,.054,IRON)
	o(Y*.302,.23,.308,.22,"ffdc83",Vector3.ZERO,true)
	glassware(Y*.32,Vector3(.289,.345,.289))
	hoop(Y*.538,.362,.119,.423,IRON,X*PI*.5)
	for side in [-1.,1.]:
		var p:=Vector3(side*.155,.145,0)
		rod(p,p+Y*.366,.027,fabric)
		dot(p+Y*.354,.049,BRASS)
	for s in [0.,.182]:
		var a:=Vector3(-.111,.164,.093)
		rod(a,Vector3(.113-s*1.21,.475,.095),.011,BRASS)
	c(Y*.481,.332,.058,fabric)
	c(Y*.537,.242,.073,fabric,Vector3.ZERO,WEDGE)
	c(Y*.585,.258,.03,BRASS)
	disk(0,.089,.173,.068,.021,BRASS)

func thermos():
	var p:=Vector3(-.088,0,-.014)
	c(p+Y*.229,.207,.443,fabric)
	c(p+Y*.028,.214,.054,IRON)
	c(p+Y*.405,.218,.06,BRASS)
	c(p+Y*.46,.184,.091,LINEN)
	heart(p+Y*.23+Z*.105,.109,CREAM)
	mini_mug(Vector3(.116,0,.04),.141,BEAM)

func puppy():
	slab(0,.113,0,1.215,.216,.909,fabric,true)
	hoop(Y*.191,1.211,1.,.905,fabric)
	slab(0,.199,0,.952,.12,.664,CREAM,true)
	o(Vector3(.106,.352,-.057),.716,.311,.43,LATTE)
	o(Vector3(-.206,.404,.072),.474,.411,.418,LATTE)
	for s in [-1.,1.]:
		o(Vector3(-.216+.208*s,.398,.072),.132,.307,.228,BEAM,Z*s*.26)
		o(Vector3(-.211+.079*s,.419,.27),.059,.018,.018,BLACK)
		o(Vector3(-.197+.067*s,.295,.227),.111,.122,.189,CREAM)
	o(Vector3(-.212,.361,.252),.224,.134,.12,LINEN)
	o(Vector3(-.211,.401,.303),.067,.046,.062,BLACK)
	o(Vector3(.372,.364,.065),.203,.207,.309,CREAM,X*.612)
	slab(.351,.18,.432,.219,.11,.039,LINEN,true)
	heart(Vector3(.351,.181,.455),.09,ROSE)

func cooler():
	slab(0,.295,0,.973,.579,.62,fabric,true)
	slab(0,.587,0,1.049,.144,.676,LINEN,true)
	slab(0,.468,0,.985,.044,.629,IRON,true)
	for sign0 in [-1.,1.]:
		slab(.323*sign0,.461,.313,.114,.244,.066,CREAM)
		slab(.323*sign0,.447,.347,.067,.078,.033,BRASS)
		slab(.477*sign0,.353,0,.092,.102,.259,IRON,true)
	slab(0,.301,.319,.256,.128,.037,LINEN,true)
	heart(Vector3(0,.312,.342),.105,ROSE)

func pit():
	for j in 12:
		var a:=j*TAU/12.
		var p:=Vector3(cos(a)*.544,.148,sin(a)*.544)
		b(p,.273,.281,.29,["72626a","9b8070","b68c78"][j%3],Y*(-a),SOFT)
	c(Y*.118,1.04,.207,BLACK)
	hoop(Y*.236,1.126,.287,1.126,fabric)
	for j in 4:
		var dir:=Z.rotated(Y,j*.791)
		var p:=Y*(.242+.041*j)
		rod(p-dir*.427,p+dir*.427,.169,BEAM)
		for s in [-1.,1.]:
			var q: Vector3 = p+dir*.429*s
			rod(q,q+dir*.014*s,.128,LATTE)
	var flame:=Fire.new()
	flame.ignite(root,Y*.336,.975,1.117,2.396)

func folding_chair():
	for s in [-1.,1.]:
		var p: Vector3 = X*s*.49
		for edge in [-1.,1.]:
			rod(p+Z*(.431*edge)+Y*.046,p-Z*(.391*edge)+Y*.624,.065,IRON)
			slab(.49*s,.039,.431*edge,.102,.068,.126,COCOA)
		dot(p+Y*.36,.107,BRASS)
		rod(p+Y*.354,p+Y*1.249-Z*.417,.058,IRON)
		slab(.484*s,.679,0,.129,.078,.709,WOOD,true)
	slab(0,.464,0,.972,.173,.831,fabric,true)
	b(Vector3(0,.911,-.338),1.094,.77,.163,fabric,-X*.204,SOFT)
	b(Vector3(0,1.149,-.294),.634,.171,.119,CREAM,-X*.204,SOFT)
	for j in 4:
		b(Vector3((j-1.5)*.185,.893,-.226),.026,.295,.038,LATTE,-X*.204)

func trestle():
	for sign0 in [-1.,1.]:
		var p: Vector3 = X*sign0*.753
		for edge in [-1.,1.]:
			rod(p+Z*(.448*edge)+Y*.024,p-Z*(.414*edge)+Y*.636,.063,fabric)
		dot(p+Y*.342,.094,BRASS)
		rod(p+Y*.593+Z*.519,p+Y*.593-Z*.519,.069,IRON)
	for j in 9:
		slab(0,.633,(j-4)*.123,1.854,.086,.119,WOOD if j%2 else LATTE)
		for s in [-1.,1.]:
			c(Vector3(s*.849,.6765,(j-4)*.123),.022,.004,BRASS)

func gingham():
	slab(0,.013,0,2.409,.022,1.811,fabric)
	for i in 12:
		for j in 9:
			if i%2==0 and j%2==0:
				continue
			slab((i-5.5)*.2,.027,(j-4)*.2,.201,.006,.201,LINEN if i%2 and j%2 else tone_mix(fabric,CREAM))
	for side in [-1.,1.]:
		for n in 29:
			slab(side*1.222,.014,(n-14)*.062,.092,.018,.029,CREAM)

func tone_mix(first: String,second: String) -> String:
	return Color(first).lerp(Color(second),.424).to_html(false)

func telescope():
	for j in 3:
		var a:=X.rotated(Y,j*TAU/3.)*.647
		rod(a+Y*.041,Y*1.12,.077,WOOD)
		dot(a+Y*.046,.097,IRON)
		rod(a*.145+Y*.245,a*.796+Y*.241,.032,IRON)
	c(Y*.253,.342,.062,BRASS)
	c(Y*1.135,.294,.206,IRON)
	rod(Y*1.16,Y*1.417,.085,BRASS)
	var p:=Y*1.439
	var axis:=Vector3(-.818,.575,0)
	rod(p-axis*.536,p+axis*.61,.312,fabric)
	rod(p+axis*.569,p+axis*.749,.396,BRASS)
	rod(p+axis*.746,p+axis*.774,.348,NAVY)
	rod(p-axis*.536,p-axis*.709,.203,IRON)
	for a in [-.471,-.162,.366]:
		rod(p+axis*a,p+axis*(a+.055),.327,CREAM)
	disk(0,1.422,.144,.164,.071,BRASS)
	var side:=Vector3(.575,.818,0)
	rod(p+side*.19-axis*.395,p+side*.19+axis*.137,.077,BLACK)

func bower():
	for s in [-1.,1.]:
		for j in [-1.,1.]:
			var p:=Vector3(1.149*s,0,.546*j)
			slab(p.x,1.119,p.z,.143,2.234,.143,WOOD)
			slab(p.x,.184,p.z,.205,.356,.211,BEAM)
			slab(p.x,1.966,p.z,.202,.075,.209,BRASS)
		slab(1.147*s,2.175,0,.201,.166,1.474,BEAM)
		slab(.999*s,.702,0,.127,.104,.832,WOOD)
		slab(.999*s,.424,.33,.079,.514,.091,BEAM)
		for j in 7:
			var t:=j*.257+.369
			var p:=Vector3(1.21*s,t,.638)
			leaf(p,p+Vector3(.135*s,.157,.0),.129,MOSS)
			leaf(p,p+Vector3(-.163*s,.203,.05),.117,OLIVE)
			if j%2==0:
				blossom(p+Y*.076+Z*.019,.092,ROSE if j%3 else PINK)
	for j in [-1.,1.]:
		slab(0,2.211,j*.551,2.709,.128,.151,fabric)
	for i in 11:
		var x:=(i-5)*.251
		slab(x,2.342,0,.162,.13,1.482,WOOD)
		o(Vector3(x,2.409,.578),.314,.162,.298,MOSS if i%2 else OLIVE)
		blossom(Vector3(x,2.393,.696),.092,PINK if i%2 else LINEN)
		var d:=.119+.078*cos(x*4.153)
		rod(Vector3(x,2.193,.516),Vector3(x,2.119-d,.516),.017,COCOA)
		dot(Vector3(x,2.1-d,.516),.093,"ffe895",true)
	slab(0,.388,0,2.167,.196,.883,WOOD)
	slab(0,.492,0,1.922,.168,.814,fabric,true)
	b(Vector3(0,.897,-.302),2.047,.799,.163,WOOD,-X*.132)
	for j in 2:
		b(Vector3((j-.5)*.926,.863,-.187),.892,.609,.171,fabric,-X*.132,SOFT)
