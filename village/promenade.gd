extends RefCounted
## Only build the promenade near an observer, and batch repeated static
## pieces per stop. No per-frame traversal of a distant amusement park.
const RED := "df6257"
const BLUE := "4284a4"
const SUN := "f8ba49"
const PINK := "ec9b92"
const TEAL := "388e88"
const WOOD := "a3704e"
const DECK := "edc491"
const INK := "344863"
const MILK := "fff2d1"
const SKY := "8ad1da"
const GLASS := "214266"
const LIME := "9cb969"
const RAIN := [RED,SUN,TEAL,BLUE,PINK,SKY,LIME,MILK]
var rigs := [null,null]
var current := [-1,-1]
var recent := [{},{}]
var previous := [-1,-1]

func clear():
	for p in 2: remove_rider(p)

func remove_rider(p: int):
	if is_instance_valid(rigs[p]): rigs[p].queue_free()
	rigs[p] = null
	current[p] = -1
	previous[p] = -1
	recent[p] = {}

func stream(d):
	var read: Vector2 = d.here(d.game.my)
	var other: Vector2 = d.here(1-d.game.my)
	var build := []
	for i in d.sites.size():
		var a: Vector2 = d.sites[i]
		if not a.is_finite(): continue
		var r := 208. if i in [d.WHEEL,d.SLED,d.KART] else 98.
		var near: float = minf(read.distance_squared_to(a),other.distance_squared_to(a))
		var active: bool = d.control.has(i)
		if not is_instance_valid(d.signs[i]):
			if near<r*r or active: build.append([near if not active else -1.,i])
		elif not active and near>(r+53.)*(r+53.):
			d.signs[i].queue_free()
			d.signs[i] = null
		elif is_instance_valid(d.signs[i]): d.signs[i].visible = near<(r+10.)*(r+10.) or active
	if build:
		build.sort_custom(func(a,b): return a[0]<b[0])
		for j in mini(2,build.size()):
			var id: int = build[j][1]
			construct(d,id)

func plank(s,n,a: Vector3,b: Vector3,width: float,tint: String):
	var line = s.box(n,(a+b)*.5,Vector3(width,width,maxf(.001,a.distance_to(b))),tint,width*.21)
	line.quaternion = Quaternion(Vector3.BACK,(b-a).normalized())
	return line

func arc(s,n,center: Vector3,r: float,y: float,h: float,color: String,points:=32):
	for k in points:
		var f := TAU*k/points
		var t := TAU*(k+1)/points
		plank(s,n,center+Vector3(sin(f)*r,y,cos(f)*r),center+Vector3(sin(t)*r,y,cos(t)*r),h,color)

func hull(s,n,pos: Vector3,size: Vector3,tilt:=.0):
	var b := StaticBody3D.new()
	n.add_child(b)
	b.collision_layer = 1
	b.collision_mask = 0
	b.position = pos
	b.rotation.x = tilt
	s.game.solid(b,Vector3.ZERO,size)
	return b

func bench(s,n,x: float,z: float,yaw: float,color: String):
	var legs: Node3D = s.group(Vector3(x,0,z),n)
	legs.rotation.y = yaw
	for k in [-1,1]:
		s.post(legs,Vector3(k*.43,.144,0),.059,.266,INK)
	s.box(legs,Vector3(0,.262,0),Vector3(1.16,.106,.66),color,.053)
	s.box(legs,Vector3(0,.496,-.368),Vector3(1.16,.516,.077),color,.05).rotation.x = -.12

func construct(d,i: int):
	var s = d.game.street()
	if not s or not is_instance_valid(d.area): return
	var n = s.group(d.point(d.sites[i]),d.area)
	n.name = "Stop_"+str(i)
	d.signs[i] = n
	var offset: Vector3 = d.point(d.destinations[i]-d.sites[i])+Vector3(1.94,0,.43)
	if i in [d.KAYAK,d.SWAN,d.FISH,d.SWIM,d.SLED]: offset.x = -2.01
	if i in [d.STARS,d.PHOTO,d.ARCADE]: offset.x = 4.31
	if i==d.BOWL: offset.x = 5.97
	var c: String = RAIN[i%RAIN.size()]
	s.post(n,offset+Vector3.UP*.67,.071,1.3,WOOD)
	s.box(n,offset+Vector3.UP*1.42,Vector3(2.24,.651,.16),c,.07)
	s.box(n,offset+Vector3.UP*1.42,Vector3(2.11,.54,.175),INK,.066)
	s.orb(n,offset+Vector3.UP*1.8,Vector3.ONE*.235,SUN)
	var t: Label3D = s.sign_at(n,offset+Vector3(0,1.42,.099),d.NAMES[i],INK,.00569)
	t.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	t.visibility_range_end = 36.
	s.post(n,d.point(d.destinations[i]-d.sites[i],.228 if i in [d.KAYAK,d.SWAN,d.FISH,d.SWIM,d.BOWL] else .032),.89,.036,MILK)
	s.post(n,d.point(d.destinations[i]-d.sites[i],.251 if i in [d.KAYAK,d.SWAN,d.FISH,d.SWIM,d.BOWL] else .054),.738,.029,c)
	match i:
		d.WHEEL: ferris(s,n)
		d.CAROUSEL: carousel(s,n)
		d.ARCADE: arcade(s,n)
		d.BOWL: lane(s,n)
		d.PICNIC,d.CAMP,d.COOK,d.CAMPER,d.PITCH: tent(s,n,d,i)
		d.STARS:
			for side in [-1,1]:
				var glass := Vector3(side*1.05,1.22,.62)
				for j in 3: plank(s,n,glass,glass+Vector3(.476,-1.18,0).rotated(Vector3.UP,j*TAU/3.),.086,WOOD)
				s.post(n,glass+Vector3(0,.04,-.293),.148,1.31,BLUE).rotation.x = -1.17
				s.post(n,glass+Vector3(0,.316,-.94),.193,.12,INK).rotation.x = -1.17
			s.box(n,Vector3(0,2.41,-2.56),Vector3(7.62,4.78,.163),GLASS,.086)
			for k in 37:
				s.orb(n,Vector3(sin(7.53*k)*3.46,2.38+cos(k*23.51)*2.11,-2.45),Vector3.ONE*(.037+.024*sin(k)),SKY)
		d.SPARKS:
			for k in 8:
				var rocket = s.group(Vector3((k-3.5)*.75,0,0),n)
				s.post(rocket,Vector3.UP*.36,.17,.7,RAIN[k])
				s.post(rocket,Vector3.UP*.641,.178,.072,MILK)
				s.orb(rocket,Vector3.UP*.775,Vector3(.357,.4,.357),INK)
		d.KAYAK,d.SWAN,d.FISH,d.SWIM,d.DEEP: docks(s,n,d,i)
		d.CASTLE:
			s.post(n,Vector3.UP*.037,6.32,.088,"f2cc8e")
			s.post(n,Vector3.UP*.08,1.56,.35,"e2ac61")
			s.post(n,Vector3(2.34,.27,.28),.271,.41,RED)
			s.post(n,Vector3(2.34,.463,.28),.273,.046,DECK)
			s.box(n,Vector3(-2.24,.166,.41),Vector3(.37,.176,.44),BLUE)
			s.box(n,Vector3(-2.24,.169,.798),Vector3(.083,.13,.571),WOOD)
		d.KART: track(s,n,d)
		d.SLED: slope(s,n,d)
		d.PHOTO:
			s.box(n,Vector3(0,.077,0),Vector3(4.87,.149,3.24),DECK)
			s.box(n,Vector3(0,1.83,-1.06),Vector3(4.82,3.58,.154),TEAL,.092)
			hull(s,n,Vector3(0,1.81,-1.06),Vector3(4.81,3.62,.15))
			for side in [-1,1]:
				for j in 4: s.post(n,Vector3(side*(2.44-j*.19),1.76,-.59),.147,3.42,PINK if j%2 else RED)
			for j in 14: s.orb(n,Vector3(-2.28+j*.35,3.01+.06*absf(j-7),-.798),Vector3.ONE*.157,MILK if j%2 else SUN)
			s.sign_at(n,Vector3(0,2.55,-.95),"Catch hunny",INK,.0089)
	d.game.batch_props(n)

func ferris(s,n):
	var center := Vector3(0,9.87,0)
	for side in [-1,1]:
		var z: float = side*1.49
		for k in [-1,1]:
			var foot := Vector3(k*5.61,.197,z)
			plank(s,n,foot,center+Vector3(0,0,z),.399,TEAL)
			s.box(n,foot,Vector3(1.31,.489,.986),INK,.126)
			hull(s,n,foot+Vector3.UP*.6,Vector3(1.31,1.6,.98))
			s.post(n,center+Vector3(0,0,z),1.37,.442,MILK).rotation.x = PI*.5
		s.post(n,center+Vector3(0,0,z*1.15),1.133,.235,RED).rotation.x = PI*.5
		s.post(n,center+Vector3(0,0,z*1.23),.81,.236,SUN).rotation.x = PI*.5
	s.post(n,center,.515,3.69,INK).rotation.x = PI*.5
	var wheel: Node3D = s.group(center,n)
	n.set_meta("wheel",wheel)
	var pods := []
	for j in 12:
		var q := float(j)*TAU/12.
		var pt := Vector3(sin(q),-cos(q),0.)*7.46
		var after := Vector3(sin(q+PI/6.),-cos(q+PI/6.),0.)*7.46
		for v in [-.979,.979]:
			var off := Vector3(0,0,v)
			plank(s,wheel,off,pt+off,.104,MILK)
			plank(s,wheel,pt+off,after+off,.138,BLUE)
			plank(s,wheel,pt*.923+off,after*.923+off,.082,RED)
			for k in 5: s.orb(wheel,pt.lerp(after,k*.2)+off,Vector3.ONE*.203,SUN if k%2 else MILK)
		var cabin: Node3D = s.group(pt,wheel)
		pods.append(cabin)
		var tone: String = RAIN[j%8]
		s.box(cabin,Vector3(0,-.855,0),Vector3(2.72,.647,1.66),tone,.192)
		s.box(cabin,Vector3(0,-.6,0),Vector3(2.68,.112,1.63),MILK)
		for x in [-1.24,1.24]:
			for z in [-.708,.708]: s.post(cabin,Vector3(x,.273,z),.051,1.675,tone)
		s.box(cabin,Vector3(0,1.109,0),Vector3(2.82,.203,1.72),tone,.1)
		s.box(cabin,Vector3(0,-.209,-.641),Vector3(2.51,.612,.098),tone)
	s.game.batch_props(wheel)
	n.set_meta("pods",pods)

func carousel(s,n):
	s.post(n,Vector3.UP*.103,5.32,.198,WOOD)
	s.post(n,Vector3.UP*.214,5.18,.17,DECK)
	s.post(n,Vector3.UP*2.26,.93,4.5,RED)
	hull(s,n,Vector3.UP*2.26,Vector3(1.55,4.5,1.55))
	for j in 7: s.post(n,Vector3.UP*(4.38+j*.234),5.476-j*.737,.284,MILK if j%2 else RED)
	for j in 48:
		var a := j*TAU/48.
		s.orb(n,Vector3(5.27*sin(a),4.23,5.27*cos(a)),Vector3.ONE*.28,RAIN[j%8])
	var rot: Node3D = s.group(Vector3.ZERO,n)
	n.set_meta("rot",rot)
	var ponies := []
	for j in 8:
		var a := j*PI*.25
		var base: Node3D = s.group(Vector3(4.*sin(a),0,4.*cos(a)),rot)
		base.rotation.y = a+PI*.5
		s.post(base,Vector3(0,2.24,.652),.056,4.18,SUN)
		var horse: Node3D = s.group(Vector3.UP,base)
		ponies.append(horse)
		s.orb(horse,Vector3(0,.134,0),Vector3(.68,.686,1.62),MILK)
		s.orb(horse,Vector3(0,.51,.64),Vector3(.472,.892,.432),MILK)
		s.orb(horse,Vector3(0,.811,.813),Vector3(.535,.518,.766),MILK)
		s.orb(horse,Vector3(0,.94,.533),Vector3(.384,.482,.351),RAIN[j])
		s.orb(horse,Vector3(0,.404,-.176),Vector3(.73,.267,.923),RAIN[j])
		for side in [-1,1]:
			s.orb(horse,Vector3(.24*side,.872,.857),Vector3.ONE*.087,INK)
			s.orb(horse,Vector3(.185*side,1.096,.683),Vector3(.14,.27,.16),MILK)
			for z in [-.345,.43]:
				s.post(horse,Vector3(.158*side,-.212,z),.102,.491,MILK)
				s.post(horse,Vector3(.158*side,-.43,z),.11,.153,WOOD)
	n.set_meta("ponies",ponies)

func arcade(s,n):
	for side in [-1,1]:
		var at := Vector3(side*1.86,.72,0)
		s.box(n,at,Vector3(3.48,1.43,1.414),RED if side>0 else BLUE,.131)
		s.box(n,at+Vector3(0,1.29,-.43),Vector3(3.47,1.49,.44),INK,.172)
		hull(s,n,at,Vector3(3.47,1.44,1.37))
		for j in [-1,0,1]:
			s.post(n,at+Vector3(j*.923,.722,.17),.351,.044,GLASS)
			s.orb(n,at+Vector3(j*.923,1.65,-.179),Vector3.ONE*.256,RAIN[j+1])

func lane(s,n):
	s.box(n,Vector3(0,.064,0),Vector3(10.6,.115,24.),WOOD)
	for side in [-1,1]:
		var x: float = side*2.55
		for j in 15:
			s.box(n,Vector3(x+(j-7)*.29,.117,0),Vector3(.288,.026,23.8),[DECK,"d9ac75","edbf83"][j%3],.006)
		for k in [-1.,1.]: s.box(n,Vector3(x+k*2.232,.17,0),Vector3(.21,.31,23.8),INK)
		for k in 7: s.box(n,Vector3(x+(k-3)*.53,.136,4.+.27*absf(k-3)),Vector3(.113,.01,.11),INK,.001).rotation.y = PI*.25
		s.box(n,Vector3(x,.138,8.22),Vector3(4.3,.01,.116),RED,.002)
	s.box(n,Vector3(0,1.19,-11.94),Vector3(10.6,2.36,.32),INK)
	s.box(n,Vector3(0,1.47,-11.73),Vector3(10.4,.16,.14),PINK)
	hull(s,n,Vector3(0,1.21,-11.94),Vector3(10.59,2.36,.32))

func tent(s,n,d,i: int):
	var outdoor: bool = i in [d.CAMP,d.PITCH]
	var camper: bool = i==d.CAMPER
	if outdoor:
		for side in [-1,1]:
			var frame := Vector3(side*1.092,1.19,-1.81)
			s.box(n,frame,Vector3(3.313,.092,2.976),TEAL if side<0 else BLUE).rotation.z = -side*.798
			for z in [-.4,-3.31]:
				plank(s,n,Vector3(side*2.33,.04,z),Vector3(-side*.213,2.588,z),.099,WOOD)
		s.box(n,Vector3(0,.086,-1.81),Vector3(4.16,.11,2.67),DECK)
		for side in [-1,1]:
			s.orb(n,Vector3(side*.708,.224,-2.68),Vector3(1.25,.335,.686),MILK)
			s.box(n,Vector3(side*.708,.183,-1.381),Vector3(1.35,.16,1.68),RED if side<0 else SUN)
	elif camper:
		var loc := Vector3(0,1.62,-1.83)
		s.box(n,loc,Vector3(5.7,2.494,2.23),MILK,.311)
		hull(s,n,loc,Vector3(5.6,2.49,2.23))
		s.box(n,loc-Vector3.UP*.621,Vector3(5.72,.703,2.25),TEAL,.207)
		s.box(n,loc+Vector3(0,1.301,0),Vector3(4.87,.209,2.22),SUN)
		s.box(n,loc+Vector3(-.565,-.091,1.152),Vector3(.977,2.19,.126),DECK)
		for k in [-1,1]:
			s.box(n,loc+Vector3(k*1.69,.452,1.115),Vector3(1.41,.75,.109),GLASS,.098)
			for z in [-1.,1.]:
				var wheel := Vector3(1.81*k,.49,-1.83+z)
				s.post(n,wheel,.49,.32,INK).rotation.x = PI*.5
				s.post(n,wheel,.263,.33,MILK).rotation.x = PI*.5
		for j in 12:
			s.box(n,loc+Vector3(-2.53+j*.46,1.144,1.843),Vector3(.46,.092,1.8),SUN if j%2 else MILK).rotation.x = .128
	if outdoor or camper:
		for j in 12:
			var angle := float(j)*PI/6.
			s.orb(n,Vector3(sin(angle)*.471,.141,.56+cos(angle)*.471),Vector3(.32,.27,.326),"817468")
		for j in 5:
			s.orb(n,Vector3(sin(j*1.25)*.2,.41,.56+cos(j*1.25)*.2),Vector3(.37,.78,.3),SUN if j%2 else RED)
		var warm := OmniLight3D.new()
		warm.omni_range = 4.37
		warm.light_color = Color("ffaf73")
		warm.light_energy = .96
		n.add_child(warm)
		warm.position = Vector3(0,.771,.56)
	elif i==d.COOK:
		s.box(n,Vector3(0,.451,0),Vector3(1.38,.861,1.45),TEAL)
		s.box(n,Vector3(0,.921,0),Vector3(1.41,.131,1.61),MILK)
		s.post(n,Vector3(0,1.046,0),.515,.162,INK)
		s.post(n,Vector3(0,1.111,0),.43,.08,SUN)
		hull(s,n,Vector3(0,.5,0),Vector3(1.37,.96,1.45))
		for k in [-1,1]:
			s.box(n,Vector3(k*.745,1.112,0),Vector3(.638,.103,.178),INK)
	else:
		for j in 7:
			for k in 5:
				s.box(n,Vector3((j-3)*.692,.077,(k-2)*.69),Vector3(.691,.057,.686),PINK if (j+k)%2==0 else MILK,.021)
		for k in [-1,1]:
			s.post(n,Vector3(k*.526,.137,.381),.32,.058,MILK)
			s.post(n,Vector3(k*.526,.213,-.344),.136,.216,TEAL)
		s.box(n,Vector3(0,.263,-.898),Vector3(1.35,.431,.727),WOOD,.124)
		s.box(n,Vector3(0,.487,-.898),Vector3(1.4,.117,.78),DECK)
	if i!=d.COOK:
		for side in [-1,1]: bench(s,n,side*1.48,.57,-side*1.86,BLUE if side<0 else RED)

func docks(s,n,d,i: int):
	if i==d.DEEP:
		for k in 54:
			s.box(n,Vector3(0,.143,-.76+k*.403),Vector3(3.92,.168,.393),WOOD if k%3 else DECK)
		for side in [-1,1]:
			for j in 11: s.post(n,Vector3(1.89*side,-.213,-.58+j*2.08),.139,1.89,WOOD)
		hull(s,n,Vector3(0,.11,9.86),Vector3(3.89,.22,21.84))
		return
	if i==d.SWIM:
		s.post(n,Vector3.UP*.028,4.06,.051,"eacf8a")
		for j in 2:
			s.box(n,Vector3(j*1.51-1.77,.073,-1.881),Vector3(1.15,.041,2.438),BLUE if j else RED,.017)
			for k in 4: s.box(n,Vector3(j*1.51-1.77,.097,-2.781+k*.603),Vector3(1.15,.015,.122),MILK,.004)
		s.post(n,Vector3(-2.64,1.31,-2.31),.054,2.62,WOOD)
		for j in 6: s.post(n,Vector3(-2.64,2.47+.106*j,-2.31),1.826-.273*j,.136,SUN if j%2 else MILK)
		for k in 61: s.box(n,Vector3(0,.123,k*.422+1.21),Vector3(2.72,.139,.41),WOOD if k%2 else DECK)
		markers(s,n,d,i,d.SURF)
		return
	for k in 14:
		s.box(n,Vector3(-1.16+k*.407,.118,0),Vector3(.397,.153,3.33),DECK if k%3 else WOOD)
	for side in [-1,1]:
		for j in [-1.,1.,4.24]: s.post(n,Vector3(j,-.199,side*1.53),.11,1.79,WOOD)
	if i==d.KAYAK: markers(s,n,d,i,d.BUOYS)
	if i in [d.SWAN,d.KAYAK]:
		for k in [-1,1]:
			plank(s,n,Vector3(-1.7,.18,k*.67),Vector3(-.47,2.23,-k*.67),.091,WOOD)
			s.orb(n,Vector3(-1.66,.211,k*.62),Vector3(.421,.34,.11),BLUE)
		s.post(n,Vector3(-1.24,1.21,0),.708,.12,RED).rotation.z = PI*.5
		s.post(n,Vector3(-1.235,1.21,0),.412,.142,MILK).rotation.z = PI*.5

func markers(s,n,d,i,points):
	for j in points.size():
		var pos: Vector3 = d.point(points[j]-d.sites[i])
		s.orb(n,pos+Vector3.UP*.13,Vector3(.78,.72,.78),RED if j%2==0 else SUN)
		s.post(n,pos+Vector3.UP*.16,.398,.192,MILK)
		s.post(n,pos+Vector3.UP*.651,.032,1.17,WOOD)
		s.box(n,pos+Vector3(.287,1.101,0),Vector3(.621,.353,.057),TEAL)
		s.sign_at(n,pos+Vector3.UP*1.63,str(j+1),INK,.0062)

func track(s,n,d):
	for k in 96:
		var a := Vector2.RIGHT.rotated(k*TAU/96.)
		var b := Vector2.RIGHT.rotated((k+1)*TAU/96.)
		var pa: Vector2 = a*d.RADIUS
		var pb: Vector2 = b*d.RADIUS
		var center := (a+b).normalized()
		var span := center.orthogonal()
		var cover := Vector3(11.94,.083,absf((pb-pa).dot(span))+.227)
		s.box(n,d.point((pa+pb)*.5,.047+(k%2)*.003),cover,"52606e",.01).rotation.y = -center.angle()
		for z in [-5.5,5.5]:
			var f: Vector3 = d.point(pa+a*z,.15)
			var t: Vector3 = d.point(pb+b*z,.15)
			plank(s,n,f,t,.339,RED if k%2 else MILK)
		if k%2==0:
			s.box(n,d.point(pa,.099),Vector3(.116,.009,.817),MILK,.003).rotation.y = -(pb-pa).angle()+PI*.5
	for j in 15:
		for l in 2:
			s.box(n,Vector3(.69*l,.105,12.12+j*.71),Vector3(.69,.015,.71),INK if (j+l)%2 else MILK,.001)
	for z in [10.81,23.17]:
		s.post(n,Vector3(0,2.47,z),.127,4.93,RED)
	s.box(n,Vector3(0,4.68,17.),Vector3(.26,.84,12.58),TEAL)
	s.sign_at(n,Vector3(0,4.82,17.),"CATCH  ·  2 LAPS",INK,.017)

func slope(s,n,d):
	var tilt := -atan(.137)
	var size := Vector3(17.46,.36,56.3)
	var top := Vector3(0,d.hill(4.5)-.172,4.5)
	s.box(n,top,size,"e3f3f5").rotation.x = tilt
	hull(s,n,top,size,tilt)
	for j in 22:
		var z := -22.+2.5*j
		for k in [-1,1]:
			var h: float = d.hill(z)
			s.box(n,Vector3(k*8.61,h*.5,z),Vector3(.35,h+.57,2.55),BLUE if j%2 else RED)
			if j%3==0: s.post(n,Vector3(k*8.65,h+.49,z),.115,1.163,WOOD)
	for gate in d.GATES:
		for side in [-1,1]:
			var pos := Vector3(gate[0]+side*2.58,d.hill(gate[1]),gate[1])
			s.post(n,pos+Vector3.UP*.961,.068,1.98,WOOD)
			s.box(n,pos+Vector3(side*.362,1.786,0),Vector3(.817,.532,.083),RED if side<0 else BLUE)
	s.box(n,Vector3(0,.039,-26.),Vector3(17.47,.119,6.94),"def2ed")
	# Steps let pedestrians climb back to the top as well.
	for j in 25:
		var h: float = d.hill(30.)*.04*(j+1)
		var dim := Vector3(1.16,h,.515)
		var pos := Vector3(-9.33,h*.5,17.35+j*.512)
		s.box(n,pos,dim,DECK)
		hull(s,n,pos,dim)

func animate(d,p: int):
	var i: int = d.control[p]
	if not is_instance_valid(d.area): return
	var s = d.game.street()
	if not s: return
	if not is_instance_valid(d.signs[i]): construct(d,i)
	var n: Node3D = d.signs[i]
	if not n: return
	var a: Dictionary = d.duties[p]
	var paired: bool = d.control[1-p]==i
	if p==1 and paired and i in [d.CAROUSEL,d.WHEEL,d.CASTLE,d.KAYAK,d.SWAN]:
		if current[p]>=0: remove_rider(p)
		return
	var b: Node3D = d.game.current(p).players[p]
	var at: Vector3 = d.area.to_local(b.global_position)
	var side := float(2*p-1)
	if i==d.WHEEL:
		var frame: Node3D = n.get_meta("wheel")
		frame.rotation.z = a.angle
		for pod in n.get_meta("pods"): pod.rotation.z = -a.angle
		return
	if i==d.CAROUSEL:
		var rot: Node3D = n.get_meta("rot")
		rot.rotation.y = a.angle
		var horses: Array = n.get_meta("ponies")
		for j in horses.size(): horses[j].position.y = 1.003+sin(a.t*3.+j*PI*.25)*.275
		return
	if i==d.PHOTO: return
	if i!=current[p] or not is_instance_valid(rigs[p]):
		remove_rider(p)
		current[p] = i
		rigs[p] = s.group(d.point(d.sites[i]),d.area)
		spawn(s,d,p,rigs[p],recent[p])
	var base: Node3D = rigs[p]
	var nodes: Dictionary = recent[p]
	base.visible = n.visible
	var gap: float = a.t-a.last
	match i:
		d.BOWL:
			base.visible = a.stage==0
			base.position = d.point(d.sites[i]+Vector2(side*2.55,8.41),.143)
			base.rotation.y = -a.angle
		d.KART,d.SLED,d.KAYAK,d.SWAN:
			base.global_transform = b.global_transform
			if paired and i in [d.KAYAK,d.SWAN]:
				base.global_position = (b.global_position+d.game.current(1-p).players[1-p].global_position)*.5
			elif i==d.KAYAK: base.position -= base.basis.z*side*.694
			elif i==d.SWAN: base.position += base.basis.x*side*.626
			if i==d.KAYAK:
				for j in 2:
					var oar: Node3D = nodes.oars[j]
					oar.visible = paired or j==p
					oar.rotation = Vector3(0,sin(a.t*4.)*.43,-.32*cos(a.t*4.))
			elif i==d.SWAN: nodes.pedals.rotation.x = a.t*4.
			elif i==d.SLED: base.rotation.x = -.137 if a.pos.y> -23. else 0.
			else:
				for wheel in nodes.wheels: wheel.rotation.x += a.speed*.061
		d.SWIM:
			base.position = at
			base.position.y = -.046
			base.scale = Vector3.ONE*(.945+.047*cos(4.*a.t))
		d.FISH,d.DEEP:
			base.global_transform = b.global_transform
			var bite: bool = a.t>=a.next
			nodes.bob.visible = a.stage==1
			nodes.bob.position.y = -.281+sin(a.t*3.)*.076 if not bite else -.41+.186*sin(a.t*15.7)
			nodes.string.visible = nodes.bob.visible
			nodes.splash.visible = nodes.bob.visible and bite
			nodes.splash.scale = Vector3.ONE*(.66+fposmod(a.t*2.6,1.))
			if nodes.bob.visible: s.stretch(nodes.string,Vector3(0,1.61,1.897),nodes.bob.position)
		d.STARS:
			nodes.focus.position = Vector3(a.pos.x,a.pos.y+1.687,-2.23)
			base.visible = not paired or p==d.game.my
			for k in d.SKY.size():
				nodes.stars[k].scale = Vector3.ONE*(1.78 if k==a.score else .47 if k>a.score else 1.)
				if k>0: nodes.lines[k-1].visible = k<a.score
		d.SPARKS:
			if previous[p]!=a.step:
				previous[p] = a.step
				var shade: String = [RED if p else BLUE,"a6feae","ff729b","ffd25a"][a.step%4]
				for k in nodes.flare.size():
					if k%3:
						var mat: StandardMaterial3D = nodes.flare[k].get_child(0).material_override
						mat.albedo_color = Color(shade)
						mat.emission = Color(shade)
			var big: bool = a.next-a.t>2.45 or a.next-a.last>2.9
			var time: float = 1.-clampf((a.next-a.t)/(3.05 if big else 2.45),0.,1.)
			base.visible = a.t<a.next
			if not base.visible: return
			base.position = d.point(d.sites[i],1.1+minf(1.,time*3.81)*9.4)+Vector3(side*(1.747+time*1.63),0,-2.-time*5.)
			nodes.shot.visible = time<.248
			var t := maxf(0.,time-.248)*1.327
			for k in nodes.flare.size():
				var f: Node3D = nodes.flare[k]
				var phi: float = TAU*k/nodes.flare.size()
				var radial := Vector3(sin(phi),cos(phi),sin(k*3.2)*.49)
				if big: radial = Vector3(1.15*pow(sin(phi),3),.825*cos(phi)-.307*cos(2.*phi)-.127*cos(3.*phi)-.051*cos(4.*phi),0.)
				f.position = radial*(3.77 if big else 2.6+sin(k*7.59)*.95)*sqrt(t)-Vector3.UP*t*t*1.94
				f.scale = Vector3.ONE*(1.31-t*.97)
				f.visible = t>.01
			nodes.glow.light_energy = 7.*maxf(0.,1.-t)
		d.ARCADE:
			nodes.cursor.position.x = side*1.86+(int(a.stage)-1)*.923
			nodes.mole.position.x = side*1.86+(int(a.step)-1)*.923
			nodes.mole.position.y = 1.71+.1*sin(a.t*6.) if a.t>=a.next else .901
			nodes.cursor.rotation.x = minf(1.,maxf(0.,1.-gap*3.8))*1.11
		d.CASTLE:
			for k in nodes.tiers.size(): nodes.tiers[k].visible = k<a.score
		d.PICNIC,d.CAMP,d.CAMPER,d.COOK,d.PITCH:
			base.position = d.point(d.sites[i],1.29 if i==d.COOK else .811 if i!=d.PICNIC else .294)+Vector3(.479*side,0,.56)
			base.visible = a.stage!=0
			nodes.dish.rotation.y = sin(a.t*3.)*.21
			nodes.steam.visible = a.t>=a.next and a.stage==1
			nodes.steam.scale = Vector3.ONE*(.85+.21*sin(a.t*9.))
			if a.stage==2: base.position += Vector3(.471*side,.29+.135*sin(a.t*3.),0.)

func spawn(s,d,p: int,b,o: Dictionary):
	var tone := RED if p else BLUE
	match d.control[p]:
		d.BOWL:
			for j in 15: s.box(b,Vector3(0,.006,-j-.27),Vector3(.071,.015,.37),TEAL,.005)
		d.KART:
			s.box(b,Vector3(0,.107,0),Vector3(1.32,.283,2.135),INK,.142)
			s.box(b,Vector3(0,.296,.669),Vector3(1.31,.427,.779),tone,.161)
			s.box(b,Vector3(0,.451,-.702),Vector3(1.296,.78,.373),tone,.157)
			s.box(b,Vector3(0,.237,1.11),Vector3(1.46,.219,.173),SUN)
			s.post(b,Vector3(0,.671,.574),.292,.072,INK).rotation.x = 1.11
			o.wheels = []
			for z in [-.796,.786]:
				for x in [-.661,.661]:
					var wheel = s.group(Vector3(x,.068,z),b)
					o.wheels.append(wheel)
					s.post(wheel,Vector3.ZERO,.271,.277,INK).rotation.z = PI*.5
					s.post(wheel,Vector3.ZERO,.17,.303,MILK).rotation.z = PI*.5
					s.box(wheel,Vector3(0,.094,0),Vector3(.326,.059,.053),tone)
		d.SLED:
			s.box(b,Vector3(0,.096,0),Vector3(1.17,.214,1.893),tone,.099)
			for x in [-.57,.57]:
				s.box(b,Vector3(x,-.041,0),Vector3(.106,.135,2.07),INK,.043)
				plank(s,b,Vector3(x,-.037,.98),Vector3(x,.262,1.209),.105,INK)
				plank(s,b,Vector3(x,.172,.884),Vector3(0,.686,.56),.041,DECK)
		d.KAYAK:
			s.orb(b,Vector3.ZERO,Vector3(1.173,.653,4.13),SUN)
			s.orb(b,Vector3.UP*.16,Vector3(1.01,.421,3.26),TEAL)
			o.oars = []
			for j in 2:
				var paddle = s.group(Vector3(0,.701,(j*2-1)*.694+.314),b)
				o.oars.append(paddle)
				plank(s,paddle,Vector3(-1.51,0,0),Vector3(1.51,0,0),.063,INK)
				for k in [-1,1]:
					s.orb(paddle,Vector3(1.39*k,0,0),Vector3(.66,.319,.077),BLUE if not j else RED)
		d.SWAN:
			s.orb(b,Vector3.ZERO,Vector3(3.431,.597,3.24),MILK)
			s.orb(b,Vector3.UP*.174,Vector3(2.971,.332,2.14),TEAL)
			s.orb(b,Vector3(0,.683,1.236),Vector3(.628,1.49,.67),MILK)
			s.orb(b,Vector3(0,1.222,1.386),Vector3(.853,.872,.892),MILK)
			s.orb(b,Vector3(0,1.146,1.851),Vector3(.712,.254,.631),SUN)
			for side in [-1,1]:
				s.orb(b,Vector3(side*.355,1.34,1.556),Vector3.ONE*.14,INK)
				s.orb(b,Vector3(side*1.382,.301,-.227),Vector3(.592,.908,1.671),MILK)
			o.pedals = s.group(Vector3(0,.046,-1.113),b)
			for k in 6: s.box(o.pedals,Vector3.ZERO,Vector3(1.766,.078,1.069),DECK).rotation.x = k*PI/6.
		d.SWIM: arc(s,b,Vector3.ZERO,.597,0.,.066,SKY,13)
		d.FISH,d.DEEP:
			plank(s,b,Vector3(0,.722,.4),Vector3(0,1.61,1.897),.046,WOOD)
			o.string = s.cord(b,"e3ffed",.016)
			o.bob = s.group(Vector3(0,-.283,4.),b)
			s.orb(o.bob,Vector3.ZERO,Vector3(.192,.278,.192),RED)
			s.post(o.bob,Vector3.UP*.17,.055,.217,MILK)
			o.splash = s.group(Vector3(0,-.311,4.),b)
			arc(s,o.splash,Vector3.ZERO,.515,0,.05,SKY,16)
		d.STARS:
			o.focus = s.group(Vector3.ZERO,b)
			o.stars = []
			o.lines = []
			var last := Vector3.ZERO
			for k in d.SKY.size():
				var pt := Vector3(d.SKY[k].x,d.SKY[k].y+1.687,-2.374)
				o.stars.append(s.orb(b,pt,Vector3.ONE*.251,SUN if k%2 else MILK))
				if k>0: o.lines.append(plank(s,b,last,pt,.055,SKY))
				last = pt
			for k in [-1,1]:
				s.box(o.focus,Vector3(k*.28,0,0),Vector3(.046,.371,.041),RED)
				s.box(o.focus,Vector3(0,k*.28,0),Vector3(.37,.046,.041),RED)
		d.SPARKS: burst(s,b,o,[tone,"a6feae","ff729b","ffd25a"][d.duties[p].step%4])
		d.ARCADE:
			o.cursor = s.group(Vector3(0,1.66,.863),b)
			plank(s,o.cursor,Vector3(0,0,.213),Vector3(0,.53,-.436),.083,WOOD)
			s.box(o.cursor,Vector3(0,.541,-.484),Vector3(.419,.349,.51),SUN,.089)
			o.mole = s.group(Vector3(0,1.73,.17),b)
			s.orb(o.mole,Vector3.ZERO,Vector3(.534,.879,.529),WOOD)
			s.orb(o.mole,Vector3(0,.16,.239),Vector3(.25,.134,.117),PINK)
			for k in [-1,1]: s.orb(o.mole,Vector3(k*.104,.259,.17),Vector3.ONE*.049,INK)
		d.CASTLE:
			o.tiers = []
			for j in 8:
				var tier = s.group(Vector3.ZERO,b)
				o.tiers.append(tier)
				if j==7:
					s.post(tier,Vector3.UP*2.181,.045,1.59,WOOD)
					s.box(tier,Vector3(.384,2.804,0),Vector3(.774,.467,.051),RED,.023)
				else:
					var pos := Vector3((j%2*2-1)*.823,.64,(j/2*2-1)*.823) if j<4 else Vector3(0,1.094+(j-4)*.331,0)
					s.post(tier,pos,.483 if j<4 else .951-(j-4)*.172,.97 if j<4 else .501,DECK)
					for k in 7: s.box(tier,pos+Vector3(cos(k*TAU/7.)*.39,.46 if j<4 else .226,sin(k*TAU/7.)*.39),Vector3.ONE*.184,"daaa70")
		d.PICNIC,d.CAMP,d.COOK,d.CAMPER,d.PITCH:
			o.dish = s.group(Vector3.ZERO,b)
			s.post(o.dish,Vector3.ZERO,.292,.093,MILK)
			for j in 5: s.orb(o.dish,Vector3(cos(j*1.25)*.103,.09,sin(j*1.25)*.106),Vector3.ONE*.194,RAIN[j])
			o.steam = s.group(Vector3.UP*.16,b)
			for j in 4: s.orb(o.steam,Vector3(sin(j*2.)*.084,.12+j*.137,0),Vector3.ONE*.131,MILK)

func burst(s,b,o,tone: String):
	o.shot = s.orb(b,Vector3.ZERO,Vector3(.211,.841,.211),SUN)
	o.flare = []
	o.glow = OmniLight3D.new()
	b.add_child(o.glow)
	o.glow.light_color = Color(tone)
	o.glow.omni_range = 16.
	for k in 51:
		var star = s.group(Vector3.ZERO,b)
		var shade := tone if k%3 else SUN
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.albedo_color = Color(shade)
		light.emission_enabled = true
		light.emission = Color(shade)
		light.emission_energy_multiplier = 2.44
		var n = s.orb(star,Vector3.ZERO,Vector3.ONE*.134,shade)
		n.material_override = light
		s.orb(star,Vector3.DOWN*.213,Vector3.ONE*.073,MILK).material_override = light
		o.flare.append(star)
