extends RefCounted
## Prices are whole coins. The local mock and server compute the same
## transition from a serial number, including credit for a donor part.
const Fleet = preload("res://village/fleet.gd")
const Car = preload("res://jobs/vehicle_art.gd")
const Chapter = preload("res://village/chapter.gd")
const Family = preload("res://village/family_pet.gd")
const MODELS := [0,6,16,2,14,13,17,19,18,24]
const PARTS := ["엔진","타이어","배터리","차체","앞유리","녹","문","침수"]
const METHODS := ["오일과 필터 교체","휠과 타이어 교체","배터리 교환","찌그러진 패널 펴기","깨진 유리 교체","녹 제거와 방청","문짝과 경첩 맞추기","배수와 배선 건조"]
const PRICES := [41,19,23,16,27,12,36,26]
const MASKS := [85,170,151,46,201,53,231,121,156,232,38,217,117,57,176,142,99,125,149,193,143,60,181,108,247,226,141,27,67]
const EMPTY := {"v":0,"n":0,"w":[],"s":[0,0,0,0,0,0,0,0],"sold":0}
const WORK := Vector2(-108.5,114.54)
const VERBS := ["buy","peek","fix","strip","sell","keep","skip"]

static func kind(lot: int) -> int:
	return MODELS[(lot*7+lot/30)%MODELS.size()]

static func wear(lot: int) -> int:
	var sample := lot%7919
	return MASKS[(sample*sample*13+sample*7+sample/19)%MASKS.size()]

static func opening(lot: int) -> int:
	return int(Fleet.PRICES[kind(lot)])*31/100

static func reserve(lot: int) -> int:
	return opening(lot)+10*(1+(lot*7+lot/5)%4)

static func exit_price(row: Array) -> int:
	if int(row[2])!=0: return int(row[1])*2/5
	return int(Fleet.PRICES[kind(int(row[0]))])*69/100

static func bill(d: Dictionary,k: int) -> int:
	return 0 if int(d.s[k])>0 else PRICES[k]

static func examine(d: Dictionary,cmd: String,k: int) -> Dictionary:
	if cmd not in VERBS or int(d.v)>=9999999 or int(d.n)>999999: return {}
	var b := d.duplicate(true)
	var amount := 0
	var memo := ""
	var title := -1
	var source: Array = b.w
	if cmd in ["buy","skip"]:
		if not source.is_empty(): return {}
		if cmd=="buy":
			if k<int(d.n)*3 or k>=int(d.n)*3+3: return {}
			amount = -reserve(k)
			memo = "경매 낙찰 · "+Car.NAMES[kind(k)]
			b.w = [k,-amount,wear(k),0]
		b.n = int(d.n)+1
	else:
		if source.is_empty(): return {}
		var model := kind(int(source[0]))
		var defects := int(source[2])
		match cmd:
			"peek":
				if source[3]!=0: return {}
				b.w[3] = 1
			"fix":
				if k<0 or k>=8 or source[3]!=1 or not defects&(1<<k): return {}
				b.w[2] = defects&~(1<<k)
				amount = -bill(d,k)
				if not amount: b.s[k] = int(b.s[k])-1
				memo = "중고차 정비 · "+PARTS[k]
			"strip":
				for i in 8:
					if not (defects&(1<<i)): b.s[i] = mini(5,int(b.s[i])+1)
				b.w = []
			"sell":
				amount = exit_price(source)
				memo = "중고차 판매 · "+Car.NAMES[model]
				b.w = []
				b.sold = int(d.sold)+1
			"keep":
				if defects or k!=model: return {}
				b.w = []
				title = model
	b.v = int(d.v)+1
	return {data=b,amount=amount,memo=memo,own=title}

static func clean(d) -> bool:
	if not d is Dictionary or d.size()!=5 or not Chapter.number(d.get("v"),0,9999999) or not Chapter.number(d.get("n"),0,1000000) or not Chapter.number(d.get("sold"),0,1000000): return false
	if not Chapter.ints(d.get("s"),8,0,5) or not d.get("w") is Array or d.n>d.v or d.sold>d.n: return false
	if d.w.is_empty(): return true
	if not Chapter.ints(d.w,4,0,3000000) or d.w[3]>1 or d.w[2]>255: return false
	var lot := int(d.w[0])
	return lot/3+1==int(d.n) and int(d.w[1])==reserve(lot) and (int(d.w[2])|wear(lot))==wear(lot)

# Rim, tyre type, clearance, spring, engine, bull bar, rack, spotlights,
# graphics, bed, trailer, then the plate. No charge for trade-in fittings.
const TRIM := [0,0,0,0,0,0,0,0,0,0,0,""]
const CHOICES := [
	["기본 휠","크림 휠","먹색 별 휠","금색 스포크"],
	["출고 타이어","임도용","포장도로용","사계절"],
	["출고 높이","낮은 차체","고상 차체"],
	["기본 스프링","부드러운 스프링","화물 스프링"],
	["기본 엔진","경제형","고출력","저속 토크"],
	["기본 범퍼","보호대","보강 범퍼"],
	["기본 지붕","짐받이","여행 가방"],
	["기본 등","노란 안개등","작업등"],
	["장식 없음","띠 두 줄","산악대","꽃 한 송이"],
	["기본 적재함","목재 난간","안전 난간"],
	["기본 연결부","캠핑 적재함","정원 운반대"]]
const NAMES := ["휠","접지","높이","완충","엔진","범퍼","랙","조명","무늬","짐칸","견인"]
const ROAD := [0,1,2,6,7,8,13,14,16,17,18,19,22,23,24]
const UTES := [1,2,8,16]

static func allowed(id: int,k: int) -> bool:
	if k==10: return id==8
	if k==9: return id in UTES
	if k==0: return id not in [4,21,9,10]
	if k==1 or k==2 or k==3 or k==4: return id not in [9,10]
	if k in [5,6,7]: return id in ROAD
	return true

static func valid_trim(obj,owned:=Fleet.MAXIMUM) -> bool:
	if not obj is Dictionary or obj.size()>24: return false
	for key in obj:
		if not key is String or not key.is_valid_int() or str(int(key))!=key: return false
		var m := int(key)
		if not Fleet.legal(m) or not owned&(1<<m): return false
		var row = obj[key]
		if not row is Array or row.size()!=TRIM.size(): return false
		for k in CHOICES.size():
			if not Chapter.number(row[k],0,CHOICES[k].size()-1) or (row[k]!=0 and not allowed(m,k)): return false
		if not row[11] is String or row[11].length()>7 or (row[11]!="" and not Family.proper(row[11])): return false
	return true
