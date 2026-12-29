extends "res://valley/chapter.gd"
## Rolling history of the *shared* town, independent of each account's
## existing personal photographs. Compare installed plans, not previews.
const C = preload("res://valley/commons_plan.gd")
const Fleet = preload("res://village/fleet.gd")
const V = preload("res://jobs/vehicle_art.gd")
const Plot = preload("res://village/layout.gd")
const Kit = preload("res://valley/build_kit.gd")
const TALLY := ["모두","건물","주민","기념","일과 여행"]
const LOGS := [1,1,4,2,3,3,1,1,1,1,4,4,4,4,4,1,1]
const PERSON := ["따치","뭉치","함께"]
var initial := []
var resident := -1
var talking := false
var filter := 0
var photos
var recent := 0

func begin():
	initial.clear()
	resident = -1
	talking = false
	filter = 0
	if authority(): initial = collect()

func stop():
	super.stop()
	initial.clear()
	if is_instance_valid(photos):
		photos.dismiss()
	photos = null

func baseline(doc: Dictionary):
	if initial.size()!=16: initial = collect()
	doc.snap = initial.duplicate()

func collect() -> Array:
	var life = game.life
	var full: Dictionary = game.book.data
	var store: Dictionary = life.shops.book()
	var home: int = full.get("plot",{}).get("rev",0)
	var village: int = full.get("village",{}).get("rev",0)
	var fleet: int = full.get("garage",Fleet.INITIAL)[0]
	var result := [life.studio.rev(),home,fleet,village]
	for k in 4:
		var r: Array = store.stores[k]
		# Staff, stock and order counts are ledger data. Sign changes and
		# room layouts belong to the architectural record.
		var code0 := hash([store.names[k],store.rooms[k],r[1],r[2],r[3]])&0x7fffffff
		result.append(maxi(1,code0) if r[0] else 0)
	var camp: Dictionary = life.coach.book()
	var done := 0
	for i in 3:
		if life.coach.ready(camp.cars[i]): done |= 1<<i
	result.append(int(camp.owned)|(done<<3))
	var items: Array = life.finds.record().get("rows",[])
	var restored := 0
	for j in items.size():
		restored += int(items[j][0]>=2)+int(items[j][4])
	result.append(restored)
	result.append(life.roam.book().visits)
	result.append(life.routes.sheet().wins)
	result.append(life.rescue.book().won)
	result.append(game.book.standings().count)
	result.append(hash(full.get("vehicle_colors",{}))&0x7fffffff)
	result.append(hash(life.state().get("trims",[]))&0x7fffffff)
	return result

func add(doc: Dictionary,what: int,k: int,v: int,extra:=0):
	# Continuous blueprint editing yields a single page per session:
	# replace only the most recent like entry inside the same minute.
	var c = game.life.commons
	if doc.log:
		var last: Array = doc.log.front()
		if last[2]==what and last[3]==k and last[0]==c.day() and game.calendar.offset()-last[1]<60. and what in [C.DESIGN,C.HOUSE,C.SHOP,C.CHANGE]:
			doc.log.pop_front()
	c.entry(doc,what,k,2,clampi(v,0,C.VERSION),clampi(extra,0,C.VERSION))

func changes(doc: Dictionary) -> bool:
	if not authority() or not game.life.bound or not game.book.writable: return false
	var snap := collect()
	var old: Array = doc.snap
	if snap==old: return false
	var game0 = game.life
	if old[0]!=snap[0]:
		var parts: Array = game0.studio.rows()
		var top := -1
		for piece in parts: top = maxi(top,piece[Kit.FLOOR])
		add(doc,C.DESIGN,top,parts.size(),snap[0])
	if old[1]!=snap[1]:
		var house: Dictionary = game.book.data.get("plot",{})
		add(doc,C.HOUSE,0,house.get("rows",[]).size(),int(house.get("wings",0)))
	if old[2]!=snap[2]:
		for j in 25:
			if ((int(old[2])^int(snap[2]))&(1<<j)) and int(snap[2])&(1<<j):
				add(doc,C.FLEET,j,C.bits(snap[2]))
	elif old[14]!=snap[14] or old[15]!=snap[15]:
		add(doc,C.FLEET,-1,C.bits(snap[2]))
	if old[3]!=snap[3]:
		var rows: Array = game.book.data.get("village",{}).get("rows",[])
		add(doc,C.CHANGE,-1,rows.filter(func(r): return r[Plot.OUT]==1).size())
	if old[10]!=snap[10]: add(doc,C.TRAILS,0,C.bits(snap[10]))
	if old[11]!=snap[11]: add(doc,C.ROUTE,0,snap[11])
	if old[12]!=snap[12]: add(doc,C.RESCUE,0,snap[12])
	if old[13]!=snap[13]:
		var n: int = snap[13]
		if n<6 or n/5>int(old[13])/5: add(doc,C.JOBS,0,n,game.book.standings().gross)
	for j in 4:
		if snap[4+j]!=old[4+j] and snap[j+4]:
			add(doc,C.SHOP,j,game0.shops.book().rooms[j].size(),int(old[4+j]==0))
	if old[8]!=snap[8]: add(doc,C.CAMPER,0,C.bits(snap[8]&7),C.bits(snap[8]>>3))
	if old[9]<snap[9]: add(doc,C.MARKET,0,snap[9])
	doc.snap = snap
	return true

func dialog(k: int):
	resident = k
	talking = true
	show_tab()

func remember(k: int):
	resident = k
	talking = false
	show_tab()

func all_entries(group:=0):
	resident = -1
	talking = false
	filter = group
	show_tab()

func choices(k: int,answer: int,rev0: int):
	game.life.commons.request("answer/%d/%d/%d"%[k,answer,rev0])
	talking = false
	game.life.update_ui = .0

func compare(n: int):
	var ui = game.life.journal
	if not ui.visible or not game.street() or not game.life.commons.picked(n):
		say(game.my,"밖에 나가면 골목의 사진을 비교할 수 있어요.")
		return
	if DisplayServer.get_name()=="headless": return
	if is_instance_valid(photos): photos.dismiss()
	ui.close_drawing()
	photos = preload("res://valley/then_now.gd").new()
	ui.add_child(photos)
	ui.drawing = photos
	photos.open(game,n)

func entry_name(a: Array) -> Array:
	var action: int = a[2]
	var k: int = a[3]
	var v: int = a[5]
	var extra: int = a[6]
	var who: String = PERSON[a[4]] if a[4]>=0 else "마을"
	var slot := clampi(k,0,5)
	var when = game.life.diary.stamp(a[0])+"  ·  "+who
	var headline := ""
	match action:
		C.BUILT: headline = C.PEOPLE[slot]+" 입주  ·  "+C.STORES[slot]
		C.LEASE: headline = C.BRANDS[slot]+" 영업 시작"
		C.SALE: headline = C.BRANDS[slot]+" 첫 주문 +%d"%v
		C.STORY: headline = C.PEOPLE[slot]+"  ·  "+C.STORIES[slot][clampi(v,0,2)][1+clampi(extra,0,1)]
		C.PARTY: headline = C.PARTY_TITLES[clampi(v,0,2)]+"  ·  제%d회"%extra
		C.PAIR: headline = C.date_text(k)+"  ·  우리의 기념일"
		C.DESIGN: headline = "우리 집 건축  ·  자재 %d개"%v
		C.HOUSE: headline = "집 단장  ·  가구 %d개"%v
		C.FLEET: headline = "내 차를 꾸민 날" if k<0 or k>=V.NAMES.size() else V.NAMES[k]+"  ·  차고에 도착"
		C.SHOP:
			var name0: String = game.life.shops.book().names[clampi(k,0,3)]
			headline = name0+("  ·  개업" if extra else "  ·  새 단장")
		C.TRAILS: headline = "여행 도장  ·  %d곳을 함께"%v
		C.MARKET: headline = "고물상  ·  복원 %d점"%v
		C.JOBS: headline = "마을 의뢰  ·  %d건 완료"%v
		C.ROUTE: headline = "운송 변주  ·  %d번 마무리"%v
		C.RESCUE: headline = "긴급 복구  ·  %d번 출동"%v
		C.CAMPER: headline = "캠핑카 %d대  ·  완성 %d대"%[v,extra]
		C.CHANGE: headline = "마을 시설 %d개"%v if k<0 else C.STORES[slot]+"  ·  "+C.PAINTS[clampi(v,0,7)]
	return [headline,when]

func conversation(ui):
	var k := resident
	var village = game.life.commons
	var r: Array = village.row(k)
	var chapter: int = r[C.CHAPTER]
	var close: bool = village.owner_here(k,game.my)
	var prompt: String = C.PEOPLE[k]+"의 이야기"
	ui.describe(prompt,C.LIVELINESS[chapter]+"   ·   친밀도 %d   ·   %s"%[r[C.REPUTATION],C.STORES[k]],"두 사람의 선택은 같은 마을에 남아요. 이야기 끝에는 그 가게에 기념품이 생겨요.")
	if talking and chapter<3 and close and r[C.REPUTATION]>=C.HEARTS[chapter]:
		var line: Array = C.STORIES[k][chapter]
		ui.card("질문",C.PEOPLE[k],line[0],"")
		for j in 2:
			ui.card("답장",line[1+j],"한 번 고른 대답은 두 사람의 연대기에 남아요.","선택",choices.bind(k,j,village.rev()))
	elif chapter>0:
		for m in chapter:
			var answer: int = (int(r[C.ANSWERS])>>m)&1
			ui.card(str(m+1),C.STORIES[k][m][1+answer],C.STORIES[k][m][0],"")
		if chapter==3: ui.card("기념",C.TOKEN[k],C.EPILOGUE[k][(int(r[C.ANSWERS])>>2)&1],"")
	else:
		ui.card("이웃",C.STORES[k],"카운터에서 인사를 건네면 이야기가 시작돼요.","찾아가기",ui.route.bind(village.go(k),C.STORES[k]))
	ui.card("목록","가게로 돌아가기",C.STORES[k],"뒤로",village.show_home.bind(k))
	ui.card("기록","마을 연대기","모든 활동을 시간순으로 모아 봐요.","연대기",all_entries)

func cards(ui):
	if hint_off(ui): return
	if resident>=0:
		conversation(ui)
		return
	var note = game.life.commons
	var doc: Dictionary = note.book()
	var bars: Array = doc.log
	ui.describe("우리 마을 연대기","입주 %d명   ·   행사가 열린 날 %d번   ·   최근 %d개 기록"%[C.stops(doc),doc.party[C.HELD],bars.size()],"같은 구도의 처음과 지금을 비교하고, 원할 때만 우리 앨범에 저장해요.")
	ui.card("분류",TALLY[filter],"건물과 차량, 주민, 기념일, 일과 여행을 모아요.","다음 분류",all_entries.bind((filter+1)%5))
	for n in 3:
		ui.card("사진",C.DISTRICTS[n],"복구를 시작하기 전과 현재 모습을 나란히","비교 보기",compare.bind(n) if game.street() and note.picked(n) else Callable())
	var shown := 0
	for line in bars:
		if filter and LOGS[line[2]]!=filter: continue
		var label := entry_name(line)
		var name0: String = C.TITLE[line[2]]
		var shop := clampi(line[3],0,5)
		if line[2]==C.STORY:
			ui.card("대화",label[0],label[1],"다시 읽기",remember.bind(shop))
		elif line[2] in [C.BUILT,C.SALE,C.LEASE]:
			ui.card(name0,label[0],label[1],"가게",note.show_home.bind(shop))
		else:
			ui.card(name0 if name0.length()<=3 else "기록",label[0],label[1],"")
		shown += 1
	if not shown: ui.card("첫날","짝꿍과 남길 첫 기록","가게를 열거나 집을 꾸며 보세요.","골목 보기",note.back)
