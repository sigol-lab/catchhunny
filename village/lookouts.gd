extends RefCounted
## Small destinations for two, without tickets, collection counters or gates.
const B = preload("res://village/backroads.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const CREAM := "ffe8b9"
const INK := "503e3b"
const TONES := ["b64f36","326b5a","425d77","b05837","2a768c","94753d","397869","bc653a","a54838"]
var art
var site
var spot: Vector2
var heading := Vector2.RIGHT
var side := Vector2.UP
var angle := 0.0

func build(s,source):
	site = s
	art = source
	for i in B.STOPS.size():
		stop(i)
	for j in B.crossed.size():
		var info: Array = B.crossed[j]
		var a: Vector2 = info[0]
		var dir: Vector2 = info[2]
		var entrance := a+dir*minf(18.,info[3]*.81)
		board(entrance+dir.orthogonal()*8.1,-dir,B.STOPS[[0,1,2,4,5,6,7,8][j]][0],"315f55")
		var home: Vector2 = a+dir*(info[4]+24.)
		board(home-dir.orthogonal()*8.4,dir,"꿀바람 시내","34617e")
	markers()
	var mainland: Array = art.pieces
	art.pieces = []
	var start: int = site.land.get_child_count()
	bay()
	art.compile(site.land)
	for k in range(start,site.land.get_child_count()):
		var n: GeometryInstance3D = site.land.get_child(k)
		n.visibility_range_end = 526.
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.pieces = mainland
	clouds()

func ground(p: Vector2) -> Vector3:
	return Vector3(p.x,B.elevation(p),p.y)

func place(id: int,x: float,z: float,yaw:=0.0,dye:=0):
	var p := spot+heading*x+side*z
	art.landmark(id,p.x,p.y,angle+yaw,dye)

func facing(p: Vector2) -> Vector2:
	for path in B.roads:
		for j in range(1,path.size()-1):
			if path[j]==p:
				return path[j-1].direction_to(path[j+1])
	return Vector2.RIGHT

func board(centre: Vector2,normal: Vector2,title: String,tone: String):
	var p := ground(centre)
	var yaw := atan2(normal.x,normal.y)
	var v := X.rotated(Y,yaw)
	var z := Z.rotated(Y,yaw)
	for end in [-1.,1.]:
		art.b(p+v*(1.43*end)+Y, .142,2.65,.146,"805331",Y*yaw)
	art.b(p+Y*2.07,3.85,1.13,.224,CREAM,Y*yaw)
	for end in [-1.,1.]:
		var base: Vector3 = p+Y*2.07+z*.123*end
		art.b(base,3.71,1.016,.035,tone,Y*yaw)
		var label: Label3D = site.sign_at(site.land,base+z*.037*end+Y*.026,title,tone,.0111)
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		label.rotation.y = yaw if end>0 else yaw+PI
		label.visibility_range_end = 51
		label.double_sided = false

func stop(i: int):
	spot = B.STOPS[i][1]
	heading = facing(spot)
	if i%2:
		heading *= -1
	side = heading.orthogonal()
	angle = atan2(-heading.y,heading.x)
	# Parking is parallel to the travel lane. Keep the first 7 m on
	# either side of the centreline unobstructed in both directions.
	var mid := ground(spot)
	var slab := mid+Vector3(side.x,0,side.y)*10.61
	art.b(slab-Y*.061,22.67,.161,6.403,"cfb389",Y*angle)
	for k in [-1,1]:
		place(18,4.81*k,10.6,PI*.5)
	place(20,10.35,8.4)
	place(3,-10.37,8.6)
	board(spot+side*15.3-heading*9.15,-side,B.STOPS[i][0],TONES[i])
	match i:
		0:
			place(39,-3,18.1)
			place(34,1.9,16.5)
			place(81,6.4,18.63,-.51)
			place(2,5.46,15.94)
			place(14,-10.61,20.13)
			place(50,8.6,15.)
			place(50,11.3,15.)
		1:
			place(32,-3.6,17.4,0.,3)
			place(32,4.9,17.4)
			place(4,1.46,16.3)
			place(59,-.2,17.51)
			place(14,-8.63,19.33)
			place(14,10.63,17.53)
			for k in 6:
				place(48,-6.3+k*2.59,19.93)
			panorama(spot+side*20.6+heading*8.37)
		2:
			place(72,-5.6,18.36,.69)
			place(72,1.64,18.1,-.59,2)
			place(73,-2.37,15.96)
			place(74,5.01,16.5)
			place(75,8.47,18.92,-.39)
			place(5,6.8,15.09)
			place(14,-9.91,18.32)
			place(81,-7.42,15.71)
		3:
			place(84,-1.3,18.56)
			place(84,9.68,18.87,0.,1)
			place(34,-6.64,15.93)
			for j in 5:
				place(88,2.57+1.41*j,15.21,0.,j%4)
				place(11,2.51+1.26*j,16.72)
		4:
			lighthouse(spot+side*18.62+heading*6.37)
			place(79,3.43,15.1)
			place(77,-3.42,17.43)
			place(76,-4.51,15.46,.2)
			place(76,-2.24,15.53,-.2)
			place(78,-7.46,19.66)
			place(78,10.13,18.42)
		5:
			place(86,-4.2,18.7)
			place(84,6.2,18.86)
			place(81,.87,17.71)
			place(82,-.64,15.95)
			for j in 3:
				place(80,8.37+j*1.43,15.14)
			for j in 4:
				place(48,-6.2+j*2.32,14.61)
		6:
			place(41,-2.31,17.69)
			place(12,1.6,18.64)
			place(32,-6.15,15.72)
			place(35,6.15,16.9)
			place(12,10.03,17.06)
			place(2,3.36,15.43)
		7:
			place(43,-4.15,17.71)
			place(12,-7.81,18.38)
			place(12,6.65,18.92)
			place(34,2.91,16.1)
			place(6,-.84,16.93)
			for k in 4:
				place(11,7.4+k*1.27,15.36)
		8:
			place(14,-7.25,18.92)
			place(14,-4,19.45)
			place(14,3.28,20.19)
			place(34,-1.09,16.09)
			place(4,8.52,15.13)
			place(4,-3.81,14.83)
			for k in 5:
				fungus(spot+heading*(4.+1.63*k)+side*(16.1+sin(k*2.89)*2.55),1.5+.81*sin(k*2.))

func lighthouse(where: Vector2):
	var p := ground(where)
	for k in 7:
		art.c(p+Y*(.755+k*1.477),4.25-k*.251,1.62,"e45f45" if k in [1,2,4,5] else "fff1d0")
	art.c(p+Y*10.33,4.3,.41,INK)
	for j in 16:
		var offset := Vector3(sin(j*TAU/16),0,cos(j*TAU/16))
		art.c(p+offset*1.91+Y*10.93,.097,1.073,INK)
	art.part(art.RING,p+Y*11.32,Vector3(3.96,.366,3.96),INK)
	art.c(p+Y*11.8,2.29,2.86,"ffce6f",Vector3.ZERO,art.DRUM,true)
	for j in 6:
		art.c(p+Vector3(sin(j*TAU/6)*1.15,11.96,cos(j*TAU/6)*1.15),.147,2.99,INK)
	art.c(p+Y*13.67,3.58,1.49,"c34139",Vector3.ZERO,art.CONE)
	art.c(p+Y*14.56,.122,1.19,INK)
	art.lights.append(p+Y*12.4)
	site.game.solid(site.ground,p+Y*5.11,Vector3(3.6,10.5,3.6))
	site.game.village.index.reserve(where,Vector2(4.34,4.34),"등대가 있어요")

func panorama(where: Vector2):
	var p := ground(where)
	for a in [-1.,1.]:
		for b in [-1.,1.]:
			var q: Vector3 = p+Vector3(a*1.27,0,b*1.27)
			art.b(q+Y*2.54,.327,6.38,.332,INK)
			art.b(q+Y*6.96,.18,2.173,.18,"a65f39")
		art.bar(p+Vector3(a*1.27,.36,-1.27),p+Vector3(a*1.27,4.87,1.27),.21,"ac774c")
		art.bar(p+Vector3(-1.27,4.87,a*1.27),p+Vector3(1.27,.36,a*1.27),.21,"ad754a")
	art.b(p+Y*5.78,3.99,.338,3.99,"ad754a")
	art.c(p+Y*8.38,5.68,1.876,"49746b",Vector3.ZERO,art.CONE)
	art.b(p+Y*6.47,2.81,.967,2.81,"f3cd88")
	art.b(p+Y*7.44,.775,.45,.775,"ffaa66")
	for i in 15:
		art.b(p+Y*(.33+.352*i)+Z*1.478,.775,.11,.173,CREAM)
	site.game.solid(site.ground,p+Y*3.52,Vector3(2.91,7.41,2.91))
	site.game.village.index.reserve(where,Vector2(3.2,3.2),"전망탑이 있어요")

func fungus(where: Vector2,height: float):
	var base := ground(where)
	art.c(base+Y*.54*height,.445*height,1.166*height,CREAM)
	art.o(base+Y*height,1.7*height,.852*height,1.57*height,"d5442f")
	for k in 7:
		var spot_at := Vector3(sin(k*TAU/7)*.512,1.299,cos(k*TAU/7)*.512)
		art.o(base+spot_at*height,.193*height,.11*height,.164*height,CREAM)
	art.o(base+Y*1.41*height,.334*height,.086*height,.291*height,CREAM)

func markers():
	var path: PackedVector2Array = B.roads[0]
	for j in range(1,path.size()-2,2):
		var p := path[j]
		var tangent := path[j-1].direction_to(path[j+1])
		var curve := path[j-1].direction_to(p).angle_to(p.direction_to(path[j+1]))
		var normal := tangent.orthogonal()*(-1. if j%4==1 else 1.)
		if absf(curve)>.14:
			normal = tangent.orthogonal()*signf(curve)
		var q := p+normal*7.61
		if B.gravel(q)>.454 or B.on_span(q,8.):
			continue
		var found := false
		for station in B.STATIONS:
			if q.distance_squared_to(station[0])<24.*24.:
				found = true
		for point in B.STOPS:
			if q.distance_squared_to(point[1])<21.*21.:
				found = true
		if found:
			continue
		var root := ground(q)
		var rot := Y*atan2(tangent.x,tangent.y)
		art.c(root+Y*.416,.188,1.143,"fff3da")
		art.c(root+Y*.83,.2,.225,"3c4652")
		art.dot(root+Y*1.031,.205,"ffb947",true)
		if absf(curve)>.174:
			art.b(root+Y*1.183,.104,1.17,.123,INK,rot)
			art.b(root+Y*1.743,1.316,.64,.124,"ffb946",rot)
			for m in [-1,1]:
				var v: Vector3 = root+Y*1.73+Z.rotated(Y,rot.y)*m*.079
				var dir: Vector3 = X.rotated(Y,rot.y)*signf(curve)
				for k in [-1,1]:
					art.bar(v-dir*.092,v+dir*.127+Y*k*.233,.114,INK)
		if p.y>807 and j%14==1:
			var last := Vector3.INF
			for k in 6:
				var pos := p+normal*10.12+tangent*(k-2.5)*2.61
				if B.gravel(pos)>.31 or B.on_span(pos,9.0):
					break
				var v := ground(pos)
				art.b(v+Y*.534,.19,1.27,.223,"a16b43",rot)
				if last.is_finite():
					art.bar(last+Y*.975,v+Y*.975,.146,"f4d48e")
					art.bar(last+Y*.538,v+Y*.538,.128,"d4ad7e")
				last = v

func bay():
	# Only silhouettes in the sea. Keep the beach free for either player.
	for i in 3:
		var p: Vector3 = [Vector3(2047,0,113),Vector3(2078,0,182),Vector3(2120,0,128)][i]
		for j in 4:
			var v := p+Vector3(j*3.47,0,sin(j*2.46+i)*3.1)
			var size := (1.0+i*.28)*(1.17-.233*j)
			art.o(v-Y*.77,7.42*size,5.72*size,6.88*size,"87877a",Y*j)
			art.o(v-Y*.33,8.2*size,.594,7.49*size,"cef2ea",Y*j)
			if j==0:
				art.o(v+Y*(2.32*size-.59),4.31*size,1.44*size,4.52*size,"81b467")
	for i in 2:
		var p := Vector3(2081+23*i,0,145-47*i)
		art.o(p-Y*.105,3.33,.316,8.371,"d6f3e9")
		art.o(p+Y*.233,2.76,1.17,7.43,"af573e" if i else "32647d")
		art.b(p+Y*.79,2.01,.22,5.81,CREAM)
		art.c(p+Y*4.12,.137,7.01,INK)
		sail(p+Y*1.14,3.12,6.32,CREAM)
		sail(p+Y*1.14,-2.52,4.28,"d76a42" if i else "4c98aa")

func sail(p: Vector3,width: float,height: float,color: String):
	var mesh := PrismMesh.new()
	mesh.left_to_right = 0. if width>0. else 1.
	mesh.size = Vector3(absf(width),height,.087)
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = Color(color)
	var boat := MeshInstance3D.new()
	boat.mesh = mesh
	boat.material_override = fabric
	boat.position = p-Z*(width*.5+.08*signf(width))+Y*height*.5
	boat.rotation.y = PI*.5
	site.land.add_child(boat)

static var weather_layer: ShaderMaterial

func clouds():
	add_clouds(site.land)

static func add_clouds(parent: Node3D):
	if DisplayServer.get_name()=="headless": return
	if not weather_layer:
		weather_layer = ShaderMaterial.new()
		weather_layer.shader = preload("res://village/clouds.gdshader")
		weather_layer.set_shader_parameter("grain",preload("res://village/surfaces.gd").noise_texture())
		weather_layer.render_priority = -121
	var sky := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*2.
	sky.mesh = quad
	sky.material_override = weather_layer
	sky.custom_aabb = AABB(Vector3.ONE*-4600.,Vector3.ONE*9200.)
	sky.ignore_occlusion_culling = true
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sky)
