extends "res://village/painter.gd"
## Foot-level origin and +Z front. Each object shares one batch per shape.
## Moving details are small children that can be posed without rebuilding it.
const BLUSH := "f3ac9b"
const MOSS := "528d62"
const CLAY := "be6d47"
const BLACK := "343245"
const LINEN := "fff4da"
const AQUA := "a6e4df"
const BRASS := "e4ab51"
const BEAM := "9d6040"
const DEFAULTS := [
	"7ab9ba","826eaa","ed937e","ad6550","de955a","82acc1","418b8e","cb9452","72a6a5","a3d3c9",
	"368479","d99653","995039","714b41","c47948","c68855","467a9c","e8a372","d47769","67a69b"]
var fabric := LINEN
var root: Node3D

# Furniture is viewed up close. Use rounder silhouettes here than on distant streets.
func init(game):
	super.init(game)
	shapes[ROUND] = game.rounded(Vector3.ONE,.065,2)
	shapes[SOFT] = game.rounded(Vector3.ONE,.214,3)
	shapes[BALL].radial_segments = 24
	shapes[BALL].rings = 12
	for shape in [DRUM,CONE,WEDGE]:
		shapes[shape].radial_segments = 28

func create(target: Node3D,k: int,tint: String):
	root = target
	fabric = tint if tint else DEFAULTS[k-41]
	base = Transform3D.IDENTITY
	match k:
		41: cloud_sofa()
		42: canopy()
		43: beanbag()
		44: hearth()
		45: daisy()
		46: moonlight()
		47: aquarium()
		48: rattan()
		49: sinks()
		50: bathtub()
		51: coffee()
		52: bakery()
		53: record()
		54: piano()
		55: guitar()
		56: easel()
		57: arcade()
		58: cat_tree()
		59: sewing()
		60: swing()
	if pieces:
		compile(root)
	root = null

func moving(label: String,pivot: Vector3):
	compile(root)
	var detail := Node3D.new()
	detail.name = label
	detail.position = pivot
	root.add_child(detail)
	base = Transform3D(Basis.IDENTITY,-pivot)
	return detail

func slab(x: float,y: float,z: float,w: float,h: float,d: float,tint: String,soft:=false):
	b(Vector3(x,y,z),w,h,d,tint,Vector3.ZERO,SOFT if soft else ROUND)

func disk(x: float,y: float,z: float,w: float,depth: float,tint: String,glow:=false):
	c(Vector3(x,y,z),w,depth,tint,X*PI*.5,DRUM,glow)

func base_feet(x: float,z: float,h: float,width:=.11):
	for i in [-1,1]:
		for j in [-1,1]:
			c(Vector3(x*i,h*.5,z*j),width,h,BEAM)
			c(Vector3(x*i,.038,z*j),width*1.04,.071,BRASS)

func foliage(p: Vector3):
	c(p+Y*.078,.193,.16,CLAY,Vector3.ZERO,WEDGE)
	c(p+Y*.154,.205,.041,LINEN)
	for i in 5:
		var a := float(i)*2.4
		var shift := Vector3(sin(a),0,cos(a))
		bar(p+Y*.172,p+Y*(.247+.021*i)+shift*.068,.013,MOSS)
		o(p+Y*(.254+.021*i)+shift*.083,.083,.183,.068,MOSS if i%2 else "91be66",Vector3(.55,a,0))

func cloud_sofa():
	base_feet(.95,.363,.231,.132)
	slab(0,.323,0,2.438,.303,1.048,fabric,true)
	for s in [-1.,1.]:
		slab(s*1.133,.563,0,.348,.659,1.043,fabric,true)
		slab(s*.496,.479,.059,.999,.237,.914,LINEN,true)
		b(Vector3(.49*s,.839,-.328),1.072,.746,.362,fabric,-X*.11,SOFT)
		for h in [0.,.207]:
			dot(Vector3(s*(.358+h),.91,-.143),.071,CREAM)
		b(Vector3(.861*s,.741,-.02),.385,.503,.302,BLUSH if s<0 else HONEY,Vector3(-.182,.153*s,.228*s),SOFT)
		dot(Vector3(.854*s,.77,.134),.084,LINEN)

func canopy():
	base_feet(1.17,.877,.285,.142)
	slab(0,.33,0,2.53,.273,1.934,BEAM)
	slab(0,.545,0,2.42,.298,1.92,LINEN,true)
	slab(0,.932,-.925,2.414,.738,.151,fabric,true)
	slab(0,.696,.326,2.472,.208,1.35,fabric,true)
	slab(0,.789,-.234,2.439,.116,.261,CREAM,true)
	for s in [-1.,1.]:
		slab(s*.602,.786,-.59,.989,.223,.527,LINEN,true)
		slab(s*.59,.882,-.7,.599,.084,.117,BLUSH,true)
		for j in [-1.,1.]:
			var p := Vector3(1.226*s,0,.926*j)
			c(p+Y*1.155,.105,2.281,BEAM)
			dot(p+Y*2.318,.192,BRASS)
			if j<0:
				b(p+Y*1.433-X*.114*s,.218,1.581,.177,CREAM,Z*.093*s,SOFT)
				dot(p+Y*1.061-X*.162*s,.216,fabric)
		slab(1.225*s,2.202,0,.098,.115,1.868,WOOD)
		slab(0,2.202,.927*s,2.52,.115,.111,WOOD)
	# Draped fairy lights over the pillows, leaving the foot of the bed open.
	for i in 12:
		var a := float(i)/12.
		var d := a+1./12.
		var p := Vector3((a-.5)*2.37,2.176-.351*sin(a*PI),-.855)
		bar(p,Vector3((d-.5)*2.37,2.176-.351*sin(d*PI),-.855),.022,BEAM)
		dot(p-Y*.067,.103,"ffe58e" if i%3 else BLUSH,true)

func beanbag():
	o(Y*.319,1.258,.626,1.253,fabric)
	o(Y*.607-Z*.338,1.087,.818,.57,fabric,X*-.29)
	o(Y*.464+Z*.114,.901,.19,.812,"ffdbad")
	for s in [-1.,1.]:
		o(X*.45*s+Y*.433,.382,.491,1.06,fabric,Z*s*-.15)
	o(Y*.941-Z*.353-X*.118,.431,.162,.188,MOSS,Z*.382)
	o(Y*.953-Z*.361+X*.127,.279,.104,.173,"94bd54",Z*-.396)
	b(Y*.317+Z*.619,.112,.117,.04,LINEN,Z*PI*.25,SOFT)

func hearth():
	slab(0,.155,0,2.009,.293,.621,"846e66")
	slab(0,.837,-.101,1.799,1.248,.351,BLACK)
	for s in [-1.,1.]:
		for j in 5:
			slab(s*.721,.388+.219*j,.017,.405,.201,.528,fabric if j%2 else "cc937b",true)
	for j in 5:
		slab((j-2)*.357,1.438,.023,.342,.298,.512,fabric,true)
	slab(0,1.629,0,2.003,.127,.623,BEAM)
	for i in 3:
		c(Vector3((i-1)*.284,.395,.171),.174,.251,BEAM,X*PI*.5)
		disk((i-1)*.284,.395,.302,.113,.016,"f2b876")
	disk(.478,1.824,.013,.269,.135,BRASS)
	disk(.478,1.824,.087,.216,.041,CREAM)
	bar(Vector3(.478,1.824,.111),Vector3(.433,1.893,.111),.018,INK)
	foliage(Vector3(-.632,1.69,.031))
	var flames = moving("Embers",Y*.401)
	for j in 5:
		var x := (j-2)*.187
		var h := .535-.056*absf(float(j-2))
		o(Vector3(x,.452+h*.5,.131),.27,h,.207,"ff692c",Z*(j-2)*.13,true)
		o(Vector3(x,.426+h*.309,.216),.177,h*.61,.129,"ffc13e",Vector3.ZERO,true)
	compile(flames)

func daisy():
	c(Y*.011,1.42,.021,fabric)
	for i in 12:
		var angle := TAU*i/12.
		var radial := Z.rotated(Y,angle)
		o(radial*.745+Y*.013,.632,.025,.952,CREAM,Y*angle)
		o(radial*.733+Y*.021,.533,.022,.83,fabric,Y*angle)
		o(radial*.945+Y*.029,.123,.014,.177,LINEN,Y*angle)
	c(Y*.026,1.074,.012,LINEN)
	c(Y*.033,.884,.009,HONEY)

func moonlight():
	c(Y*.083,.65,.156,fabric)
	c(Y*.184,.561,.093,BRASS)
	c(Y*.568,.104,.798,BEAM)
	o(Y*1.112,.683,.676,.643,"ffe79c",Vector3.ZERO,true)
	o(Y*.92+Z*.183,.511,.378,.281,fabric)
	o(Y*1.14+Z*.236,.372,.347,.179,LINEN)
	for s in [-1.,1.]:
		o(Vector3(s*.107,1.384,.247),.11,.326,.085,LINEN,-Z*s*.145)
		o(Vector3(s*.109,1.381,.269),.059,.21,.044,BLUSH,-Z*s*.145)
		dot(Vector3(s*.061,1.149,.318),.035,INK)
	dot(Vector3(0,1.102,.321),.039,BLUSH)

func aquarium():
	base_feet(.694,.205,.19)
	slab(0,.389,0,1.87,.531,.637,fabric)
	for s in [-1.,1.]:
		slab(.45*s,.416,.321,.853,.417,.027,BEAM)
		dot(Vector3(.125*s,.426,.348),.061,BRASS)
		slab(.888*s,1.104,0,.067,.917,.611,BEAM)
	slab(0,1.087,-.146,1.773,.853,.191,"478e9e")
	slab(0,1.489,-.027,1.779,.084,.091,"a1e5dc")
	slab(0,1.579,0,1.893,.095,.693,fabric)
	slab(0,.707,0,1.897,.106,.66,BEAM)
	for i in 13:
		o(Vector3(.125*(i-6),.793,.152),.192,.119,.316,CREAM if i%3 else "dfb370")
		if i<3 or i>9:
			o(Vector3(.119*(i-6),.916,.063),.131,.341+.168*sin(i*3.73),.112,MOSS if i%2 else "84c561",Z*.4*sin(i*2.71))
	for i in 6:
		dot(Vector3(.511+.051*sin(i*2),.886+i*.094,.173),.036+.007*(i%3),AQUA,true)
	var shoal = moving("Fish",Y*1.126)
	for i in 3:
		var p := Vector3((i-1)*.364,1.047+.243*sin(i*1.41),.215)
		var color: String = [HONEY,BLUSH,"54c6d4"][i]
		o(p,.381,.215,.179,color)
		o(p-X*.186,.143,.207,.091,color,Z*.131)
		o(p,.075,.219,.188,LINEN)
		dot(p+Vector3(.109,.027,.069),.046,INK)
	compile(shoal)

func rattan():
	for j in [-1.,0.,1.]:
		base = Transform3D(Basis(Y,-j*.38),X*j*.682+Z*absf(j)*.12-Z*.087)
		for s in [-1.,1.]:
			c(Vector3(s*.331,.917,0),.081,1.831,BEAM)
			dot(Vector3(s*.331,1.842,0),.118,BRASS)
		slab(0,.976,0,.653,1.641,.069,fabric)
		disk(0,1.628,0,.612,.067,fabric)
		for k in 8:
			slab((k-3.5)*.076,.978,0,.035,1.59,.096,"f3cd94")
		for k in 4:
			slab(0,.33+.407*k,0,.682,.041,.127,BEAM)

func taps(x: float,y: float,z: float):
	c(Vector3(x,y+.112,z),.056,.228,BRASS)
	bar(Vector3(x,y+.219,z),Vector3(x,y+.219,z+.157),.061,BRASS)
	c(Vector3(x,y+.181,z+.149),.059,.094,BRASS)
	for s in [-1.,1.]:
		c(Vector3(x+s*.123,y+.059,z),.066,.117,BRASS)
		c(Vector3(x+s*.123,y+.116,z),.075,.037,BLUSH if s<0 else AQUA)

func sinks():
	base_feet(.978,.233,.219)
	slab(0,.489,0,2.22,.691,.656,fabric)
	slab(0,.849,0,2.283,.109,.733,LINEN)
	slab(0,1.399,-.297,2.216,1.173,.098,BEAM)
	for s in [-1.,1.]:
		var x: float = s*.547
		slab(x,.489,.317,.985,.548,.056,BEAM)
		slab(x,.489,.334,.9,.475,.046,fabric)
		slab(x,.618,.356,.336,.055,.054,BRASS)
		o(Vector3(x,.933,.076),.823,.186,.495,LINEN)
		o(Vector3(x,.995,.076),.643,.081,.326,AQUA)
		taps(x,.892,-.173)
		disk(x,1.556,-.23,.882,.135,BRASS)
		disk(x,1.556,-.153,.77,.037,"bbe1e2")
		b(Vector3(x-.077,1.677,-.13),.373,.051,.029,LINEN,Z*.734)

func bathtub():
	base_feet(.809,.364,.325,.141)
	slab(0,.525,0,2.066,.64,.985,fabric,true)
	slab(0,.788,0,2.179,.174,1.092,LINEN,true)
	slab(0,.863,0,1.865,.077,.886,AQUA,true)
	taps(-.733,.847,-.431)
	for i in 12:
		var p := Vector3(.453+.314*sin(float(i)*3.77),.9+.067*sin(i*1.91),cos(float(i)*2.14)*.293)
		dot(p,.149+.058*cos(i*6.47),LINEN)
	o(Vector3(-.276,.982,.189),.262,.179,.171,HONEY)
	dot(Vector3(-.351,1.076,.189),.146,HONEY)
	o(Vector3(-.434,1.054,.202),.092,.059,.094,CLAY)
	dot(Vector3(-.369,1.09,.251),.022,BLACK)

func mug(p: Vector3,tint: String):
	c(p+Y*.092,.181,.175,tint)
	c(p+Y*.178,.149,.011,"6e4029")
	part(RING,p+X*.101+Y*.094,Vector3(.106,.133,.106),tint,X*PI*.5)

func coffee():
	base_feet(.747,.275,.145)
	slab(0,.512,0,1.786,.772,.753,fabric)
	slab(0,.915,0,1.851,.103,.814,BEAM)
	for i in 3:
		var x := (i-1)*.574
		slab(x,.515,.38,.516,.611,.035,"c58c55")
		slab(x,.739,.389,.174,.041,.056,BRASS)
	slab(-.347,1.25,-.104,.811,.532,.414,IRON,true)
	slab(-.347,1.455,.094,.834,.208,.366,fabric,true)
	slab(-.347,1.02,.166,.803,.078,.418,BLACK)
	for i in [-1.,1.]:
		var x: float = -.343+.196*i
		disk(x,1.44,.272,.092,.05,BRASS)
		c(Vector3(x,1.336,.192),.086,.124,BLACK)
		mug(Vector3(x,1.061,.19),LINEN)
	c(Vector3(.414,1.113,-.107),.324,.295,LINEN)
	c(Vector3(.414,1.274,-.107),.351,.058,BRASS)
	dot(Vector3(.413,1.325,-.107),.096,BEAM)
	mug(Vector3(.51,.971,.227),BLUSH)

func bakery():
	slab(0,.389,0,1.665,.763,.633,fabric)
	slab(0,1.149,-.27,1.632,1.004,.094,BEAM)
	for s in [-1.,1.]:
		slab(.797*s,1.14,0,.118,1.101,.658,WOOD)
		slab(s*.387,.386,.323,.696,.61,.042,"facb8b")
		dot(Vector3(s*.116,.482,.338),.067,BRASS)
	slab(0,1.655,0,1.736,.139,.704,fabric)
	for j in 2:
		var y := .793+j*.42
		slab(0,y,0,1.641,.082,.669,LINEN)
		for i in 3:
			var v := Vector3((i-1)*.472,y+.176,.032)
			if j==0:
				o(v,.422,.255,.484,"d98837")
				for k in [-1,0,1]:
					b(v+Vector3(.084*k,.118,0),.036,.022,.256,"ffe1a1",Y*.29)
			else:
				part(RING,v,Vector3(.401,.458,.401),"c67c36")
				part(RING,v+Y*.041,Vector3(.409,.384,.409),[BLUSH,CREAM,"804632"][i])
				for k in 4:
					dot(v+Y*.105+Z.rotated(Y,k*1.57)*.167,.043,HONEY)

func record():
	base_feet(.626,.25,.187)
	slab(0,.45,0,1.461,.601,.715,fabric)
	slab(-.346,.442,.351,.609,.491,.052,BLACK)
	for i in 12:
		var tint: String = [LINEN,RED,"419ba9",BRASS,BEAM][i%5]
		b(Vector3(-.581+.043*i,.44,.365),.033,.442,.025,tint,Z*.084)
	for i in [0,1]:
		disk(.196+.347*i,.44,.344,.283,.067,INK)
		disk(.196+.347*i,.44,.381,.198,.018,BLACK)
	slab(0,.799,0,1.491,.161,.734,BEAM)
	c(Vector3(-.304,.897,0),.681,.049,BRASS)
	c(Vector3(.39,.907,-.19),.166,.152,IRON)
	bar(Vector3(.39,.978,-.19),Vector3(.138,.962,.176),.051,LINEN)
	slab(.064,.955,.176,.163,.074,.074,RED)
	var vinyl = moving("Vinyl",Vector3(-.304,.951,0))
	c(Vector3(-.304,.935,0),.649,.036,BLACK)
	c(Vector3(-.304,.961,0),.216,.027,HONEY)
	dot(Vector3(-.304,.975,0),.049,LINEN)
	bar(Vector3(-.244,.957,.118),Vector3(-.183,.957,.241),.014,IRON)
	compile(vinyl)

func piano():
	slab(0,.748,-.169,1.881,1.439,.398,fabric)
	slab(0,1.459,-.17,1.92,.102,.465,BEAM)
	slab(0,.798,.089,1.876,.171,.612,fabric)
	slab(0,1.166,.041,.758,.369,.095,"f6eaca")
	for i in 21:
		var x := (i-10)*.077
		slab(x,.894,.241,.073,.058,.277,LINEN)
		if i%7 not in [2,6]:
			slab(x+.036,.949,.179,.045,.07,.167,BLACK)
	for s in [-1.,1.]:
		slab(s*.858,.458,.206,.111,.848,.171,fabric)
		slab(s*.87,.903,.191,.127,.182,.409,BEAM)
		slab(s*.095,.08,.121,.094,.069,.259,BRASS)
		for n in 3:
			slab(s*.184,1.113+.061*n,.096,.246,.014,.012,INK)

func guitar():
	for s in [-1.,1.]:
		bar(Vector3(s*.363,.068,.24),Vector3(0,.119,-.289),.088,IRON)
		bar(Vector3(s*.165,.133,.21),Vector3(s*.177,.234,.21),.044,BLACK)
	bar(Vector3(0,.058,-.231),Vector3(0,1.241,-.162),.068,IRON)
	o(Y*.419,.738,.642,.31,fabric)
	o(Y*.722,.579,.51,.295,fabric)
	slab(0,1.04,.044,.131,.86,.134,BEAM)
	disk(0,.656,.137,.262,.037,CREAM)
	disk(0,.656,.161,.215,.029,BLACK)
	slab(0,.407,.138,.311,.084,.061,BEAM)
	slab(0,1.502,.039,.193,.306,.163,fabric,true)
	for j in 7:
		slab(0,.838+j*.072,.121,.139,.015,.021,BRASS)
	for i in [-1.,1.]:
		for k in 3:
			dot(Vector3(i*.129,1.407+k*.086,.046),.069,BRASS)
		bar(Vector3(i*.039,.403,.183),Vector3(i*.039,1.529,.156),.009,CREAM)

func easel():
	for s in [-1.,1.]:
		bar(Vector3(.47*s,.03,.195),Vector3(.081*s,1.779,-.153),.102,BEAM)
	bar(Vector3(0,.04,-.316),Vector3(0,1.697,-.145),.093,BEAM)
	slab(0,.647,.149,1.154,.096,.281,WOOD)
	slab(0,1.176,.118,1.108,.977,.143,fabric)
	slab(0,1.176,.201,.994,.856,.054,"ffb07c")
	disk(.179,1.313,.23,.326,.041,"fff1ae")
	o(Vector3(-.196,1.041,.241),.602,.429,.039,"8281ab")
	o(Vector3(.213,1.001,.25),.562,.33,.033,"51938e")
	slab(0,.864,.27,.997,.228,.039,"477c92")
	for i in 3:
		slab(.11+.109*sin(i*2),.796+i*.064,.299,.15,.025,.015,LINEN)

func arcade():
	slab(0,.429,0,.967,.844,.937,fabric)
	slab(0,1.289,-.167,.921,1.151,.667,fabric)
	slab(0,1.873,-.082,1.021,.182,.821,INK,true)
	slab(0,1.863,.343,.776,.138,.04,HONEY)
	slab(0,1.394,.195,.834,.713,.16,BLACK,true)
	slab(0,1.382,.263,.753,.598,.072,"285574")
	for i in [-1.,1.]:
		b(Vector3(i*.067,1.395,.305),.208,.353,.037,BLUSH,Z*(-i*PI*.25),SOFT)
		disk(i*.095,1.468,.31,.219,.034,BLUSH)
		o(Vector3(i*.308,1.525,.32),.067,.074,.024,LINEN,Vector3.ZERO,true)
	slab(0,.89,.229,1.019,.192,.565,BLACK)
	c(Vector3(-.266,1.043,.349),.038,.213,IRON)
	dot(Vector3(-.266,1.137,.349),.137,RED)
	for i in 3:
		c(Vector3(.061+.129*i,.997,.346),.102,.079,[HONEY,RED,MINT][i])
	slab(0,.533,.466,.34,.259,.082,INK)
	for s in [-1.,1.]:
		slab(s*.062,.533,.513,.039,.122,.02,HONEY)

func cat_tree():
	slab(0,.076,0,1.39,.139,.878,fabric,true)
	for s in [-1.,1.]:
		var h := 1.478 if s<0 else .857
		c(Vector3(s*.331,h*.5+.137,-.076),.213,h,"e7b277")
		for j in 8:
			c(Vector3(s*.331,.186+j*h/8.,-.076),.226,.037,LINEN)
		slab(s*.331,h+.123,0,.714,.148,.759,fabric,true)
	slab(-.336,1.771,0,.716,.263,.739,CREAM,true)
	o(Vector3(-.336,1.879,0),.631,.144,.661,BLUSH)
	slab(.295,.459,.035,.738,.661,.678,fabric,true)
	disk(.295,.467,.364,.423,.048,BEAM)
	disk(.295,.467,.392,.339,.035,BLACK)
	bar(Vector3(.01,1.588,.252),Vector3(.01,1.303,.252),.021,IRON)
	dot(Vector3(.01,1.254,.252),.149,HONEY)

func sewing():
	for i in [-1.,1.]:
		slab(.677*i,.472,0,.164,.919,.72,BEAM)
	slab(0,.88,0,1.676,.139,.825,WOOD)
	slab(-.176,.979,.052,1.073,.082,.58,LINEN)
	slab(.166,1.183,.033,.268,.467,.39,fabric,true)
	slab(-.161,1.341,.033,.94,.218,.37,fabric,true)
	slab(-.52,1.236,.033,.193,.259,.321,CREAM)
	c(Vector3(-.532,1.078,.114),.024,.119,IRON)
	disk(.149,1.262,.23,.199,.047,LINEN)
	disk(.149,1.26,.257,.093,.035,BRASS)
	slab(-.365,1.028,.177,.439,.016,.443,BLUSH)
	slab(-.365,.85,.411,.439,.367,.027,BLUSH)
	for i in 3:
		var pos := Vector3(.633,1.085,(i-1)*.224)
		c(pos,.142,.277,CREAM)
		c(pos,.175,.172,[HONEY,MINT,RED][i])

func swing():
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			bar(Vector3(s*1.239,.044,k*.661),Vector3(s*1.181,2.243,0),.162,BEAM)
		slab(s*1.211,.784,0,.103,.101,.92,BRASS)
	slab(0,2.212,0,2.649,.203,.219,BEAM)
	for i in 9:
		slab((i-4)*.303,2.38,0,.31,.162,1.497,fabric if i%2==0 else CREAM,true)
		o(Vector3((i-4)*.303,2.279,.684),.31,.214,.112,fabric if i%2==0 else CREAM)
	var seat = moving("Swing",Y*2.157)
	for s in [-1.,1.]:
		dot(Vector3(s*.988,2.169,0),.195,BRASS)
		for k in [-1.,1.]:
			bar(Vector3(s*.988,2.139,0),Vector3(s*.988,.459,k*.332),.046,IRON)
		slab(s*.911,.763,0,.098,.092,.766,BEAM)
		slab(s*.911,.628,.254,.066,.267,.058,WOOD)
	slab(0,.434,0,2.074,.173,.881,WOOD)
	slab(0,.536,0,1.831,.154,.862,fabric,true)
	b(Vector3(0,.819,-.347),1.904,.688,.18,fabric,-X*.139,SOFT)
	compile(seat)

static func swing_angle(t: float,occupied: bool) -> float:
	return (.105 if occupied else .021)*sin(t*2.2)

static func pose(n: Node3D,t: float,occupied: bool):
	match n.name:
		&"Swing":
			n.rotation.x = swing_angle(t,occupied)
		&"Fish":
			n.position.x = .179*sin(t*1.377)
			n.position.y = 1.126+.034*sin(t*2.047)
		&"Vinyl":
			n.rotation.y = fmod(t*3.49,TAU)
		&"Embers":
			n.scale.y = .961+.104*sin(t*4.7)+.062*sin(t*9.38)
