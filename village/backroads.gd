extends RefCounted
## Permanent coordinates, independent of the currently active work sites.
## The original island, resident addresses, lots and bridge network stay put.
const EXTENT := Vector2(2280,1500)
const STEP := 10
const NX := 457
const NZ := 301
const WATER := -1.0
const DATA := "res://village/highlands.dat"
const VERSION := 1

# Outer shoreline and lagoon. The old coast sits inside the lagoon.
const RIM := [
	[-2244,-202],[-2167,-392],[-2193,-576],[-2108,-733],[-1963,-772],[-1845,-949],
	[-1750,-1140],[-1606,-1168],[-1443,-1330],[-1296,-1398],[-1154,-1361],[-966,-1433],
	[-754,-1417],[-652,-1455],[-442,-1392],[-307,-1439],[-101,-1481],[96,-1414],
	[262,-1421],[409,-1357],[569,-1429],[733,-1380],[989,-1427],[1125,-1335],
	[1335,-1326],[1518,-1231],[1618,-1062],[1816,-1018],[1910,-862],[2059,-763],
	[2074,-516],[2204,-414],[2232,-237],[2120,-51],[2078,50],[2020,84],
	[2005,168],[2037,227],[2129,246],[2189,346],[2250,515],
	[2163,686],[2012,703],[1880,846],[1811,1029],[1683,1194],[1483,1158],[1289,1333],
	[1076,1287],[950,1380],[771,1373],[658,1312],[530,1414],[387,1436],[194,1370],
	[13,1469],[-193,1450],[-353,1382],[-571,1446],[-717,1362],[-920,1413],[-1050,1372],
	[-1251,1406],[-1426,1298],[-1493,1198],[-1666,1118],[-1770,918],[-1997,910],
	[-2169,724],[-2135,579],[-2218,433],[-2102,196],[-2231,62]]
const LAGOON := [
	[-1253,-224],[-1217,-407],[-1043,-534],[-896,-552],[-785,-712],[-607,-846],
	[-435,-832],[-283,-761],[-86,-797],[123,-733],[246,-817],[380,-779],[551,-853],
	[711,-817],[895,-602],[1073,-559],[1172,-431],[1146,-273],[1264,-138],[1252,47],
	[1277,228],[1108,343],[967,399],[915,564],[721,662],[566,779],[389,759],
	[211,863],[32,806],[-138,694],[-264,781],[-463,805],[-609,742],[-809,773],
	[-983,646],[-1124,568],[-1150,378],[-1074,244],[-1197,135],[-1155,-27]]

# Clockwise, starting on the western approach to the highlands.
# Every crossing and short-cut lands on an exact point in this list.
const LOOP := [
	[-1490,-218],[-1567,-297],[-1682,-326],[-1801,-377],[-1820,-477],[-1820,-560],[-1820,-643],
	[-1780,-703],[-1664,-701],[-1591,-792],[-1495,-822],[-1397,-1015],[-1302,-1016],
	[-1250,-1096],[-1322,-1187],[-1197,-1214],[-1073,-1164],[-975,-1208],[-872,-1122],
	[-730,-1138],[-614,-1080],[-461,-1091],[-375,-1184],[-229,-1138],[-122,-1177],
	[-158,-1278],[-34,-1330],[80,-1267],[102,-1178],[222,-1118],[384,-1177],[501,-1030],
	[661,-1002],[755,-1098],[892,-1081],[992,-1184],[1083,-1118],[1189,-1154],
	[1294,-1067],[1266,-955],[1386,-918],[1457,-981],[1523,-903],[1497,-781],
	[1593,-732],[1660,-677],[1660,-594],[1660,-511],[1583,-445],[1617,-341],[1791,-317],
	[1873,-214],[1787,-145],[1691,-178],[1597,-103],[1560,49],[1611,137],[1729,169],
	[1837,116],[1938,193],[1892,304],[1830,413],[1830,496],[1830,579],[1732,623],
	[1614,579],[1526,660],[1541,755],[1621,787],[1617,943],[1500,968],[1391,889],
	[1271,941],[1131,872],[1027,927],[971,1058],[853,1115],[704,1041],[583,1140],
	[443,1073],[312,1130],[184,1110],[80,1145],[21,1266],[-93,1308],[-154,1192],
	[-264,1114],[-353,1189],[-474,1094],[-581,1134],[-706,1060],[-842,1128],[-968,1084],
	[-1032,956],[-1169,996],[-1264,1104],[-1362,1064],[-1393,960],[-1328,885],[-1478,816],
	[-1547,696],[-1702,726],[-1750,693],[-1750,610],[-1750,527],[-1648,476],[-1510,408],
	[-1467,309],[-1572,232],[-1502,138],[-1604,58],[-1559,-88]]
const SPOKES := [
	[[-1068,-218],[-1490,-218]],
	[[-614,-615],[-614,-897],[-614,-980],[-614,-1080]],
	[[501,-616],[501,-848],[501,-931],[501,-1030]],
	[[1044,49],[1560,49]],
	[[721,462],[1131,872]],
	[[184,668],[184,921],[184,1004],[184,1110]],
	[[-706,503],[-706,871],[-706,954],[-706,1060]],
	[[-919,408],[-1510,408]]]
# Narrower tracks are passable in both directions. None is a shortcut
# through an existing contract or a mandatory step of a delivery.
const TRAILS := [
	[[-1490,-218],[-1395,-365],[-1450,-489],[-1322,-637],[-1204,-698],[-1113,-857],[-969,-918],[-872,-1122]],
	[[-614,-1080],[-498,-1235],[-294,-1291],[-158,-1278]],
	[[222,-1118],[310,-975],[425,-917],[501,-931]],
	[[755,-1098],[872,-908],[1055,-799],[1144,-854],[1266,-955]],
	[[1660,-594],[1780,-520],[1874,-566],[1939,-412],[2036,-350],[1987,-181],[1873,-214]],
	[[1560,49],[1433,197],[1523,365],[1413,417],[1526,660]],
	[[1131,872],[1006,789],[868,828],[752,918],[704,1041]],
	[[184,1110],[-3,991],[-164,943],[-238,1008],[-264,1114]],
	[[-706,1060],[-824,1255],[-1114,1217],[-1264,1104]],
	[[-1750,610],[-1918,536],[-1985,426],[-1883,256],[-1932,131],[-1812,32],[-1860,-172],[-1801,-377]]]
# Entries are the exact pump islands, 16 m east of a straight road.
const STATIONS := [
	[Vector2(-1804,-560),"붉은바위"],[Vector2(-598,-980),"솔개재"],
	[Vector2(517,-931),"별숲"],[Vector2(1676,-594),"새벽능선"],
	[Vector2(1846,496),"유리바다"],[Vector2(200,1004),"물안개"],
	[Vector2(-690,954),"풀꽃"],[Vector2(-1734,610),"목장길"]]
const STOPS := [
	["단풍 협곡",Vector2(-1591,-792),"붉은 절벽 사이로 난 자갈길"],
	["솔개재 전망대",Vector2(-975,-1208),"고갯마루에서 만나는 솔숲"],
	["별숲 야영지",Vector2(102,-1178),"두 사람을 위한 모닥불"],
	["새벽 풍차길",Vector2(1189,-1154),"바람개비가 줄지어 선 능선"],
	["유리바다 곶",Vector2(1938,193),"파도와 아침 해를 보는 등대"],
	["구름 목장",Vector2(1391,889),"풍차 아래 넓은 초원"],
	["물안개 쉼터",Vector2(-164,943),"물가로 내려가는 흙길"],
	["해넘이 언덕",Vector2(-1264,1104),"황금빛 풀밭과 그네"],
	["버섯 숲길",Vector2(-1932,131),"큰 숲을 지나는 샛길"]]

static var rim := PackedVector2Array()
static var lagoon := PackedVector2Array()
static var roads := []
static var lengths := PackedFloat32Array()
static var heights := PackedFloat32Array()
static var distance_field := PackedByteArray()
static var crossed := []
static var ridge_chart: ImageTexture
static var mask: ImageTexture

static func point(k: Array) -> Vector2:
	return Vector2(k[0],k[1])

static func line(nodes: Array,closed:=false,straight:=false) -> PackedVector2Array:
	var path := PackedVector2Array()
	for j in (nodes.size() if closed else nodes.size()-1):
		var a := point(nodes[j])
		var b := point(nodes[(j+1)%nodes.size()])
		var prev := point(nodes[j-1]) if j or closed else 2*a-b
		var after := point(nodes[(j+2)%nodes.size()]) if closed or j+2<nodes.size() else 2*b-a
		var steps := ceili(a.distance_to(b)/(19.0 if closed and nodes.size()<80 else 14.0))
		for k in steps:
			var t := float(k)/steps
			path.append(a.lerp(b,t) if straight else a.cubic_interpolate(b,prev,after,t))
	path.append(path[0] if closed else point(nodes[-1]))
	return path

static func prepare():
	if roads:
		return
	rim = line(RIM,true)
	lagoon = line(LAGOON,true)
	roads.append(line(LOOP,true))
	for entry in SPOKES:
		roads.append(line(entry,false,true))
	for trail in TRAILS:
		roads.append(line(trail))
	for road in roads:
		var length := 0.0
		for k in range(1,road.size()):
			length += road[k-1].distance_to(road[k])
		lengths.append(length)

static func on_span(p: Vector2,clearance:=9.0) -> bool:
	for link in SPOKES:
		var a := point(link[0])
		var b := point(link[-1])
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<clearance*clearance:
			return true
	return false

static func crossing(a: Vector2,b: Vector2,shore: PackedVector2Array) -> float:
	for j in range(1,shore.size()):
		var x = Geometry2D.segment_intersects_segment(a,b,shore[j-1],shore[j])
		if x!=null:
			return a.distance_to(x)
	return INF

static func join_coast(shore: PackedVector2Array):
	prepare()
	if crossed:
		return
	for link in SPOKES:
		var a := point(link[0])
		var b := point(link[-1])
		var lo := crossing(a,b,shore)
		var hi := crossing(a,b,lagoon)
		assert(is_finite(lo) and lo>8 and hi>lo and hi<a.distance_to(b)-8)
		crossed.append([a,b,a.direction_to(b),lo,hi])

static func on_bridge(p: Vector2,width:=6.4) -> bool:
	for bridge in crossed:
		var d: Vector2 = p-bridge[0]
		if absf(d.cross(bridge[2]))<width and d.dot(bridge[2])>=0 and d.dot(bridge[2])<=bridge[4]+9:
			return true
	return false

static func district(p: Vector2) -> String:
	for stop in STOPS:
		if p.distance_squared_to(stop[1])<90*90:
			return stop[0]
	if p.y< -763:
		return "북쪽 구름 고개"
	if p.y>749:
		return "남쪽 들꽃길"
	return "서쪽 단풍 협곡" if p.x<0 else "동쪽 바닷길"

const PIXELS := 4561
const ROWS := 3001
static var relief := PackedByteArray()

static func read_data():
	if not heights.is_empty():
		return
	prepare()
	var src := FileAccess.open_compressed(DATA,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	assert(src and src.get_32()==VERSION,"Rebuild the rural terrain with tools/terrain.gd")
	heights = src.get_buffer(NX*NZ*4).to_float32_array()
	distance_field = src.get_buffer(PIXELS*ROWS)
	relief = src.get_buffer(NX*NZ*4)
	assert(heights.size()==NX*NZ and distance_field.size()==PIXELS*ROWS and relief.size()==NX*NZ*4)
	src.close()

static func chart() -> ImageTexture:
	if not ridge_chart:
		read_data()
		ridge_chart = ImageTexture.create_from_image(Image.create_from_data(NX,NZ,false,Image.FORMAT_RGBA8,relief))
	return ridge_chart

static func road_mask() -> ImageTexture:
	if not mask and DisplayServer.get_name()!="headless":
		read_data()
		var img := Image.create_from_data(PIXELS,ROWS,false,Image.FORMAT_R8,distance_field)
		img.generate_mipmaps()
		mask = ImageTexture.create_from_image(img)
	return mask

static func inner(p: Vector2) -> bool:
	return absf(p.x)<725 and absf(p.y)<600

# Exactly the two rendered triangles, not a bilinear approximation. This is
# also the deterministic reconstruction of elevation in the guest's packet.
static func level(p: Vector2) -> float:
	if inner(p):
		return WATER
	read_data()
	var q := (p+EXTENT)/float(STEP)
	var x := floori(q.x)
	var y := floori(q.y)
	if x<0 or x>=NX-1 or y<0 or y>=NZ-1:
		return WATER
	var off := x+y*NX
	var u := q.x-x
	var v := q.y-y
	if u+v<=1.:
		return heights[off]*(1.-u-v)+heights[off+1]*u+heights[off+NX]*v
	return heights[off+NX+1]*(u+v-1.)+heights[off+1]*(1.-v)+heights[off+NX]*(1.-u)

static func elevation(p: Vector2) -> float:
	return maxf(0.,level(p))

static func land(p: Vector2) -> bool:
	if inner(p) or p.abs().x>EXTENT.x or p.abs().y>EXTENT.y:
		return false
	prepare()
	return Geometry2D.is_point_in_polygon(p,rim) and not Geometry2D.is_point_in_polygon(p,lagoon)

static func gravel(p: Vector2) -> float:
	if inner(p):
		return 0.
	read_data()
	var pixel := Vector2i((p+EXTENT).round())
	if pixel.x<0 or pixel.y<0 or pixel.x>=PIXELS or pixel.y>=ROWS:
		return 0.
	return distance_field[pixel.x+pixel.y*PIXELS]/255.0

static func in_country(p: Vector2) -> bool:
	return not inner(p) and (level(p)>-0.07 or on_bridge(p))

static func sight(p: Vector2) -> String:
	for place in STOPS:
		if p.is_equal_approx(place[1]):
			return place[0]
	return ""

static func ground_pose(p: Vector2,yaw: float,span:=1.6) -> Transform3D:
	var pose := Transform3D(Basis(Vector3.UP,yaw),Vector3(p.x,elevation(p),p.y))
	if pose.origin.y<=0.001:
		return pose
	# Average the two wheel tracks. A smooth tangent keeps the cabin steady
	# at a grid diagonal while the hubs stay in contact with the road.
	var f := Vector2(sin(yaw),cos(yaw))
	var r := f.orthogonal()
	var dz := (elevation(p+f*span)-elevation(p-f*span))/(2.0*span)
	var dx := (elevation(p+r*span)-elevation(p-r*span))/(2.0*span)
	var z := Vector3(f.x,dz,f.y).normalized()
	var x := Vector3(r.x,dx,r.y)
	var up := z.cross(x).normalized()
	pose.basis = Basis(up.cross(z).normalized(),up,z)
	return pose

# Split segments at the exact rail lines. Deleting the nearest coast
# collider would leave gaps beside a bridge or a lip across the roadway.
static func barrier(s,a: Vector2,b: Vector2,outer:=false):
	if not outer:
		for link in crossed:
			var along: Vector2 = link[2]
			var mid: Vector2 = (a+b)*.5-link[0]
			if mid.dot(along)<-12 or mid.dot(along)>link[4]+26 or absf(mid.cross(along))>36:
				continue
			var low := along.cross(a-link[0])
			var high := along.cross(b-link[0])
			if minf(low,high)>=6.46 or maxf(low,high)<=-6.46:
				continue
			if absf(low)>6.46:
				fence(s,a,a.lerp(b,(signf(low)*6.46-low)/(high-low)))
			if absf(high)>6.46:
				fence(s,b,b.lerp(a,(signf(high)*6.46-high)/(low-high)))
			return
	fence(s,a,b)

static func fence(s,a: Vector2,b: Vector2):
	if a.distance_squared_to(b)<.005:
		return
	var p := (a+b)*.5
	s.game.solid(s.ground,Vector3(p.x,2,p.y),Vector3(.64,6.,a.distance_to(b)+.44)).rotation.y = atan2(b.x-a.x,b.y-a.y)
