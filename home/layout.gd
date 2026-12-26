extends RefCounted
# Packed rows use integers so comparisons and prices are identical on both PCs.
enum { ID, KIND, X, Z, ANGLE, DYE, OUT, REV, WIDTH }
const Catalog = preload("res://furniture.gd")
const LAND := Rect2(-12,-10,24,20)
const NORTH := 1
const EAST := 2
const EXTENSIONS := ["","작업장 뒤편","차고 옆 부지"]
const COST := [0,1250,1800]
const CAPACITY := 288
const TINTS := ["기본","살구","바다","레몬","숲","라일락","크림"]
const PIGMENT := ["e4bb88","dc7257","4d91b2","e5a735","52926c","99669e","f4dbb8"]
const GROUPS := ["거실","살림","벽·바닥","작업장","마당","휴식","취미","다과","서재","화원","추억","캠핑"]
const SEATS := [0,2,14,16,38,41,42,43,60,106,110]
const SINGLE := [2,14,43,106]
const SCREENS := [20,21,22,23,48]
const LAMPS := {3:[1.35,"ffb666"],36:[2.12,"ffb666"],44:[.58,"ff903c"],46:[1.31,"ffdb85"],47:[1.21,"82f0ee"],57:[1.39,"9bc8ff"],
	71:[.435,"ffdb94"],99:[.422,"ffbf78"],100:[.48,"ff9c55"],101:[.381,"ffb961"],105:[.82,"ff8a39"],110:[1.99,"ffe79d"]}
const KINDS := [
	[0,1,2,3,4,6,8,17,18,24,32],
	[5,7,9,10,11,12,13,14,15,16,19],
	[20,21,22,23,25,26,27],
	[28,29,30,31,33,34],
	[35,36,37,38,39,40],
	[41,42,43,44,45,46,47,48,49,50],
	[51,52,53,54,55,56,57,58,59,60],
	[61,62,63,64,65,66,67,68,69,70],
	[71,72,73,74,75,76,77,78,79,80],
	[81,82,83,84,85,86,87,88,89,90],
	[91,92,93,94,95,96,97,98,99,100],
	[101,102,103,104,105,106,107,108,109,110]]
const PRICE := [185,150,95,65,75,145,160,80,65,85,160,240,190,210,45,235,225,65,35,55]
const EXTRAS := [
	["널판 벽",35,Vector3(2.0,2.38,0.19)],
	["창문 벽",50,Vector3(2.0,2.38,0.19)],
	["문틀",40,Vector3(2.0,2.38,0.22)],
	["반 칸 벽",20,Vector3(1.0,2.38,0.19)],
	["체크 러그",50,Vector3(2.65,0.028,1.85)],
	["참나무 마루",30,Vector3(2.0,0.04,2.0)],
	["벽돌 길",25,Vector3(2.0,0.04,2.0)],
	["차고 타일",40,Vector3(2.0,0.04,2.0)],
	["목공 작업대",310,Vector3(2.48,1.91,0.9)],
	["타이어 선반",215,Vector3(1.89,1.88,0.82)],
	["공기 압축기",150,Vector3(1.4,1.13,0.79)],
	["양문 공구함",175,Vector3(1.52,1.25,0.77)],
	["추억 액자",95,Vector3(1.9,2.03,0.47)],
	["정비 리프트",490,Vector3(4.38,3.15,0.94)],
	["세차 호스",125,Vector3(1.13,1.6,0.85)],
	["낮은 울타리",30,Vector3(2,0.95,0.17)],
	["마을 가로등",105,Vector3(0.55,2.58,0.55)],
	["꽃 상자",45,Vector3(1.4,0.73,0.56)],
	["벤치",95,Vector3(2.12,1.08,0.86)],
	["둥근 나무",75,Vector3(0.82,3.52,0.82)],
	["우편함",55,Vector3(0.62,1.47,0.69)],
	# Append-only. The IDs are shared with old plots, the shop and the ledger.
	["구름 2인 소파",245,Vector3(2.65,1.23,1.16)],
	["별밤 캐노피 침대",390,Vector3(2.68,2.42,2.14)],
	["복숭아 빈백",85,Vector3(1.28,1.03,1.31)],
	["돌벽난로",260,Vector3(2.02,2.13,.63)],
	["들꽃 러그",65,Vector3(2.48,.037,2.48)],
	["달토끼 무드등",115,Vector3(.78,1.56,.68)],
	["열대어 수족관",285,Vector3(1.91,1.63,.7)],
	["라탄 파티션",130,Vector3(2.16,1.95,.48)],
	["나란히 세면대",195,Vector3(2.29,2.06,.75)],
	["발 달린 욕조",230,Vector3(2.19,1.13,1.11)],
	["모닝 커피 바",225,Vector3(1.86,1.59,.83)],
	["빵 진열장",180,Vector3(1.75,1.78,.71)],
	["레코드 플레이어",155,Vector3(1.5,1.09,.76)],
	["업라이트 피아노",325,Vector3(1.92,1.52,.83)],
	["통기타 거치대",105,Vector3(.9,1.67,.68)],
	["노을 그림 이젤",95,Vector3(1.19,1.83,.76)],
	["미니 오락기",235,Vector3(1.03,1.97,1.05)],
	["고양이 놀이터",145,Vector3(1.42,1.96,.89)],
	["재봉 작업대",165,Vector3(1.71,1.47,.85)],
	["둘이 타는 그네",280,Vector3(2.77,2.49,1.52)],
	# 다과 61–70
	["고래 찻주전자",65,Vector3(0.69,0.475,0.474),"5199b8"],
	["딸기 생크림 케이크",75,Vector3(0.618,0.58,0.618),"ed7981"],
	["브런치 토스터",70,Vector3(0.59,0.45,0.39),"79b4ac"],
	["크루아상 바구니",55,Vector3(0.69,0.411,0.478),"be6948"],
	["레몬 소다 세트",65,Vector3(0.727,0.529,0.469),"f6bc42"],
	["무쇠 양수 냄비",65,Vector3(0.745,0.395,0.55),"c64f40"],
	["고양이 쿠키 통",45,Vector3(0.407,0.569,0.411),"da9f67"],
	["제철 과일 그릇",45,Vector3(0.64,0.425,0.645),"72a6a3"],
	["버터 팬케이크",55,Vector3(0.606,0.342,0.606),"74b7cb"],
	["나란히 머그 걸이",65,Vector3(0.647,0.657,0.436),"ce7858"],
	# 서재 71–80
	["초록 독서등",95,Vector3(0.592,0.648,0.367),"348b73"],
	["태엽 탁상시계",80,Vector3(0.463,0.537,0.258),"d15c4c"],
	["즉석 카메라",85,Vector3(0.534,0.439,0.36),"edb56a"],
	["깃펜과 손편지",35,Vector3(0.653,0.536,0.41),"539ca9"],
	["작은 지구본",95,Vector3(0.534,0.717,0.496),"4396bf"],
	["안테나 라디오",80,Vector3(0.69,0.542,0.307),"e0a057"],
	["다이얼 전화기",90,Vector3(0.567,0.379,0.456),"a95347"],
	["읽다 만 소설",35,Vector3(0.646,0.181,0.429),"617e99"],
	["오늘의 달력",45,Vector3(0.545,0.484,0.271),"d25f58"],
	["고래 책꽂이",65,Vector3(0.77,0.501,0.355),"509fac"],
	# 화원 81–90
	["해바라기 화분",45,Vector3(0.47,0.808,0.431),"539e8c"],
	["선인장 삼형제",50,Vector3(0.686,0.486,0.327),"e88c6d"],
	["봄 튤립 꽃병",55,Vector3(0.432,0.665,0.415),"8e91c9"],
	["새싹 물뿌리개",50,Vector3(0.718,0.441,0.307),"439ea2"],
	["유리 온실",120,Vector3(0.714,0.691,0.46),"579e83"],
	["몬스테라",95,Vector3(1.14,1.45,1.21),"ba7458"],
	["귤나무 화분",115,Vector3(1.021,1.596,0.989),"d99b61"],
	["소나무 분재",110,Vector3(0.819,0.729,0.525),"438177"],
	["계단식 화분대",145,Vector3(1.32,1.356,0.813),"589679"],
	["들꽃 손수레",155,Vector3(1.648,0.98,0.883),"dc7456"],
	# 추억 91–100
	["리본 곰인형",65,Vector3(0.55,0.66,0.465),"67a8a8"],
	["잠든 고양이 쿠션",85,Vector3(0.974,0.446,0.752),"e2a796"],
	["은하수 로켓",75,Vector3(0.444,0.793,0.431),"df6549"],
	["눈 내리는 스노볼",125,Vector3(0.562,0.759,0.562),"397d95"],
	["회전목마 오르골",175,Vector3(0.662,0.849,0.662),"e98e8d"],
	["바다 돛단배",80,Vector3(0.716,0.682,0.29),"408eae"],
	["안테나 브라운관",130,Vector3(0.807,0.814,0.51),"d89063"],
	["칙칙폭폭 기차",75,Vector3(0.908,0.398,0.281),"d04843"],
	["버섯 무드등",65,Vector3(0.48,0.57,0.48),"dc6249"],
	["약속의 양초",50,Vector3(0.626,0.618,0.457),"e6a2a1"],
	# 캠핑 101–110
	["별빛 랜턴",75,Vector3(0.39,0.756,0.387),"387d77"],
	["산책용 보온병",40,Vector3(0.44,0.514,0.276),"649dca"],
	["강아지 방석",100,Vector3(1.253,0.66,0.934),"86a39c"],
	["여행 아이스박스",95,Vector3(1.054,0.667,0.677),"68b6bc"],
	["장작 화로",145,Vector3(1.376,1.564,1.376),"b95b39"],
	["반달 캠핑 의자",110,Vector3(1.18,1.344,1.104),"e29b56"],
	["접이식 캠핑 테이블",125,Vector3(1.859,0.676,1.122),"528776"],
	["체크 피크닉 매트",60,Vector3(2.54,0.04,1.882),"d47462"],
	["별자리 망원경",215,Vector3(1.508,2.083,1.26),"438195"],
	["둘이 앉는 꽃그늘",365,Vector3(2.872,2.584,1.548),"6daba4"]
]
var history := [[],[]]

static func land(wings: int) -> Rect2:
	var extra := LAND
	if wings & NORTH:
		extra = extra.grow_side(SIDE_TOP,6.0)
	if wings & EAST:
		extra = extra.grow_side(SIDE_RIGHT,8.0)
	return extra

static func capacity(wings: int) -> int:
	return 168+(56 if wings & NORTH else 0)+(64 if wings & EAST else 0)

static func limits(wings: int, rev: int) -> Array:
	var area := land(wings)
	return [capacity(wings),kind_count()-1,int(area.end.x*100),int(-area.position.y*100),23,TINTS.size()-1,1,rev]

static func kind_count() -> int:
	return 20+EXTRAS.size()

static func title(k: int) -> String:
	return Catalog.DATA[k][0] if k<20 else EXTRAS[k-20][0]

static func price(k: int) -> int:
	return PRICE[k] if k<20 else EXTRAS[k-20][1]

static func extent(k: int) -> Vector3:
	return Catalog.DATA[k][2] if k<20 else EXTRAS[k-20][2]

static func layer(k: int) -> int:
	return 0 if k in [25,26,27] else (1 if k in [24,45,108] else 2)

static func point(row: Array) -> Vector2:
	return Vector2(row[X],row[Z])*0.01

static func spin(row: Array) -> float:
	return row[ANGLE]*PI/12.0

static func initial() -> Dictionary:
	var rows := []
	for j in 8:
		rows.append([rows.size()+1,21 if j%3==1 else 20,-1050+200*j,-850,0,0,1,0])
	for x in [-1150,-350,450]:
		for j in 3:
			rows.append([rows.size()+1,21 if j==1 else 20,x,-741+200*j,6,0,1,0])
	for j in 4:
		rows.append([rows.size()+1,22 if j==2 else (21 if j==0 else 20),-1050+200*j,-230,0,0,1,0])
	for row in [[0,-917,-635,0],[4,-917,-473,0],[3,-1070,-626,0],[18,-431,-316,0],
			[28,-75,-770,0],[19,300,-756,21],[2,-55,-499,4],[35,-982,388,0],
			[37,-991,438,0],[40,231,675,3],[38,-509,331,0],[32,-473,-773,0]]:
		rows.append([rows.size()+1,row[0],row[1],row[2],row[3],0,1,0])
	return {"v":1,"rev":0,"rows":rows,"night":false,"wings":0}

static func clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.has_all(["v","rev","rows","night"]) or raw.v!=1 or not raw.night is bool:
		return {}
	# Older plots start without extensions, retaining their furniture and revisions.
	if not number(raw.get("wings",0),0,NORTH|EAST) or not number(raw.rev,0,2000000000):
		return {}
	var wings := int(raw.get("wings",0))
	if not raw.rows is Array or raw.rows.size()>capacity(wings):
		return {}
	var max_fields := limits(wings,int(raw.rev))
	var rows := []
	for entry in raw.rows:
		var row := checked_row(entry,max_fields,wings)
		if row.is_empty() or row[ID]!=rows.size()+1: return {}
		rows.append(row)
	return {"v":1,"rev":int(raw.rev),"rows":rows,"night":raw.night,"wings":wings}

# Use the saved plot's validation for both full snapshots and changed rows.
static func checked_row(entry: Variant,max_fields: Array,wings: int) -> Array:
	if not entry is Array or entry.size()!=WIDTH: return []
	var row := []
	for i in WIDTH:
		if not number(entry[i],-max_fields[i] if i in [X,Z] else 0,max_fields[i]):
			return []
		row.append(int(entry[i]))
	if row[ID]<1 or (row[OUT] and not inside(wings,footprint(row))): return []
	return row

# An edit always touches one plot revision. Moving a table may move several
# objects. Validate the entire revision before replacing any visible rows.
static func patched(plot: Dictionary,d: Dictionary) -> Dictionary:
	var rev: int = plot.rev+1
	if not d.has_all(["rev","wings","night","total","rows"]) or not number(d.rev,rev,rev) or not number(d.wings,0,NORTH|EAST) or not d.night is bool:
		return {}
	var wings := int(d.wings)
	var n: int = plot.rows.size()
	if (wings & plot.wings)!=plot.wings or not number(d.total,n,mini(n+1,capacity(wings))) or not d.rows is Array or d.rows.size()>d.total:
		return {}
	var rows: Array = plot.rows.duplicate()
	var max_fields := limits(wings,rev)
	for entry in d.rows:
		var row := checked_row(entry,max_fields,wings)
		if row.is_empty() or row[REV]!=rev: return {}
		var uid: int = row[ID]
		if uid==n+1 and rows.size()==n:
			rows.append(row)
		elif uid>n or rows[uid-1][REV]==rev or rows[uid-1][KIND]!=row[KIND]:
			return {}
		else:
			rows[uid-1] = row
	if rows.size()!=d.total or (d.rows.is_empty() and wings==plot.wings and d.night==plot.night): return {}
	return {"v":1,"rev":rev,"wings":wings,"night":d.night,"rows":rows}

static func number(n: Variant,lo: int,hi: int) -> bool:
	return (n is int or n is float) and n>=lo and n<=hi and n==int(n)

static func stock(plot: Dictionary,k: int) -> int:
	var count := 0
	for r in plot.rows:
		if r[KIND]==k and not r[OUT]:
			count += 1
	return count

# Separating-axis tests for the rotated footprints. Thin trim may touch at corners.
static func rectangle(center: Vector2, size: Vector3, angle: float) -> Array:
	return [center,Vector2.RIGHT.rotated(-angle)*size.x/2,Vector2.DOWN.rotated(-angle)*size.z/2]

static func footprint(row: Array) -> Array:
	return rectangle(point(row),extent(row[KIND]),spin(row))

static func overlap(a: Array,b: Array,epsilon := 0.008) -> bool:
	var offset: Vector2 = a[0]-b[0]
	for axis in [a[1],a[2],b[1],b[2]]:
		var unit: Vector2 = axis.normalized()
		var reach := absf(a[1].dot(unit))+absf(a[2].dot(unit))+absf(b[1].dot(unit))+absf(b[2].dot(unit))
		if absf(offset.dot(unit))+epsilon>=reach:
			return false
	return true

static func inside(wings: int, shape: Array) -> bool:
	var border := land(wings).grow(0.004)
	for i in [1,-1]:
		for j in [1,-1]:
			if not border.has_point(shape[0]+i*shape[1]+j*shape[2]):
				return false
	return true

# Tabletop support is derived from the same integer rows on both peers and
# after reload. There is no additional inventory, charge or parent id to lose.
const TOPS := [1,4,5,7,10,17,104,107]

static func small(k: int) -> bool:
	return (k>=61 and k<=85) or k in [88,91] or (k>=93 and k<=102)

static func on_surface(t: Array,world: Vector2,margin := 0.0) -> bool:
	var p := (world-point(t)).rotated(spin(t)).abs()
	if t[KIND]==4:
		return p.length()<=.53-margin
	var size := extent(t[KIND])
	return p.x<=size.x*.5-margin and p.y<=size.z*.5-margin

static func supported(r: Array,t: Array) -> bool:
	if not t[OUT] or t[KIND] not in TOPS or not r[OUT] or not small(r[KIND]):
		return false
	var shape := footprint(r)
	for x in [-1,1]:
		for z in [-1,1]:
			if not on_surface(t,shape[0]+x*shape[1]+z*shape[2],.012):
				return false
	return true

static func support(plot: Dictionary,r: Array) -> Array:
	if small(r[KIND]) and plot.has("rows"):
		for t in plot.rows:
			if supported(r,t):
				return t
	return []

static func table_height(t: Array,r: Array=[]) -> float:
	var h := extent(t[KIND]).y
	if t[KIND]==104:
		h = .659
	if t[KIND]==10 and not r.is_empty():
		var cloth := rectangle(point(t),Vector3(.45,.034,1.21),spin(t))
		if overlap(footprint(r),cloth,0.0):
			h += .027
	return h

# Moving a table is one revision and one ledger operation, including its contents.
static func contents(plot: Dictionary,t: Array) -> Dictionary:
	var items := {}
	if t[KIND] in TOPS and t[ID]>0 and t[ID]<=plot.rows.size():
		var old: Array = plot.rows[t[ID]-1]
		for r in plot.rows:
			if supported(r,old):
				items[r[ID]] = r
	return items

static func move_contents(plot: Dictionary,t: Array) -> Dictionary:
	var items := contents(plot,t)
	if items.is_empty():
		return items
	var old: Array = plot.rows[t[ID]-1]
	for uid in items:
		var r: Array = items[uid].duplicate()
		var p := point(t)+(point(r)-point(old)).rotated(spin(old)-spin(t))
		r[X] = roundi(p.x*100)
		r[Z] = roundi(p.y*100)
		r[ANGLE] = posmod(r[ANGLE]+t[ANGLE]-old[ANGLE],24)
		items[uid] = r
	return items

static func valid_position(plot: Dictionary,row: Array,obstacles: Array) -> String:
	var k: int = row[KIND]
	var shape := footprint(row)
	if not inside(plot.wings,shape):
		return "집터 밖이에요"
	var items := move_contents(plot,row)
	var packed := []
	for r in items.values():
		if not supported(r,row):
			return "소품을 상판 안쪽으로 조금 옮겨 주세요"
		var item_shape := footprint(r)
		for other in packed:
			if overlap(item_shape,other,.011):
				return "상판 위 소품 사이를 조금 띄워 주세요"
		packed.append(item_shape)
	for r in plot.rows:
		if r[ID]==row[ID] or items.has(r[ID]) or not r[OUT] or layer(r[KIND])!=layer(k):
			continue
		var trim: bool = (k in SCREENS or k==35) and (r[KIND] in SCREENS or r[KIND]==35)
		if overlap(shape,footprint(r),0.107 if trim else 0.011):
			if small(k) and r[KIND] in TOPS:
				if supported(row,r):
					continue
				return "소품 전체가 상판 안에 들어가야 해요"
			return title(r[KIND])+"와 겹쳐요"
	if layer(k)==2:
		var entry := rectangle(Vector2(0,3.2),Vector3(3.68,1,1.7),0.0)
		if overlap(shape,entry):
			return "현관 앞 시작 지점을 비워 주세요"
		for other in obstacles:
			if overlap(shape,other):
				return "사람이나 트럭이 서 있어요"
	return ""

# A player sends intent only. Prices, revisions and reusable stock belong to the host.
func transact(book, p: int, cmd: String, obstacles: Array, occupied: Array) -> String:
	if not book.writable or not book.data.has("plot"):
		return "온라인 저장 연결을 확인해 주세요"
	var plot: Dictionary = book.data.plot
	var next: Dictionary = book.data.duplicate(true)
	if cmd.begins_with("expand,"):
		var parts := cmd.split(",")
		if parts.size()!=3 or parts[1] not in ["1","2"] or not parts[2].is_valid_int():
			return "잘못된 요청"
		var wing := int(parts[1])
		if plot.wings & wing:
			return "이미 넓힌 곳이에요"
		if int(parts[2])!=plot.rev:
			return "설계가 바뀌었어요. 다시 확인해 주세요"
		var amount: int = COST[wing]
		if next.cash<amount:
			return "공동 잔액이 부족해요"
		next.plot.wings |= wing
		next.plot.rev += 1
		next.cash -= amount
		next.rows.push_front([Time.get_datetime_string_from_system(false,true),p,EXTENSIONS[wing]+" 확장",-amount,next.cash])
		if not book.save(next,{"kind":"wing","id":wing,"by":p}):
			return "저장 실패"
		return "%s 확장   −%d 코인"%[EXTENSIONS[wing],amount]
	if cmd=="night":
		next.plot.night = not plot.night
		next.plot.rev += 1
		return "조명 전환" if book.save(next) else "저장 실패"
	var row := []
	var old := []
	var price_now := 0
	var undoing := cmd=="undo"
	var undo_list: Array = history[p]
	var status := "배치 완료"
	if undoing:
		while not undo_list.is_empty():
			var entry: Array = undo_list.back()
			if plot.rows[entry[0]-1][REV]==entry[1]:
				row = entry[2].duplicate()
				break
			undo_list.pop_back()
		if row.is_empty():
			return "되돌릴 배치가 없어요"
		status = "이동 취소" if row[OUT] else "보관함으로 이동"
	else:
		var bits := cmd.split(",")
		if bits.size()!=9 or bits[0]!="set":
			return "잘못된 요청"
		var limit := limits(plot.wings,plot.rev)
		for i in WIDTH:
			if not bits[i+1].is_valid_int():
				return "잘못된 요청"
			var v := int(bits[i+1])
			if not number(v,-limit[i] if i in [X,Z] else 0,limit[i]):
				return "잘못된 요청"
			row.append(v)
		if row[ID]==0:
			if row[REV]!=plot.rev:
				return "가구 목록이 바뀌었어요. 다시 놓아 주세요"
			if not row[OUT]:
				return "먼저 가구를 골라 주세요"
			for stored in plot.rows:
				if not stored[OUT] and stored[KIND]==row[KIND]:
					row[ID] = stored[ID]
					old = stored.duplicate()
					break
			if row[ID]==0:
				if plot.rows.size()>=capacity(plot.wings):
					return "보관함의 물건을 사용해 주세요"
				price_now = price(row[KIND])
				if book.data.cash<price_now:
					return "공동 잔액이 부족해요"
				row[ID] = plot.rows.size()+1
				old = row.duplicate()
				old[OUT] = 0
		else:
			if row[ID]>plot.rows.size():
				return "가구를 다시 골라 주세요"
			old = plot.rows[row[ID]-1].duplicate()
			if row[REV]!=old[REV] or row[KIND]!=old[KIND] or not old[OUT]:
				return "상대가 먼저 옮겼어요"
			if not row[OUT]:
				status = "보관함으로 이동"
	if row[ID] in occupied:
		return "사용 중인 가구예요"
	if row[OUT]:
		var error := valid_position(plot,row,obstacles)
		if error!="":
			return error
	elif not contents(plot,row).is_empty():
		return "상판 위 소품을 먼저 옮겨 주세요"
	var previous_rev: int = row[REV]
	next.plot.rev += 1
	row[REV] = next.plot.rev
	for child in move_contents(plot,row).values():
		child[REV] = next.plot.rev
		next.plot.rows[child[ID]-1] = child
	if row[ID]>plot.rows.size():
		next.plot.rows.append(row)
	else:
		next.plot.rows[row[ID]-1] = row
	if price_now>0:
		next.cash -= price_now
		next.rows.push_front([Time.get_datetime_string_from_system(false,true),p,title(row[KIND]),-price_now,next.cash])
		status = "%s 구매   −%d 코인"%[title(row[KIND]),price_now]
	if not book.save(next,{"kind":"piece","id":row[KIND],"by":p} if price_now else {}):
		return "저장 실패"
	if undoing:
		undo_list.pop_back()
		# Consecutive edits on one object may be reverted in sequence.
		for i in range(undo_list.size()-1,-1,-1):
			var candidate: Array = undo_list[i]
			if candidate[0]==row[ID]:
				if candidate[1]==previous_rev:
					candidate[1] = row[REV]
				break
	else:
		undo_list.append([row[ID],row[REV],old])
		if undo_list.size()>30:
			undo_list.pop_front()
	return status
