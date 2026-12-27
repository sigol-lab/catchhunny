extends "res://village/painter.gd"
## Fixed island furniture is batched by neighbourhood. Moving parts and
## user-owned furnishings have a separate lifecycle in voyages.gd.
const I = preload("res://village/islet.gd")
const BLUE := "226b80"
const RUST := "b24f43"
const MILK := "ffefd8"
const CLOUD := "bcd8df"
const SUN := "ffc265"
const FOAM := "e3fcf4"
const TOWER := 13.6
const HOUSES := [
	[1009,-380,"netloft",-1],[1016,-397,"linen",-1],[1035,-403,"sailmaker",2],
	[1064,-399,"spares",2],[1081,-382,"guesthouse",1],[1085,-352,"posthouse",1],
	[1085,-322,"honeysuckle",1],[1085,-292,"suds",1],[1086,-263,"snowbell",1],
	[1014,-264,"granary",0],[1009,-285,"bath",-1],[1008,-324,"cabinetry",-1],
	[1030,-200,"sailmaker",2],[1013,-201,"netloft",2],[1106,-225,"linen",2]]
const TREES := [
	[972,-403],[974,-391],[961,-344],[978,-337],[965,-322],[962,-294],[961,-285],
	[957,-233],[974,-196],[1026,-191],[1043,-191],[1083,-200],[1091,-213],
	[1116,-232],[1116,-281],[1114,-320],[1113,-370],[1103,-398],[1085,-419],
	[1072,-435],[1031,-439],[1017,-433],[986,-422],[984,-404],[999,-422],
	[1024,-397],[1086,-369],[1088,-337],[1089,-311],[1089,-278],[1016,-337],
	[1005,-369],[1016,-364],[1004,-276],[1009,-242],[992,-246],[992,-291]]
const GROVES := [
	[1044,-466],[1059,-453],[1068,-446],[1023,-440],[1064,-437],[987,-433],[999,-432],
	[1058,-432],[1067,-429],[1007,-428],[1075,-428],[1100,-416],[1093,-413],[984,-412],
	[1028,-410],[1020,-408],[1046,-408],[1056,-406],[1097,-404],[1109,-404],[983,-394],
	[1055,-394],[1117,-391],[1105,-390],[1041,-389],[1026,-388],[1112,-384],[961,-383],
	[1019,-371],[1000,-358],[1019,-354],[1077,-347],[1091,-344],[962,-334],[1023,-334],
	[957,-323],[1009,-309],[1017,-308],[997,-307],[1083,-305],[1023,-299],[1006,-295],
	[1018,-292],[988,-282],[1021,-277],[1014,-274],[990,-273],[1022,-269],[995,-265],
	[1003,-264],[987,-256],[1000,-256],[1021,-256],[1082,-253],[958,-252],[1126,-251],
	[1004,-249],[1020,-248],[1111,-248],[1078,-245],[1118,-245],[954,-242],[997,-240],
	[1129,-240],[989,-238],[1109,-238],[998,-230],[1127,-229],[952,-227],[991,-225],
	[1116,-224],[1087,-220],[1101,-216],[1027,-212],[1001,-202],[1094,-201],[983,-197],
	[994,-195],[1002,-189],[984,-188],[963,-187],[974,-187],[1091,-186],[1082,-185],
	[1011,-184],[1059,-180],[1068,-178],[1002,-176]]
var site
var art

static func q(at: Vector2,h:=0.) -> Vector3:
	return Vector3(at.x,h,at.y)

func build(field,source,belt):
	site = field
	art = source
	init(field.game)
	# Isolate the navigation landmark so it never vanishes in the middle
	# of an approach. Keep the little fittings culled with their own bins.
	lighthouse()
	var before: int = field.land.get_child_count()
	compile(field.land,true,null,64.)
	for k in range(before,field.land.get_child_count()):
		var batch: GeometryInstance3D = field.land.get_child(k)
		if batch.visibility_range_end>80.: batch.visibility_range_end = 414.
	span()
	wharves()
	market()
	plaza()
	village(belt)
	landings()
	compile(field.land,true,null,57.)
	site = null
	art = null

func placard(at: Vector3,words: String,yaw:=0.,tint:=BLUE,w:=3.35):
	base = shift(at.x,at.y,at.z,yaw)
	for sign0: int in [-1,1]: c(X*w*.36*sign0+Y*1.397,.162,2.81,DARK)
	b(Y*2.153,w,.967,.229,tint)
	b(Y*2.665,w+.096,.067,.286,CREAM)
	var label: Label3D = site.sign_at(site.land,base*Vector3(0,2.154,.151),words,tint,.0067)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.visibility_range_end = 54.
	label.rotation.y = yaw
	base = Transform3D.IDENTITY

func span():
	var middle := Vector3(915.,0,I.BRIDGE)
	b(middle-Y*.294,90.,.562,14.22,IRON,Vector3.ZERO,CUBE)
	for j in 18:
		b(middle+X*(j-8.5)*5.+Y*.006,2.163,.026,.146,SUN,Vector3.ZERO,CUBE)
	for sign0: int in [-1,1]:
		var rim := middle+Z*7.02*sign0
		for h in [.62,1.195]:
			b(rim+Y*h,90.07,.113,.184,"4a9ba4",Vector3.ZERO,CUBE)
		b(rim+Y*.179,90.11,.415,.507,MILK,Vector3.ZERO,CUBE)
		b(rim+Y*.006-Z*sign0*.917,89.92,.025,.134,MILK,Vector3.ZERO,CUBE)
		for j in 31:
			var foot := rim+X*(j-15)*3.
			b(foot+Y*.717,.24,1.214,.248,BLUE)
			if j%5: continue
			c(foot+Y*2.41,.122,4.917,BLUE)
			c(foot+Y*4.571,.477,.648,GLOW,Vector3.ZERO,DRUM,true)
			c(foot+Y*4.953,.671,.277,BLUE,Vector3.ZERO,CONE)
			art.lights.append(foot+Y*4.527)
		for half: int in [-1,1]:
			var bottom := rim+X*half*22.5+Z*sign0*.718
			var last := bottom-X*22.5
			for a in 18:
				var ratio := float(a+1)/18.
				var p := bottom+X*(ratio-.5)*45.
				var tip := p+Y*sin(PI*ratio)*8.27
				bar(last,tip,.732,BLUE)
				if a%2==0: bar(p,tip,.174,MILK)
				last = tip
	placard(Vector3(860.,0,-320.3),"달조개대교",-.76,BLUE,4.1)
	placard(Vector3(968.,0,-299.3),"해안 순환로",PI-.76,BLUE,4.1)

func wharves():
	for k in 2:
		var side := 1. if k==0 else -1.
		var edge := Vector3(I.WHARF[k],0,I.SEA)
		for j in 19:
			var plank := edge-X*side*(j+.5)*1.08
			b(plank-Y*.098,1.071,.216,14.611,["ca9064","d4a57a","d6a277"][j%3],Vector3.ZERO,CUBE)
		for z: int in [-1,1]:
			var rail := edge+Z*7.28*z
			var n := (5 if z>0 else 7) if k==0 else 11
			for h in [.52,1.06]: b(rail+Y*h-X*side*(n*1.5),n*3.,.126,.188,MILK)
			for j in n+1:
				var p := rail-X*side*j*3.
				c(p+Y*.55,.361,1.74,DARK)
				c(p+Y*1.374,.367,.124,MILK)
				if j%2==0:
					part(RING,p+Y*.793-Z*z*.218,Vector3(.771,.77,.771),RED,X*PI*.5)
			for j in 3:
				b(rail-X*(4+j*5)*side-Z*1.4*z+Y*.027,3.25,.029,.158,MILK)
			# Both directions have a working call bollard on the safe side.
			var bell := edge-X*side*3.5+Z*z*5.2
			c(bell+Y*.77,.479,1.531,BLUE)
			c(bell+Y*1.413,.551,.349,SUN)
			dot(bell+Y*1.786,.578,CREAM,true)
			site.game.solid(site.ground,bell+Y*.86,Vector3(.531,1.731,.531))
		placard(edge-X*side*11.7+Z*9.7,"달조개호  ·  나루",-.5*PI*side,BLUE,4.51)

func lighthouse():
	var centre := q(I.LIGHT)
	# The spiral is a continuous helical collision deck. There are two
	# complete turns, so the top lookout is over the start of the ramp.
	c(centre+Y*8.24,5.812,16.524,MILK,Vector3.ZERO,WEDGE)
	for i in 4: c(centre+Y*(2.11+i*4.),6.04-i*.527,1.392,RED,Vector3.ZERO,WEDGE)
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 2.883
	cylinder.height = 17.
	var collider := CollisionShape3D.new()
	collider.shape = cylinder
	collider.position = centre+Y*8.44
	site.ground.add_child(collider)
	for i in 14:
		var side := Z.rotated(Y,i*PI*.45)
		var at := centre+Y*(1.5+i*.89)+side*(2.856-i*.0621)
		c(at,1.,.227,IRON,Vector3(PI*.5,i*PI*.45,0))
		o(at+side*.119,.78,.78,.23,SKY,Y*i*PI*.45)
	var prev := centre+Z*5.6
	var hand := prev+Z*1.52
	for i in 80:
		var f := float(i+1)/80.
		var side := Z.rotated(Y,f*TAU*2.)
		var foot := centre+Y*TOWER*f+side*5.6
		var tangent := (foot-prev).normalized()
		var right := Y.cross(tangent).normalized()
		var basis := Basis(right,tangent.cross(right),tangent)
		var p := (foot+prev)*.5-basis.y*.107
		var length := prev.distance_to(foot)
		var size := Vector3(3.147,.202,length+.281)
		b(p,size.x,size.y,size.z,"d9a373" if i%2 else "e3af80",basis.get_euler(),CUBE)
		site.game.solid(site.ground,p,size).basis = basis
		var end := foot+side*1.52
		for h in [.45,1.076]: bar(hand+Y*h,end+Y*h,.095,MILK)
		if i%2==1: c(end+Y*.533,.129,1.121,BLUE)
		var d := end-hand
		site.game.solid(site.ground,(hand+end)*.5+Y*.518,Vector3(.134,1.139,d.length()+.141)).rotation.y = atan2(d.x,d.z)
		hand = end
		prev = foot
	for i in 4:
		c(centre+Y*(15.77+i*.282),5.12+i*.18,.359,INK)
	c(centre+Y*17.83,4.239,2.177,GLOW,Vector3.ZERO,DRUM,true)
	for i in 12: c(centre+Y*17.75+Z.rotated(Y,i*TAU/12.)*2.206,.136,2.258,BLUE)
	c(centre+Y*19.06,5.716,.459,RED)
	c(centre+Y*20.25,6.15,2.16,RUST,Vector3.ZERO,CONE)
	c(centre+Y*21.63,.126,2.05,IRON)
	dot(centre+Y*22.74,.412,GLOW,true)
	placard(centre+Z*9.-X*3.121,"등댓불 언덕")

func market():
	var plaza_q := q(I.MARKET)
	b(plaza_q-Y*.064,25.7,.149,19.83,"e7be8d",Vector3.ZERO,CUBE)
	for j in 3:
		var accent: String = [RUST,MINT,BLUE][j]
		var p := plaza_q+X*(j-1)*7.34+Z*4.
		b(p+Y*.476,4.95,.956,1.73,DARK)
		b(p+Y*.991,5.283,.176,1.916,CREAM)
		art.block(Vector2(p.x,p.z),Vector2(5.1,1.82),1.1,"노을 장터의 가판대예요")
		for sign0: int in [-1,1]:
			c(p+X*2.417*sign0+Y*1.575,.186,3.15,WOOD)
			c(p+X*2.417*sign0+Y*2.54-Z*.566,.516,.671,GLOW,Vector3.ZERO,DRUM,true)
		for x in 11:
			var stripe := p+X*(x-5)*.51+Y*3.
			var colour: String = MILK if x%2 else accent
			b(stripe,.519,.142,3.78,colour,-X*.188)
			b(stripe-Z*1.85-Y*.447,.512,.423,.138,colour)
			o(stripe-Z*1.85-Y*.632,.51,.349,.141,colour)
			var produce := stripe-Y*1.817
			for k in 3:
				if j==0:
					o(produce+Z*(k-1)*.417,.479,.292,.352,"f8bb6e",Y*.28)
				elif j==1:
					o(produce+Z*(k-1)*.419,.467,.182,.264,"83bad5" if x%2 else "fa9e91",Y*.21)
				else:
					dot(produce+Z*(k-1)*.457,.417,["ed8451","ffcf63","b7bd5b"][x%3])
		b(p-Z*.849+Y*.494,3.037,.664,.191,accent)
		var label: Label3D = site.sign_at(site.land,p-Z*.98+Y*.494,["소금빵","은빛 생선","섬 귤"][j],accent,.0067)
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		label.rotation.y = PI
		label.visibility_range_end = 27.
	for x in [-1,1]:
		c(plaza_q+X*10.76*x-Z*6.+Y*2.47,.281,4.939,WOOD)
	for j in 21:
		var t := j*.05
		var p := plaza_q+X*(t-.5)*21.52-Z*6.+Y*(4.831-sin(t*PI)*.997)
		var tn := t+.05
		if j<20: bar(p,plaza_q+X*(tn-.5)*21.52-Z*6.+Y*(4.831-sin(tn*PI)*.997),.056,INK)
		dot(p-Y*.216,.313,["ffc768","ffa8a4","a0f0d8","fff3b0"][j%4],true)
	placard(plaza_q-X*8.87-Z*8.39,"노을 장터",PI,BLUE)

func plaza():
	# A harbour bell, under an open roof, is also a playable instrument.
	var p := q(I.SIGNAL)
	c(p,10.3,.036,"e3c390")
	for sign0: int in [-1,1]:
		var foot := p+X*2.4*sign0
		c(foot+Y*1.857,.389,3.71,DARK)
		c(foot+Y*.326,.756,.654,IRON)
		bar(foot+Y*2.431,foot+Y*3.417-X*sign0*.882,.224,DARK)
		art.block(Vector2(foot.x,foot.z),Vector2.ONE*.55,3.7,"종을 받치는 기둥이에요")
	b(p+Y*3.56,6.51,.392,.584,DARK)
	for sign0: int in [-1,1]: b(p+Y*3.938+Z*sign0*.82,6.731,.265,1.961,MINT,X*sign0*.42)
	c(p+Y*2.515,1.753,1.654,HONEY,Vector3.ZERO,WEDGE)
	c(p+Y*1.724,1.891,.158,WOOD)
	dot(p+Y*1.579,.389,INK)
	placard(p+Vector3(5.7,0,-2.6),"달조개 종각",-.541)
	var shore := q(I.COVE)
	for side: float in [-1.,1.]:
		var foot := shore+X*side*5.412
		c(foot+Y*1.574,.251,3.149,DARK)
		c(foot+Y*3.283,.559,.427,MILK)
	for j in 25:
		var ratio := float(j)/24.
		var tip := shore+X*(ratio-.5)*10.819+Y*(2.984-sin(PI*ratio)*.728)
		if j%2==1: b(tip-Y*.21,.236,.442,.061,I.COLOURS[(j/2)%6],Z*sin(ratio*12.)*.47)
		dot(tip,.127,FOAM,true)
	placard(shore+Vector3(-5.82,0,-3.78),"소원 해변",PI,MINT)

func village(belt):
	var rng := RandomNumberGenerator.new()
	rng.seed = 8627
	for j in HOUSES.size():
		var v: Array = HOUSES[j]
		var pose := shift(v[0],0,v[1],PI*.5*v[3])
		var size := Vector2(5.46,7.34) if v[3]%2 else Vector2(7.34,5.46)
		art.block(Vector2(v[0],v[1]),size,4.997,"섬마을 주민의 집이에요")
		if art.collection.stamp(site.land,"houses",v[2],pose,262.):
			art.shade_layers.building(pose,9.24,7.1,.503,true)
			for side: int in [-1,1]:
				var planter := pose*shift(side*2.725,0,3.2)
				art.collection.stamp(site.land,"garden","urn" if j%2 else "topiary",planter,73.,true,true)
		else:
			base = pose
			b(Y*1.92,7.34,3.831,5.46,CREAM)
			for sign0: float in [-1.,1.]:
				b(Y*4.29+X*sign0*1.91,4.7,.362,6.762,[MINT,RED,SKY][j%3],-Z*sign0*.392)
				b(Z*2.741+X*sign0*2.11+Y*1.75,1.446,1.59,.156,SKY)
			b(Y*1.253+Z*2.742,1.462,2.63,.223,DARK)
			base = Transform3D.IDENTITY
		patio(pose,j)
	var grove := TREES+GROVES
	for j in grove.size():
		var tree: Array = grove[j]
		var p := Vector3(tree[0],0,tree[1])
		var h := rng.randf_range(5.83,9.71) if j<TREES.size() else rng.randf_range(6.04,13.65)
		belt.add_leaf(p,h,["729e8e","88b669","ffb5b1","7bb457"][j%4])
		art.block(Vector2(p.x,p.z),Vector2.ONE*.492,h*.56,"섬 숲의 나무예요")
		# Shade, blossom and fern clusters repeat within one small draw batch.
		if j%4==2:
			art.collection.stamp(site.land,"garden","fern",shift(p.x+1.81,.018,p.z-.86,h),55.,false,true)
		for k in 4:
			var sprig := p+X.rotated(Y,2.1*k)*rng.randf_range(1.2,2.56)
			o(sprig+Y*.142,.975,.438,.789,["8bb857","87b196","89a649"][k%3])
			dot(sprig+Y*.371,.176,I.COLOURS[(j+k)%6])
	for i in range(1,I.coast.size()):
		var a: Vector2 = I.coast[i-1]
		var end: Vector2 = I.coast[i]
		if I.reserved(a) or I.reserved(end): continue
		var side := a.direction_to(end).orthogonal()
		for j in 5:
			var p := q(a.lerp(end,j*.2)+side*rng.randf_range(.3,2.57))
			var h := rng.randf_range(.77,1.875)
			o(p-Y*.29,4.4,h,4.186,["ba8969","a78b72","9c9792"][i%3])
			if j%3==1:
				art.collection.stamp(site.land,"shore","basalt",shift(p.x,-.56,p.z,atan2(side.y,-side.x)+rng.randf_range(-.3,.3)),111.,true,true)
			b(p+q(side)*rng.randf_range(8.86,10.33)-Y*.037,.423,.045,rng.randf_range(1.,4.36),FOAM,Y*atan2(side.y,-side.x))

# Walkways end at the edge of the gravel. This also keeps little paving
# stones off the road even where a doorway faces the outside of a bend.
func path_from(door: Vector3,seed0: int):
	var a := Vector2(door.x,door.z)
	var best := Vector2.INF
	for j in range(1,I.roads[1].size()):
		var pick := Geometry2D.get_closest_point_to_segment(a,I.roads[1][j-1],I.roads[1][j])
		if pick.distance_squared_to(a)<best.distance_squared_to(a): best = pick
	var d := a.direction_to(best)
	var reach := a.distance_to(best)-6.86
	if reach<.8: return
	var count := maxi(1,roundi(reach/1.12))
	var colour := ["d7a585","ddb995","e5c49c","deaa7d"]
	for j in count:
		var t := (j+.5)/count
		var at := a+d*t*reach+d.orthogonal()*sin(PI*t)*sin(j*.37+seed0)*.721
		var yaw := atan2(d.x,d.y)+.091*sin(j+seed0)
		b(q(at,-.036),1.994,.103,reach/count*.907,colour[(seed0+j)%4],Y*yaw,SOFT)
		if j%4==0:
			var side := d.orthogonal()*(1.58 if j%8 else -1.58)
			o(q(at+side,.04),.69,.187,.534,"c08e70",Y*yaw)
			o(q(at+side+d*.461,.037),.484,.153,.293,CREAM,Y*yaw)

func patio(pose: Transform3D,j: int):
	path_from(pose*(Z*5.81),j)
	base = pose
	var trim: String = [MINT,BLUE,"377873","bf6649","92b972"][j%5]
	for n in 3: b(Z*(3.31+n*.925)-Y*.025,2.072,.105,.879,["d9a77f","e6bf87","edcda2"][n],Vector3.ZERO,SOFT)
	for side: int in [-1,1]:
		var at := X*side*3.466+Z*5.53
		var end := pose*at
		var axis := Vector2(4.148,.272) if absf(pose.basis.x.x)>.84 else Vector2(.272,4.148)
		art.block(Vector2(end.x,end.z),axis,1.029,"섬마을 앞뜰의 울타리예요")
		for y in [.251,.736]: b(at+Y*y,4.102,.115,.156,trim)
		for picket in 11:
			var p := at+X*(picket-5)*.385
			var h: float = 1.107 if picket in [0,10] else .959
			b(p+Y*h*.5,.17,h,.213,CREAM)
			b(p+Y*(h+.062),.168,.168,.224,MILK,Z*(PI*.25))
		for n in 2:
			var patch := pose*shift((2.44+2.*n)*side,0,4.377,j*.18)
			art.collection.stamp(site.land,"garden","azalea" if j%2 else "hydrangea",patch,63.,true,true)
		if side==1:
			b(at-X*2.099+Y*.614,.173,1.246,.221,WOOD)
			b(at-X*2.099+Y*1.218,.553,.46,.627,RUST,Vector3.ZERO,SOFT)
			b(at-X*2.099+Y*1.212+Z*.317,.338,.075,.046,INK)
			b(at-X*2.099+Y*1.21+Z*.35,.275,.029,.047,CREAM)
		else:
			c(at+X*2.078+Y*.819,.105,1.67,BLUE)
			c(at+X*2.078+Y*1.729,.331,.411,GLOW,Vector3.ZERO,DRUM,true)
			c(at+X*2.078+Y*2.046,.468,.239,trim,Vector3.ZERO,CONE)
	base = Transform3D.IDENTITY

func landings():
	path_from(q(I.LIGHT+Vector2(0.,8.52)),4)
	path_from(q(I.COTTAGE+Vector2(10.5,4.65)),8)
	path_from(q(I.COVE-Vector2(0.,4.42)),6)
	path_from(q(I.SIGNAL-Vector2(5.22,0.)),7)
	path_from(q(I.MARKET-Vector2(0,10.6)),10)
	var items := [
		[1093,-195,"shore","sunshade",.51,Vector3(2.652,2.854,2.712)],[1095,-194,"shore","deck_chair",.581,Vector3(1.058,1.323,1.958)],
		[1093,-193,"shore","deck_chair",.523,Vector3(1.058,1.323,1.958)],[1004,-182,"shore","woven_hammock",-.162,Vector3(3.958,1.888,1.072)],
		[1113,-285,"shore","tent",.22,Vector3(3.434,2.422,3.518)],[1116,-300,"shore","haycart",.598,Vector3(2.175,1.554,1.678)],
		[959,-227,"commons","picnic_set",.679,Vector3(2.633,1.032,2.372)],[962,-222,"public","park_bench",.1,Vector3(2.264,1.021,0.85)],
		[984,-272,"commons","gazebo",2.49,Vector3(4.794,3.676,4.794)],[1021,-317,"public","little_library",-1.435,Vector3(1.285,1.936,0.797)],
		[979,-406,"shore","apiary",-1.22,Vector3(1.271,1.31,1.169)],[976,-323,"shore","straw",1.151,Vector3(2.025,1.475,1.514)],
		[976,-342,"public","park_bench",1.48,Vector3(2.264,1.021,0.85)],[964,-201,"shore","lifering",-1.46,Vector3(1.048,2.078,0.52)]]
	for thing in items:
		var pose := shift(thing[0],0,thing[1],thing[4])
		art.collection.stamp(site.land,thing[2],thing[3],pose,97.,true,true)
		var size: Vector3 = thing[5]
		if thing[3]=="gazebo":
			for k in 8:
				var pt: Vector3 = pose*(Z.rotated(Y,k*PI*.25)*2.042)
				art.block(Vector2(pt.x,pt.z),Vector2.ONE*.191,2.26,"정자 기둥이에요")
			continue
		if thing[3]=="sunshade": size = Vector3(.17,2.,.17)
		var collider: Node3D = site.game.solid(site.ground,pose.origin+Y*size.y*.432,size*Vector3(.91,.871,.91))
		collider.rotation.y = thing[4]
		var footprint := pose.basis.x.abs()*size.x+pose.basis.z.abs()*size.z
		site.game.village.index.reserve(Vector2(thing[0],thing[1]),Vector2(footprint.x,footprint.z),"해변 쉼터를 비워 두세요")
	# Place boats outside the barriers, away from the ferry channel.
	for row in [[923.,-234.,.671],[1133.,-324.,PI*.246],[1075.,-158.,1.034],[970.,-454.,.72],[937.,-247.,.12]]:
		art.collection.stamp(site.land,"shore","skiff",shift(row[0],-.172,row[1],row[2]),181.,true,true)
