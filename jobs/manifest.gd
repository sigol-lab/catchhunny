extends RefCounted
## Stable IDs are shared by residents, room, save file and wallet.
const FIRST := 12
const YARD := 40
const VILLAGE := 41
const MACHINES := 42
const SITES := [3,4,5,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64]
const NEW_TRADES := {
	50:"aquarium",
	51:"piano",
	52:"wedding",
	53:"studio",
	54:"patisserie",
	55:"refuge",
	56:"flood",
	57:"parade",
	58:"clifftow",
	59:"lumber",
	60:"inflatable",
	61:"balloon",
	62:"span",
	63:"gust",
	64:"harbour"
}
const EDITIONS := {
	50:14,
	51:14,
	52:15,
	53:15,
	54:15,
	55:16,
	56:16,
	57:17,
	58:17,
	59:18,
	60:18,
	61:18,
	62:19,
	63:19,
	64:20
}
static func available(id: int,edition: int) -> bool:
	return int(EDITIONS.get(id,12))<=edition

const TRADES := ["tow","demo","delivery","assemble","window","camp","salvage","snow","ranch","garden","park","boat","restore","repair"]
const TITLE := [
	"빵집 소파 배송","목장 트럭 세차","창고 앞 분리수거","스무 살림 이삿날","마을 세차 대작전","축제 뒤 대청소","우리 집","바닷바람 폐차장","다시 달리는 꼬마차","별빛 여관 리모델링","담쟁이집 이삿날","물레방아 언덕집",
	"논둑길 긴급 견인", "해안도로 구조대",
	"오래된 헛간 철거", "식당 문 닫는 날",
	"아침 시장 택배", "과학실 가는 길",
	"도서관 책장 조립", "신혼집 가구 조립",
	"등대 유리창 청소", "시청 유리창 청소",
	"솔숲 야영장", "강변의 비 가림막",
	"옛 부두 보물 인양", "푸른 만의 금고",
	"산장의 첫눈", "눈 덮인 종점",
	"양 떼가 나간 날", "낙농장 울타리",
	"회관 잔디밭", "과수원의 가을",
	"노을빛 관람차", "별사탕 회전목마",
	"어선 고치는 날", "호수 대여소",
	"벼룩시장 복원사", "재봉소의 오래된 틀",
	"목욕탕 출장 수리", "공동 주방 수리",
	"차고 놀이터","꿀바람 마을","특장차 실습장",
	"장터 골목 수거일",
	"강둑 야적장 반출",
	"골목에 별을 켜요",
	"숲길 다시 잇기", "해안도로 난간 공사",
	"불꽃놀이 뒤의 부두", "단풍 야영장 소동",
	"물결 따라 수족관 이사",
	"다락방 연주회",
	"들꽃마당 야외 결혼식",
	"달빛 극장 촬영팀",
	"네 번의 생일 파티",
	"바람뜰 동물 구조대",
	"느티골 침수 복구",
	"달빛 수레 행진",
	"벼랑 끝 구조반",
	"산벚나무 제재소",
	"바람 먹는 놀이터",
	"무지개 열기구 우편",
	"두물머리 출렁다리",
	"바람 언덕 발전소",
	"달조개섬 첫 입주"]
const NOTE := [
	"잠긴 경차 · 진흙길과 견인차", "경사진 길 · 고장 난 승합차",
	"흔들리는 지붕 · 목재 회수", "유리문과 칸막이 · 간판 보존",
	"세 가게의 뒤섞인 택배", "두 교실 · 깨지기 쉬운 실험 상자",
	"책장과 선반 · 고정 클램프", "식탁 다리 · 고르지 않은 바닥",
	"둥근 등대와 두 가닥의 줄", "간판에 가린 유리 · 바람과 낙엽",
	"커다란 천막 · 장작과 말뚝", "젖은 천 · 의자와 비탈",
	"진흙에 묻힌 간판 · 바다 크레인", "가라앉은 금고 · 폐그물과 부표",
	"산길과 현관 계단 · 제설날", "회차장과 벤치 · 얼어붙은 눈",
	"풀밭과 양 떼 · 열린 옆문", "송아지 · 건초와 트레일러",
	"돌과 장난감 · 잔디깎이", "부러진 가지 · 흩어지는 낙엽",
	"흔들리는 좌석 · 고정핀", "회전축과 장식 · 어긋난 선",
	"숨은 물구멍 · 항구 시험 운항", "기울어진 배 · 물통과 부표",
	"흔들의자 · 남겨야 할 각인", "녹슨 재봉대와 다리 · 광택",
	"온탕 배관과 밸브 · 수압", "싱크대와 새는 배관 · 조명",
	"탈것 12종 · 무료 시승과 장비","마을 산책 · 주민과 이야기","대형 장비 12대 · 자유 체험",
	"시장 세 골목 · 노면 청소와 압축 수거",
	"두 갈래 이송대 · 휠로더와 집게차, 덤프트럭",
	"별등 96개 · 사다리차와 고소작업차",
	"불도저와 롤러 · 기초 천공, 콘크리트 타설", "강한 진동과 배수층 · 짠물에 부식된 난간",
	"쌍둥이 펌프차 · 축제 보관함 9개", "흩어진 모닥불 · 두 방향으로 방수",
	"흔들리는 어항 · 수위와 어종에 맞는 받침대",
	"계단과 꺾이는 문턱 · 연주대에 피아노 설치",
	"예식장을 꾸미고 꽃아치와 두 사람의 조명을 밝혀요",
	"세 가지 세트를 맞춰 놓고 효과가 살아 있는 순간에 촬영",
	"기울지 않게 옮긴 시트에 생크림과 토핑을 얹어요",
	"길 잃은 동물들의 마음을 열고 안전하게 보호소로 데려와요",
	"수로를 틔우고 대피소를 차린 뒤 고립된 이웃을 구해요",
	"꽃수레들을 꾸미고 함께 밀어 불 켜진 무대를 한 바퀴 돌아와요",
	"흔들리는 차와 떨어진 짐을 끌어올리고 산길을 안전하게 만들어요",
	"마른 나무를 쓰러뜨리고 통나무와 묘목을 나눠 옮겨요",
	"흔들리는 동물 풍선을 고정하고 바람이 새는 곳을 막아요",
	"열기구에 편지 가방과 연료를 나눠 싣고 무사히 귀환시켜요",
	"다리 상판과 강철 밧줄을 설치하고 실제 하중으로 흔들림을 확인해요",
	"날개와 발전기를 조립해 세 풍차가 전기를 보내게 해요",
	"부두에서 집과 가게, 등대에 살림을 옮기고 방파제의 신호를 밝혀요"]
const REWARD := [
	360,300,320,2100,1950,2000,0,2150,2450,2500,2750,2900,
	2450, 2850,
	2600, 2900,
	2100, 2300,
	2300, 2400,
	2500, 2650,
	2150, 2450,
	2600, 2900,
	2100, 2350,
	2450, 2550,
	2100, 2300,
	2750, 2550,
	2650, 2750,
	2300, 2450,
	2400, 2600,
	0,0,0,
	2850,
	3200,
	3100,
	2970, 3380,
	3200, 3480,
	3350,
	3800,
	3800,
	3900,
	3750,
	3950,
	4500,
	4230,
	4980,
	4750,
	4250,
	4930,
	5140,
	4870,
	5680]

# Only time spent on the property counts. All targets below are seconds.
# Each additional band lasts half the target time. The base rate never expires.
const TARGETS := {
	0:120, 1:75, 2:90,
	3:660, 4:300, 5:420, 7:330, 8:360, 9:480, 10:780, 11:840,
	12:270, 13:270, 14:420, 15:420, 16:780, 17:780, 18:300, 19:300,
	22:420, 23:420, 34:360, 35:360, 36:300, 37:300,
	38:360, 39:360, 43:480, 46:780, 47:780,
	50:660,
	51:720,
	52:750,
	53:760,
	54:720,
	55:720,
	56:820,
	57:795,
	58:840,
	59:850,
	60:795,
	61:870,
	62:910,
	63:835,
	64:970
}

static func target_seconds(id: int) -> int:
	if id<0 or id>=REWARD.size() or not REWARD[id]:
		return 0
	return TARGETS.get(id,660)

static func percent(id: int,seconds: float) -> int:
	var limit := target_seconds(id)
	if not limit or seconds<0 or not is_finite(seconds):
		return 0
	# The HUD and both peers see the same whole second at a boundary.
	var time := floori(seconds)
	return 25 if time<=limit else 15 if time<=limit*1.5 else 5 if time<=limit*2 else 0

static func grade(id: int,seconds: float) -> String:
	return {25:"S",15:"A",5:"B"}.get(percent(id,seconds),"C")

static func bonus(id: int,seconds: float) -> int:
	return roundi(REWARD[id]*percent(id,seconds)/100.0) if id>=0 and id<REWARD.size() else 0

static func payment(id: int,seconds: float) -> int:
	return REWARD[id]+bonus(id,seconds)

static func time_text(seconds: int) -> String:
	return "%02d:%02d"%[seconds/60,seconds%60]

static func trade(id: int) -> String:
	if NEW_TRADES.has(id): return NEW_TRADES[id]
	if id==43:
		return "recycle"
	if id==44:
		return "depot"
	if id==45:
		return "lights"
	if id in [46,47]:
		return "civil"
	if id in [48,49]:
		return "brigade"
	if id==MACHINES:
		return "machines"
	if id==VILLAGE:
		return "village"
	if id==YARD:
		return "yard"
	return TRADES[(id-FIRST)/2]
