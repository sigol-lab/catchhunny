extends "res://village/models.gd"
## The island is a continuous physics space. All ground markings fit below
## the player's paving layer. Only the river banks and perimeter are impassable.
const T = preload("res://village/directory.gd")
const Roads = T.Roads
const GREEN := "98c875"
const SAND := "f1ce91"
const SOIL := "e4ba80"
const ROAD := "868985"
const ROAD2 := "928c83"
const WATER := "59bec6"
const Fleet = preload("res://village/fleet.gd")
const STALL := Vector2(-8,19)
const PARK := [
	[7,6.6,4.5,0.0],[9,-5.0,4.1,0.0],[1,-11,6.3,PI/2],
	[0,-46,6.6,PI*0.5],[9,79,65,PI],[1,-101,-65,0.0],[0,117,-51,PI],[7,23,-86,PI]]
var site
var mountains := preload("res://village/highlands.gd").new()
var surfaces := preload("res://village/surfaces.gd").new()
var belt := preload("res://village/outskirts.gd").new()
var rng := RandomNumberGenerator.new()
var zones := []
var rotors := []
var lights := []
var hearths := {}
var static_counts := 0
var wildflowers := {}

func pt(x: float,z: float,y:=0.0) -> Vector3:
	return Vector3(x,y,z)

func block(where: Vector2,size: Vector2,h: float,caption: String,allowed:=false):
	var place := T.point(where)+Y*h*0.5
	site.game.solid(site.ground,place,Vector3(size.x,h,size.y))
	site.game.village.index.reserve(where,size,caption,allowed)
	zones.append(Rect2(where-size*0.5,size))

func ring_hills():
	for j in 136:
		var a := TAU*j/136
		var x := cos(a)
		var z := sin(a)
		var s := minf((T.LIMIT.x+41)/maxf(absf(x),0.001),(T.LIMIT.y+41)/maxf(absf(z),0.001))
		var h := rng.randf_range(21,58)
		# Break up the horizon with irregular groups, leaving channels of
		# open sea between them. Keep the existing settlement RNG sequence.
		if j%9 in [1,2,3] or (x>.95 and z>.01 and z<.236):
			continue
		var p := pt(s*x,s*z,-3)+pt(x,z)*(54.+122.*(sin(j*4.31)+1.))
		var spread := 1.57+.471*cos(j*3.922)
		o(p,114.*spread,h*1.32,102.*spread,["77a57c","87adb3","558c86","87ac87"][j%4])
		if h>39:
			var flank := p+pt(-z,x)*53.8
			o(flank,81.*spread,h*2.16,87.*spread,"658c7e")
			o(flank+Y*(h*.849),43.*spread,h*.502,47.*spread,"d8ddc5")
		if j%3==2:
			o(p*0.976,48,18,39,"83b875")

func terrain():
	site.area = T.LIMIT
	site.shade = GREEN
	site.letter.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	site.game.bounds = Rect2(-T.LIMIT,T.LIMIT*2)
	site.add_child(site.land)
	site.add_child(site.ground)
	site.ground.collision_layer = 1
	var w := T.LIMIT.x
	var d := T.LIMIT.y
	site.game.solid(site.ground,Vector3.DOWN*0.51,Vector3(2*w+1,1.02,2*d+1))
	surfaces.terrain(site)
	mountains.setup(site,self)
	# Retain the original beach as a little sandy park beyond the arcade.
	for x in [-65,127]:
		b(pt(x,138,-0.106),238 if x<0 else 114,0.19,28,SAND,Vector3.ZERO,CUBE)
	# Preserve distribution of the existing lots and user decorations.
	for i in 470:
		var z := i*2.4-586
		b(pt(62+6.32*sin(i*3.765),z,-0.064),0.33+rng.randf()*1.875,0.016,0.216,"a1e0dc")
	var bands := []
	var low := -583.0
	for z in [Roads.Coast.NORTH]+Roads.CROSSINGS+[Roads.Coast.SOUTH]:
		bands.append([low,z-5.25])
		low = z+5.25
	bands.append([low,565])
	for side in [-1,1]:
		var x: float = 62+8.05*side
		for band in bands:
			var center: float = (band[0]+band[1])*0.5
			var length: float = band[1]-band[0]
			site.game.solid(site.ground,pt(x,center,0.89),Vector3(0.38,2.04,length))
			b(pt(x,center,0.117),0.436,0.327,length,"a39276")
			for j in ceili(length/1.93):
				var p := pt(x,band[0]+0.3+j*1.93)
				o(p,0.741,0.88+sin(j)*0.46,1.985,"adb092" if j%3 else "95a584")
				if j%3==0:
					o(p+X*0.25*side,0.754,1.015,1.234,LEAF)
			for j in range(3,int(length)-3,6):
				var a := pt(x-side*(0.658+absf(sin(j))*0.17),band[0]+j)
				for k in 4:
					var h := 0.621+sin(k+j)*0.244
					var centre := a+Z*(0.28*k)+X*0.152*cos(k+j)
					o(centre+Y*(h*0.31),0.11,h+0.256,0.097,"7fba57",Z*cos(k)*0.15)
					o(centre+Y*(h*0.83),0.118,h*0.46,0.159,"bf794a")
				var pad: Vector3 = a-X*side*(0.849+0.417*sin(j))+Z*0.625-Y*0.068
				o(pad,0.927,0.083,0.764,"54a875")
				o(pad+Z*0.513-X*0.421,0.586,0.086,0.451,"86bb64")
				dot(pad+Y*0.081,0.259,"f7a7ad" if j%4==1 else CREAM)
	site.game.village.index.reserve(Vector2(62,0),Vector2(16.78,1180),"강과 다리는 비워 두세요")
	ring_hills()

func roadbed():
	var index = site.game.village.index
	for x in Roads.MERIDIANS+T.AVENUES:
		var low: int = Roads.STREETS[0] if x in Roads.MERIDIANS else Roads.STREETS[1]
		var high: int = Roads.STREETS[-1] if x in Roads.MERIDIANS else Roads.STREETS[-2]
		var mid := (low+high)*0.5
		var w := 11.5 if x in Roads.MERIDIANS else T.WIDE
		surfaces.lane(Vector2(x,low-3),Vector2(x,high+3),w,0.73)
		index.reserve(Vector2(x,mid),Vector2(w-1,high-low),"차가 다니는 큰길이에요",true)
		for z in range(low+8,high-7,5):
			if not Roads.crossroad(x,z):
				b(pt(x,z,-0.002),0.149,0.013,2.51,CREAM,Vector3.ZERO,CUBE)
		if x not in T.AVENUES:
			continue
		for side in [-1,1]:
			for z in [-111,-7,91]:
				for j in 6:
					b(pt(x+1.342*(j-2.5),z+side*0.13,0.002),0.674,0.018,1.63,"eee1c9",Vector3.ZERO,CUBE)
	for z in Roads.CROSSINGS+Roads.Coast.WATER_GATES:
		var span: float = 195 if z in Roads.LINKS else 670
		var w := T.WIDE if z in T.BRIDGES else 11.5
		if z not in Roads.Coast.WATER_GATES:
			surfaces.lane(Vector2(-span-5,z),Vector2(span+5,z),w,0.665)
			index.reserve(Vector2(0,z),Vector2(span*2,w-1),"다리와 큰길은 비워 두세요",true)
			for x in range(-int(span)+8,int(span)-7,5):
				if absf(x-62)>11 and not Roads.intersection(x,z):
					b(pt(x,z,0.001),2.513,0.013,0.146,CREAM,Vector3.ZERO,CUBE)
		b(pt(62,z,-0.076),17.6,0.161,10.491,"bb885e",Vector3.ZERO,CUBE)
		for j in 20:
			b(pt(53.89+j*0.855,z,0.008),0.769,0.007,10.417,"d5a077" if j%3 else "d6a577",Vector3.ZERO,CUBE)
		for s in [-1,1]:
			var end: float = z+s*5.166
			site.game.solid(site.ground,pt(62,end,0.571),Vector3(16.853,1.3,0.24))
			b(pt(62,end,0.877),16.93,0.148,0.155,RED if z==-12 else WOOD)
			b(pt(62,end,0.435),16.93,0.176,0.156,CREAM)
			for j in 9:
				var p := pt(53.743+2.07*j,end)
				b(p+Y*0.536,0.235,1.274,0.247,RED if z==-12 else WOOD)
				dot(p+Y*1.224,0.237,HONEY)
				if j in [0,8]:
					add(model(0),Transform3D(Basis.IDENTITY,p))
					lights.append(p+Y*3.21)

func path(a: Vector2,end: Vector2,w: float):
	var d := end-a
	if d.length_squared()<0.1:
		return
	# Consume the old height jitter so existing gardens and trees stay put.
	rng.randf_range(-0.002,0.002)
	surfaces.trail(a,end,w)
	for j in int(d.length()/2):
		var p := a.lerp(end,(j+0.5)/floorf(d.length()/2))+d.normalized().orthogonal()*rng.randf_range(-w*0.39,w*0.39)
		var size := rng.randf_range(0.28,0.76)
		if not surfaces.on_asphalt(p,maxf(size,0.323)*0.5):
			o(pt(p.x,p.y,0.005),size,0.009,0.323,"efcd97")

func corners():
	path(Vector2(-15,5),Vector2(24,5),4)
	path(Vector2(22,4),Vector2(22,85),3.35)
	path(Vector2(-8,7),Vector2(-8,29),2.68)
	path(Vector2(12,24),Vector2(-19,44),3.09)
	path(Vector2(11,-13),Vector2(11,-101),3.392)
	path(Vector2(134,-110),Vector2(134,130),4.252)
	for person in T.FOLK:
		var p: Vector2 = person[2]
		if p.length()<18:
			continue
		var dest := Vector2(-124,p.y)
		for x in T.AVENUES:
			if absf(p.x-x)<absf(p.x-dest.x):
				dest.x = x
		path(p+Vector2.DOWN*1.621,dest+Vector2.DOWN*1.621,3.286)
		for side in [-1,1]:
			var n := p+Vector2(side*4.871,-3.62)
			if n.x>52 and n.x<72:
				continue
			var pos := T.point(n)
			add(model(0 if side==-1 else 8),Transform3D(Basis.IDENTITY,pos))
			if side==-1:
				lights.append(pos+Y*3.162)
				block(n,Vector2(0.41,0.41),3.27,"이미 가로등이 있어요")
			else:
				block(n,Vector2(2,1),0.74,"주민의 화단이에요")

func landmark(k: int,x: float,z: float,angle:=0.0,dye:=0):
	var pos := Vector2(x,z)
	var pose := shift(x,Roads.Coast.Country.elevation(pos),z,angle)
	add(model(k,dye),pose)
	hearth(site.land,pose,k)
	for foot in C.feet(k):
		var p: Vector3 = pose*T.point(foot[0])
		var dim: Vector2 = foot[1]
		site.game.solid(site.ground,p+Y*(foot[2]*0.5),Vector3(dim.x,foot[2],dim.y)).rotation.y = angle
	var size := C.size(k)
	var v := Vector2.RIGHT.rotated(angle)
	var aabb := v.abs()*size.x+v.orthogonal().abs()*size.y
	var rect := Rect2(pos-aabb*0.5,aabb)
	zones.append(rect)
	site.game.village.index.reserve(pos,aabb,"기존 시설이 있어요",k in [5,15,54,92])
	if k in [43,47,84,88]:
		rotors.append([pose,k,dye])
	if k in [73,74]:
		var glow := pose*(Y*(.64 if k==73 else 1.28))
		lights.append(glow)
		hearths[glow] = 1. if k==73 else .36
	elif k<8:
		lights.append(pose*(Y*float(C.DATA[k][C.HEIGHT])*0.813))

func homes():
	for i in T.FOLK.size():
		var person: Array = T.FOLK[i]
		var q: Vector2 = person[2]
		var style: String = person[6]
		var tint: String = T.HUES[person[3]]
		site.game.village.index.reserve(q,Vector2(6.25,4.16),"주민이 걷는 길이에요",true)
		zones.append(Rect2(q-Vector2(3.55,2.56),Vector2(7.1,5.12)))
		var house := q+Vector2(0,-5.36)
		var size := Vector2(6.9,5.24)
		match style:
			"square":
				landmark(40,0,-3.671)
				continue
			"wheel":
				landmark(47,q.x-2,house.y)
				ferris(Vector2(q.x+6,house.y-1))
				continue
			"mill":
				landmark(84,q.x,house.y)
				landmark(86,q.x-9,house.y)
				landmark(80,q.x-5,house.y+2)
				continue
			"light":
				landmark(7,q.x,house.y)
				landmark(78,q.x-7,house.y-1)
				continue
			"market":
				landmark(36,q.x-2,house.y)
				landmark(37,q.x+2,house.y)
				landmark(38,q.x-8,house.y+1)
				continue
			"camp":
				landmark(72,q.x+2.35,house.y)
				landmark(72,q.x-2.35,house.y,0.446,4)
				landmark(73,q.x+0.15,house.y+2.39)
				continue
			"garden":
				landmark(87,q.x,house.y)
				landmark(12,q.x-6,house.y)
				continue
			"post":
				# West of the post office the public cart exits between
				# a planter and the wall. Keep the artwork, collider and
				# reserved footprint aligned, including for old parked saves.
				size = Vector2(6.1,5.24)
			"garage","wash":
				size = Vector2(7.574,5.424)
			"snow":
				landmark(14,q.x+6.83,house.y)
				landmark(14,q.x-7.72,house.y-2)
			"inn":
				landmark(12,q.x+6.66,house.y)
			"pier":
				landmark(79,q.x-5,house.y-0.327)
		block(house,size,4.4,"주민의 집이에요")
		base = shift(house.x,0.0,house.y)
		var wall: String = ["ffda9c","ffdabb","f4e3bd","ebba8d","f9dea8"][i%5]
		cottage(size.x,size.y,3.368 if style!="inn" else 4.166,wall,tint,style)
		match style:
			"home":
				for s in [-1,1]:
					o(pt(0.187*s,2.735,3.725),0.5,0.78,0.26,RED,-Z*(s*0.693))
			"post":
				b(pt(0,2.728,3.775),1.335,0.845,0.135,CREAM)
				for s in [-1,1]:
					b(pt(s*0.296,2.811,3.942),0.752,0.105,0.061,RED,Z*(s*0.651))
			"garage","wash":
				part(RING,pt(0,2.794,3.641),Vector3(1.143,2,1.143),INK,X*PI/2)
			"spa":
				for j in 3:
					c(pt((j-1)*0.837,2.767,3.177),0.462,0.775,RED)
			"pier":
				part(RING,pt(0,2.899,3.459),Vector3(1.376,1.726,1.376),RED,X*PI/2)
		base = Transform3D.IDENTITY
	# A walk-in fair booth on the south lane.
	landmark(36,STALL.x,STALL.y,PI,7)
	site.sign_at(site.land,T.point(STALL)+Y*3.165,"별밤 오락실","764374",0.0063)
	site.game.village.index.reserve(STALL-Vector2(0,2.37),Vector2(4.252,2.684),"오락실 앞을 비워 주세요",true)
	for i in 3:
		dot(T.point(STALL)+pt(0.612*(i-1),-0.977,2.532),0.356,[HONEY,RED,MINT][i],true)

func ferris(p: Vector2):
	block(p,Vector2(3.563,3.14),4.521,"관람차가 있어요")
	base = shift(p.x,0,p.y)
	for side in [-1,1]:
		bar(Y*7.71,pt(3.2*side,0,0),0.442,CREAM)
		bar(Y*7.71,pt(3.2*side,-1.784,0),0.442,RED)
	b(Y*0.426,7.43,0.852,3.67,MINT)
	rotors.append([base,-1,0])
	base = Transform3D.IDENTITY

func wheel():
	part(RING,Vector3.ZERO,Vector3(13.6,3.76,13.6),"e9645c",X*PI/2)
	part(RING,Vector3.ZERO,Vector3(12.6,4.03,12.6),CREAM,X*PI/2)
	for i in 12:
		var p := (Y*6.241).rotated(Z,i*TAU/12)
		bar(Vector3.ZERO,p,0.148,HONEY)
		dot(p+Z*0.37,1.637,T.HUES[i%7])
		dot(p+Z,0.747,GLOW,true)
	dot(Vector3.ZERO,1.432,HONEY)

func motor_pool():
	# Keep stalls, sightlines and tractor trailers clear of scenery.
	var lot := Vector2(-108.5,115.4)
	var footprint := Vector2(21.75,19.7)
	site.game.village.index.reserve(lot,footprint,"공동 차고의 출차 공간이에요",true)
	zones.append(Rect2(lot-footprint/2,footprint))
	b(T.point(lot)-Y*0.014,footprint.x,0.062,footprint.y,"b5a58b",Vector3.ZERO,CUBE)
	for i in 2:
		var q := T.point(Fleet.PADS[i])
		b(q+Y*0.019,6.76,0.026,12.43,"7b898e",Vector3.ZERO,CUBE)
		for s in [-1,1]:
			b(q+Y*0.043+X*3.32*s,0.14,0.02,12.45,CREAM)
			b(q+Y*0.043+X*s*0.44+Z*5.01,0.199,0.02,1.42,CREAM,Y*(s*0.817))
		b(q+Y*0.043-Z*6.18,6.7,0.02,0.15,HONEY)
		site.sign_at(site.land,q+pt(0,-6.2,1.32),"A" if i==0 else "B",INK,0.010)
	var desk := T.point(Fleet.DESK)
	# The dealer stands behind the counter. Reserve the entire stall for
	# landscaping, but keep a physical aisle between the two roof posts.
	var stall := Vector2(2.77,1.53)
	site.game.village.index.reserve(Fleet.DESK,stall,"딜러 토크의 차량 판매대예요")
	zones.append(Rect2(Fleet.DESK-stall*.5,stall))
	site.game.solid(site.ground,desk+pt(0,.62,.46),Vector3(3.04,.92,.55))
	for side in [-1,1]:
		site.game.solid(site.ground,desk+pt(side*1.263,-.362,1.45),Vector3(.136,2.9,.136))
	b(desk+pt(0,0.595,0.426),2.74,0.85,0.412,MINT)
	b(desk+pt(0,0.621,0.864),3.04,0.106,0.551,CREAM)
	b(desk+pt(0,0.817,0.571),2.53,0.068,0.03,HONEY)
	b(desk+pt(-0.922,0.554,1.133),0.513,0.405,0.104,INK)
	b(desk+pt(-0.922,0.615,1.148),0.418,0.273,0.029,"b9e7d5")
	b(desk+pt(0.945,0.645,0.975),0.512,0.093,0.37,"cf7559")
	for s in [-1,1]:
		c(desk+pt(s*1.263,-0.362,1.451),0.114,2.91,WOOD)
		for j in 3:
			c(desk+pt(s*1.951,-0.124,0.17+j*0.334),0.65,0.322,INK)
	for j in 9:
		b(desk+pt((j-4)*0.411,0,2.893),0.419,0.241,1.965,HONEY if j%2 else CREAM,X*0.083)
	b(desk+pt(0,0.952,2.659),2.31,0.451,0.084,CREAM)
	site.sign_at(site.land,desk+pt(0,1.005,2.66),"공동 차고",INK,0.0053)

func plaza():
	b(pt(0.0,0.1,-0.009),29,0.028,14.489,"eac38e",Vector3.ZERO,CUBE)
	for i in 4:
		c(pt(0,0.54,0.006+i*0.002),13-i*0.424,0.0025,[CREAM,SOIL,CREAM,"e6bb80"][i])
	for i in 16:
		var v := Vector3(5.167,0.016,0).rotated(Y,i*TAU/16)
		o(v+Z*0.54,0.282,0.02,0.282,HONEY if i%2 else CREAM)
	for side in [-1,1]:
		landmark(0,4.4*side,-3.68)
		landmark(9,4.39*side,-2.3)
		landmark(8,8.9*side,1.895)
		landmark(12,15.028*side,-4.859)
		landmark(13,14.243*side,4.529)
		landmark(32,11.836*side,2.827,-side*PI*0.5)
		landmark(0,7.396*side,8.745)
		landmark(49,12*side,8.658)
		landmark(49,10*side,8.658)
		for k in 9:
			bud(pt(side*(6.1+k*0.224),-2.296,0.046),RED if k%2 else CREAM)
	for p in PARK:
		var place := Vector2(p[1],p[2])
		var w := Vector2(1.35,2.524) if p[0]==9 else Vector2(3.31,5.646)
		if p[3]==PI/2:
			w = Vector2(w.y,w.x)
		site.game.village.index.reserve(place,w,"마을 차가 돌아오는 자리예요",true)
		zones.append(Rect2(place-w*0.5,w))
	site.game.village.index.reserve(Vector2(0,5.81),Vector2(6.012,3.5),"둘이 도착하는 자리예요",true)
	# A string of pennants behind the fountain.
	for s in [-1,1]:
		c(pt(s*5.352,-6.531,2.679),0.114,5.369,WOOD)
	for i in 20:
		var x := (i-10)*0.535
		var p := pt(x,-6.531,4.357+x*x*0.031)
		bar(p,pt(x+0.535,-6.531,4.357+pow(x+0.535,2)*0.031),0.035,INK)
		c(p+pt(0.266,0,-0.162),0.381,0.415,T.HUES[i%7],X*PI,CONE)

func clear_patch(where: Vector2,space: float) -> bool:
	if absf(where.x-62)<9+space or absf(where.x)>181 or absf(where.y)>149 or where.length()<24:
		return false
	for x in T.AVENUES:
		if absf(where.x-x)<6+space:
			return false
	for z in T.BRIDGES:
		if absf(where.y-z)<6+space:
			return false
	for rect in zones:
		if rect.grow(space).has_point(where):
			return false
	return true

func meadows():
	for p in [[-40,21,15],[-51,20,12],[31,56,41],[0,114,78],[75,-35,13],[-157,126,80],[-55,-96,85],[130,13,57],[143,19,39],[-10,-69,43],[-45,116,77],[-153,-47,71],[43,109,47],[-45,38,35],[-76,-8,56],[138,-113,84],[87,114,7]]:
		if clear_patch(Vector2(p[0],p[1]),3.4):
			landmark(p[2],p[0],p[1])
	# Groves keep the edges wooded but the inside lots open to players.
	for i in 80:
		var q := Vector2(rng.randf_range(-178,178),rng.randf_range(-146,142))
		if not clear_patch(q,6.2):
			continue
		var kind := 78 if q.y>118 else 14 if q.y<-85 else 13 if i%3 else 12
		for j in 5+i%3:
			var p := q+Vector2.from_angle(j*2.391)*sqrt(j)*2.373
			if not clear_patch(p,1.82):
				continue
			landmark(kind,p.x,p.y)
			for m in 3:
				o(pt(p.x+0.646*cos(m*2),p.y+0.812*sin(m*2),0.186),1.049,0.868,1.221,LEAF)
	for j in 3200:
		var p := Vector2(rng.randf_range(-181,181),rng.randf_range(-145,120))
		if absf(p.x-62)<9 or p.length()<17 or Rect2(Roads.OFFICE-Roads.HUB*0.5,Roads.HUB).grow(0.38).has_point(p):
			continue
		var centre := false
		for x in T.AVENUES:
			if absf(p.x-x)<5.3:
				centre = true
		for z in T.BRIDGES:
			if absf(p.y-z)<5.3:
				centre = true
		if centre:
			continue
		var here := T.point(p)
		part(Foliage.GRASS,here,Vector3.ONE*(.67+.19*sin(j*2.1)),"a7cb5a" if j%3 else "c5d670",Y*j)
		if j%5==0:
			var tile := cell(here)
			if not wildflowers.has(tile):
				wildflowers[tile] = []
			wildflowers[tile].append([p,CREAM if j%4 else HONEY])
		else:
			o(here-Y*0.023,0.519+0.661*absf(sin(j)),0.036,0.571,"89b962" if j%3 else "aed475")
	for i in 104:
		var x := -176+i*3.38
		if absf(x-62)>10:
			o(pt(x,124.189+1.8*sin(i*0.262),-0.036),9.441,0.059,6.782,SAND)

func verges():
	# Low, drive-through verge planting. Town decorations replace it in
	# the same render tile, including in a town from an older save.
	var reserved := []
	for entry in Fuel.PUMPS:
		reserved.append(Rect2(entry[0]-Vector2(10,15),Vector2(20,30)))
	for id in Roads.LOTS:
		reserved.append(Roads.plot(id).grow(1.52))
		reserved.append(Rect2(Roads.gate(id)-Vector2(15,1),Vector2(30,25)))
	reserved.append(Rect2(Roads.ANNEX-Roads.HUB*0.5,Roads.HUB).grow(1.26))
	var shades := ["ffaf3b","fff2b2","f47764","e590b0","faf4da"]
	for across in [true,false]:
		for lane in (Roads.CROSSINGS if across else Roads.MERIDIANS+Roads.CENTRAL):
			var axis := Vector2.RIGHT if across else Vector2.DOWN
			var cross := Vector2.DOWN if across else Vector2.RIGHT
			var low: int = (-195 if lane in Roads.LINKS else -670) if across else (-186 if lane in Roads.CENTRAL else -450)
			var high: int = -low if across else (168 if lane in Roads.CENTRAL else 440)
			var along := low+12.0
			while along<high-9:
				var inner := absf(along)<190 and absi(lane)<155
				var side := -1 if rng.randi()%2 else 1
				var q: Vector2 = axis*along+cross*(lane+rng.randf_range(7.43,10.63)*side)
				along += rng.randf_range(7.4,13.1) if inner else rng.randf_range(17.4,28.1)
				if absf(q.x-62)<9.18 or q.y>446:
					continue
				if across and Roads.intersection(roundi(q.x),lane) or not across and Roads.crossroad(lane,roundi(q.y)):
					continue
				var seed := rng.randi()
				var tint: String = shades[seed%shades.size()]
				for j in 3+seed%3:
					var p: Vector2 = q+axis*(j-1.5)*1.33+cross*rng.randf_range(-0.691,0.809)
					if p.length()<19 or not verge_space(p,reserved):
						continue
					var tile := cell(T.point(p))
					if not wildflowers.has(tile):
						wildflowers[tile] = []
					wildflowers[tile].append([p,tint,seed+j])

func verge_space(p: Vector2,reserved: Array) -> bool:
	for rect in reserved:
		if rect.has_point(p):
			return false
	if absf(p.x)<190 and absf(p.y)<155:
		if p.y>121 or absf(p.x-62)<9.3:
			return false
		for rect in zones:
			if rect.grow(0.875).has_point(p):
				return false
	return true

func verge(p: Vector2,tint: String,seed: int):
	var pos := T.point(p)
	var h := 0.26+float(seed%5)*0.092
	for i in 4:
		part(Foliage.GRASS,pos+X.rotated(Y,i*1.57+seed)*.56,Vector3.ONE*.83,"bedc6b",Y*i)
	o(pos,1.861,0.083,1.648,"84b565")
	o(pos+Y*h*0.217,1.198,h,0.97,"58974f" if seed%2 else "76a749")
	for i in 3:
		var bud := pos+pt(cos(i*2.094+seed%7)*0.356,sin(i*2.094+seed%7)*0.301)
		o(bud+Y*h*0.524,0.553,h*0.751,0.472,"89ba57" if i==0 else "67a74b")
		dot(bud+Y*h*0.917,0.229,tint if i or seed%3 else CREAM)

func sprout(p: Vector2,tint: String):
	for i in 3:
		var sprig := T.point(p)+pt(0.219*cos(i*2),0.198*sin(i*2),0.122)
		o(sprig,0.166,0.266,0.17,LEAF,Z*0.51*sin(i*2.0))
		dot(sprig+Y*0.113,0.142,tint)

# A two-sided island with open approaches at both ends. The canopy and
# hose fittings share batches with the rest of the village scenery.
const Fuel = preload("res://village/fuel.gd")

func service_stations():
	for j in Fuel.PUMPS.size():
		var data: Array = Fuel.PUMPS[j]
		var centre: Vector2 = data[0]
		var p := T.point(centre)+Y*Roads.Coast.Country.elevation(centre)
		var tone: String = ["d85e39","27867c","e59d32"][j%3]
		var lot := Vector2(18.82,28.4)
		site.game.village.index.reserve(centre,lot,"주유소 진입로를 비워 주세요")
		zones.append(Rect2(centre-lot*0.5,lot))
		b(p-Y*0.02,lot.x,0.091,lot.y,"c3b8a0",Vector3.ZERO,CUBE)
		b(p+Y*0.018,13.42,0.032,24.3,"798685",Vector3.ZERO,CUBE)
		# Keep both forecourt approaches connected to a public street.
		var toward := signi(Fuel.curb(centre)-roundi(centre.x))
		for end0 in [-1,1]:
			var entrance: Vector2 = centre+Vector2(toward*9.18,end0*9.95)
			var size0 := Vector2(9.23,7.35)
			site.game.village.index.reserve(entrance,size0,"주유소 진입로를 비워 주세요")
			zones.append(Rect2(entrance-size0*0.5,size0))
			b(T.point(entrance)+Y*(p.y+0.007),size0.x,0.049,size0.y,"798685",Vector3.ZERO,CUBE)
		if j==0:
			# The south side of the plaza also fronts the bridge road.
			var drive := centre+Vector2(0,16.44)
			var span := Vector2(12.98,10.37)
			site.game.village.index.reserve(drive,span,"주유소 진입로를 비워 주세요")
			zones.append(Rect2(drive-span*0.5,span))
			b(T.point(drive)+Y*0.005,span.x,0.049,span.y,"798685",Vector3.ZERO,CUBE)
		b(p+Y*0.102,2.06,0.217,8.4,"e2d5b4")
		b(p+Y*0.174,1.9,0.121,8.18,"b0a68c")
		site.game.solid(site.ground,p+Y*0.114,Vector3(2.02,0.228,8.34))
		for side in [-1,1]:
			var lane: Vector3 = p+X*side*3.38
			for edge in [-1,1]:
				b(lane+X*edge*2.177+Y*0.047,0.11,0.024,12.44,"ffdc77")
				b(lane+Z*edge*6.16+Y*0.046,4.4,0.024,0.13,"ffdc77")
				b(lane+X*edge*0.41+Y*0.049+Z*side*8.24,0.25,0.023,1.19,CREAM,Y*(side*edge*0.855))
			b(lane+Y*0.048+Z*side*9.49,0.251,0.024,1.87,CREAM)
			var col: Vector3 = p+Z*side*3.13
			b(col+Y*2.81,0.66,5.54,0.69,CREAM)
			b(col+Y*0.676,0.78,1.05,0.79,tone)
			b(col+Y*4.09,0.696,0.225,0.717,tone)
			site.game.solid(site.ground,col+Y*2.74,Vector3(0.75,5.5,0.75))
			for a in [-1,1]:
				var guard: Vector3 = col+X*a*0.806+Z*side*0.617
				c(guard+Y*0.573,0.181,1.03,HONEY)
				c(guard+Y*0.824,0.185,0.128,INK)
			var pump: Vector3 = p+Z*side*1.17
			b(pump+Y*1.265,0.91,2.086,1.365,tone)
			b(pump+Y*1.686,0.947,1.09,1.448,CREAM)
			b(pump+Y*2.27,1.031,0.196,1.538,tone)
			site.game.solid(site.ground,pump+Y*1.19,Vector3(1.1,2.38,1.53))
			for face in [-1,1]:
				var front: Vector3 = pump+X*face*0.493
				b(front+Y*1.765,0.075,0.524,1.112,INK)
				b(front+Y*1.806+X*face*0.052,0.042,0.262,0.855,"b6e7d1")
				for row in 3:
					b(front+Y*1.334+X*face*0.036+Z*(row-1)*0.31,0.052,0.112,0.221,[MINT,RED,HONEY][row])
				var last: Vector3 = front+pt(0,-0.486,2.108)
				for v in [[0.203,-0.741,1.96],[0.281,-0.841,0.594],[0.24,-0.609,0.426],[0.128,-0.285,0.576],[0.128,-0.22,1.026]]:
					var next: Vector3 = front+pt(v[0]*face,v[1],v[2])
					bar(last,next,0.07,INK)
					last = next
				b(last+Y*0.044,0.173,0.29,0.145,MINT,X*0.29)
			lights.append(lane+Y*4.77)
		b(p+Y*5.44,12.88,0.368,10.4,CREAM)
		b(p+Y*5.896,13.11,0.758,10.5,tone)
		b(p+Y*5.73,13.16,0.128,10.56,CREAM)
		b(p+Y*6.266,12.74,0.139,10.17,CREAM)
		for side in [-1,1]:
			b(p+Y*5.21+X*side*3.37,0.311,0.106,6.982,"fff9e7")
			var placard: Vector3 = p+Z*side*5.32+Y*5.899
			b(placard,3.71,0.843,0.224,INK)
			var sign0: Label3D = site.sign_at(site.land,placard+Z*side*0.127,"셀프 주유",INK,0.0106)
			sign0.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			sign0.rotation.y = 0 if side>0 else PI
			sign0.visibility_range_end = 60.0
			sign0.double_sided = false

func build(field):
	site = field
	rng.seed = 4421722
	init(field.game)
	terrain()
	roadbed()
	corners()
	surfaces.finish()
	homes()
	plaza()
	motor_pool()
	service_stations()
	zones.append(Rect2(Roads.OFFICE-Roads.HUB*0.5,Roads.HUB))
	meadows()
	verges()
	belt.build(site,self)
	preload("res://village/lookouts.gd").new().build(site,self)
	static_counts = pieces.size()
	compile(site.land,true,null,66.0)
