extends RefCounted
## North is -Z. Each street number owns a rectangular plot and a forecourt.
## Rows keep the existing wallet IDs even when neighbouring trades change.
const M = preload("res://jobs/manifest.gd")
const V = preload("res://jobs/vehicle_art.gd")
const Coast = preload("res://village/coast.gd")
const LIMIT := Coast.EXTENT
const MERIDIANS := [-670,-395,-195,195,395,670]
const STREETS := [-450,-186,-12,168,440]
const CENTRAL := [-124,-20,100,158]
const LINKS := [-106,86]
const CROSSINGS := [-450,-186,-106,-12,86,168,440]
const CORE := Vector2(184,152)
const GATE := 27.0
const BAY := 10.0
const OFFICE := Vector2(34,1)
const ANNEX := Vector2(-20,184)
const HUB := Vector2(23,19)
const WINGS := [-600,-463,-356,-295,-234,234,295,356,463,600]
const FULL := [-600,-463,-356,-295,-234,-146,-62,18,134,234,295,356,463,600]
# New sites fit between the established gates. Preserve every 1.2 coordinate,
# including gates referenced by an active multiplayer save.
const NEW_STOPS := {
	50:Vector2(-531,-186),
	51:Vector2(-517,-12),
	52:Vector2(-531,440),
	53:Vector2(545,-12),
	54:Vector2(-526,168),
	55:Vector2(264,168),
	56:Vector2(94,440),
	57:Vector2(531,168),
	58:Vector2(424,168),
	59:Vector2(-261,168),
	60:Vector2(-104,-186),
	61:Vector2(534,440),
	62:Vector2(640,440),
	63:Vector2(89,-186),
	64:Vector2(1050,-225)
}
const ROWS := [
	[28,29,26,27,12,22,49,23,46,47,24,25,35,34,50,60,63,64],
	[36,32,14,7,3,0,20,21,37,33,51,53],
	[42,44,40,8,1,2,4,9,10,11,54,55,57,58,59],
	[38,39,15,30,31,43,16,17,5,18,19,45,48,13,52,56,61,62]]
const NAMES := [
	["은방울목장길","눈송이로","솔바람길","푸른만길","어부의길"],
	["노을시장길","톱니공방길","","빵나무로","별사탕길"],
	["기관차로","구름세차길","","햇살길","물레길"],
	["온천길","사과밭길","장날로","별등로","파도길"]]
const PALETTE := ["51886c","ab7247","327e89","b25557"]
# [half-width, north reach, south reach, road vehicles, hand-carried equipment].
# Fixed plant, boats and the customer's own vehicles stay on the property.
const LOTS := {
	0:[8,30,10,[V.PICKUP],["소파 벨트"]],
	1:[8,30,10,[V.PICKUP],["거품총"]],
	2:[8,30,10,[V.PICKUP],["집게"]],
	3:[16,75,20,[V.PICKUP],["운반 벨트","보호 담요"]],
	4:[8,30,10,[V.PICKUP],["고압 세척기","세차 솔"]],
	5:[16,75,20,[V.VAN],["밀대","수거 자루"]],
	7:[16,25,15,[V.PICKUP],["임팩트 렌치","절단기"]],
	8:[16,25,15,[V.VAN],["공구 세트","도장기"]],
	9:[16,16,16,[V.PICKUP],["장도리","페인트 롤러"]],
	10:[16,75,20,[V.PICKUP],["모서리 보호대","운반 벨트"]],
	11:[16,75,20,[V.PICKUP],["경사판","운반 벨트"]],
	12:[18,65,65,[V.TOW],["견인 고리","안전 삼각대"]],
	13:[18,65,65,[V.TOW],["견인 고리","바퀴 고임목"]],
	14:[20,55,55,[V.DIGGER,V.FORK],["파쇄날","인양 고리"]],
	15:[20,55,55,[V.DIGGER,V.FORK],["절단날","유리 보호대"]],
	16:[23,55,55,[V.VAN],["송장 묶음","운반 끈"]],
	17:[23,55,55,[V.VAN],["완충재","실험 상자 띠"]],
	18:[25,27,27,[V.PICKUP],["클램프","전동 드릴"]],
	19:[25,27,27,[V.PICKUP],["육각 렌치","수평계"]],
	20:[27,17,17,[V.VAN],["안전 줄","유리 밀대"]],
	21:[27,17,17,[V.VAN],["곤돌라 로프","유리 세제"]],
	22:[24,58,58,[V.CART],["망치","텐트 말뚝"]],
	23:[24,58,58,[V.CART],["방수포","로프"]],
	24:[12,99,99,[V.CRANE],["자석","부표"]],
	25:[12,99,99,[V.CRANE],["인양 벨트","잠수등"]],
	26:[22,82,82,[V.TRACTOR,V.PICKUP],["제설날","눈삽"]],
	27:[22,82,82,[V.TRACTOR,V.PICKUP],["제설날","제설제"]],
	28:[47,78,78,[V.TRACTOR,V.PICKUP],["건초","목줄"]],
	29:[47,78,78,[V.TRACTOR,V.PICKUP],["울타리 못","송아지 끈"]],
	30:[24,68,68,[V.MOWER,V.PICKUP],["잔디 날","갈퀴"]],
	31:[24,68,68,[V.MOWER,V.PICKUP],["잔디 날","가지치기 가위"]],
	32:[26,44,44,[V.VAN],["고정 핀","전선 릴"]],
	33:[26,44,44,[V.VAN],["회전축","예비 전구"]],
	34:[58,82,82,[V.PICKUP],["양수 펌프","방수 패치"]],
	35:[58,82,82,[V.PICKUP],["양수 펌프","구명 튜브"]],
	36:[54,49,49,[V.VAN],["광택기","부드러운 천"]],
	37:[54,49,49,[V.VAN],["녹 제거제","연마기"]],
	38:[31,80,80,[V.PICKUP],["배관 렌치","패킹"]],
	39:[31,80,80,[V.PICKUP],["누전 측정기","배관 렌치"]],
	40:[25,31,31,[],[]],
	42:[49,35,35,[],[]],
	43:[29,65,65,[V.REFUSE,V.SWEEPER],["수거 통","회전 솔"]],
	44:[38,51,51,[V.TIPPER,V.LOGGER],["적재 체인","집게 핀"]],
	45:[24,61,61,[V.LADDER,V.SKYLIFT],["별등","전선 릴"]],
	46:[25.55,65.76,65.76,[V.DOZER,V.ROLLER],["다짐 판","기초 앵커"]],
	47:[25.55,65.76,65.76,[V.DOZER,V.ROLLER],["방청 볼트","난간 받침"]],
	48:[24.83,68.33,68.33,[V.FIRE,V.FIRE],["방수 호스","소화 노즐"]],
	49:[24.83,68.33,68.33,[V.FIRE,V.FIRE],["소화 노즐","방화 담요"]],
	50:[18,54,54,[V.PICKUP,V.FORK],["수평 벨트", "보충용 물통"]],
	51:[24,52,52,[V.CRANE,V.FORK],["하역용 끈", "접이식 발판"]],
	52:[30,57,57,[V.VAN,V.SKYLIFT],["꽃장식", "전등 상자"]],
	53:[24,56,56,[V.PICKUP,V.CRANE],["필름 통", "조명 키트"]],
	54:[21,65,65,[V.VAN,V.CART],["아이싱 백", "미니 냉장고"]],
	55:[18,51,51,[V.VAN,V.CART],["보호 담요", "간식 바구니"]],
	56:[20,68,68,[V.FIRE,V.PICKUP],["호스", "구명 튜브"]],
	57:[42,54,54,[V.TRACTOR,V.PICKUP],["화환", "수레 바퀴"]],
	58:[19,60,60,[V.TOW,V.CRANE],["구조용 밧줄", "제동 쐐기"]],
	59:[16,64,64,[V.LOGGER,V.TIPPER],["톱과 쐐기", "묘목 보호대"]],
	60:[14,55,55,[V.CRANE,V.VAN],["공기 호스", "모래주머니"]],
	61:[40,88,88,[V.PICKUP,V.FORK],["발사 밧줄", "예비 버너"]],
	62:[18,90,90,[V.CRANE,V.PICKUP],["가설 도르래", "장력계"]],
	63:[16,86,86,[V.LADDER,V.SKYLIFT],["풍력 브레이크", "검전기"]],
	64:[22,65,65,[V.VAN,V.FORK],["방수 포장", "정박 밧줄"]]
}

static func vehicles(id: int) -> Array:
	return LOTS[id][3]

static func kits(id: int) -> Array:
	return LOTS[id][4]

static func road(id: int) -> Vector2:
	if NEW_STOPS.has(id): return NEW_STOPS[id]
	for j in ROWS.size():
		var n: int = ROWS[j].find(id)
		if n>=0:
			return Vector2((FULL if j in [0,3] else WINGS)[n],STREETS[j+1])
	return Vector2.INF

static func gate(id: int) -> Vector2:
	return road(id)-Vector2(0,GATE)

static func origin(id: int) -> Vector3:
	var p := gate(id)
	return Vector3(p.x,0,p.y-LOTS[id][2])

static func plot(id: int) -> Rect2:
	var a: Array = LOTS[id]
	var h: float = a[1]+a[2]
	return Rect2(gate(id)-Vector2(a[0],h),Vector2(2*a[0],h))

static func name_at(p: Vector2) -> String:
	if Coast.Islet.district(p): return "달조개섬"
	var row := clampi(STREETS.bsearch(p.y),1,4)-1
	var col := clampi(MERIDIANS.bsearch(p.x),1,5)-1
	return NAMES[row][col]

static func address(id: int) -> String:
	return "%s %02d번지"%[name_at(gate(id)),id+1]

static func list_text(id: int) -> String:
	var fleet := PackedStringArray()
	for k in vehicles(id):
		fleet.append(V.NAMES[k])
	if fleet.is_empty():
		return "자유 시승 · 준비물 없음"
	return "선택 대여    "+" + ".join(fleet)+"   /   "+" · ".join(kits(id))

static func crossroad(x: int,z: int) -> bool:
	for lane in CROSSINGS:
		if absi(z-lane)<=8 and (lane not in LINKS or absi(x)<=195):
			return true
	return false

static func intersection(x: int,z: int) -> bool:
	for lane in MERIDIANS+CENTRAL:
		if absi(x-lane)<=8 and connects(lane,z):
			return true
	return false

static func connects(x: int,z: int) -> bool:
	# Extra north/south avenues only serve the original town centre.
	return x in MERIDIANS or (x in CENTRAL and z>=STREETS[1] and z<=STREETS[3])
