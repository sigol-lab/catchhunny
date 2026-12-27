extends "res://village/chapter.gd"
## A fixed-size, two-player trip log. The balances and finished contracts
## always come from the ledger. Sampling and impact hooks run on the host.
const V = preload("res://jobs/vehicle_art.gd")
const Fleet = preload("res://village/fleet.gd")
const Jobs = preload("res://jobs/manifest.gd")
const Days = preload("res://village/calendar.gd")
const FIRST := ["의뢰를 처음 마친 날","데이트 도장 하나","첫 반려동물을 맞은 날","함께 1 km를 달렸어요","첫 길거리 도움","첫 여행 도장","처음으로 차가 뒤집힌 날","열 번째 의뢰","50번째 의뢰","100번째 의뢰"]
const MILES := [1,7,30,50,100,365]
const GIFTS := ["첫날의 둥지","노란 수선화","달빛 풍차","산호빛 하트","파란 픽업","둘만의 별"]
const MAX := 2147483647
enum { PUNCH, GLASS, ROLL, BILL, MODEL, DATE }
var current := {}
var visitor := {}
var visitor_rev := -1
var prior := [0,0]
var prev := [Vector3.ZERO,Vector3.ZERO]
var rem := PackedFloat64Array()
var last_d := 0.
var pending := false
var changed := false
var active := false
var send_at := 0.
var known := 0
var old_amount := -1
var old_rev := -1
var old_rows := -1
var first_fee := ""
var last_check := 0.
var awards: Node3D
var featured := -1

static func valid(v) -> bool:
	if not v is Dictionary or v.size()!=4 or not number(v.get("g"),0,63): return false
	if not ints(v.get("m"),25,0,MAX) or not ints(v.get("n"),6,0,MAX) or not ints(v.get("f"),10,0,3650000): return false
	return v.n[MODEL]<25 and v.n[DATE]<=3650000 and ((v.n[BILL]==0 and v.n[DATE]==0 and v.n[MODEL]==0) or (v.n[BILL]>0 and v.n[DATE]>0))

static func empty() -> Dictionary:
	var row := {"n":[0,0,0,0,0,0],"g":0,"f":[0,0,0,0,0,0,0,0,0,0],"m":[]}
	row.m.resize(25)
	row.m.fill(0)
	return row

func day() -> int:
	return clampi(1+floori(game.calendar.seconds/Days.PERIOD),1,3650000)

func begin():
	current = game.life.state().get("diary",empty()).duplicate(true)
	visitor.clear()
	visitor_rev = -1
	prior.fill(0)
	rem.resize(25)
	rem.fill(0.)
	last_d = 0.
	send_at = 0.
	old_rows = -1
	old_amount = -1
	first_fee = ""
	old_rev = -1
	last_check = 0.
	known = 0
	active = true
	pending = false
	changed = false
	# A town imported from a previous edition has no exact in-game dates
	# for old events. Never assign them a new one on the first login.
	if authority():
		known = achievements()
		old_amount = game.book.standings().count
		old_rev = int(game.life.state().get("rev",0))

func stop():
	if active:
		flush()
		game.album.wall.reset()
	active = false
	if is_instance_valid(awards): awards.queue_free()
	awards = null
	current = {}
	visitor = {}
	prior.fill(0)
	featured = -1
	super.stop()

func peer_left(_p: int):
	if active:
		flush()
		game.album.wall.reset()
	prior.fill(0)

func enabled() -> bool:
	return active and authority() and game.life.bound and game.online and game.life.edition>=19

func journal() -> Dictionary:
	if authority() and active: return current
	var d: Dictionary = game.life.state()
	if visitor_rev==int(d.get("rev",0)) and not visitor.is_empty(): return visitor
	return d.diary if d.has("diary") else empty()

func dirty():
	pending = true
	changed = true

func add(k: int):
	if not enabled(): return
	current.n[k] = mini(MAX,current.n[k]+1)
	dirty()
	if k==ROLL and current.n[k]==1: mark(6)

func impact(model: int,speed: float):
	if not enabled() or model<0 or model>=25 or absf(speed)<5.2 or not is_finite(speed): return
	# No transaction. The workshop quotes labour and a fraction of the
	# catalogue price. Repeated contacts only change the single maximum.
	var amount := roundi((55.+maxi(410,Fleet.PRICES[model])*.28)*pow(clampf(absf(speed)/18.,.19,3.),1.6))
	if amount<=current.n[BILL]: return
	current.n[BILL] = amount
	current.n[MODEL] = model
	current.n[DATE] = day()
	dirty()

func mark(i: int):
	if known&(1<<i) or current.f[i]!=0: return
	known |= 1<<i
	current.f[i] = day()
	dirty()

func achievements() -> int:
	var s: Dictionary = game.life.state()
	var count: int = game.book.standings().count
	var flags := 0
	var conditions := [count>=1,int(s.get("datebook",0))!=0,s.get("pets",{}).get("r",[]).any(func(p): return not p.is_empty()),metres(current.m)>=1000,metres(s.get("aids",[]))>0,int(s.get("travel",0))>0,current.n[ROLL]>0,count>=10,count>=50,count>=100]
	for i in conditions.size():
		if conditions[i]: flags |= 1<<i
	return flags

func changed_milestones():
	var rev := int(game.life.state().get("rev",0))
	var count: int = game.book.standings().count
	if rev==old_rev and count==old_amount: return
	old_rev = rev
	old_amount = count
	var flags := achievements() & ~known
	for i in FIRST.size():
		if flags&(1<<i): mark(i)

func flush() -> bool:
	if not enabled(): return false
	changed_milestones()
	if not pending: return true
	var data: Dictionary = game.life.state().duplicate()
	data.diary = current.duplicate(true)
	if not game.life.commit(0,data): return false
	changed = false
	pending = false
	return true

func pack() -> Dictionary:
	if not pending or not active: return {}
	return {"r":int(game.life.state().get("rev",0)),"live":current}

func read(doc: Dictionary):
	if doc.get("wall")==true:
		game.album.wall.next = 0
		return
	if not number(doc.get("r"),0,MAX) or doc.r!=int(game.life.state().get("rev",0)) or not valid(doc.get("live")): return
	game.life.restore_numbers(doc.live)
	visitor = doc.live
	visitor_rev = int(doc.r)

func advance(dt: float):
	if not active: return
	last_check -= dt
	if last_check<=0.:
		last_check = .38
		if game.job==game.Job.HOME and is_instance_valid(game.home.space):
			var bits := int(journal().g)
			if not is_instance_valid(awards) or bits!=featured: decorate(bits)
	if not enabled(): return
	last_d += dt
	if last_d<.14: return
	var delta := last_d
	last_d = 0.
	for p in 2: sample(p,delta)
	changed_milestones()
	if not game.solo:
		send_at -= delta
		if pending and send_at<=0. and (changed or old_rev!=visitor_rev):
			send()
			changed = false
			visitor_rev = old_rev
			send_at = 4.

func sample(p: int,dt: float):
	var u = game.current(p)
	if not u.seat[p] or not u.mounted_driver(p) or game.life.voyage.ferry.travelling(p):
		prior[p] = 0
		return
	var body: Node3D = u.mounted_body(p)
	if not is_instance_valid(body) or not body.is_inside_tree():
		prior[p] = 0
		return
	var at := body.global_position
	var id := body.get_instance_id()
	if prior[p]==id and at.is_finite() and dt<=.36:
		var length := at.distance_to(prev[p])
		# Reject teleports, site re-basing and recovery to a checkpoint.
		if length>.009 and length<.25+dt*57.:
			var k: int = V.PICKUP if body==u.truck else body.kind
			if k>=0 and k<25:
				rem[k] += length
				var n := floori(rem[k])
				if n>0:
					rem[k] -= n
					current.m[k] = mini(MAX,current.m[k]+n)
					if not (known&8) and metres(current.m)>=1000: mark(3)
					dirty()
	prior[p] = id
	prev[p] = at

func act(p: int,a: PackedStringArray):
	if a.size()==1 and a[0]=="wall" and enabled():
		if p==1: game.album.wall.next = 0
		else: send({"wall":true})
		return
	if not enabled() or a.size()!=2 or a[0]!="gift" or not a[1].is_valid_int(): return
	var j := int(a[1])
	if j<0 or j>=MILES.size() or day()<MILES[j] or current.g&(1<<j): return
	current.g |= 1<<j
	dirty()
	if flush(): game.life.broadcast("마당 간판 위에 놓았어요  ·  "+GIFTS[j])
	else: current.g &= ~(1<<j)

func accept(i: int):
	game.life.ask("diary/gift/"+str(i))

static func metres(values: Array) -> int:
	var n := 0
	for v in values: n += int(v)
	return n

func earliest() -> String:
	var rows: Array = game.book.data.rows
	if old_rows==rows.size(): return first_fee
	old_rows = rows.size()
	if not first_fee.is_empty(): return first_fee
	for j in range(old_rows-1,-1,-1):
		var row: Array = rows[j]
		if row[3]<=0: continue
		var name0: String = row[2].get_slice(" · 빠른 완료 +",0)
		var i := Jobs.TITLE.find(name0)
		if i>=0 and Jobs.REWARD[i]>0:
			first_fee = row[0].left(10)+"  ·  "+name0
			break
	return first_fee

static func stamp(value: int) -> String:
	var m := 0
	var d := (value-1)%365
	while d>=Days.MONTHS[m]:
		d -= Days.MONTHS[m]
		m += 1
	return "%d년차 %d월 %d일"%[(value-1)/365+1,m+1,d+1]

func jump(index: int):
	var ui = game.life.journal
	ui.offset = index
	ui.refresh()

func photos():
	game.life.journal.close()
	game.album.toggle()

func cards(ui):
	var data := journal()
	var company = game.book.standings()
	var n := day()
	var aids := metres(game.life.state().get("aids",[]))
	for k in [12,13,55,56,58]: aids += int(company.history.get(k,0))
	var best := int(data.m.max())
	var fav: String = V.NAMES[data.m.find(best)] if best>0 else "첫 드라이브 전"
	var a: Array = data.n
	ui.describe("우리가 보낸 %d일"%n,game.calendar.date_text()+"  ·  주행과 사고는 1.9부터 두 사람이 함께 쌓은 기록이에요.","하루는 마을 시간으로 40분이에요. 선물은 언제든 받을 수 있어요.")
	ui.card("일","의뢰 %d건  ·  매출 %s 코인"%[company.count,str(company.gross)],"빠른 완료 %d번   /   구조 의뢰와 길거리 도움 %d번"%[company.fast,aids],"첫날부터",jump.bind(3))
	ui.card("길","누적 %.2f km  ·  가장 많이 탄 차"%[metres(data.m)*.001],fav+("   /   %.2f km"%(best*.001) if best else ""),"차량별 기록",jump.bind(6))
	ui.card("쿵","주먹 %d번  ·  깨진 차창 %d장  ·  전복 %d번"%[a[PUNCH],a[GLASS],a[ROLL]],("%s %s  ·  최고 수리 견적 %d코인"%[stamp(a[DATE]),V.NAMES[a[MODEL]],a[BILL]]) if a[BILL] else "아직 큰 사고가 없어요.","차감 없음")
	var wait := 0
	for k in MILES.size():
		if n>=MILES[k] and not data.g&(1<<k): wait += 1
	ui.card("함께","기념일 선물","집 앞 간판에 놓을 작은 기념품  ·  받을 선물 %d개"%wait,"선물 보러 가기",jump.bind(1))
	for i in 4: gift_card(ui,data,n,i)
	for i in [4,5]: gift_card(ui,data,n,i)
	ui.card("사진","기억하고 싶은 한 장","내 사진으로 달력을 만들거나 둘이 볼 액자에 걸어요.","앨범 열기",photos)
	ui.card("거리","운전한 차 %d종"%data.m.filter(func(m): return m>0).size(),"두 사람이 한 차에 탔을 때 거리는 한 번만 올라요.","주행 내역",jump.bind(6))
	var events := []
	for j in FIRST.size():
		if data.f[j]>0: events.append([data.f[j],j])
	events.sort_custom(func(x,y): return x[0]<y[0] or (x[0]==y[0] and x[1]<y[1]))
	var first := earliest()
	ui.card("시작","심부름센터 문을 연 날","낡은 창고와 중고 픽업 한 대로 시작했어요.","1월 1일")
	if first.is_empty():
		ui.card("처음","첫 의뢰비","가계부에 첫 매출이 생기면 이곳에 남아요.","가계부")
	else: ui.card("처음","첫 의뢰비",first,"가계부 기록")
	for e in events:
		ui.card("기억",FIRST[e[1]],stamp(e[0]),"함께 %d일"%e[0])
	for j in range(10-events.size()):
		ui.card("··","빈 페이지","새로운 추억이 생기면 이곳에 날짜가 남아요.","기다리는 중")
	var order := range(25)
	order.sort_custom(func(x,y): return data.m[x]>data.m[y] or (data.m[x]==data.m[y] and x<y))
	for j in order:
		if data.m[j]>0: ui.card("주행",V.NAMES[j],"%.3f km"%(data.m[j]*.001),"운전 기록")
	if best==0: ui.card("주행","첫 드라이브 전","마을과 현장에서 직접 운전한 거리를 기록해요.","한 바퀴")

func gift_card(ui,data: Dictionary,n: int,i: int):
	var taken: bool = data.g&(1<<i)!=0
	var ready: bool = n>=MILES[i] and not taken and game.life.edition>=19
	ui.card(str(MILES[i])+"일",GIFTS[i],"마당의 간판 위에서 만날 수 있어요." if taken else ("두 사람이 함께 기념하는 날이에요." if ready else "함께 %d일을 보내면 열려요."%MILES[i]),"전시 중" if taken else ("받기" if ready else "준비 중"),accept.bind(i) if ready else Callable())

func decorate(bits: int):
	if is_instance_valid(awards): awards.queue_free()
	featured = bits
	awards = game.group(game.home.space.welcome,Vector3(0,2.037,.073))
	awards.name = "Anniversaries"
	if not bits: return
	game.box(awards,Vector3.ZERO,Vector3(3.06,.09,.332),"734e43",.037)
	game.box(awards,Vector3(0,.046,0),Vector3(3.015,.035,.32),"f3d8a1",.015)
	for i in MILES.size():
		if not bits&(1<<i): continue
		var n = game.group(awards,Vector3((i-2.5)*.495,.062,0))
		match i:
			0:
				game.ball(n,Vector3(0,.064,0),Vector3(.411,.127,.285),"b97b44")
				for p in 2:
					game.ball(n,Vector3(p*.184-.092,.149,0),Vector3(.177,.204,.162),game.COATS[p])
					game.ball(n,Vector3(p*.184-.092,.148,.079),Vector3(.07,.049,.045),"ffd88a")
			1:
				game.cylinder(n,Vector3(0,.123,0),.022,.22,"589153")
				game.ball(n,Vector3(.06,.085,0),Vector3(.16,.065,.057),"6b9853").rotation.z = .53
				for j in 6:
					var p := TAU*j/6.
					game.ball(n,Vector3(cos(p)*.084,.26+sin(p)*.084,0),Vector3(.147,.11,.102),"ffda5c").rotation.z = p
				game.ball(n,Vector3(0,.26,.046),Vector3.ONE*.128,"ef8543")
			2:
				game.cylinder(n,Vector3(0,.105,0),.094,.21,"fff0d6")
				for r in [PI/4,-PI/4]: game.box(n,Vector3(0,.229,.081),Vector3(.067,.413,.028),"3d999f",.015).rotation.z = r
				game.ball(n,Vector3(0,.229,.114),Vector3.ONE*.06,"efb25a")
			3:
				for d in [-1,1]:
					game.ball(n,Vector3(d*.062,.172,0),Vector3(.184,.35,.18),"ec6c70").rotation.z = -d*.65
			4:
				game.box(n,Vector3(0,.114,0),Vector3(.41,.096,.154),"459bd2",.023)
				game.box(n,Vector3(-.047,.197,0),Vector3(.177,.131,.137),"a9dae7",.03)
				game.box(n,Vector3(-.047,.267,0),Vector3(.184,.033,.142),"459bd2",.014)
				for d in [-1,1]: game.ball(n,Vector3(d*.126,.063,.007),Vector3(.126,.127,.194),"343947")
			5:
				game.cylinder(n,Vector3(0,.069,0),.06,.137,"c58a53")
				for j in 5:
					var r := TAU*j/5.
					game.ball(n,Vector3(-sin(r)*.076,.215+cos(r)*.076,0),Vector3(.138,.237,.116),"ffd963").rotation.z = r
	game.batch_props(awards)
