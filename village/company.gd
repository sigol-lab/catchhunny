extends RefCounted
const Jobs = preload("res://jobs/manifest.gd")
const LEVELS := [0,3,8,15,25,40,65]
const TITLES := ["낡은 창고","동네 심부름센터","전문 출장 업체","종합 서비스 업체","마을 대표 기업","지역 대표 기업","전설의 심부름센터"]
const SCHEMES := [["창고 화단",5,30,31],["태양광 지붕",14,23,39],["축제 조명",16,32,45]]
var stages := [0,0,0]
var count := 0
var gross := 0
var fast := 0
var level := 0
var history := {}
var head := []
var length := -1

func update(rows: Array):
	if length==rows.size() and (rows.is_empty() or rows[0]==head): return
	var delta := rows.size()-length
	var add: bool = length>0 and delta>0 and delta<=2 and rows[delta]==head
	if not add:
		history.clear()
		count = 0
		fast = 0
		gross = 0
	for i in range(delta if add else rows.size()):
		var row: Array = rows[i]
		if row[3]<=0: continue
		var memo: String = row[2]
		var id := Jobs.TITLE.find(memo.get_slice(" · 빠른 완료 +",0))
		if id<0 or Jobs.REWARD[id]<=0: continue
		history[id] = history.get(id,0)+1
		gross += int(row[3])
		count += 1
		fast += int(memo.contains(" · 빠른 완료 +"))
	length = rows.size()
	head = rows[0].duplicate() if length else []
	for j in SCHEMES.size():
		stages[j] = 0
		for k in range(1,4):
			stages[j] += int(history.has(SCHEMES[j][k]))
	level = 0
	while level+1<LEVELS.size() and count>=LEVELS[level+1]: level += 1

func trust(ids: Array,assists:=0) -> String:
	var total: int = assists
	for id in ids: total += int(history.get(id,0))
	return ["첫 만남","안면이 있는 사이","단골","오랜 이웃"][int(total>0)+int(total>=3)+int(total>=7)]

func summary() -> String:
	var goal := "최고 등급" if level==6 else "다음 등급까지 %d건"%(LEVELS[level+1]-count)
	return "Lv.%d  %s   ·   %d건 완료   ·   %s"%[level+1,TITLES[level],count,goal]

func details() -> String:
	return "누적 매출 %d 코인  ·  신속 완료 %d건  ·  %d종 경험\n등급이 오를 때마다 이사 운반력과 세차 속도 +2%%  (현재 +%d%%)"%[gross,fast,history.size(),level*2]

func report() -> String:
	const D = preload("res://village/directory.gd")
	var lines := PackedStringArray()
	for j in SCHEMES.size():
		var todo := "완공"
		for id in SCHEMES[j].slice(1):
			if history.has(id): continue
			var npc := D.resident(id)
			todo = Jobs.TITLE[id]+("  ·  "+D.FOLK[npc][0] if npc>=0 else "")
			break
		lines.append("%s   %d/3     %s"%[SCHEMES[j][0],stages[j],todo])
	return "\n".join(lines)
