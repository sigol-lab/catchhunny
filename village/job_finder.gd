extends RefCounted
## A local index into resident conversations. The only action available
## here is a waypoint. Contracts are still accepted face-to-face.
const D = preload("res://village/directory.gd")
const R = D.Roads
const M = R.M
const INITIALS := "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
const EXTRAS := {
	0:"이사 소파",1:"차 씻기",2:"폐차",3:"이사 가구",4:"차 씻기",5:"청소",7:"폐차 분해",
	8:"자동차 복원",9:"도색 수리",10:"이사",11:"이사",12:"구조",13:"견인",
	14:"철거",15:"철거",16:"소포",17:"택배",20:"세척",21:"세척",40:"자유 시승",42:"자유 시승",
	43:"쓰레기",45:"조명",48:"불끄기 화재 소방",49:"불끄기 화재 소방",
	50:"수조 물고기",51:"피아노 계단 악기",52:"결혼 웨딩 꽃",53:"영화 세트 촬영",54:"케이크 케익 배달",
	55:"동물 구조",56:"수해 홍수 구조 배수",57:"퍼레이드 행렬",58:"절벽 견인",59:"벌목 통나무 나무",
	60:"바람 풍선 에어바운스 공기",61:"풍선 우편",62:"현수교 밧줄 교량",63:"풍력 터빈",64:"섬 이사 등대"
}
var catalogue := {}
var found: Array[int] = []
var last_query := ""
var loaded := false
# At most one local preference per player for this visit to town.
var target := [null,null]

static func initials(s: String) -> String:
	var out := ""
	for i in s.length():
		var n := s.unicode_at(i)
		if n>=0xac00 and n<=0xd7a3:
			out += INITIALS[(n-0xac00)/588]
		elif n>=0x1100 and n<=0x1112:
			out += INITIALS[n-0x1100]
		else:
			out += s[i]
	return out

func add_job(id: int):
	var person: Array = D.FOLK[D.resident(id)]
	var topic: String = M.NOTE[id-M.FIRST] if id>=M.FIRST else ""
	var words := PackedStringArray([person[0],person[1],M.TITLE[id],R.address(id),EXTRAS.get(id,""),topic])
	if id in M.NEW_TRADES: words.append("신규 새직업")
	if not R.kits(id).is_empty(): words.append(R.list_text(id).trim_prefix("선택 대여"))
	var raw := " ".join(words).to_lower().replace(" ","").replace("·","")
	catalogue[id] = [raw,initials(raw)]

func match_query(text: String):
	var phrase := text.strip_edges().to_lower()
	if loaded and last_query==phrase: return
	if not loaded:
		# Do not build search strings on startup or on every journal refresh.
		for id in M.NEW_TRADES: add_job(id)
		for id in R.LOTS:
			if not catalogue.has(id): add_job(id)
		loaded = true
	found.clear()
	last_query = phrase
	var terms := phrase.split(" ",false)
	for id in catalogue:
		var entry: Array = catalogue[id]
		var keep := true
		for term in terms:
			var digit := term.trim_suffix("번지").trim_suffix("번")
			if digit.is_valid_int():
				if int(digit)!=id+1: keep = false
			elif not entry[0].contains(term) and not entry[1].contains(term):
				keep = false
			if not keep: break
		if keep: found.append(id)

func cards(ui):
	var game = ui.game
	var past: Dictionary = game.book.standings().history
	var caption := "이름, 의뢰, 초성, 번지로 찾아보세요. 의뢰는 주민에게 직접 받아요."
	if found.is_empty(): caption = "일치하는 의뢰가 없어요.   피아노   ·   ㅍㅇㄴ   ·   52번지   ·   신규"
	ui.describe("의뢰 %d건"%found.size(),caption,"Enter  입력 마치기     ← →  쪽 넘기기     1~4  길 표시")
	for id in found:
		var person: Array = D.FOLK[D.resident(id)]
		var badge := "시승" if not M.REWARD[id] else ("완료" if past.has(id) else "미완")
		if game.roster.find_job(game,id): badge = "진행"
		elif game.shifts.cards.has(id): badge = "이어"
		var label: String = person[0]+"  ·  "+M.TITLE[id]
		var detail := R.address(id)
		if M.REWARD[id]:
			detail += "    ·    목표 "+M.time_text(M.target_seconds(id))+"    ·    빠른 완료 +%d"%M.bonus(id,0)
		else:
			detail += "    ·    자유 시승"
		ui.card(badge,label,detail,"이웃 찾기",ui.route.bind(person[2],label,id),M.REWARD[id])

func remember(who: int,town,id: int):
	target[who] = [town.get_instance_id(),id,Time.get_ticks_msec()] if R.LOTS.has(id) else null

func conversation(who: int,town,resident: int,first: int) -> int:
	var request = target[who]
	if request==null: return first
	if not town or request[0]!=town.get_instance_id() or Time.get_ticks_msec()-request[2]>300000:
		target[who] = null
		return first
	if D.resident(request[1])!=resident: return first
	target[who] = null
	return request[1]
