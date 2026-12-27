extends RefCounted
## Metres in the permanent village frame. These same samples drive the
## shoreline collision, driving surface, route graph, map and plot checks.
const Country = preload("res://village/backroads.gd")
const Islet = preload("res://village/islet.gd")
const EXTENT := Country.EXTENT
const NORTH := -529
const SOUTH := 519
const WATER_GATES := [NORTH,SOUTH]
const OLD := Vector2(692,470)
# The two estuaries and the existing plots stay fixed. The west ridge and
# eastern headland have separate switchbacks and shorter inland approaches.
const BEACH := [
	[-1120,-184],[-1111,-262],[-1039,-271],[-1015,-338],[-912,-375],[-852,-322],[-793,-345],
	[-761,-452],[-702,-551],[-652,-657],[-583,-690],[-543,-737],[-437,-723],[-366,-653],
	[-370,-582],[-315,-551],[-215,-575],[-133,-628],[-78,-613],[-61,-566],[54,-583],[70,-583],
	[168,-624],[270,-593],[344,-551],[395,-613],[465,-657],[512,-723],[596,-703],[651,-625],
	[703,-609],[757,-506],[853,-468],[901,-398],[883,-302],[758,-237],[764,-121],
	[851,-82],[945,-127],[1011,-88],[986,-34],[1077,3],[1120,108],[1078,177],[1004,193],
	[969,259],[872,297],[804,272],[771,319],[837,424],[780,491],[662,506],[587,579],
	[503,588],[421,531],[355,571],[315,687],[211,729],[127,688],[99,591],[70,565],[54,565],
	[-63,606],[-143,548],[-256,587],[-300,642],[-386,676],[-502,607],[-546,541],[-677,533],
	[-747,562],[-822,512],[-950,485],[-971,385],[-888,342],[-816,350],[-751,286],[-805,201],
	[-947,177],[-951,96],[-860,60],[-852,-29],[-1001,-22],[-1073,-69]]
const RING := [
	[-920,-73],[-1002,-91],[-1071,-165],[-1068,-218],[-989,-228],[-946,-287],[-890,-314],
	[-812,-278],[-761,-321],[-713,-473],[-639,-539],[-614,-615],[-541,-653],[-478,-685],
	[-429,-634],[-427,-562],[-390,-526],[-321,-507],[-237,-516],[-175,-534],[-123,-571],
	[-48,NORTH],[21,NORTH],[102,NORTH],[135,NORTH],[187,-564],[268,-534],[348,-508],
	[389,-532],[438,-595],[501,-616],[549,-671],[590,-639],[644,-575],[710,-494],
	[809,-432],[837,-363],[795,-310],[731,-263],[720,-174],[755,-99],[830,-46],[928,-63],
	[972,8],[1044,49],[1055,108],[994,146],[914,221],[835,216],[770,245],[730,331],
	[765,407],[721,462],[637,471],[575,524],[501,536],[409,497],[342,523],[300,596],
	[263,663],[184,668],[148,615],[134,547],[104,SOUTH],[87,SOUTH],[25,SOUTH],[-9,SOUTH],
	[-83,532],[-166,511],[-251,543],[-328,599],[-404,607],[-468,557],[-538,498],[-632,482],
	[-706,503],[-785,470],[-889,451],[-919,408],[-843,388],[-763,395],[-718,343],[-723,259],
	[-771,194],[-883,136],[-855,99],[-796,71],[-771,11],[-810,-54]]
# The first and last waypoints are exact intersections on the two networks.
# Intermediate controls give the longer branches sweeping approaches.
const SPURS := [
	[[-670,-450],[-713,-473]],[[-395,-450],[-390,-526]],[[-195,-450],[-175,-534]],
	[[195,-450],[187,-564]],[[395,-450],[389,-532]],[[670,-450],[710,-494]],
	[[670,-186],[720,-174]],[[670,-12],[728,-10],[782,-34],[830,-46]],
	[[670,168],[735,160],[797,188],[835,216]],[[670,440],[721,462]],
	[[395,440],[409,497]],[[195,440],[173,498],[134,547]],[[-195,440],[-166,511]],
	[[-395,440],[-371,507],[-390,556],[-404,607]],[[-670,440],[-706,503]],
	[[-670,168],[-771,194]],[[-670,-12],[-723,-11],[-771,11]],
	[[-670,-186],[-745,-186],[-830,-214],[-886,-199],[-944,-142],[-1002,-91]],
	[[-812,-278],[-762,-229],[-745,-186],[-755,-123],[-810,-54]],
	[[830,-46],[868,14],[934,51],[948,89],[914,149],[835,216]],
	[[-639,-539],[-571,-525],[-492,-572],[-427,-562]],
	[[342,523],[280,524],[224,578],[179,582],[134,547]]]
const STOPS := [
	["솔안 풍차",Vector2(-541,-653),Vector2(-542,-679),84],
	["달빛 등대",Vector2(549,-671),Vector2(545,-697),7],
	["산호 전망대",Vector2(1055,108),Vector2(1083,112),95],
	["봄꽃 쉼터",Vector2(263,663),Vector2(270,691),5],
	["노을 부두",Vector2(-404,607),Vector2(-402,640),7],
	["솔바람 고개",Vector2(-1071,-165),Vector2(-1094,-169),73]]
static var shore := PackedVector2Array()
static var roads := []
static var length := 0.0
static var fields := []
static var loop_length := 0.0
const FIELD_TINT := ["e5b451","b68bc5","a4bd50","c1824b"]

static func v(a: Array) -> Vector2:
	return Vector2(a[0],a[1])

static func curve(knots: Array,max_span: float,loop:=true) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in range(knots.size() if loop else knots.size()-1):
		var prev := v(knots[i-1]) if loop or i>0 else 2*v(knots[0])-v(knots[1])
		var a := v(knots[i])
		var b := v(knots[(i+1)%knots.size()])
		var after := v(knots[(i+2)%knots.size()]) if loop or i+2<knots.size() else 2*b-a
		var n := maxi(3,ceili(a.distance_to(b)/max_span))
		for j in n:
			path.append(a.cubic_interpolate(b,prev,after,float(j)/n))
	path.append(path[0] if loop else v(knots[-1]))
	return path

static func prepare():
	if roads:
		return
	shore = curve(BEACH,20.0)
	roads.append(curve(RING,12.0))
	for ends in SPURS:
		roads.append(curve(ends,14.0,false))
	Islet.prepare()
	roads.append_array(Islet.roads)
	for road in roads:
		for i in range(1,road.size()):
			length += road[i].distance_to(road[i-1])
		if loop_length==0.0:
			loop_length = length
	Country.join_coast(shore)
	seed_fields()

# Reserve a few cultivated terraces between the road and the woods. Only
# the expanded land is used, so an existing village never loses a facility.
static func seed_fields():
	var circuit: PackedVector2Array = roads[0]
	for i in range(5,circuit.size()-4,4):
		var origin := circuit[i]
		var along := circuit[i-2].direction_to(circuit[i+2])
		var side := along.orthogonal()*(-1.0 if (i/4)%3 else 1.0)
		var middle := origin+side*37.0
		if (absf(middle.x)<725 and absf(middle.y)<502) or absf(middle.x-62)<46:
			continue
		if not contains(middle) or near_lane(middle,33):
			continue
		var safe := true
		for spot in STOPS:
			if middle.distance_squared_to(spot[2])<61*61:
				safe = false
		for other in fields:
			if middle.distance_squared_to(other.mid)<61*61:
				safe = false
		if not safe:
			continue
		for j in 10:
			if not contains(middle+Vector2.from_angle(j*TAU/10)*38):
				safe = false
		if not safe:
			continue
		var width := 14.8+3.9*sin(i*0.74)
		var depth := 14.4+3.4*cos(i*0.91)
		var axis := along*width
		var cross := side*depth
		var outline := PackedVector2Array([middle-axis-cross,middle+axis-cross,middle+axis+cross,middle-axis+cross])
		fields.append({"outline":outline,"mid":middle,"axis":along,"side":side,"kind":fields.size()%4,"width":width,"depth":depth})

static func contains(p: Vector2) -> bool:
	if p.abs().x<=OLD.x and p.abs().y<=OLD.y:
		return true
	prepare()
	return Islet.land(p) or Geometry2D.is_point_in_polygon(p,shore) or Country.land(p) or Country.on_bridge(p)

static func near_lane(p: Vector2,r: float) -> bool:
	for line in roads:
		for j in range(1,line.size()):
			var a: Vector2 = line[j-1]
			var b: Vector2 = line[j]
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<=r*r:
				return true
	return false

static func stop_name(point: Vector2) -> String:
	if point in Islet.PIER: return "달조개호 선착장"
	if point==Islet.COTTAGE: return "조개 지붕 별장"
	if point==Islet.LIGHT: return "등댓불 언덕"
	if point==Islet.MARKET: return "노을 장터"
	if point==Islet.COVE: return "소원 해변"
	if Country.sight(point)!="":
		return Country.sight(point)
	for place in STOPS:
		if point.is_equal_approx(place[1]):
			return place[0]
	return ""

static func district(p: Vector2) -> String:
	if Islet.district(p): return "달조개섬"
	if Country.in_country(p):
		return Country.district(p)
	for place in STOPS:
		if p.distance_squared_to(place[1])<67*67:
			return place[0]
	if p.y< -455:
		return "북쪽 솔숲길"
	if p.y>453:
		return "노을 해안로"
	return "산호 해안로" if p.x>0 else "바람 고갯길"
