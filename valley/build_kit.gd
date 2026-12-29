extends RefCounted
## Shape catalogue. Dimensions in centimetres. IDs and the order of sections
## are persistent. Paint is independent of the model and is not a new item.
enum { ID, MODEL, FLOOR, X, Z, TURN, W, D, H, TONE, WIDTH }
const LEVELS := [-4.25,0.,3.4,6.8]
const FLOORS := ["지하 차고","1층","2층","옥상"]
const COLORS := ["","f3e6cd","e99e55","af5347","597d61","2a827d","41668e","8a7495","ceb7a0","694836","364150"]
const PAINTS := ["원색","크림","살구","벽돌","쑥","옥색","바다","포도","아몬드","밤색","먹색"]
const CHAPTERS := ["벽과 기둥","문과 창호","바닥 마감","복층과 옥상","자동차 공방","물과 정원","의자와 소파","침실과 책상","열리는 수납","음식과 부엌","공구와 공장","공예와 음악","불빛과 난방","쉬는 날","화단과 풍경","우리 가게"]
const KIT := [
	# exterior, partitions and supports
	["미장 내벽",300,18,340,"dfc8a3"],["미닫이 살벽",240,13,285,"9b6947"],["점토 벽돌벽",320,22,340,"ac5946"],["선실 판자벽",290,18,285,"be8750"],["통유리 격벽",340,13,322,"74a8ae"],
	["낮은 돌담",240,38,93,"968f82"],["등나무 칸막이",212,16,171,"a77c4a"],["우물 격자",155,11,215,"845537"],["강철 H기둥",36,36,340,"52626b"],["처마 받침목",32,32,340,"795234"],
	# prefabricated wall openings include their jamb, lintel and hinges
	["오크 여닫이문",212,22,319,"9b6439"],["양쪽 유리문",314,22,325,"34827e"],["공방 셔터",441,24,340,"567580"],["행거 미닫이문",293,21,310,"b06348"],["정원 쪽문",184,17,151,"518569"],
	["사분할 들창",235,22,305,"a57752"],["카페 배식창",274,28,283,"b56f45"],["아치 바깥창",215,24,321,"e1cfb1"],["알루미늄 띠창",331,18,290,"68828b"],["루버 환기창",182,17,307,"617760"],
	# floor treatments
	["참나무 장선",300,300,17,"c28a55"],["소형 벽돌 포장",280,240,18,"b07656"],["세라믹 바둑판",260,260,17,"628b8b"],["시멘트 평판",420,380,19,"a39989"],["규격 데크",317,281,20,"996341"],
	["가죽 놀이매트",200,200,12,"ddad74"],["황동 테라조",325,299,18,"e1cfae"],["톱니 철판",200,220,17,"687780"],["옥상 고무 시트",380,360,15,"605a5a"],["서재 다다미",216,320,13,"b8aa68"],
	# circulation
	["양쪽 난간 계단",181,515,340,"ad794f"],["산업용 계단",168,491,340,"5b6f72"],["동편 발코니",396,210,23,"b07c49"],["쇠 기둥 난간",247,14,109,"455962"],["유리 난간",280,12,104,"678895"],
	["붉은 박공지붕",448,395,122,"a55140"],["공장 채광 지붕",403,326,85,"608187"],["옥상 파고라",371,298,266,"a57349"],["일자 차양",343,143,278,"479286"],["완만한 진입 경사",257,381,115,"a29381"],
	# functional lifts and garage markings
	["차량 승강기",480,734,416,"edac45"],["정비용 2주 리프트",408,612,355,"327796"],["주행 천장 크레인",660,737,446,"dd8a32"],["자유 주차 칸",364,617,2,"e7c573"],["사선 주차 칸",365,600,2,"ece0ae"],
	["고무 바퀴 턱",208,27,16,"414545"],["안전 차단기",358,41,118,"d96244"],["전기 충전 스탠드",67,53,174,"468277"],["손세차 배수로",330,109,5,"687074"],["진입 화살표",142,224,2,"f2cc54"],
	# swimming and bathing
	["레인 수영장",661,444,118,"498eab"],["히노키 노천탕",325,280,79,"b7824f"],["월풀 욕조",249,214,87,"eadabe"],["얕은 발 담금장",228,160,45,"64a9a3"],["정원 폭포",184,123,205,"8d8c7d"],
	["새 부리 수도꼭지",56,66,123,"50837c"],["야외 샤워 부스",113,126,239,"927252"],["둥근 분수",194,194,158,"a6a8a1"],["수영장 파라솔",259,259,263,"e78d45"],["수건 걸이",96,51,118,"9c734c"],
	# seats
	["비행기 라운지",97,101,111,"ba7548"],["체크 러브시트",187,93,113,"63885e"],["극장 접의자",67,69,99,"a84640"],["자전거 스툴",53,53,74,"a14b34"],["다리 긴 벤치",220,65,81,"9c6a46"],
	["북유럽 식탁 의자",58,62,98,"be8753"],["등받이 긴 안락의자",92,99,135,"607d92"],["곡선 침상 의자",91,175,87,"749a89"],["네 칸 모듈 소파",284,101,102,"d4a575"],["강당 대기 의자",189,68,91,"46787a"],
	# bed and worktops
	["보트 모양 아기침대",159,82,117,"d4a879"],["독서용 낮잠 침대",204,93,96,"718890"],["캐노피 황동 침대",222,192,231,"a36f46"],["두 칸 벙커 침대",214,111,205,"856445"],["온돌 요와 이불",163,209,36,"b18386"],
	["두 사람 책상",289,82,89,"b27d4b"],["꽃잎 화장대",136,68,170,"c58e74"],["도면 경사 책상",163,111,126,"8d775e"],["원반 바 테이블",96,96,114,"b89966"],["재봉 작업대",157,81,109,"81745c"],
	# animated storage
	["황동 손잡이 서랍",96,67,95,"a0673d"],["여섯 칸 문서함",151,66,111,"487687"],["양문 옷장",162,73,218,"977049"],["신발 수납 벤치",156,61,68,"b5825c"],["거울 세면장",81,48,169,"698e98"],
	["부품 철제 서랍장",133,72,127,"b64535"],["찻잔 유리 장식장",129,59,193,"5d7f7a"],["여행용 궤짝",117,74,68,"8c543a"],["세탁실 키 큰 장",89,81,212,"d9c7aa"],["와인 선반 서랍",108,56,132,"6c4838"],
	# kitchen
	["빈티지 원도어 냉장고",91,81,198,"62aa9e"],["양문 얼음 냉장고",126,88,215,"c1c4bd"],["상자식 냉동고",139,79,102,"6c8897"],["우유 진열 냉장고",152,84,191,"ce9743"],["아궁이 오븐",98,87,119,"ac4e37"],
	["두 칸 싱크대",172,74,128,"c3a771"],["철판 조리대",155,88,123,"63787d"],["반죽과 밀대 식탁",169,114,107,"a77045"],["찬합 트롤리",82,57,105,"67968d"],["회전 초밥대",242,98,139,"ad6742"],
	# workshop
	["바이스 작업대",197,93,137,"a5794b"],["탁상 드릴",74,81,171,"548082"],["수평 선반 기계",186,85,132,"537f6c"],["파이프 절단기",109,79,109,"bd793e"],["대형 공기 압축기",152,88,139,"af4736"],
	["두 바퀴 용접 카트",105,69,132,"446990"],["폐타이어 랙",180,109,207,"97744a"],["롤러 운반대",228,124,84,"69888a"],["볼트 분류 박스",135,56,146,"528074"],["공구 벽걸이 대",181,44,196,"886643"],
	# craft and music
	["라디오 방송대",144,69,130,"985d3e"],["서 있는 첼로",68,62,172,"ab683f"],["교실 드럼 세트",184,114,136,"bd5548"],["사각 아코디언",94,49,73,"745158"],["관악기 걸이",121,55,173,"b7864a"],
	["공예 물레",116,88,108,"a47149"],["직조 베틀",158,91,199,"ad7943"],["카메라 삼각대",94,87,186,"536270"],["인쇄 활자 케이스",168,94,146,"826047"],["도자기 건조대",122,65,178,"ac885e"],
	# lighting and heat
	["발광 구름",138,61,221,"92c6be"],["청동 작업등",62,59,162,"9a703f"],["전철역 시계등",66,61,218,"446875"],["야간 도로 표지등",61,61,101,"db933b"],["격자 한지 등",52,52,116,"9b6039"],
	["슬림 리본 램프",44,44,193,"958ab6"],["탐조 스탠드",93,61,187,"507174"],["돌 난로",127,84,222,"825849"],["등유 히터",91,82,104,"bf8050"],["차고 투광 조명",144,68,211,"d48d37"],
	# hobbies and companions
	["잠수함 놀이집",163,119,142,"dda13b"],["모닥불 인형극",158,64,177,"a65148"],["캡슐 뽑기통",86,88,137,"cc6047"],["동물 목욕 통",127,94,85,"70a8b5"],["고양이 발판 벽",160,72,221,"a3724f"],
	["무지개 미끄럼틀",141,239,164,"ca7754"],["두 친구 흔들말",74,146,111,"b28156"],["북극곰 쿠션",123,103,108,"d3c7ae"],["작은 우주 로켓",93,93,201,"d4e0da"],["바퀴 달린 장난감 상자",128,79,91,"638985"],
	# garden
	["아치형 포도 덩굴",267,95,262,"63804e"],["옹기 항아리대",172,85,114,"774e3d"],["허브 계단 화분",137,76,139,"609956"],["비밀 우체통",69,69,146,"bf5247"],["새 먹이 오두막",97,76,192,"a66b45"],
	["버드나무 쉼터",260,242,289,"688b4d"],["조약돌 바구니",126,82,86,"826c55"],["달팽이 정원석",98,62,81,"aaa28b"],["물레방아 장식",184,125,175,"8f583e"],["정원 수레 화단",159,87,122,"bd7041"],
	# town & gathering
	["나무 매표소",194,149,255,"857453"],["팥빙수 포장차",201,130,212,"518681"],["마을 소식 게시대",221,63,219,"946240"],["두 사람 포토존",237,75,232,"bc7466"],["시장 가판대",213,124,232,"ad6547"],
	["원목 답례품 단",145,83,117,"a17a4d"],["야외 주스대",140,95,164,"59998c"],["빵집 메뉴판",94,86,147,"945442"],["마을 방송 스피커",76,73,181,"445361"],["촛불 케이크 단상",126,126,143,"bb7d70"],
]

const L = preload("res://home/layout.gd")
const Gate = preload("res://village/chapter.gd")
const NEW := {"v":0,"next":1,"rows":[],"plans":[[],[],[]]}
const SLOTS := ["작업실","산장","우리 집"]
const MAX := 240
const DECK := 40
const LIFT := 41
const CRANE := 42
const FRACTION := PI/36.
const SKY := [35,36,37,38]
const STEPS := [30,31]
const MARKS := [43,44,48,49]
const WELLS := [50,51,52,53]
const MACHINES := [DECK,LIFT,CRANE]
const JOINTS := [10,11,12,13,14,15,16,17,18,19,46,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,139]
const TILE := 20
const ENTRY := Rect2(-1.94,2.191,3.88,1.926)
const RIG := Rect2(6.566,-7.759,2.868,5.448)
const ATTIC := 2

static func floor_y(k: int) -> float:
	return LEVELS[k+1]

static func in_basement(v: Vector3) -> bool:
	return v.x> -13.94 and v.y< -1.82

static func row(k: int,pos: Vector2,level:=0,turn:=0,id:=0) -> Array:
	var v: Array = KIT[k]
	return [id,k,level,roundi(pos.x*100.),roundi(pos.y*100.),posmod(turn,72),v[1],v[2],v[3],0]

static func from_blob(row0: Array) -> Array:
	return Gate.to_ints(row0)

static func model(row0: Array) -> String:
	return KIT[row0[MODEL]][0]

static func paint(r: Array) -> String:
	return COLORS[r[TONE]] if r[TONE] else KIT[r[MODEL]][4]

static func at(r: Array) -> Vector2:
	return Vector2(r[X],r[Z])*.01

static func yaw(r: Array) -> float:
	return int(r[TURN])*FRACTION

static func origin(r: Array) -> Vector3:
	return Vector3(r[X]*.01,floor_y(r[FLOOR]),r[Z]*.01)

static func axis(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

static func transform(r: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw(r)),origin(r))

static func span(r: Array) -> Vector3:
	return Vector3(r[W],r[H],r[D])*.01

static func rectangle(r: Array) -> Array:
	return L.rectangle(at(r),span(r),yaw(r))

static func cover(r: Array) -> Rect2:
	var ob := rectangle(r)
	var margin: Vector2 = ob[1].abs()+ob[2].abs()
	return Rect2(ob[0]-margin,2.*margin)

static func contact(r: Array,pos: Vector2,extra:=.0) -> bool:
	var d := (pos-at(r)).rotated(yaw(r)).abs()
	return d.x<r[W]*.005+extra and d.y<r[D]*.005+extra

static func wall(k: int) -> bool:
	return k<20 or k==33 or k==34

static func deck(k: int) -> bool:
	return (k>=20 and k<30) or k==32

static func is_seat(k: int) -> bool:
	return k>=60 and k<70

static func variable(k: int,field: int) -> Vector2i:
	# Contains the actual placeable limits, not just button settings.
	var x := int(KIT[k][1 if field==W else 2 if field==D else 3])
	if field==W:
		if wall(k) and k not in [8,9]: return Vector2i((310 if k==12 else 145 if k>=10 and k<20 else 50),960)
		if deck(k) or k in [35,36,37,38,39,43,44,48]: return Vector2i(60,1200)
		if k in WELLS: return Vector2i(169,1070)
		if k in STEPS: return Vector2i(126,390)
		if k==42: return Vector2i(484,964)
	if field==D:
		if deck(k) or k in [35,36,37,39,43,44]: return Vector2i(65,1030)
		if k in WELLS: return Vector2i(150,850)
		if k in STEPS: return Vector2i(462,795)
		if k==42: return Vector2i(631,831)
	if field==H and wall(k):
		return Vector2i(294 if k==12 else (216 if k in [10,11,13,15,16,17,18,19] else 65),440 if k<20 else 189)
	return Vector2i(x,x)

static func locks(k: int,level: int) -> bool:
	return k==DECK or k in STEPS and level<0

static func shaft(r: Array) -> bool:
	return locks(int(r[MODEL]),int(r[FLOOR]))

static func placeable(r: Array,building:=false) -> bool:
	if r.size()!=WIDTH or not Gate.number(r[MODEL],0,KIT.size()-1) or not Gate.number(r[FLOOR],-1,2): return false
	var k := int(r[MODEL])
	var level := int(r[FLOOR])
	if not Gate.number(r[ID],0 if building else 1,9999999) or not Gate.number(r[X],-1200,2000) or not Gate.number(r[Z],-1600,1000): return false
	if not Gate.number(r[TURN],0,71) or not Gate.number(r[TONE],0,COLORS.size()-1): return false
	if level!=0 and k==DECK or level==2 and k in STEPS: return false
	if locks(k,level) and int(r[TURN])%18: return false
	for i in [W,D,H]:
		var range0 := variable(k,i)
		if not Gate.number(r[i],range0.x,range0.y): return false
	return true

static func clean(set0: Variant,limit: int) -> bool:
	if not set0 is Array or set0.size()>MAX: return false
	var seen := {}
	var machines := {}
	for r in set0:
		if not r is Array or not placeable(r) or int(r[ID])>=limit: return false
		var id := int(r[ID])
		if seen.has(id): return false
		seen[id] = true
		var k := int(r[MODEL])
		if k in MACHINES:
			if machines.has(k): return false
			machines[k] = true
	return true

static func valid(d,known: Dictionary={}) -> bool:
	if not d is Dictionary or d.size()!=4 or not Gate.number(d.get("v"),1,2147483647) or not Gate.number(d.get("next"),1,10000000): return false
	if not d.get("plans") is Array or d.plans.size()!=3: return false
	var cached: bool = not known.is_empty() and int(known.next)<=int(d.next)
	if not (cached and is_same(d.get("rows"),known.rows)) and not clean(d.get("rows"),int(d.next)): return false
	for i in 3:
		if cached and is_same(d.plans[i],known.plans[i]): continue
		if not clean(d.plans[i],int(d.next)): return false
	return true

static func find(rows: Array,id: int) -> int:
	for j in rows.size():
		if rows[j][ID]==id: return j
	return -1

static func conflicts(a: Array,b: Array) -> bool:
	var k: int = a[MODEL]
	var j: int = b[MODEL]
	if j==k and j in MACHINES: return true
	var level: int = a[FLOOR]
	var gap: int = b[FLOOR]-level
	if gap:
		if absi(gap)>1: return false
		var low: Array = a if gap>0 else b
		var hi: Array = b if gap>0 else a
		var through: bool = low[MODEL] in STEPS or (hi[MODEL]==DECK and low[FLOOR]==-1)
		if not through and low[H]<=roundi(100.*(floor_y(hi[FLOOR])-floor_y(low[FLOOR]))) and low[MODEL]!=LIFT: return false
		if low[MODEL]==DECK: return false
	if k in MARKS or j in MARKS:
		if k in MARKS and j in MARKS: return L.overlap(rectangle(a),rectangle(b),.035)
		return false
	if gap==0:
		if deck(k)!=deck(j) and not (k==DECK or j==DECK or shaft(a) or shaft(b)): return false
		if (k in SKY)!=(j in SKY) and maxi(k if k in SKY else j,0) not in [37,38]:
			var other := b if k in SKY else a
			if other[MODEL] not in STEPS and other[MODEL] not in MACHINES: return false
		if k==CRANE and j not in MACHINES+STEPS or j==CRANE and k not in MACHINES+STEPS:
			if (a[H] if j==CRANE else b[H])<258: return false
	var slack := .139 if wall(k) and wall(j) else .017
	return L.overlap(rectangle(a),rectangle(b),slack)

static func blocked_plot(r: Array,plot: Dictionary) -> String:
	var level: int = r[FLOOR]
	var k: int = r[MODEL]
	var shape := rectangle(r)
	var bounds: Rect2 = L.land(plot.wings)
	if not bounds.grow(.012).encloses(cover(r)): return "집터 안에 놓거나 부지를 먼저 늘려 주세요."
	if k in MARKS: return ""
	if level in [1,2]: return ""
	if level==0 or shaft(r):
		for corner in [Vector2(4.83,-8.75),Vector2(4.83,-.3),Vector2(11.28,-8.75),Vector2(11.28,-.3)]:
			if contact(r,corner,.119) and not deck(k): return "차고 기둥이 있는 곳이에요."
		if not deck(k):
			if L.overlap(shape,L.rectangle(ENTRY.get_center(),Vector3(ENTRY.size.x,1,ENTRY.size.y),0)): return "두 사람의 출발 위치는 비워 두세요."
			if k not in MACHINES and L.overlap(shape,L.rectangle(RIG.get_center(),Vector3(RIG.size.x,1,RIG.size.y),0)): return "집에 돌아올 트럭이 서는 자리예요."
			for old in plot.rows:
				if not old[L.OUT] or L.layer(old[L.KIND])!=2: continue
				if k==CRANE and L.extent(old[L.KIND]).y<2.39: continue
				if k in [35,36] and L.extent(old[L.KIND]).y<3.1: continue
				if L.overlap(shape,L.footprint(old),.116 if wall(k) and old[L.KIND] in L.SCREENS else .017):
					return L.title(old[L.KIND])+" 자리와 겹쳐요."
	return ""

static func caution(r: Array,rows: Array,plot: Dictionary) -> String:
	if not placeable(r,true): return "층과 부품의 치수를 확인해 주세요."
	var note := blocked_plot(r,plot)
	if note: return note
	for a in rows:
		if r[ID] and r[ID]==a[ID]: continue
		if conflicts(a,r):
			if a[MODEL]==r[MODEL] and a[MODEL] in MACHINES: return "이 장비는 한 대만 설치할 수 있어요."
			if a[MODEL] in STEPS and r[FLOOR]==a[FLOOR]+1: return "계단 위 통로는 비워 주세요."
			return model(a)+" 자리와 겹쳐요."
	return ""

static func supports_floor(row0: Array,items: Array) -> bool:
	if row0[FLOOR]<=0 or deck(int(row0[MODEL])): return true
	for panel in items:
		if panel[FLOOR]==row0[FLOOR] and deck(int(panel[MODEL])) and contact(panel,at(row0),.29): return true
	return false
