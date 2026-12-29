extends "res://valley/chapter.gd"
## Only the completed celebration is durable. Signatures belong to this
## session, are withdrawn on a disconnect, and are never replayed on join.
const C = preload("res://valley/commons_plan.gd")
const StreetParty = preload("res://valley/garlands.gd")
const EVENT := 105.
const PROMISE := 83.
const HOSTS := ["따치","뭉치","둘"]
const FEAST := ["등불이 물결처럼 골목을 따라가요.","다과를 내고 꽃다발을 나눠요.","작은 무대에 주민들이 모여 춤을 춰요."]
const TASK := ["등줄 걸기","다과 차리기","무대 불 켜기"]
const AT := ["광장 왼쪽","광장 오른쪽","광장 안쪽"]
const MOODS := ["하얀 눈꽃","살구꽃","바닷빛","가을 단풍"]
enum { ID, LAUNCH, CANCEL, CHOICE, INVITED, FIRST, SECOND, STAMP }
var pending := [0,0,0,0,0,-1,-1,0]
var style := 0
var panel := 0
var seen := []
var page := {}
var heartbeat := .0
var warning := -1

func begin():
	pending = [0,0,0,0,0,-1,-1,0]
	style = 0
	panel = 0
	warning = -1
	clear_show()

func mount(s):
	super.mount(s)
	clear_show()

func stop():
	super.stop()
	clear_show()

func clear_show():
	if not page.is_empty(): remove(page.root)
	page.clear()
	seen.clear()
	heartbeat = .0

func peer_left(_p: int):
	reset_votes(false)

func reset_votes(announce:=true):
	pending = [int(pending[ID])+1,0,0,0,0,-1,-1,0]
	if announce: send()

func pack() -> Dictionary:
	return {"consent":pending.duplicate()} if available() else {}

func read(data: Dictionary):
	if authority() or not available(): return
	if data.get("wishes")==1 and vows_now() and at(game.my,0): select(2)
	var row = data.get("consent")
	if not row_ok(row,[[0,C.VERSION],[0,3],[0,3],[0,365],[0,3],[-1,2],[-1,2],[0,C.LAST_DAY]]): return
	pending = to_ints(row)

func today() -> int:
	return (game.life.commons.day()-1)%365+1

func year() -> int:
	return (game.life.commons.day()-1)/365+1

func vows_now() -> bool:
	var d: Array = game.life.commons.book().date
	return d[C.DATE]==today() and d[C.YEAR]<year()

func at(p: int,n: int,where0:=C.CENTER,swing:=3.407) -> bool:
	var c = game.life.commons
	return roads() and c.picked(n) and c.open(n) and c.close_to(p,c.pose(n)*where0,swing)

func token(action: String,n:=0,j:=0) -> String:
	return "%s/%d/%d/%d"%[action,n,j,pending[ID]]

func waiting(p: int,text: String):
	pending[STAMP] = game.life.commons.day()
	send()
	game.life.broadcast(HOSTS[p]+"  ·  "+text)

func start_event(p: int,n: int,j: int):
	var c = game.life.commons
	var doc: Dictionary = c.next_doc()
	var f: Array = doc.party
	if j<0 or j>2 or f[C.TOWN]>=0 or f[C.PARTY_DAY]>=c.day(): return
	if C.party_age(doc,game.calendar.seconds)<EVENT or not C.lit(doc,n) or not c.open(n): return
	if not c.picked(n): return
	f[C.TOWN] = n
	f[C.THEME] = j
	f[C.TASKS] = 0
	if c.save(p,doc):
		reset_votes()
		game.life.broadcast(C.DISTRICTS[n]+"  ·  "+C.PARTY_TITLES[j]+" 준비를 시작했어요.")

func prepare(p: int,n: int,j: int):
	if j<0 or j>=3 or not at(p,n,C.BOOTHS[j],2.126): return
	var c = game.life.commons
	var doc: Dictionary = c.next_doc()
	if doc.party[C.TOWN]!=n or int(doc.party[C.TASKS])&(1<<j): return
	doc.party[C.TASKS] |= 1<<j
	if c.save(p,doc): game.life.broadcast(TASK[j]+"  ·  %d / 3"%C.bits(doc.party[C.TASKS]))

func sign_event(p: int,n: int,withdraw: bool):
	var c = game.life.commons
	var doc: Dictionary = c.next_doc()
	var f: Array = doc.party
	if f[C.TOWN]!=n: return
	if not withdraw and (not at(p,n) or f[C.TASKS]!=7 or f[C.PARTY_DAY]>=c.day()): return
	var key := CANCEL if withdraw else LAUNCH
	pending[key] |= 1<<p
	pending[LAUNCH if withdraw else CANCEL] &= ~(1<<p)
	if pending[key]!=3:
		waiting(p,"축제 준비 취소 제안" if withdraw else "축제 시작에 서명했어요. 둘이 광장에서 함께해요.")
		return
	if not withdraw and (not at(1-p,n) or not at(p,n)):
		pending[LAUNCH] = 1<<p
		waiting(p,"광장에 모여 다시 서명해 주세요.")
		return
	f[C.TOWN] = -1
	f[C.TASKS] = 0
	if not withdraw:
		f[C.HELD] += 1
		f[C.PARTY_DAY] = c.day()
		f[C.LAST_TOWN] = n
		f[C.LAST_THEME] = f[C.THEME]
		f[C.LAUNCH] = floori(game.calendar.offset())
		for r in doc.shops:
			if r[C.FLAGS]==C.COMPLETE: r[C.REPUTATION] = mini(9999,r[C.REPUTATION]+1)
		c.entry(doc,C.PARTY,n,2,f[C.THEME],f[C.HELD])
	if c.save(p,doc):
		reset_votes()
		game.life.broadcast("준비를 접었어요. 다른 행사를 고를 수 있어요." if withdraw else "제%d회  %s  ·  모든 이웃의 친밀도 +1"%[f[C.HELD],C.PARTY_TITLES[f[C.THEME]]])

func propose(p: int,value: int):
	var c = game.life.commons
	var doc: Dictionary = c.next_doc()
	if value<1 or value>365 or value==doc.date[C.DATE]: return
	if pending[CHOICE]!=value:
		pending[CHOICE] = value
		pending[INVITED] = 0
	pending[INVITED] |= 1<<p
	if pending[INVITED]!=3:
		waiting(p,C.date_text(value)+"을 기념일로 제안했어요. 수첩에서 답해 주세요.")
		return
	doc.date[C.DATE] = value
	if c.save(p,doc):
		reset_votes()
		game.life.broadcast("매년 "+C.date_text(value)+"  ·  우리 둘의 기념일이에요.")

func wish(p: int,j: int):
	if j<0 or j>2 or not vows_now() or not at(p,0): return
	pending[FIRST+p] = j
	if pending[FIRST+1-p]<0:
		waiting(p,"첫 광장에서 소원을 골랐어요. 짝꿍의 소원을 기다려요.")
		return
	if not at(1-p,0):
		pending[FIRST+1-p] = -1
		waiting(p,"둘 다 버들 책거리 광장에 모여 주세요.")
		return
	var c = game.life.commons
	var doc: Dictionary = c.next_doc()
	var d: Array = doc.date
	d[C.TIMES] += 1
	d[C.YEAR] = year()
	d[C.WISH0] = pending[FIRST]
	d[C.WISH1] = pending[SECOND]
	d[C.LAST] = c.day()
	d[C.BELL] = floori(game.calendar.offset())
	c.entry(doc,C.PAIR,today(),2,d[C.WISH0],d[C.WISH1])
	if c.save(p,doc):
		reset_votes()
		game.life.broadcast(C.VOWS[C.season(today())]+"  ·  "+C.WISHES[d[C.WISH0]]+"  ·  "+C.WISHES[d[C.WISH1]])

func act(p: int,a: PackedStringArray):
	if not authority() or not available() or a.size()!=4 or not roads(): return
	if not whole(a[1],0,2) or not whole(a[2],0,365) or a[3]!=str(pending[ID]): return
	var n := int(a[1])
	var j := int(a[2])
	if pending[STAMP]!=0 and pending[STAMP]!=game.life.commons.day():
		reset_votes()
		return
	match a[0]:
		"start": start_event(p,n,j)
		"place": prepare(p,n,j)
		"sign": sign_event(p,n,false)
		"cancel": sign_event(p,n,true)
		"date": propose(p,j)
		"wish": wish(p,j)
		"clear":
			pending[LAUNCH] &= ~(1<<p)
			pending[CANCEL] &= ~(1<<p)
			pending[INVITED] &= ~(1<<p)
			if not pending[INVITED]: pending[CHOICE] = 0
			pending[FIRST+p] = -1
			send()
		"book":
			if n==0 and vows_now() and at(p,0):
				if p==game.my or game.solo: local_dialog(p,select.bind(2))
				else: send({"wishes":1})

func target(p: int) -> Array:
	var c = game.life.commons
	if not roads() or not vacant(p): return []
	var f: Array = c.book().party
	var n: int = f[C.TOWN]
	if n>=0 and near(p,c.square(n),8.5):
		for j in 3:
			if not int(f[C.TASKS])&(1<<j) and at(p,n,C.BOOTHS[j],2.023):
				return [token("place",n,j),TASK[j]]
		if f[C.TASKS]==7 and at(p,n) and not int(pending[LAUNCH])&(1<<p):
			return [token("sign",n),"함께 축제 시작"]
	if vows_now() and at(p,0): return [token("book"),"기념일 소원 고르기"]
	return []

func local_action(p: int,key: String) -> String:
	if key!="grab" or game.life.rigging.armed(p) : return ""
	var command := target(p)
	return command[0] if command and game.life.haul.locate(p,2.151)<0 else ""

func cue(p: int) -> String:
	var command := target(p)
	return "좌클릭  ·  "+command[1] if command else ""

func advance(dt: float):
	if not available() or not game.life.bound: return
	var c = game.life.commons
	var doc: Dictionary = c.book()
	if authority() and pending[STAMP]!=0 and pending[STAMP]!=c.day(): reset_votes()
	if not roads(): return
	if warning!=c.day() and vows_now():
		warning = c.day()
		say(game.my,"오늘은 둘의 기념일  ·  버들 책거리에서 소원을 나눠 보세요.")
	heartbeat += dt
	if heartbeat<.043: return
	heartbeat = .0
	var n: int = c.current
	if n<0 or not c.picked(n) or not c.open(n):
		if not seen.is_empty(): clear_show()
		return
	var f: Array = doc.party
	var d: Array = doc.date
	var elapsed := C.party_age(doc,game.calendar.seconds)
	var wish_time := C.bell_age(doc,game.calendar.seconds)
	var live: bool = n==f[C.LAST_TOWN] and elapsed>=-1. and elapsed<EVENT
	var prep: bool = n==f[C.TOWN]
	var wish_live := n==0 and wish_time>=-1. and wish_time<PROMISE
	var promise := n==0 and (wish_live or vows_now())
	if not (prep or live or promise):
		if not seen.is_empty(): clear_show()
		return
	var type0: int = f[C.LAST_THEME] if live else f[C.THEME] if prep else -1
	var mask: int = 7 if live else f[C.TASKS] if prep else 0
	var season := C.season((int(d[C.LAST])-1)%365+1 if wish_live else today()) if promise else -1
	var status := [n,type0,mask,live,season,wish_live,d[C.WISH0],d[C.WISH1]]
	if status!=seen:
		clear_show()
		seen = status
		var node = game.group(area)
		node.transform = c.pose(n)
		page = StreetParty.new().make(game,node,status)
	if not page.is_empty():
		var dist := here(game.my).distance_to(c.square(n))
		if dist<54.: StreetParty.animate(game,page,dist,maxf(elapsed,.0) if live else -1.,maxf(wish_time,.0) if wish_live else -1.)

func select(index: int):
	panel = index
	show_tab()

func choose_theme(idx: int):
	style = idx
	select(1)

func set_date(txt: String) -> String:
	if txt.length()!=4 or not txt.is_valid_int() or not txt.left(2).is_valid_int() or not txt.right(2).is_valid_int():
		return "네 자리 숫자를 적어 주세요. 4월 9일은 0409예요."
	var value := C.stamp(int(txt.left(2)),int(txt.right(2)))
	if value<1 or txt!=("%04d"%int(txt)): return "달력을 확인해 주세요. 2월은 28일까지예요."
	if value==game.life.commons.book().date[C.DATE]: return "이미 정해 둔 기념일이에요."
	request(token("date",0,value))
	return ""

func edit_date():
	var d := today()
	var month := 0
	while d>C.Days.MONTHS[month]:
		d -= C.Days.MONTHS[month]
		month += 1
	game.life.journal.begin_text("기념일 제안","마을 달력 기준  ·  5월 20일은 0520", "%02d%02d"%[month+1,d],4,set_date)

func vote_card(ui):
	var p: int = game.my
	if ((int(pending[LAUNCH])|int(pending[CANCEL])|int(pending[INVITED]))&(1<<p)) or pending[FIRST+p]>=0:
		ui.card("철회","내가 기다리는 약속","내가 한 제안, 서명과 소원을 거둬요.","철회",request.bind(token("clear")))

func birthday(ui,d: Array):
	var c = game.life.commons
	var p: int = game.my
	var when := C.date_text(d[C.DATE])
	var desc := "두 사람의 동의가 필요해요." if not d[C.DATE] else "매년 "+when+"  ·  함께 기념한 날 %d번"%d[C.TIMES]
	ui.describe("두 사람의 기념일",desc,"실제 생일은 저장하지 않아요. 마을의 같은 날짜에 1년마다 새 소원을 나눌 수 있어요.")
	ui.card("목록","축제와 기념일","마을 달력  ·  "+game.calendar.date_text(),"뒤로",select.bind(0))
	if pending[CHOICE]>0:
		var agreed := (int(pending[INVITED])&(1<<p))!=0
		ui.card("제안","매년 "+C.date_text(pending[CHOICE]),"동의하면 이전 날짜를 바꿔요. 기록은 남아요.","답장 대기" if agreed else "동의하기",Callable() if agreed else request.bind(token("date",0,pending[CHOICE])))
	if vows_now():
		var enough := at(p,0)
		ui.card("광장",C.VOWS[C.season(today())],"버들 책거리 한가운데서 소원을 하나씩 나눠요.","수첩 닫기" if enough else "길 안내",ui.close if enough else ui.route.bind(c.square(0),C.DISTRICTS[0]))
		if enough:
			for j in 3:
				var mine: bool = pending[FIRST+p]==j
				var status := "다른 사람의 소원을 기다려요." if mine else "두 사람의 소원이 모이면 빛의 정원이 열려요."
				ui.card("소원",C.WISHES[j],status,"선택함" if mine else "소원 빌기",Callable() if mine else request.bind(token("wish",0,j)))
	elif d[C.YEAR]==year():
		ui.card("약속","올해의 소원이 이루어졌어요.","다음 해에도 함께해요. 둘의 이야기는 연대기에 남아요.","연대기",game.life.history.all_entries.bind(3))
	elif d[C.DATE]>0:
		ui.card("남음","마을 달력으로 %d일 후"%posmod(int(d[C.DATE])-today(),365),"계절에 따라 광장의 빛과 이름이 바뀌어요.","둘러보기",ui.route.bind(c.square(0),C.DISTRICTS[0]))
	if d[C.TIMES]>0:
		ui.card("추억",C.date_text((int(d[C.LAST])-1)%365+1)+"  ·  마지막 소원",C.WISHES[d[C.WISH0]]+"   /   "+C.WISHES[d[C.WISH1]],"연대기",game.life.history.all_entries.bind(3))
	if d[C.DATE]!=today():
		ui.card("오늘",C.date_text(today()),"오늘 날짜를 기념일로 제안해요.","오늘로",request.bind(token("date",0,today())))
	ui.card("수첩","원하는 날짜로 제안","새 날짜에는 두 사람의 동의가 필요해요.","날짜 입력",edit_date)
	vote_card(ui)

func cards(ui):
	if hint_off(ui): return
	var c = game.life.commons
	var doc: Dictionary = c.book()
	var f: Array = doc.party
	var n: int = f[C.TOWN]
	var p: int = game.my
	if panel==2:
		birthday(ui,doc.date)
		return
	var age := C.party_age(doc,game.calendar.seconds)
	if n<0 and panel==1 and age>=EVENT and f[C.PARTY_DAY]<c.day():
		ui.describe(C.PARTY_TITLES[style],FEAST[style],"입주가 끝난 골목을 선택한 뒤 두 사람이 직접 준비해요.")
		ui.card("목록","다른 행사 고르기","아직 준비를 시작하지 않았어요.","뒤로",select.bind(0))
		for j in 3:
			var okay: bool = C.lit(doc,j) and c.picked(j)
			var next: Callable = request.bind(token("start",j,style)) if okay and roads() else c.show_home.bind(j*2)
			ui.card("개최",C.DISTRICTS[j],"공동 준비비 없음" if okay else "가게가 하나 이상 열려야 해요.","준비 시작" if okay and roads() else "골목 보기",next)
		return
	ui.describe("축제와 기념일","함께 연 축제 %d회   ·   %s   ·   기념일 %s"%[f[C.HELD],game.calendar.date_text(),C.date_text(doc.date[C.DATE])],"축제는 마을 하루에 한 번 열 수 있어요. 떠나 있어도 준비는 사라지지 않아요.")
	var date_here := "오늘이에요!" if vows_now() else C.date_text(doc.date[C.DATE])
	ui.card("둘이","기념일  ·  "+date_here,"같이 날짜를 정하고 계절마다 다른 소원을 나눠요.","기념일",select.bind(2))
	if not roads():
		ui.card("준비","마을에서 열어 주세요.","광장에서 이웃을 만날 수 있어요.","확인",ui.close)
		return
	if n>=0:
		ui.card("행사",C.PARTY_TITLES[f[C.THEME]],C.DISTRICTS[n]+"   ·   준비 %d / 3"%C.bits(f[C.TASKS]),"광장으로",ui.route.bind(c.square(n),C.DISTRICTS[n]))
		for j in 3:
			if int(f[C.TASKS])&(1<<j): continue
			ui.card("준비",TASK[j],AT[j]+"에 다가가서 좌클릭해요.","길 안내",ui.route.bind(c.square(n,C.BOOTHS[j]),TASK[j]))
		if f[C.TASKS]==7:
			var signed0: bool = (int(pending[LAUNCH])&(1<<p))!=0
			var progress := "서명 %d / 2   ·   중앙에 두 사람이 모여 주세요."%C.bits(pending[LAUNCH])
			ui.card("시작","축제를 함께 열어요",progress,"서명 완료" if signed0 else "시작 서명",request.bind(token("sign",n)) if at(p,n) and not signed0 else Callable())
		ui.card("취소","다른 행사로 변경","두 사람 동의 후 취소   ·   서명 %d / 2"%C.bits(pending[CANCEL]),"취소 서명",request.bind(token("cancel",n)))
		vote_card(ui)
	elif age<EVENT:
		ui.card("축제",C.PARTY_TITLES[f[C.LAST_THEME]],"행사 중  ·  %d초 남았어요."%ceili(EVENT-age),"길 안내",ui.route.bind(c.square(f[C.LAST_TOWN]),"축제"))
	elif f[C.PARTY_DAY]>=c.day():
		ui.card("추억","오늘의 행사를 마쳤어요.","이웃과 나눈 시간을 다시 읽어 보세요.","연대기",game.life.history.all_entries.bind(3))
	else:
		for j in 3:
			ui.card("행사",C.PARTY_TITLES[j],FEAST[j],"장소 고르기",choose_theme.bind(j))
	ui.card("골목","다시 열린 골목","상점을 복구하고 새 이웃을 맞아요.","골목 보기",c.back)
