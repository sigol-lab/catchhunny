extends RefCounted
## Island positions never depend on the active contract's origin. Both
## entrances are cut on the exact same rails that stop cars at the water.
const B = preload("res://village/backroads.gd")
const SHORE := [
	[943,-310],[951,-348],[948,-385],[964,-413],[978,-445],[1014,-456],
	[1045,-478],[1075,-463],[1088,-440],[1122,-409],[1131,-377],[1119,-347],
	[1127,-310],[1124,-273],[1144,-246],[1134,-218],[1106,-203],[1098,-174],
	[1059,-166],[1031,-180],[986,-156],[957,-177],[946,-210],[936,-235],
	[952,-269]]
const LOOP := [
	[987,-310],[989,-348],[990,-382],[1016,-420],[1064,-417],[1097,-382],
	[1102,-312],[1101,-262],[1092,-235],[1050,-225],[1011,-225],[989,-211],
	[971,-229],[971,-270]]
const BRIDGE := -310.
const SEA := -211.
const WHARF := [760.,930.]
const DECK_WATER := Rect2(760.,SEA-7.2,170.,14.4)
const SPAN := 20.
const LENGTH := 150.
const BEAM := 14.
const WEST := Vector2(755.,SEA)
const EAST := Vector2(935.,SEA)
const PIER := [WEST,EAST]
const COTTAGE := Vector2(968,-363)
const LIGHT := Vector2(1044,-448)
const MARKET := Vector2(1064,-198)
const SIGNAL := Vector2(1009,-351)
const WAY := Vector2(1050,-225)
const COVE := Vector2(987,-177)
const SWEEP := Rect2(917,-493,237,350)
const CHANNEL := Rect2(759.9,SEA-7.,170.2,14.)
const SHELLS := [Vector2(965,-395),Vector2(1012,-443),Vector2(1108,-379),
	Vector2(1118,-257),Vector2(1086,-190),Vector2(974,-178)]
const COLOURS := ["f8a98f","6dddd5","f4cc56","d8a6d6","99bcf1","fdf9da"]
static var coast := PackedVector2Array()
static var roads: Array[PackedVector2Array] = []

static func prepare():
	if roads: return
	coast = B.line(SHORE,true)
	# A turn-by-turn route always has an all-weather way across. The ferry
	# is optional. Ending each slip at the pier keeps A* off open water.
	roads.append(B.line([[795,-310],[987,-310]],false,true))
	roads.append(B.line(LOOP,true))
	roads.append(B.line([[720,-174],[734,-196],[744,-211],[751,-211],[760,-211]]))
	roads.append(B.line([[930,-211],[989,-211]],false,true))

static func district(p: Vector2) -> bool:
	if not SWEEP.has_point(p): return false
	prepare()
	return Geometry2D.is_point_in_polygon(p,coast)

static func land(p: Vector2) -> bool:
	return district(p) or (p.x>870. and p.x<958. and absf(p.y-BRIDGE)<6.71) or (absf(p.y-SEA)<7. and ((p.x>739. and p.x<=760.) or (p.x>=930. and p.x<964.)))

static func reserved(p: Vector2) -> bool:
	return (p.x>733 and p.x<965 and absf(p.y-SEA)<18) or (p.x>780 and p.x<992 and absf(p.y-BRIDGE)<15)

static func rail(s,a: Vector2,b: Vector2) -> bool:
	var mid := a.lerp(b,.5)
	if mid.x>724. and mid.x<990. and s.game.get("life") and s.game.life.starlight:
		var lo := a.y+183.
		var hi := b.y+183.
		if minf(lo,hi)<3.84 and maxf(lo,hi)>-3.84:
			if absf(lo)>3.84: B.fence(s,a,a.lerp(b,(signf(lo)*3.84-lo)/(hi-lo)))
			if absf(hi)>3.84: B.fence(s,b,a.lerp(b,(signf(hi)*3.84-lo)/(hi-lo)))
			return true
	for z in [BRIDGE,SEA]:
		if mid.x<(844. if z==BRIDGE else 700.) or mid.x>995.: continue
		var width := 7.04 if z==BRIDGE else 7.22
		var low: float = a.y-z
		var high: float = b.y-z
		if minf(low,high)>=width or maxf(low,high)<=-width: continue
		if absf(low)>width: B.fence(s,a,a.lerp(b,(signf(low)*width-low)/(high-low)))
		if absf(high)>width: B.fence(s,b,b.lerp(a,(signf(high)*width-high)/(low-high)))
		return true
	return false

static func ground(surface,s):
	prepare()
	surface.polygon(coast.slice(0,coast.size()-1),surface.GRASS,-.02)
	surface.ribbon(coast,7.73,-.017,surface.SAND)
	surface.ribbon(coast,1.15,-.016,surface.SHOULDER)
	for i in range(1,coast.size()):
		if not rail(s,coast[i-1],coast[i]):
			B.fence(s,coast[i-1],coast[i])
	for side in [-1,1]:
		for section in [[870.,960.,BRIDGE,7.04],[745. if side>0 else 739.,760.,SEA,7.22],[930.,963.,SEA,7.22]]:
			var z: float = section[2]+section[3]*side
			B.fence(s,Vector2(section[0],z),Vector2(section[1],z))
	s.game.village.index.reserve(Vector2(915,BRIDGE),Vector2(91,15),"달조개대교는 비워 두세요")
	s.game.village.index.reserve(Vector2(851,SEA),Vector2(224,17),"배가 오가는 선착장이에요")
	for place in [[COTTAGE,Vector2(24,30)],[LIGHT,Vector2(16,21)],[MARKET,Vector2(26,21)],[SIGNAL,Vector2(15,15)],[COVE,Vector2(16,12)]]:
		s.game.village.index.reserve(place[0],place[1],"달조개섬의 공용 부지예요")
	for shell in SHELLS:
		s.game.village.index.reserve(shell,Vector2.ONE*3,"여기는 조개가 씻겨 오는 곳이에요")
