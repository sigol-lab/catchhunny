extends RefCounted
## Absolute X/Z survey markers, stable across different rebased jobs.
## The permanent map is baked by tools/terrain.gd. Hand-sized grooves are
## the only changing surface. Jobs, islands and driving bounds stay fixed.
enum { BOG, FORD, MINE, FAIR, WORKS, VALLEY, RIDGE, STATION, CAPE, SHED, GROTTO, NEST }
const SPOTS := [
	Vector2(-770,920),Vector2(690,890),Vector2(1690,-750),Vector2(1740,680),
	Vector2(-1390,480),Vector2(-20,-1250),Vector2(-30,-1010),Vector2(-740,-1050),
	Vector2(2010,250),Vector2(-1040,1060)]
const ENTRY := [
	Vector2(-708,919),Vector2(747,923),Vector2(1641,-703),Vector2(1739,625),
	Vector2(-1391,410),Vector2(12,-1314),Vector2(-20,-1250),Vector2(-699,-1123),
	Vector2(1927,249),Vector2(-993,1044)]
const LEVEL := [3.78,6.73,11.23,18.23,9.18,13.67,125.82,16.97,22.1,12.73]
const HALF := [Vector2(40,20),Vector2(30,70),Vector2(20,40),Vector2(40,30),Vector2(40,40),Vector2(20,20),Vector2(20,20),Vector2(60,20),Vector2(20,20),Vector2(20,20)]
const CAPTIONS := ["늪갈대 진흙길","사슴 개울","등불 폐광","초록별 유원지","옛 방직 공장","구름골 산악역","별빛 정상","바람골 간이역","외줄곶 바닷길","느티 고물 창고","소리수정 동굴","갈매기 둥지"]
const HINT := ["진흙에 바퀴 자국이 남아요. 들어간 방향으로 후진해 빠져나와요.","얕은 여울을 동서로 건너요. 물 깊이에 따라 바퀴가 느려져요.","주황색 갱목 아래로 들어가 광차 선로를 따라 걸어요.","끊어진 전선을 잇고 회전목마에 탑승해요.","경사로를 따라 지하 1층으로 운전해 내려갈 수 있어요.","노란 승강장에서 산악 곤돌라를 불러요.","두 정거장 중 높은 곳이에요. 아래쪽 역에서도 출발해요.","남겨진 손수레를 밀어 옛 철길의 끝까지 가요.","난간을 따라 비탈을 오르면 등대 뒤로 갈림길이 보여요.","낡은 문을 열어 창고 안 차를 살펴보세요.","선로가 끝난 뒤에도 푸른빛이 어른거려요.","바다를 바라보고 절벽 한쪽을 잘 살펴봐요."]
const BADGES := ["바퀴꽃","여울","광부의 등","오래된 별","날실","곤돌라","별자리","왕복 표","노을","시동","울림","깃털"]
const HIDDEN := [GROTTO,NEST]
const ORIGINAL := 10
const CAVE_Z := -27.64
const NEST_X := 25.684
const FORD_SURFACE := 6.096
const BASIN := 5.355
const DROP := 6.
const GARAGE := 5.8
const CAR := 7
const RAIL := 45.18
const LANDING := Vector2(0,2.61)

static func title(k: int) -> String:
	return CAPTIONS[k]

static func plot(k: int) -> int:
	return MINE if k==GROTTO else CAPE if k==NEST else k

static func offset(k: int) -> Vector2:
	match k:
		GROTTO: return Vector2(5.97,CAVE_Z)
		NEST: return Vector2(NEST_X,5.582)
		MINE: return Vector2(0,11.)
		WORKS: return Vector2(1.,8.)
		FAIR: return Vector2(-6.,-8.)
		STATION: return Vector2(RAIL,1.01)
		SHED: return Vector2(-2.,.32)
		VALLEY,RIDGE: return LANDING
		CAPE: return Vector2(11.,-4.36)
	return Vector2.ZERO

static func visit(k: int) -> Vector2:
	return SPOTS[plot(k)]+offset(k)

static func way(k: int) -> Vector2:
	var xy: Vector2 = SPOTS[plot(k)]
	match k:
		MINE: return xy+Vector2(0.,37.)
		WORKS: return xy-Vector2(0.,34.)
		SHED: return xy+Vector2(2.,10.2)
		FAIR: return xy-Vector2(1.3,22.)
		BOG: return xy+Vector2(31.,-.72)
		FORD: return xy+Vector2(29.,.0)
		STATION: return xy+Vector2(-RAIL,3.)
		CAPE: return xy+Vector2(-17.,8.)
		VALLEY,RIDGE: return xy+Vector2(4.,2.)
	return visit(k)

static func clearing(v: Vector2,r:=.0) -> bool:
	if v.y>-1256. and v.y<-1002. and absf(v.x+25.)<r+10.: return true
	for k in ORIGINAL:
		var d: Vector2 = (v-SPOTS[k]).abs()-HALF[k]
		if maxf(d.x,d.y)<r+4.7: return true
		if k==RIDGE: continue
		if v.distance_squared_to(ENTRY[k])>140.*140.: continue
		var foot := Geometry2D.get_closest_point_to_segment(v,ENTRY[k],SPOTS[k])
		if foot.distance_squared_to(v)<(r+4.8)*(r+4.8): return true
	return false

static func stream(z: float) -> float:
	return sin(z*.021)*3.58

static func level(k: int,local: Vector2) -> float:
	var base: float = LEVEL[k]
	var x := absf(local.x)
	var z := local.y
	match k:
		MINE:
			return base-DROP*clampf((39.-z)/29.,0.,1.)
		WORKS:
			# Broad ramp faces the old freight road. The sunken part is
			# under a separate roof, so a driver below and a person upstairs
			# share the building without sharing a fake ground plane.
			var ramp := clampf((z+40.)/30.,0.,1.)
			var bank := 1.-smoothstep(20.,40.,x)
			return base-GARAGE*ramp*bank
		FORD:
			var cut := maxf(absf(local.x-stream(z))*.059,absf(z)*.0143)
			return lerpf(BASIN,base,smoothstep(.393,1.,cut))
		CAPE:
			return base-smoothstep(20.,30.,local.x)*8.42
	return base

static func bake(p: Vector2,existing: float,gap: float) -> float:
	if existing<.04 or gap<19.05: return existing
	for k in ORIGINAL:
		var v: Vector2 = p-SPOTS[k]
		var d: Vector2 = (v.abs()-HALF[k]).max(Vector2.ZERO)
		if k==CAPE and v.x>20.: d.x = maxf(0.,v.x-30.)
		if d.length_squared()>36.*36.: continue
		var mix0 := (1.-smoothstep(.07,35.83,d.length()))*smoothstep(19.05,25.02,gap)
		var surface := level(k,v)
		return lerpf(existing,surface,mix0)
	return existing

static func pigment(p: Vector2,h: float,tint: Color) -> Color:
	if h<FORD_SURFACE and (p-SPOTS[FORD]).length_squared()<74.*74.: return Color("64a6a4")
	if (p-SPOTS[BOG]).abs().x<31.2 and absf(p.y-SPOTS[BOG].y)<12.: return Color("9b7552")
	return tint

const LINE := [[.0,14.02],[.213,53.2],[.471,91.28],[.7,118.97],[.871,132.684],[.966,128.35],[1.,126.17]]
const CAR_FLOOR := .35

static func cable_stop(i: int) -> Vector3:
	var pos: Vector2 = SPOTS[VALLEY].lerp(SPOTS[RIDGE],LINE[i][0])+LANDING
	return Vector3(pos.x,LINE[i][1],pos.y)

static func cable(t: float) -> Vector3:
	t = clampf(t,0.,1.)
	for i in range(1,LINE.size()):
		if t>LINE[i][0]: continue
		var delta: float = LINE[i][0]-LINE[i-1][0]
		var along: float = (t-LINE[i-1][0])/delta
		var dock := cable_stop(i-1).lerp(cable_stop(i),along)
		dock.y -= 7.391*delta*sin(PI*along)
		return dock
	return cable_stop(LINE.size()-1)
