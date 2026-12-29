extends RefCounted
## A contract and its route have the same stable job number. The geography
## is stored explicitly. A save never depends on a future RNG algorithm.
const A = preload("res://jobs/manifest.gd")
const R = preload("res://village/addresses.gd")
const G = preload("res://valley/chapter.gd")
const Ground = preload("res://village/backroads.gd")
const L = preload("res://village/layout.gd")
const M = preload("res://valley/range_map.gd")
const Graph = preload("res://village/itinerary.gd")
enum { JOB, SERIAL, SOURCE, TARGET, SKY, EVENT, WALL, OPENING, SIGN0, DONE, BASE, EFFECT, PACK, WIDTH }
enum { NAME, SIZE, KG, MATERIAL, FINISH }
enum { TYPE, X, Y, Z, YAW, FIELDS }
enum { BLOCK, STALL, SHIFT }
enum { STAIR, BROKEN, COLLAPSE, SIDE }
enum { SUN, RAIN, SNOW, WIND, NIGHT }
enum { FLAT, HOUSE, CHALET, CELLAR }
enum { ALLEY, ISLAND, CLIFF }
enum { DELIVERY, RINSE, SORT, LEVEL, REBUILD, REPLANT, SCENE, RELIEF }
const HEADER := [[0,64],[1,9999999],[0,10],[0,8],[0,4],[0,2],[0,3],[115,535],[-1,1],[0,31],[-1,1],[0,15]]
const ROW := [[0,23],[-228000,228000],[-520,37000],[-150000,150000],[-3142,3142]]
const FIRST := 29
const STRIDE := 5
const LAST := 39
const EMPTY := {"v":0,"n":0,"runs":[[],[]],"wins":0}
const WEATHER := ["갠 날","소나기","함박눈","돌풍","야간"]
const ISSUE := ["통제 구간","출력 이상","화물 쏠림"]
const ACCESS := ["좁은 계단","멈춘 승강기","무너진 벽","비상계단"]
const GIFT := ["가구","세척물","재활용품","정밀 장치","건축 자재","묘목","무대 소품","구호품"]
const VERB := ["도착지에 놓기","씻어서 납품","분류해서 반출","똑바로 세우기","공사선 안에 놓기","화분 세우기","무대 위에 놓기","구조대에 인계"]
# Type, centre on land, junction with a permanent road, Korean name.
# 9 and 10 use the existing underground car park and its real gradient.
const START := [
	[FLAT,Vector2(315,26),Vector2(315,-12),"기관차 아파트"],
	[FLAT,Vector2(-453,206),Vector2(-453,168),"시장 주상복합"],
	[FLAT,Vector2(-109,-412),Vector2(-109,-450),"풀꽃아파트"],
	[HOUSE,Vector2(299,-148),Vector2(299,-186),"느린 우체국 옆집"],
	[HOUSE,Vector2(-257,206),Vector2(-257,168),"포도넝쿨집"],
	[HOUSE,Vector2(483,206),Vector2(483,168),"다홍 단독주택"],
	[CHALET,Vector2(-613,-412),Vector2(-613,-450),"눈꽃 산장"],
	[CHALET,Vector2(-241,-412),Vector2(-241,-450),"전나무 산장"],
	[CHALET,Vector2(479,-412),Vector2(479,-450),"북쪽 고개 산장"],
	[CELLAR,Vector2(-1403,479),Vector2(-1391,410),"방직 공장 서편 지하"],
	[CELLAR,Vector2(-1377,479),Vector2(-1391,410),"방직 공장 동편 지하"]]
const END := [
	[ALLEY,Vector2(-329,26),Vector2(-329,-12),"빵나무 골목상가"],
	[ALLEY,Vector2(467,19),Vector2(467,-12),"철길 골목 가게"],
	[ALLEY,Vector2(319,199),Vector2(319,168),"물레방아 소품점"],
	[ISLAND,Vector2(1118,-310),Vector2(1102,-310),"달조개섬 동쪽 부두"],
	[ISLAND,Vector2(984,-246),Vector2(971,-246),"달조개섬 잠수 상점"],
	[ISLAND,Vector2(1116,-268),Vector2(1101,-268),"달조개섬 조개 공방"],
	[CLIFF,Vector2(591,-412),Vector2(591,-450),"북쪽 절벽 저택"],
	[CLIFF,Vector2(-629,26),Vector2(-629,-12),"서쪽 절벽 저택"],
	[CLIFF,Vector2(639,19),Vector2(639,-12),"동쪽 바위 별장"]]
# Width/depth allow turning the item at the top of the service slope.
const LOADS := [
	["세로 피아노",Vector3(1.87,1.35,.811),182,0,"99593d"],
	["산호 어항",Vector3(1.96,1.102,.86),116,2,"2d8792"],
	["주철 금고",Vector3(1.273,1.314,1.062),286,3,"537169"],
	["고래 조형물",Vector3(2.316,1.652,1.183),138,4,"df734a"],
	["극장용 긴 소파",Vector3(2.272,.916,.939),92,0,"b95d47"],
	["나무 흔들의자",Vector3(.837,1.144,.917),21,0,"ab7037"],
	["중고 엔진",Vector3(1.357,1.014,1.131),145,1,"657985"],
	["소방 호스 릴",Vector3(1.043,.944,.852),39,1,"b3402b"],
	["모래 묻은 표지판",Vector3(1.679,1.139,.74),33,1,"e1a544"],
	["유리 회수함",Vector3(1.131,.904,.911),54,2,"4c9d80"],
	["납작 고철 묶음",Vector3(1.641,.78,.976),133,1,"83584c"],
	["헌책 꾸러미",Vector3(.871,.633,.682),23,0,"d2a66b"],
	["추시계",Vector3(.784,1.935,.648),86,0,"7e4d2b"],
	["무전 중계기",Vector3(.946,1.274,.841),48,1,"497f81"],
	["맞춤 유리창",Vector3(1.687,1.317,.475),64,2,"86bcca"],
	["지붕 기와",Vector3(1.374,.874,.977),137,3,"be6742"],
	["대들보",Vector3(2.562,.684,.691),95,0,"ac7345"],
	["귤나무",Vector3(1.165,1.916,1.145),55,4,"67934b"],
	["회양목 화분",Vector3(1.098,1.16,.894),36,4,"3b8052"],
	["무대 확성기",Vector3(.877,1.464,.85),84,1,"383e55"],
	["행진 북",Vector3(1.257,1.287,1.069),46,0,"b5513a"],
	["축제 등",Vector3(.783,1.471,.82),22,4,"ffd972"],
	["비상 펌프",Vector3(1.362,.993,.805),95,1,"ba513b"],
	["보온 상자",Vector3(.968,.815,.826),25,5,"407b9c"]]
const POOLS := [[0,1,2,3,4,5],[6,7,8,5],[9,10,11],[12,13,14,1],[14,15,16],[17,18],[19,20,21,3],[22,23,7]]
const FAMILIES := [
	DELIVERY,RINSE,SORT,DELIVERY,RINSE,SORT,-1,SORT,LEVEL,REBUILD,DELIVERY,DELIVERY,
	RELIEF,RELIEF,SORT,SORT,DELIVERY,LEVEL,REBUILD,REBUILD,RINSE,RINSE,SCENE,SCENE,
	LEVEL,DELIVERY,RELIEF,RELIEF,REPLANT,REPLANT,REPLANT,REPLANT,SCENE,SCENE,
	RINSE,LEVEL,LEVEL,DELIVERY,LEVEL,REBUILD,-1,-1,-1,SORT,SORT,LEVEL,REBUILD,REBUILD,
	RELIEF,RELIEF,DELIVERY,DELIVERY,SCENE,SCENE,LEVEL,RELIEF,RELIEF,SCENE,RELIEF,REBUILD,SCENE,
	LEVEL,REBUILD,RELIEF,REBUILD]
const TINTS := ["df863e","387d8b"]
const MASK := 31
const APPLIED := 1
const OPENED := 2
const RELEASED := 4
const CLEARED := 8
const RAMP := 4.82
const HEAD := 2.953
static var planner

static func row_by(index: int,finish: bool) -> Array:
	return END[index] if finish else START[index]

static func point(route: Array,finish:=false) -> Vector2:
	return row_by(route[TARGET if finish else SOURCE],finish)[1]

static func tag(route: Array,finish:=false) -> String:
	return row_by(route[TARGET if finish else SOURCE],finish)[3]

static func direction(route: Array,finish:=false) -> float:
	var entry := row_by(route[TARGET if finish else SOURCE],finish)
	return -PI*.5 if finish and entry[0]==ISLAND else PI

static func group(route: Array) -> int:
	return FAMILIES[route[JOB]]

static func paid(id: int) -> bool:
	return id>=0 and id<FAMILIES.size() and FAMILIES[id]>=0

static func order(doc: Dictionary,id: int) -> int:
	if doc.is_empty(): return -1
	for j in 2:
		if not doc.runs[j].is_empty() and doc.runs[j][JOB]==id: return j
	return -1

static func quota(a: Array) -> int:
	return (1<<a[PACK].size())-1

static func delivered(a: Array) -> bool:
	return int(a[DONE])==quota(a)

static func satisfied(a: Array) -> bool:
	return delivered(a) and a[BASE]>=0

static func count_done(a: Array) -> int:
	var n := 0
	for j in a[PACK].size(): n += (int(a[DONE])>>j)&1
	return n

static func start_id(slot: int) -> int:
	return FIRST+slot*STRIDE

static func source_height(a: Array) -> float:
	var kind: int = START[a[SOURCE]][0]
	return [3.37,.131,1.419,.0][kind]

static func end_height(a: Array) -> float:
	return 3.392 if END[a[TARGET]][0]==CLIFF else .0

static func frame(a: Array,finish:=false) -> Transform3D:
	var at := point(a,finish)
	return Transform3D(Basis(Vector3.UP,direction(a,finish)),Vector3(at.x,Ground.elevation(at),at.y))

static func beginning(a: Array,j: int) -> Vector3:
	var kind: int = START[a[SOURCE]][0]
	var size: Vector3 = LOADS[a[PACK][j][TYPE]][SIZE]
	var local := Vector3((j%3-1)*3.161,source_height(a)+size.y*.5+.085,-8.07+3.585*int(j/3))
	if kind==CELLAR: local = Vector3((j%2-.5)*2.889,size.y*.5+.096,-6.71+3.938*int(j/2))
	elif a[PACK].size()==1: local.x = 0.
	elif a[PACK].size()==2: local.x = (j-.5)*3.684
	return frame(a)*local

static func end_centre(a: Array) -> Vector3:
	return frame(a,true)*Vector3(.0,end_height(a),-1.375 if END[a[TARGET]][0]!=CLIFF else -5.991)

static func end_half(a: Array) -> Vector2:
	return Vector2(4.41,2.763) if END[a[TARGET]][0]!=ISLAND else Vector2(3.842,2.336)

static func pose_row(k: int,pos: Vector3,turn: float) -> Array:
	return [k,roundi(pos.x*100.),roundi(pos.y*100.),roundi(pos.z*100.),roundi(wrapf(turn,-PI,PI)*1000.)]

static func unpack(r: Array) -> Vector3:
	return Vector3(r[X],r[Y],r[Z])*.01

static func variation(id: int,sequence: int,seed0: int,from0:=-1,to0:=-1) -> Array:
	if not paid(id): return []
	var rng := RandomNumberGenerator.new()
	rng.seed = 50603277+seed0*1187+id*4139+sequence*53801
	var src := from0 if from0>=0 else rng.randi_range(0,START.size()-1)
	var dst := to0 if to0>=0 else rng.randi_range(0,END.size()-1)
	var tier := rng.randi_range(0,3)
	var sky := rng.randi_range(0,4)
	var opening := 115+rng.randi_range(0,64) if tier==STAIR else rng.randi_range(209,396)
	var sign0 := 1 if rng.randi_range(0,1)==1 else -1
	var event := rng.randi_range(0,2)
	var a := [id,sequence,src,dst,sky,event,tier,opening,sign0,0,-1,0,[]]
	var supply: Array = POOLS[group(a)]
	var n := 1
	var limit := A.target_seconds(id)
	if limit<=150: n = 4+rng.randi_range(0,1)
	elif limit<=360: n = 2+rng.randi_range(0,1)
	elif limit<660 or rng.randf()<.18: n = 2
	var distance := point(a).distance_to(point(a,true))
	# Longer jobs are accompanied by one challenging object. Short jobs
	# carry clustered bundles over shorter legs. No minimum-time gate.
	if distance>1550.: n = 1
	elif distance>870.: n = mini(n,2)
	var theme: int = (sequence+id*7+rng.randi_range(0,supply.size()-1))%supply.size()
	for j in n:
		var k: int = supply[(theme+j)%supply.size()]
		if j==0 and group(a)==DELIVERY and id in [3,10,11]: k = (id+sequence+seed0)%4
		if j==0 and id in [50,51]: k = 1 if id==50 else 0
		if j>=2 and limit<360: k = {DELIVERY:5,RINSE:7,SORT:11}.get(group(a),supply[(theme+j)%supply.size()])
		a[PACK].append([k,0,0,0,0])
	for j in n: a[PACK][j] = pose_row(a[PACK][j][0],beginning(a,j),direction(a))
	return a

static func cellar_lane(a: Array) -> Vector3:
	# Slide around the broken lift and enter the open bay midway between
	# the two columns. Local +Z points toward the street in these stalls.
	return Vector3(.71*a[SIGN0],.0,4.124)

static func service(a: Array) -> float:
	if START[a[SOURCE]][0]==CELLAR: return 3.891
	if a[WALL]==COLLAPSE: return 4.263
	if a[WALL]==STAIR: return 4.481
	return RAMP

static func clearance(k: int) -> float:
	var d: Vector3 = LOADS[k][SIZE]
	return Vector2(d.x,d.z).length()+1.097

static func protected_area(index: int,finish: bool) -> Rect2:
	var data := row_by(index,finish)
	var center: Vector2 = data[1]
	var half := Vector2(13.57,13.57)
	if finish:
		if data[0]==ISLAND: half = Vector2(6.52,6.721)
		else: half = Vector2(11.843,13.941)
	elif data[0]==CELLAR: half = Vector2(5.34,11.86)
	return Rect2(center-half,half*2.)

static func entrance(index: int,finish: bool) -> Rect2:
	var data := row_by(index,finish)
	var p: Vector2 = data[1]
	var q: Vector2 = data[2]
	if not finish and data[0]==CELLAR: p = M.SPOTS[M.WORKS]+Vector2(.0,-5.)
	return Rect2(p,q-p).abs().grow(3.178)

static func obstruction(a: Array,other: Array,builds: Array) -> bool:
	for side in [false,true]:
		var i: int = a[TARGET if side else SOURCE]
		var bounds := protected_area(i,side)
		var lane := entrance(i,side)
		if not other.is_empty():
			for opposite in [false,true]:
				var j: int = other[TARGET if opposite else SOURCE]
				if bounds.intersects(protected_area(j,opposite)) or lane.intersects(protected_area(j,opposite)): return true
		for row in builds:
			if not row[L.OUT] or L.C.DATA[row[L.KIND]][L.C.LAYER]<L.C.SOLID: continue
			for r in [bounds,lane]:
				if L.intersects(L.point(row),L.extent(row),L.yaw(row),r.get_center(),r.size*.5,.0): return true
	return false

static var paths := {}
static func legs(a: Array) -> PackedVector2Array:
	var k: int = a[SOURCE]*END.size()+a[TARGET]
	if paths.has(k): return paths[k]
	if not planner: planner = Graph.new()
	var p: Vector2 = START[a[SOURCE]][2]
	var q: Vector2 = END[a[TARGET]][2]
	var road: PackedVector2Array = planner.trace(p,q)
	# trace() appends the final destination for drawing. A missing A* path
	# can otherwise look like a straight line across the sea.
	if road.size()<2 or road[0].distance_to(p)>.1 or road[-1].distance_to(q)>.1: return PackedVector2Array()
	if road.size()==2:
		var mid := p.lerp(q,.5)
		if mid.distance_to(planner.anchor(mid)[2])>1.5: return PackedVector2Array()
	paths[k] = road
	return road

# Route planning is a preference among admissible offers, not a timer,
# payment condition or constraint on the way the couple moves the cargo.
# Use actual road length for a bridge detour or a mountain switchback.
static func travel_metres(a: Array) -> float:
	var line := legs(a)
	if line.is_empty(): return INF
	var m := line[0].distance_to(point(a))+line[-1].distance_to(point(a,true))
	for j in range(1,line.size()): m += line[j].distance_to(line[j-1])
	return m

static func fit_load(a: Array):
	# Do not add two cross-island round trips to a long job. Trimming
	# before acceptance cannot alter a persisted job or its delivery bits.
	var trip := travel_metres(a)
	var base := A.target_seconds(a[JOB])
	var cap := 2
	if trip>1550. or (base>=660 and trip>610.): cap = 1
	if a[PACK].size()>cap: a[PACK].resize(cap)

static func pace_penalty(a: Array) -> float:
	var base := A.target_seconds(a[JOB])
	var road := travel_metres(a)
	# Typical two-person trip at 10 m/s on the main road. Account for
	# getting there, returning to the job and loading the odd shaped items.
	var approach := point(a).length()+point(a,true).distance_to(R.gate(a[JOB]))
	var handling := 64. if a[EVENT]==BLOCK or a[WALL]!=SIDE else 46.
	for parcel in a[PACK]:
		var kg: float = LOADS[parcel[TYPE]][KG]
		handling += 78.+minf(42.,kg*.255)
	var seconds: float = base+handling+(approach+road*(1.+(a[PACK].size()-1)*.62))*.1
	return maxf(0.,maxf(600.-seconds,seconds-1200.))

static func feasible(a: Array,other:=[],builds:=[]) -> bool:
	if not check(a) or obstruction(a,other,builds): return false
	if START[a[SOURCE]][0]==CELLAR:
		var lane := frame(a)*cellar_lane(a)
		var offset := absf(lane.z-M.SPOTS[M.WORKS].y+5.1)
		if offset+service(a)*.5>4.07: return false
	var max_h := .0
	var need := .0
	var ramp := service(a)
	for j in a[PACK].size():
		var k: int = a[PACK][j][TYPE]
		var d: Vector3 = LOADS[k][SIZE]
		need = maxf(need,clearance(k))
		max_h = maxf(max_h,d.y+.67)
		var p := beginning(a,j)
		var here := Vector2(p.x,p.z)
		if not protected_area(a[SOURCE],false).grow(-d.length()*.5).has_point(here): return false
		for i in j:
			var q := beginning(a,i)
			var other_size: Vector3 = LOADS[a[PACK][i][TYPE]][SIZE]
			if absf(p.x-q.x)<(d.x+other_size.x)*.5+.22 and absf(p.z-q.z)<(d.z+other_size.z)*.5+.22: return false
	# The bypass is continuous from the clear turning apron to the road.
	# It needs to fit both people alongside the widest possible orientation.
	if need>ramp or need>2.*end_half(a).y or max_h>HEAD: return false
	if source_height(a)/10.41>.56 or end_height(a)/10.24>.56: return false
	return not legs(a).is_empty()

static func check(a) -> bool:
	if not a is Array or a.size()!=WIDTH or not G.row_ok(a.slice(0,PACK),HEADER) or not paid(int(a[JOB])): return false
	if a[SIGN0]==0 or not a[PACK] is Array or a[PACK].is_empty() or a[PACK].size()>STRIDE: return false
	if not G.rows_ok(a[PACK],STRIDE,ROW) or int(a[DONE])>quota(a): return false
	var pool: Array = POOLS[FAMILIES[int(a[JOB])]]
	for row in a[PACK]:
		if int(row[TYPE]) not in pool: return false
	return true

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=4 or not G.number(d.get("v"),1,2147483647) or not G.number(d.get("n"),1,9999999): return false
	if not G.number(d.get("wins"),0,int(d.n)) or not d.get("runs") is Array or d.runs.size()!=2: return false
	var prior := -1
	for row in d.runs:
		if not row is Array: return false
		if row.is_empty(): continue
		if not check(row) or int(row[JOB])==prior or row[SERIAL]>d.n: return false
		prior = int(row[JOB])
	if not d.runs[0].is_empty() and not d.runs[1].is_empty() and d.runs[0][SERIAL]==d.runs[1][SERIAL]: return false
	return true

static func retire(next: Dictionary,id: int) -> bool:
	if not next.get("life") is Dictionary or not next.life.has("routes"): return true
	var doc: Dictionary = next.life.routes
	var which := order(doc,id)
	if which<0: return true
	if not satisfied(doc.runs[which]): return false
	doc.runs[which] = []
	doc.v += 1
	doc.wins += 1
	next.life.rev += 1
	return true
