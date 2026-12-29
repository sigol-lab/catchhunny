extends "res://valley/kit_builder.gd"
## Work structures use the same centre lines and widths as ticket.gd.
## Permanent invisible floors hold unloaded cargo when neither player is
## nearby. Only the trim, lamps, signage and roof stream with the camera.
const T = preload("res://valley/ticket.gd")
var job: Array
var dest: bool
var site
var face := 1.
var height := .0
var state := {}
var decor: Node3D
var roof: Node3D
var wall: StaticBody3D
var detail := false
const CHALK := "f3efdd"
const PALE := "f0d5b2"
const SIGNAL := "da783c"
const PORT := "274e63"
const CELLAR := "536b75"

func create(game,base: Node3D,data: Array,finish: bool,slot: int) -> Dictionary:
	g = game
	job = data
	site = game.street()
	dest = finish
	face = job[T.SIGN0]
	ink = T.TINTS[slot]
	height = T.end_height(job) if dest else T.source_height(job)
	root = g.group(base)
	root.name = ("Route_Destination_" if dest else "Route_Source_")+str(data[T.JOB])
	root.transform = T.frame(job,dest)
	body = S.fixed(root)
	wall = S.fixed(root)
	state = {"root":root,"body":body,"wall":wall,"props":null,"roof":null,"spray":null,
		"sign":null,"finish":dest,"busy":false,"v":data[T.SERIAL],"at":T.point(job,dest),"delay":.0}
	shape_site()
	if not state.has("switch"): state.switch = Vector3(-face*2.71,height+.044,-1.47) if not dest else Vector3(0.,.0,4.81)
	return state

func solid(c: Vector3,size: Vector3,color: String,angle:=Vector3.ZERO,r:=.028,barricade:=false):
	if detail:
		var keep := node
		if barricade: node = state.broken
		var mesh = box(c,size,color,r,angle)
		node = keep
		if color in [GOLD,SLATE,STEEL,DARK]: S.surface(g,mesh,color,.36,.453)
	else:
		S.shape(wall if barricade else body,c,size,angle)

func slope(x: float,z: float,wide: float,length: float,rise: float,stepped: bool):
	if rise<=.0: return
	var a := atan2(rise,length)
	var pad := Vector3(x,rise*.5-.117,z+length*.5)
	var total := Vector2(rise,length).length()
	var span := Vector3(wide,.201,total+.043)
	var slope0 := Vector3(a,0,0)
	solid(pad,span,SLATE if stepped else "ac9980",slope0)
	if detail:
		var count := ceili(rise/.179) if stepped else 18
		for j in count:
			var t := (j+.5)/float(count)
			var at := Vector3(x,rise*(1.-t),z+length*t)
			if stepped:
				box(at,Vector3(wide,.091,length/count+.03),WOOD)
				box(at+Vector3(0,.055,length/count*.393),Vector3(wide,.023,.028),CREAM)
			else:
				box(at,Vector3(wide-.12,.019,.078),DARK,.007,slope0)
	for side in [-1.,1.]:
		var center := pad+Vector3(side*(wide*.5-.01),.271,.0)
		if stepped:
			solid(center+Vector3.UP*.319,Vector3(.081,1.012,total-.118),WOOD,slope0)
			if detail: metal(center+Vector3.UP*.826,Vector3(.091,.092,total),BRASS,.028,slope0)
		else:
			solid(center,Vector3(.133,.314,total),GOLD,slope0)
			if detail:
				for j in 7:
					var t := (j+.123)/7.
					box(Vector3(center.x,rise*(1.-t)+.34,z+length*t),Vector3(.131,.103,.508),DARK,.015,slope0)

func shape_site():
	if not dest:
		source()
	else:
		receive_site()

func source():
	var kind: int = T.START[job[T.SOURCE]][0]
	if kind==T.CELLAR:
		# The sunken car park is a permanent part of the terrain. Leave
		# the middle lane open to the ramp even with both tickets here.
		for x in [-1.,1.]:
			solid(Vector3(x*4.041,.511,-3.79),Vector3(.321,1.02,7.42),SLATE)
		solid(Vector3(0.,.49,-9.615),Vector3(8.027,1.07,.33),DARK)
		cell_access()
		return
	# Open side aisle to the loading platform is always at least 4.263 m.
	var y := height
	var shade := "b18461" if kind==T.CHALET else "dbb588" if kind==T.HOUSE else "8baba2"
	var rear := Vector3(0,y+1.598,-11.364)
	solid(Vector3(0,y*.5-.031,-6.401),Vector3(17.873,y+.053,10.479),"928476")
	solid(rear,Vector3(17.963,3.209,.268),shade)
	for side in [-1.,1.]:
		var x = side*8.81
		solid(Vector3(x,y+.528,-6.247),Vector3(.191,1.062,10.13),shade)
		for j in 3: solid(Vector3(x,y+1.567,-11.277+j*4.95),Vector3(.272,3.142,.231),NUT)
	var secondary := T.service(job)
	var front := -1.354
	var gap = job[T.OPENING]*.01
	var doors := [[-8.871,-2.717-gap*.5],[-2.717+gap*.5,4.953-secondary*.5],[4.953+secondary*.5,8.871]]
	for interval in doors:
		var x: float = face*(interval[0]+interval[1])*.5
		var width: float = interval[1]-interval[0]
		solid(Vector3(x,y+1.511,front),Vector3(width,3.119,.236),shade)
	solid(Vector3(.0,y+3.092,front),Vector3(17.693,.25,.279),SLATE)
	slope(4.953*face,-1.228,secondary,10.82,y,false)
	if job[T.WALL]==T.BROKEN:
		solid(Vector3(-2.717*face,y+1.367,-1.34),Vector3(gap,2.682,.127),SLATE,Vector3.ZERO,.03,true)
		if detail:
			var keep := node
			node = state.broken
			for j in 2: metal(Vector3(-2.717*face+(j-.5)*.116,y+1.36,-1.263),Vector3(.034,2.727,.037),DARK)
			node = keep
		if y>.231: slope(-2.717*face,-1.228,gap,6.389,y,true)
	elif job[T.WALL]==T.COLLAPSE:
		rubble(Vector3(-2.717*face,y,front),gap)
		slope(-2.717*face,-1.228,gap,6.358,y,true)
	else:
		slope(-2.717*face,-1.228,gap,5.769,y,true)
	if detail:
		for j in 4:
			var at := Vector3(face*(4.953-secondary*.35+(j%2)*secondary*.7),y+.046,-2.663-j*.95)
			box(at,Vector3(.183,.043,.369),GOLD,.011)
		var under := y>1.9
		if under:
			for j in 6:
				var pos := Vector3((j-2.5)*2.842,1.549,-1.144)
				metal(pos,Vector3(2.421,2.556,.165),CELLAR)
				for i in 6: box(pos+Vector3(0,(i-2.5)*.39,.083),Vector3(2.438,.058,.066),STEEL)
		awning(kind)

func cell_access():
	# A failed lift at a cellar blocks only the service bay. There is
	# always a second exit to the real inclined road to the north.
	var x := -face*2.88
	var at := Vector3(x,.0,.04)
	state.switch = at
	if job[T.WALL]==T.COLLAPSE:
		rubble(at,2.21)
	elif job[T.WALL]==T.BROKEN:
		solid(at+Vector3.UP*1.449,Vector3(2.26,2.882,.138),STEEL,Vector3.ZERO,.025,true)
	elif job[T.WALL]==T.STAIR:
		for i in 4:
			var rise := (4-i)*.191
			solid(at+Vector3(.0,rise*.5,i*.467),Vector3(1.437,rise,.467),SLATE)
	if not detail: return
	for side in [-1.,1.]:
		var p := Vector3(4.033*side,.0,-7.36)
		metal(p+Vector3.UP*2.239,Vector3(.224,4.458,.242))
		for j in 4: box(p+Vector3.UP*(.41+j*.435),Vector3(.249,.216,.259),GOLD if j%2 else BLACK)
	S.plaque(site,node,Vector3(.0,2.636,-9.44),T.tag(job),4.19,.77,ink)
	S.light(node,Vector3(0,3.761,-4.206),8.72,"ffddae",2.117)

func rubble(at: Vector3,gap: float):
	for i in 3:
		for j in 3-i:
			var x: float = (j-(2-i)*.5)*gap/3.
			var v := at+Vector3(x,i*.521+.281,sin(i*4.69+j*2.78)*.132)
			solid(v,Vector3(gap*.324,.553,.615),["908478","ac9170","81776c"][(j+i)%3],Vector3(.0,x*.076,x*.067),.078,true)
	if detail:
		var keep := node
		node = state.broken
		for i in 4:
			var v := at+Vector3(gap*(i-1.5)*.166,(i%2)*.267+1.098,.381)
			metal(v,Vector3(.071,1.038,.082),COPPER,.031,Vector3(.21,.13,(i-1.5)*.693))
		node = keep

func awning(kind: int):
	var y := height
	var color := NUT if kind==T.CHALET else TEA if kind==T.HOUSE else PORT
	var save := node
	node = roof
	box(Vector3(0,y+3.385,-6.335),Vector3(18.72,.286,10.871),color)
	if kind==T.CHALET:
		for side in [-1.,1.]:
			box(Vector3(0,y+4.381,-6.31+side*2.895),Vector3(19.366,.429,6.39),NUT,.042,Vector3(side*.335,0.,0.))
			for j in 13:
				metal(Vector3((j-6)*1.546,y+4.597,-6.31+side*2.895),Vector3(.102,.101,6.421),COPPER,.018,Vector3(side*.335,.0,.0))
		box(Vector3(6.59,y+4.798,-8.93),Vector3(.79,2.352,.816),SLATE,.062)
	else:
		for j in 3:
			var p := Vector3(5.978-j*1.86,y+3.906,-9.306)
			metal(p,Vector3(1.184,.831,.716),STEEL)
			for t in 6: box(p+Vector3(.0,.108*(t-2.5),.363),Vector3(1.059,.046,.033),DARK)
	box(Vector3(0,y+3.244,-.464),Vector3(18.163,.139,1.638),ink,.027,Vector3(.159,.0,.0))
	if kind==T.HOUSE:
		for j in 14:
			box(Vector3((j-6.5)*1.339,y+3.289,-.466),Vector3(.536,.075,1.687),SALT,.018,Vector3(.159,0.,.0))
	node = save
	S.plaque(site,node,Vector3(-face*.919,y+3.389,.422),T.tag(job),4.111,.707,color)
	for j in 5:
		var p := Vector3((j-2)*3.291,y+1.835,-11.203)
		box(p,Vector3(2.71,1.964,.085),NUT)
		box(p+Vector3.BACK*.077,Vector3(2.55,1.766,.049),COLD)
		for x in [-1.,.0,1.]: box(p+Vector3(x*.901,0.,.102),Vector3(.06,1.781,.061),SALT)
	for j in 3:
		var p := Vector3((j-1)*5.86,y+2.896,-5.57)
		box(p,Vector3(1.87,.276,.249),STEEL)
		box(p-Vector3.UP*.144,Vector3(1.711,.056,.218),LAMP)
	S.light(node,Vector3(.0,y+2.671,-4.652),9.84,"ffe2be",1.847)
	for side in [-1.,1.]:
		var pos := Vector3(8.577*side,y+1.477,-1.211)
		metal(pos,Vector3(.201,3.049,.276),STEEL)
		box(pos+Vector3.UP*.633,Vector3(.278,.226,.411),LAMP,.074)
		for j in 4: box(pos+Vector3(0,-1.349+j*.312,.136),Vector3(.225,.146,.04),BLACK if j%2 else GOLD)

func receive_site():
	var kind: int = T.END[job[T.TARGET]][0]
	var island := kind==T.ISLAND
	var cliff := kind==T.CLIFF
	var half := T.end_half(job)
	var mid := Vector3(.0,height,-5.991 if cliff else -1.375)
	var w0: float = 4.831 if island else 6.417
	var back := -9.12 if cliff else -4.43
	var shade := "948578" if cliff else "409698" if island else "b77757"
	if cliff:
		solid(Vector3(.0,height*.5-.022,-7.704),Vector3(w0*2.,height+.036,9.112),"817572")
		slope(.0,-3.172,6.595,10.47,height,false)
	solid(Vector3(.0,height+1.645,back),Vector3(w0*2.,3.313,.322),shade)
	for side in [-1.,1.]:
		solid(Vector3(side*w0,height+.607,back+2.783),Vector3(.298,1.231,5.582),shade)
		for i in 2: solid(Vector3(side*w0,height+1.61,back+.024+5.271*i),Vector3(.317,3.337,.331),NUT)
	if job[T.EVENT]==T.BLOCK:
		var aim := Vector3(-face*(1.82 if island else 2.41),.0,10.114 if cliff else 4.773)
		var reach := 3.561 if island else 5.221
		state.switch = aim
		for side in [-1.,1.]:
			solid(aim+Vector3(side*reach*.387,.647,0.),Vector3(.223,1.263,.247),DARK,Vector3.ZERO,.028,true)
			solid(aim+Vector3(side*reach*.387,.098,0.),Vector3(.398,.196,.79),BLACK,Vector3.ZERO,.039,true)
		solid(aim+Vector3.UP*.944,Vector3(reach,.473,.197),SIGNAL,Vector3.ZERO,.026,true)
		if detail:
			var temp := node
			node = state.broken
			for j in 8:
				var at := aim+Vector3((j-3.5)*reach*.12,.947,.0)
				for side in [-1.,1.]: box(at+Vector3.BACK*side*.098,Vector3(.182,.47,.026),SALT,.011,Vector3(.0,.0,-.42))
			for side in [-1.,1.]: cylinder(aim+Vector3(side*reach*.385,1.311,.0),.091,.168,GOLD)
			node = temp
	if not detail: return
	var sorting := T.group(job)==T.SORT
	if sorting:
		for i in 2: S.pad(site,node,mid+Vector3(half.x*(i-.5),0.,.0),half.x-.04,half.y*2.,T.TINTS[i],SALT)
	else: S.pad(site,node,mid,half.x*2.,half.y*2.,ink,SALT)
	var save := node
	node = roof
	box(Vector3(.0,height+3.417,back+2.517),Vector3(w0*2.+.847,.317,6.487),shade,.077,Vector3(.04,.0,.0))
	for i in 14:
		var p := Vector3((i-6.5)*w0/6.741,height+3.487,back+2.517)
		metal(p,Vector3(.101,.237,6.566),STEEL,.027,Vector3(.04,0.,0.))
	box(Vector3(0.,height+3.23,back+5.75),Vector3(w0*2.+.861,.373,.26),ink)
	for i in 17:
		box(Vector3((i-8)*w0*.121,height+3.172,back+5.829),Vector3(.229,.251,.139),CREAM)
	node = save
	S.plaque(site,node,Vector3(0.,height+2.36,back+.26),T.tag(job,true),5.42,.776,ink)
	for a in [-1.,1.]:
		var p := Vector3(a*(w0-1.027),height+1.592,back+.188)
		box(p,Vector3(1.283,2.797,.151),NUT)
		for j in 4: box(p+Vector3(0.,(j-1.5)*.556,.085),Vector3(1.107,.467,.047),SKY)
		metal(p+Vector3(.0,1.446,.381),Vector3(.642,.299,.474),BRASS)
		box(p+Vector3(.0,1.269,.381),Vector3(.507,.107,.409),LAMP)
	if island:
		for side in [-1.,1.]:
			for j in 3:
				var at := Vector3(side*w0,.0,back+1.255+j*1.842)
				cylinder(at+Vector3.UP*.739,.208,1.502,WOOD)
				for q in 3: cylinder(at+Vector3.UP*(1.237+q*.054),.238,.046,CREAM)
	if cliff:
		for j in 5:
			for x in 9: box(Vector3((x-4)*1.37,.32+j*.643,-3.166),Vector3(1.341,.617,.131),"766d67" if (x+j)%3 else "85766b",.079)
	S.light(node,mid+Vector3.UP*2.674,7.41,"ffd598",1.254)
	if T.group(job)==T.RINSE:
		for j in 6:
			var here := Vector3((j-2.5)*1.31,height+2.924,mid.z)
			metal(here,Vector3(1.41,.137,.177))
			cylinder(here-Vector3.UP*.115,.109,.173,BRASS)
		state.spray = g.group(decor)
		node = state.spray
		for j in 6:
			for t in 3:
				var p := Vector3((j-2.5)*1.31+(t-1)*.129,height+1.569,mid.z)
				box(p,Vector3(.039,2.27,.042),"b3f3f7",.018,Vector3((t-1)*.131,.0,(t-1)*.104))
		state.spray.hide()
		node = save

func furnish(game,record0: Dictionary,data: Array,slot: int):
	g = game
	site = game.street()
	state = record0
	job = data
	face = job[T.SIGN0]
	ink = T.TINTS[slot]
	dest = state.finish
	height = T.end_height(job) if dest else T.source_height(job)
	root = state.root
	detail = true
	decor = g.group(root)
	roof = g.group(decor)
	state.props = decor
	state.broken = g.group(decor)
	state.roof = roof
	state.spray = null
	node = decor
	shape_site()
	g.batch_props(decor)
	for part in [roof,state.broken,state.spray]:
		if is_instance_valid(part): g.batch_props(part)
