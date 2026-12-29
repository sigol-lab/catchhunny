extends RefCounted
## Long-lived neighbourhood data contains only coordinates, approved
## catalogue ids and integer event stamps. Owners are a town pair. No
## user ids, player names, raw images or wall-clock birthdays are stored.
const G = preload("res://valley/chapter.gd")
const L = preload("res://village/layout.gd")
const Days = preload("res://village/calendar.gd")
const T = preload("res://valley/ticket.gd")
const DISTRICTS := ["버들 책거리","바람결 공방길","새벽별 언덕"]
const STORES := ["은하책방","종달빵집","물결 유리공방","노을 수선실","별자리 사진관","온기 찻집"]
const ABANDONED := ["낡은 우체국","비어 있는 제분소","깨진 온실","재봉 창고","옛 관측소","산길 대합실"]
const PEOPLE := ["하루","누리","소라","단추","은별","초롱"]
const ROLES := ["책방지기","제빵사","유리공","재봉사","사진사","다방 주인"]
const TYPES := ["bunny","bear","otter","cat","fox","duck"]
const HUES := [1,0,3,6,4,5]
const TONES := ["387d74","cc673f","448ba5","b65570","655989","658347","cc9a36","447295"]
const PAINTS := ["비취","귤","바다","장미","포도","잎새","겨자","먹청"]
const BRANDS := ["중고책 위탁","아침 빵 상자","바다 유리 등","맞춤 앞치마","가족사진 인화","둘이 마시는 차"]
const LABELS := ["위탁 책 포장","빵틀 꺼내기","유리 식히기","옷감 자르기","사진 인화","차 우리기"]
const FEE := [185,220,245,255,298,330]
const PROFIT := [96,123,144,151,189,207]
const DISTANT := 240.
const INVALID := 6
const HALF := Vector2(18.65,16.95)
# Choices are site-compatible planar parcels on established roads. The
# first clear alternative is fixed when restoration starts. An old town
# can always keep a facility, including those not visible at a distance.
const AREAS := [
	[Vector2(160,207),Vector2(367,27),Vector2(34,-147),Vector2(-101,-147),Vector2(592,-147),Vector2(-137,237)],
	[Vector2(-524,207),Vector2(556,207),Vector2(-533,273),Vector2(-47,273),Vector2(-362,273),Vector2(241,237)],
	[Vector2(547,-489),Vector2(-497,-489),Vector2(439,-489),Vector2(-551,-489),Vector2(601,-489),Vector2(-605,-489)]]
const DOORS := [Vector3(-9.336,.0,-2.742),Vector3(9.336,.0,-2.742)]
const CENTER := Vector3(0.,0.,9.523)
const BOARD := Vector3(-3.44,.0,3.43)
const RAIL := Vector3(4.652,.0,2.993)
const STAND := Vector3(-.419,.0,2.173)
const WORK := [Vector3(-3.72,0.,2.849),Vector3(3.989,0.,.04),Vector3(-2.827,.0,-3.53)]
const INLET := Vector3(.0,.0,5.459)
const STACK := [Vector3(-2.01,.0,-10.36),Vector3(1.534,.0,-9.65),Vector3(-.297,.0,-5.667)]
const SUPPLY := ["기둥","외벽","문틀"]
const CRATES := [
	["참나무 대들보",Vector3(2.526,.684,.768),128,0],
	["금속 지붕판",Vector3(1.894,.776,1.213),84,1],
	["창호 상자",Vector3(1.477,1.328,.806),63,2],
	["활자 서랍",Vector3(1.182,.973,.811),41,0],
	["밀가루 포대",Vector3(1.174,.828,.81),47,5],
	["색유리 상자",Vector3(1.21,.986,.853),57,2],
	["재봉틀",Vector3(1.194,1.033,.777),51,1],
	["현상 장비",Vector3(1.249,1.131,.907),56,1],
	["찻잎 상자",Vector3(1.21,.779,.892),32,0]]
const FIRST := 39
const PAID := 64
const ALL := 63
const COMPLETE := 127
const MAPS := 3
const HOMES := 6
const LIMIT := 96
const LAST_DAY := 3650000
const VERSION := 2147483647
const PARTY_TITLES := ["골목 등불제","빵과 꽃 장터","별빛 무도회"]
const INSTRUMENTS := ["등줄 걸기","다과 차리기","무대 불 켜기"]
const BOOTHS := [Vector3(-4.36,.0,8.371),Vector3(4.36,.0,8.371),Vector3(0.,.0,6.478)]
const VOWS := ["함께 본 첫눈","우리의 봄날","여름밤의 소원","단풍 아래서"]
const WISHES := ["둘이 더 멀리","우리 집에 웃음","다시 이 자리"]
const LIVELINESS := ["처음 만난 사이","문을 열어 둔 이웃","자주 보는 친구","이야기를 나눌 사이"]
const HEARTS := [0,2,5]
enum { FLAGS, COLOR0, ACTORS, OPEN_DAY, LICENSE, SERVED, SELL_DAY, REPUTATION, LAST_TALK, CHAPTER, ANSWERS, FAVOUR, WIDTH }
enum { TOWN, THEME, TASKS, HELD, PARTY_DAY, LAST_TOWN, LAST_THEME, LAUNCH }
enum { DATE, TIMES, YEAR, WISH0, WISH1, LAST, BELL }
enum { BUILT, LEASE, SALE, STORY, PARTY, PAIR, DESIGN, HOUSE, FLEET, SHOP, TRAILS, MARKET, JOBS, ROUTE, RESCUE, CAMPER, CHANGE, STOP }
const STORE_ROW := [[0,127],[0,7],[0,3],[0,LAST_DAY],[0,1],[0,9999999],[0,LAST_DAY],[0,9999],[0,LAST_DAY],[0,3],[0,7],[0,1]]
const PARTY_ROW := [[-1,2],[0,2],[0,7],[0,9999999],[0,LAST_DAY],[-1,2],[0,2],[-1,2399]]
const DATE_ROW := [[0,365],[0,10000],[0,10000],[0,2],[0,2],[0,LAST_DAY],[-1,2399]]
const LOG_ROW := [[1,LAST_DAY],[0,2399],[0,16],[-1,9999999],[-1,2],[-1,VERSION],[-1,VERSION]]
const COORDS := [[-228000,228000],[-520,37000],[-150000,150000],[-3142,3142]]
const TITLE := ["새 이웃","가게 제휴","첫 매출","이야기","마을 축제","기념일","설계","집 단장","차고","간판","탐험","복원","의뢰","변주","구조","캠핑카","거리 단장"]
const STORIES := [
	[
		["건물 기둥에서 편지를 찾았어. 보내는 사람 이름이 없어.","마을에 알리자","조용히 보관해"],
		["편지에 그려진 나뭇잎이 우리 골목 버드나무하고 같아.","나무에 답장을","책갈피를 접자"],
		["답장이 왔어. 이 우체국에서 만난 두 사람의 딸이래.","낭독회를 열자","편지집을 내자"]],
	[
		["밀가루 포대 아래에 할머니의 빵 공책이 남아 있었어.","첫 장부터 굽자","마지막 장은?"],
		["맨 끝에는 반죽 시간 대신 ‘별 세 개가 뜰 때까지’라고 쓰여 있어.","저녁에 굽자","별 모양으로"],
		["할머니 빵을 기억하는 이웃들이 줄을 서서 기다려.","시식을 열자","밀가루를 나눠"]],
	[
		["바닥에 박혀 있던 바닷빛 유리 조각을 모아 놨어.","빛에 비춰 보자","모서리부터 갈자"],
		["불빛에 오래전 배의 이름이 비쳤어. ‘물결’이래.","이름을 새기자","작은 배를 빚자"],
		["옛 선장님이 공방을 보고 매일 창가에 불을 켜 달래.","등을 달자","별을 매달자"]],
	[
		["헌 가방 안에 수놓다 만 지도가 있어. 반쪽만 남았네.","길을 잇자","사람도 넣자"],
		["우리 동네가 지금과 달라. 여기 다리가 있었나 봐.","파란 실을 쓰자","금실로 그리자"],
		["한 땀씩 이어 놓으니 모두 찾아와서 자기 집을 짚어 봐.","광장에 걸자","작은 깃발로"]],
	[
		["낡은 필름에 언덕 위 두 사람의 실루엣이 남아 있어.","현상해 보자","같은 곳에 서자"],
		["저마다 자기 부모님이라며 같은 사진을 한 장씩 가져갔어.","사진을 모으자","뒷얘기를 듣자"],
		["알고 보니 매년 이곳에서 같은 자세로 찍던 전통이래.","우리도 찍자","전시를 열자"]],
	[
		["막차를 기다리던 손님들의 찻잔을 찾았어. 한 쌍씩이야.","닦아서 쓰자","선반에 올리자"],
		["한 쌍에만 이름이 없어. 누굴 기다리던 걸까?","차를 채워 보자","오늘을 새기자"],
		["단골들이 그 두 잔은 이곳을 되살린 너희 몫이래.","함께 마시자","내일도 만나"]]]
const EPILOGUE := [
	["낭독회 날엔 처음 보는 사람도 편지를 맡겨.","창가에 놓인 편지집, 첫 장에 너희 이름이 있어."],
	["시식 접시는 매일 제일 먼저 비어.","집마다 빵 굽는 냄새가 나."],
	["매일 유리 등에 작은 배 그림자가 비쳐.","저녁이면 길 끝에 바다색 별이 떠."],
	["지도 앞에서 길을 묻는 사람이 늘었어.","우리 골목의 깃발을 찾았어?"],
	["사진 속 두 사람이 다음 전통을 이어 줄 거야.","낡은 사진마다 누군가의 목소리가 남았어."],
	["둘이 마시는 찻잔은 늘 창가에 둘게.","내일도 기다릴게. 막차 시간 그대로."]]
const TOKEN := ["창가 편지","별 빵틀","푸른 유리 등","수놓은 지도","낡은 필름","약속 찻잔"]

static func blank() -> Dictionary:
	var doc := {"v":0,"plots":[-1,-1,-1],"shops":[],"work":[-1,0],"loads":[[0,0,0,0],[0,0,0,0],[0,0,0,0]],
		"party":[-1,0,0,0,0,-1,0,-1],"date":[0,0,0,0,0,0,-1],"log":[],"snap":[]}
	for j in HOMES: doc.shops.append([0,j,0,0,0,0,0,0,0,0,0,0])
	for i in 16: doc.snap.append(0)
	return doc

static func district(id: int) -> int:
	return id/2

static func venue(id: int) -> Vector3:
	return DOORS[id%2]

static func frame(n: int,pick: int) -> Transform3D:
	var xy: Vector2 = AREAS[n][pick]
	var yaw := PI if xy.y>-400. else .0
	return Transform3D(Basis(Vector3.UP,yaw),Vector3(xy.x,G.Ground.elevation(xy),xy.y))

static func apron(id: int,pick: int) -> Transform3D:
	var slot := district(id)
	return frame(slot,pick).translated_local(venue(id))

static func stops(doc: Dictionary) -> int:
	var n := 0
	for row in doc.shops:
		if row[FLAGS]==COMPLETE: n += 1
	return n

static func stars(doc: Dictionary) -> int:
	var medals := stops(doc)*2
	for row in doc.shops:
		if row[FAVOUR]: medals += 1
		if row[SERVED]>0: medals += 1
	return medals

static func unlocked(doc: Dictionary,n: int) -> bool:
	if not n: return true
	if doc.plots[n]>=0: return true
	# Either restore the whole previous block or bring one venue to life.
	return stars(doc)>=n*4 and doc.shops.slice(n*2-2,n*2).any(func(row): return row[FLAGS]==COMPLETE)

static func check(doc) -> bool:
	if not doc is Dictionary or doc.size()!=9 or not G.number(doc.get("v"),1,VERSION): return false
	if not G.ints(doc.get("plots"),3,-1,5) or not G.rows_ok(doc.get("shops"),6,STORE_ROW) or doc.shops.size()!=6: return false
	if not G.row_ok(doc.get("work"),[[-1,5],[0,VERSION]]) or not G.rows_ok(doc.get("loads"),3,COORDS) or doc.loads.size()!=3: return false
	if not G.row_ok(doc.get("party"),PARTY_ROW) or not G.row_ok(doc.get("date"),DATE_ROW) or not G.ints(doc.get("snap"),16,0,VERSION): return false
	if not G.rows_ok(doc.get("log"),LIMIT,LOG_ROW): return false
	var prior := -1
	for e in doc.log:
		var at := int(e[0])*2400+int(e[1])
		if prior>=0 and prior<at: return false
		prior = at
	for k in HOMES:
		var r: Array = doc.shops[k]
		var flags := int(r[FLAGS])
		if flags and doc.plots[district(k)]<0: return false
		if flags&PAID and flags!=COMPLETE: return false
		if flags!=COMPLETE and r.slice(OPEN_DAY).any(func(x): return x!=0): return false
		if flags==COMPLETE and (r[OPEN_DAY]<=0 or r[ACTORS]==0): return false
		if r[SERVED]>0 and (not r[LICENSE] or r[SELL_DAY]<=0): return false
		if r[ANSWERS]>=(1<<int(r[CHAPTER])) or int(r[FAVOUR])!=int(r[CHAPTER]==3): return false
	if doc.work[0]>=0 and (doc.plots[district(doc.work[0])]<0 or doc.shops[int(doc.work[0])][FLAGS]==COMPLETE): return false
	var party: Array = doc.party
	if party[TOWN]<0 and party[TASKS]!=0: return false
	if party[TOWN]>=0 and doc.plots[int(party[TOWN])]<0: return false
	if (party[HELD]>0)!=(party[LAST_TOWN]>=0 and party[PARTY_DAY]>0 and party[LAUNCH]>=0): return false
	if doc.date[TIMES]>0 and (doc.date[DATE]<=0 or doc.date[YEAR]<=0 or doc.date[LAST]<=0 or doc.date[BELL]<0): return false
	if not doc.date[TIMES] and (doc.date[YEAR] or doc.date[LAST] or doc.date[BELL]!=-1): return false
	if doc.date[TIMES]>doc.date[YEAR]: return false
	if doc.date[LAST] and (int(doc.date[LAST])-1)/365+1!=doc.date[YEAR]: return false
	if party[TOWN]>=0 and not lit(doc,party[TOWN]): return false
	return true

static func box_model(slot: int,id: int) -> int:
	return slot if slot<2 else id+3

static func original(id: int,pick: int,j: int) -> Vector3:
	var span: Vector3 = CRATES[box_model(j,id)][1]
	return frame(district(id),pick)*(STACK[j]+Vector3.UP*(span.y*.5+.14))

static func pose(v: Vector3,yaw: float) -> Array:
	return [roundi(v.x*100.),roundi(v.y*100.),roundi(v.z*100.),roundi(wrapf(yaw,-PI,PI)*1000.)]

static func position(row: Array) -> Vector3:
	return Vector3(row[0],row[1],row[2])*.01

static func bits(mask: int) -> int:
	var n := 0
	while mask>0:
		n += mask&1
		mask >>= 1
	return n

static func stamp(month: int,day: int) -> int:
	if month<1 or month>12 or day<1 or day>Days.MONTHS[month-1]: return 0
	for k in month-1: day += Days.MONTHS[k]
	return day

static func date_text(n: int) -> String:
	if n<1 or n>365: return "정한 날 없음"
	var m := 0
	while n>Days.MONTHS[m]:
		n -= Days.MONTHS[m]
		m += 1
	return "%d월 %d일"%[m+1,n]

static func season(n: int) -> int:
	return 0 if n<60 or n>=335 else 1 if n<152 else 2 if n<244 else 3

static func party_age(doc: Dictionary,clock: float) -> float:
	if not doc.party[HELD]: return INF
	return clock-(doc.party[PARTY_DAY]-1)*2400.-doc.party[LAUNCH]

static func lit(doc: Dictionary,n: int) -> bool:
	return doc.shops[n*2][FLAGS]==COMPLETE or doc.shops[n*2+1][FLAGS]==COMPLETE

static func bell_age(doc: Dictionary,clock: float) -> float:
	if not doc.date[TIMES]: return INF
	return clock-(doc.date[LAST]-1)*2400.-doc.date[BELL]
