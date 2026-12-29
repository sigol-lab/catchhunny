extends "res://valley/districts.gd"
## No private currency or passive rent. Pay a one-time licence only when
## both the opened store and the actor can be independently verified.
const TASK := ["잔해 치우기","창틀 받치기","두꺼비집 올리기"]
var selection := -1
var history_clock := .0
var walking := preload("res://valley/patrons.gd").new()

func begin():
	super.begin()
	selection = -1
	history_clock = .0
	walking.reset()

func stop():
	walking.reset()
	super.stop()

func mount(s):
	super.mount(s)
	walking.reset()

func peer_left(_p: int):
	if authority(): checkpoint_now()

func entry(doc: Dictionary,what: int,key: int,actor: int,val:=0,extra:=0):
	var events: Array = doc.log
	var now := [day(),floori(game.calendar.offset()),what,key,actor,val,extra]
	# Catch-up clocks and host swaps may move a few frames backwards.
	if events and events[0][0]*2400+events[0][1]>now[0]*2400+now[1]:
		now[0] = events[0][0]
		now[1] = events[0][1]
	if not row_ok(now,C.LOG_ROW): return
	events.push_front(now)
	if events.size()>C.LIMIT: events.resize(C.LIMIT)

func next_doc() -> Dictionary:
	var doc := book().duplicate(true)
	if record().is_empty() and game.life.history: game.life.history.baseline(doc)
	return doc

func checkpoint_now():
	if not authority() or not available() or not game.online or not game.life.bound: return
	var doc := next_doc()
	var dirty := snapshot_loads(doc) if roads() else false
	if game.life.history and game.life.history.changes(doc): dirty = true
	if dirty: save(0,doc)

func click_tag(op: String,k: int,value:=-1) -> String:
	return "%s/%d/%d/%d"%[op,k,value,rev()]

func start(k: int,p: int):
	var n := C.district(k)
	if not picked(n) or not nearby(k,p,C.BOARD,3.77) or row(k)[C.FLAGS]==C.COMPLETE: return
	if book().work[0]>=0:
		say(p,"자재가 나간 곳이 있어요. 복구를 마치거나 묶인 짐을 풀고 반납해 주세요.")
		return
	var doc := next_doc()
	doc.plots[n] = choices[n]
	doc.work = [k,doc.work[1]+1]
	doc.shops[k][C.ACTORS] |= 1<<p
	var frame := pose(n)
	for j in 3:
		var spot := C.original(k,choices[n],j)
		if not free_pallet(k,j,spot):
			say(p,"가운데 자재 받침 근처에 차나 짐이 있어요.")
			return
		doc.loads[j] = C.pose(spot,frame.basis.get_euler().y)
	if save(p,doc):
		ready()
		game.life.broadcast(C.ABANDONED[k]+" 복구 시작  ·  골목 안쪽에 자재가 왔어요.")

func free_pallet(k: int,j: int,at: Vector3) -> bool:
	var h = game.life.haul
	var dim: Vector3 = C.CRATES[C.box_model(j,k)][1]
	for t in h.units:
		var ob = h.body(t)
		if t==C.FIRST+j or not ob: continue
		if Shape.overlap(at,dim,.0,ob.position,h.units[t].size,ob.rotation.y,.053): return false
	for p in 2:
		if near(p,flat(at),.42+dim.x*.5): return false
	var s = game.street()
	for r in s.rigs:
		if not r.visible or not r.available: continue
		var car: Node3D = s.road_body(r)
		if L.intersects(flat(at),Vector2(dim.x,dim.z)*.5,.0,s.map_point(car.position),Vector2(r.spec[0],r.spec[1])*.5,car.rotation.y): return false
	return true

func pause(k: int,p: int):
	if book().work[0]!=k or not nearby(k,p,C.BOARD,4.13): return
	for j in 3:
		if secured(C.FIRST+j):
			say(p,"들고 있거나 고정한 자재를 먼저 내려놓아 주세요.")
			return
	var doc := next_doc()
	doc.work = [-1,doc.work[1]+1]
	if save(p,doc):
		ready()
		game.life.broadcast("남는 자재만 회수했어요. 끝낸 공정은 그대로예요.")

func restore(k: int,p: int,j: int):
	if j<0 or j>=3 or book().work[0]!=k or not vacant(p) or secured(C.FIRST+j): return
	if int(row(k)[C.FLAGS])&(8<<j): return
	var doc := next_doc()
	var n := C.district(k)
	var at := C.original(k,choices[n],j)
	if not free_pallet(k,j,at):
		say(p,"자재가 놓일 자리를 먼저 비워 주세요.")
		return
	doc.loads[j] = C.pose(at,pose(n).basis.get_euler().y)
	if save(p,doc):
		game.life.haul.erase(C.FIRST+j)
		timers[j] = 0.
		ready()
		say(p,"자재를 원래 받침으로 옮겼어요.")

func rebuild(k: int,p: int,j: int):
	if book().work[0]!=k or j<0 or j>=3 or not nearby(k,p,C.WORK[j],2.426): return
	if int(row(k)[C.FLAGS])&(1<<j): return
	var doc := next_doc()
	doc.shops[k][C.FLAGS] |= 1<<j
	doc.shops[k][C.ACTORS] |= 1<<p
	if save(p,doc):
		var flags: int = doc.shops[k][C.FLAGS]
		game.life.broadcast("%s  ·  %s  %d / 6"%[C.STORES[k],TASK[j],C.bits(flags)])
		game.life.update_ui = .0
		ready()

func cut_ribbon(k: int,p: int):
	if book().work[0]!=k or int(row(k)[C.FLAGS])!=C.ALL or not nearby(k,p,C.BOARD,3.82): return
	var doc := next_doc()
	doc.work = [-1,doc.work[1]+1]
	var data: Array = doc.shops[k]
	data[C.FLAGS] = C.COMPLETE
	data[C.ACTORS] |= 1<<p
	data[C.OPEN_DAY] = day()
	data[C.REPUTATION] = 1
	entry(doc,C.BUILT,k,2 if data[C.ACTORS]==3 else p,data[C.COLOR0],C.stars(doc))
	if save(p,doc):
		ready()
		game.life.broadcast(C.PEOPLE[k]+" 입주  ·  "+C.STORES[k]+" 문을 열었어요!")

func paint(k: int,p: int,value: int):
	if value<0 or value>=C.TONES.size() or not nearby(k,p,C.BOARD,7.548): return
	var doc := next_doc()
	var r: Array = doc.shops[k]
	if r[C.COLOR0]==value or (r[C.FLAGS]!=C.COMPLETE and doc.work[0]!=k): return
	r[C.COLOR0] = value
	if r[C.FLAGS]==C.COMPLETE: entry(doc,C.CHANGE,k,p,value)
	if save(p,doc): ready()

func open_business(k: int,p: int):
	if not nearby(k,p,C.STAND,5.061) or row(k)[C.FLAGS]!=C.COMPLETE or row(k)[C.LICENSE]: return
	var doc := next_doc()
	var r: Array = doc.shops[k]
	r[C.LICENSE] = 1
	r[C.REPUTATION] = mini(9999,r[C.REPUTATION]+1)
	entry(doc,C.LEASE,k,p,C.FEE[k])
	if save(p,doc,"license",k,C.BRANDS[k]+" · 제휴",-C.FEE[k]):
		ready()
		game.life.broadcast(C.STORES[k]+"와 제휴했어요. 영업대에서 손님을 맞아 주세요.")

func owner_here(k: int,p: int) -> bool:
	return nearby(k,p,C.STAND,4.545) and row(k)[C.FLAGS]==C.COMPLETE

func serve(k: int,p: int):
	if not owner_here(k,p) or not arrives(k): return
	var doc := next_doc()
	var r: Array = doc.shops[k]
	r[C.SERVED] += 1
	r[C.SELL_DAY] = day()
	r[C.REPUTATION] = mini(9999,r[C.REPUTATION]+2)
	if r[C.SERVED]==1: entry(doc,C.SALE,k,p,C.PROFIT[k])
	if save(p,doc,"serve",k,C.BRANDS[k]+" · 매출",C.PROFIT[k]):
		last_service[k] = game.calendar.seconds
		send({"sale":[k,roundi(game.calendar.offset()*100)]})
		game.life.broadcast("%s  ·  +%d코인  ·  오늘의 주문을 마쳤어요."%[C.BRANDS[k],C.PROFIT[k]])

func speak(k: int,p: int):
	if not owner_here(k,p): return
	if row(k)[C.LAST_TALK]<day():
		var doc := next_doc()
		var r: Array = doc.shops[k]
		r[C.LAST_TALK] = day()
		r[C.REPUTATION] = mini(9999,r[C.REPUTATION]+1)
		if not save(p,doc): return
	# The journal is local to its reader. The other person can continue
	# working, navigating or talking to a different resident.
	if p==game.my or game.solo: local_dialog(p,show_home.bind(k))
	else: send({"visit":k})

func question(k: int,p: int,answer: int):
	if answer not in [0,1] or not owner_here(k,p): return
	var chapter: int = row(k)[C.CHAPTER]
	if chapter>=3 or C.HEARTS[chapter]>row(k)[C.REPUTATION]: return
	var doc := next_doc()
	var r: Array = doc.shops[k]
	r[C.CHAPTER] += 1
	r[C.ANSWERS] |= answer<<chapter
	r[C.REPUTATION] = mini(9999,r[C.REPUTATION]+1)
	if r[C.CHAPTER]==3: r[C.FAVOUR] = 1
	entry(doc,C.STORY,k,p,chapter,answer)
	if save(p,doc):
		ready()
		var reply: String = C.EPILOGUE[k][answer] if chapter==2 else C.STORIES[k][chapter][1+answer]+"  ·  좋은 생각이야!"
		game.life.broadcast(C.PEOPLE[k]+"  ·  "+reply)

func read(d: Dictionary):
	if authority(): return
	if number(d.get("visit"),0,5):
		var k := int(d.visit)
		if roads() and near(game.my,go(k,C.STAND),6.): show_home(k)
	if row_ok(d.get("sale"),[[0,5],[0,240000]]):
		var t: float = game.calendar.seconds-game.calendar.offset()+d.sale[1]*.01
		if absf(t-game.calendar.seconds)<14.: last_service[int(d.sale[0])] = t

func act(p: int,a: PackedStringArray):
	if not authority() or not roads() or not available() or a.size()!=4: return
	if not whole(a[1],0,5) or not whole(a[2],-1,7) or a[3]!=str(rev()): return
	var k := int(a[1])
	var j := int(a[2])
	if not picked(C.district(k)) or not vacant(p): return
	match a[0]:
		"start": start(k,p)
		"pause": pause(k,p)
		"return": restore(k,p,j)
		"rebuild": rebuild(k,p,j)
		"finish": cut_ribbon(k,p)
		"paint": paint(k,p,j)
		"license": open_business(k,p)
		"serve": serve(k,p)
		"talk": speak(k,p)
		"answer": question(k,p,j)

func closest_target(p: int,key: String) -> Array:
	if not roads() or not vacant(p): return []
	var n := district_at(p,22.)
	if n<0 or not open(n): return []
	for k in range(2*n,2*n+2):
		if row(k)[C.FLAGS]==C.COMPLETE:
			if not owner_here(k,p): continue
			if arrives(k) and key!="strap": return [click_tag("serve",k),"좌클릭  ·  "+C.LABELS[k]+"    Q  ·  대화"]
			return [click_tag("talk",k),"좌클릭  ·  "+C.PEOPLE[k]+"와 이야기"]
		if key=="strap": continue
		if book().work[0]==k:
			for j in 3:
				if int(row(k)[C.FLAGS])&(1<<j): continue
				if nearby(k,p,C.WORK[j],2.271): return [click_tag("rebuild",k,j),"좌클릭  ·  "+TASK[j]]
			if row(k)[C.FLAGS]==C.ALL and nearby(k,p,C.BOARD,3.651): return [click_tag("finish",k),"좌클릭  ·  "+C.STORES[k]+" 문 열기"]
		elif nearby(k,p,C.BOARD,3.426):
			return [click_tag("start",k),"좌클릭  ·  "+C.ABANDONED[k]+" 복구 시작"]
	return []

func cue(p: int) -> String:
	var target := closest_target(p,"grab")
	return target[1] if target else ""

func local_action(p: int,key: String) -> String:
	if key not in ["grab","strap"] or not roads() or game.life.rigging.armed(p): return ""
	var target := closest_target(p,key)
	return target[0] if target and game.life.haul.locate(p,2.151)<0 else ""

func show_home(k: int):
	selection = k
	show_tab()

func advance(dt: float):
	if not available() or not game.life.bound: return
	if roads():
		drive(dt)
		walking.advance(self,dt)
	history_clock += dt
	if authority() and history_clock>=8.:
		history_clock = .0
		checkpoint_now()

func back():
	selection = -1
	show_tab()

func page(ui,k: int):
	var p: int = game.my
	var r := row(k)
	var n := C.district(k)
	var flag: int = r[C.FLAGS]
	var active: bool = book().work[0]==k
	var here0 := open(n)
	var head: String = C.STORES[k] if flag==C.COMPLETE else C.ABANDONED[k]
	var pct: String = "입주 완료" if flag==C.COMPLETE else "복구 %d / 6"%C.bits(flag)
	ui.describe(head,C.DISTRICTS[n]+"   ·   "+pct+"   ·   "+C.PEOPLE[k]+"의 "+C.STORES[k],"표시를 따라 매장을 찾아가세요. 복구 자재는 공동 작업장에서 무료로 빌려 줘요.")
	ui.card("목록","골목 %d / 3"%(n+1),"모든 가게와 발전 상태","뒤로",back)
	if not picked(n):
		ui.card("공간","쉴 자리가 모자라요","기존 시설을 보존했어요. 골목에 빈터가 필요해요.","확인",ui.close)
		return
	if not here0:
		ui.card("대기",C.DISTRICTS[n],"이전 거리 개점과 마을 별 %d개가 필요해요."%(n*4),"둘러보기",ui.route.bind(square(n,Vector3(0,0,17.)),C.DISTRICTS[n]))
		return
	if flag==C.COMPLETE:
		resident_cards(ui,k,p)
	else:
		var come: String = "복구 시작" if not active else "개점하기" if flag==C.ALL else "길 안내"
		var select0 := nearby(k,p,C.BOARD,3.77)
		var fn: Callable = ui.route.bind(go(k,C.BOARD),head)
		if select0 and (not active or flag==C.ALL): fn = request.bind(click_tag("finish" if active else "start",k))
		elif not select0: come = "길 안내"
		ui.card("공사","출입구 옆 게시판","근처에서 좌클릭으로 복구를 시작해요.",come,fn)
		if active:
			for j in 3:
				if not flag&(1<<j):
					ui.card("작업",TASK[j],"표시가 있는 곳에 다가가 좌클릭","길 안내",ui.route.bind(go(k,C.WORK[j]),TASK[j]))
			ui.card("인계","점포 앞 금빛 선","고정과 줄을 풀고 자재를 한 개씩 놓아요.","길 안내",ui.route.bind(go(k,C.INLET),head))
			for j in 3:
				if flag&(8<<j): continue
				var h = game.life.haul
				var b = h.body(C.FIRST+j) if roads() else null
				var pos := flat(b.position) if b else flat(C.position(book().loads[j]))
				var crate: Array = C.CRATES[C.box_model(j,k)]
				ui.card("짐",crate[0],"%d kg  ·  담장 안쪽 자재나 옮긴 짐"%crate[2],"짐 찾기",ui.route.bind(pos,crate[0]))
				if b and not secured(C.FIRST+j) and b.position.distance_to(C.original(k,choices[n],j))>3.5:
					ui.card("회수",crate[0],"미완료 자재 하나를 처음 자리로 옮겨요.","원위치",request.bind(click_tag("return",k,j)))
			ui.card("잠시","쓰지 않은 자재 반납","완료된 작업은 남아요. 게시판 근처에서 가능해요.","반납",request.bind(click_tag("pause",k)) if select0 else Callable())
	if active or flag==C.COMPLETE:
		ui.card("외벽",C.PAINTS[r[C.COLOR0]],"건물 가까이에서 다음 색 고르기","색 바꾸기",request.bind(click_tag("paint",k,(int(r[C.COLOR0])+1)%8)) if nearby(k,p,C.BOARD,7.548) else Callable())
	ui.card("사진","같은 자리, 다른 골목","처음의 모습과 현재를 나란히 비교해요.","비교 보기",game.life.history.compare.bind(n))

func resident_cards(ui,k: int,p: int):
	var data := row(k)
	var talking := owner_here(k,p)
	var known: int = data[C.CHAPTER]
	var rep: int = data[C.REPUTATION]
	var line: String = C.LIVELINESS[known]+"  ·  친밀도 %d"%rep
	ui.card("이웃",C.PEOPLE[k],line,"인사하기" if talking else "찾아가기",request.bind(click_tag("talk",k)) if talking else ui.route.bind(go(k,C.STAND),C.PEOPLE[k]))
	if known>=3:
		ui.card("추억",C.TOKEN[k],C.EPILOGUE[k][(int(data[C.ANSWERS])>>2)&1],"대화 기록",game.life.history.remember.bind(k))
	elif talking and rep>=C.HEARTS[known]:
		var q: Array = C.STORIES[k][known]
		ui.card("대화",C.PEOPLE[k]+"의 이야기  "+str(known+1),q[0],"",Callable())
		ui.card("선택",q[1],q[2],"답장 고르기",game.life.history.dialog.bind(k))
	else:
		ui.card("대화","다음 이야기","인사·영업·축제로 친밀도 %d 달성 후 대화"%C.HEARTS[known],"이야기",game.life.history.remember.bind(k))
	if not data[C.LICENSE]:
		ui.card("제휴",C.BRANDS[k],"한 번만 지불  ·  매장 근처에서 제휴","%d코인"%C.FEE[k],request.bind(click_tag("license",k)) if nearby(k,p,C.STAND,5.061) else Callable())
	else:
		var income: String = "누적 %d회  ·  건당 %d코인"%[data[C.SERVED],C.PROFIT[k]]
		var caption: String = "오늘 완료" if data[C.SELL_DAY]==day() else "응대" if arrives(k) else "손님 오는 중"
		ui.card("영업",C.BRANDS[k],income,caption,request.bind(click_tag("serve",k)) if talking and arrives(k) else Callable())
		ui.card("주문",C.LABELS[k],"마을 하루에 한 번 손님이 오면 카운터에서 좌클릭","길 안내",ui.route.bind(go(k,C.STAND),C.STORES[k]))

func cards(ui):
	if hint_off(ui): return
	if selection>=0:
		page(ui,selection)
		return
	var d := book()
	ui.describe("다시 열린 골목","입주 %d / 6   ·   마을 별 %d / 24   ·   수리, 첫 매출과 우정으로 별을 모아요."%[C.stops(d),C.stars(d)],"폐건물의 왼쪽 게시판 근처에서 좌클릭으로 복구를 시작해요.")
	var source := [0,1,2,3,4,5]
	if d.work[0]>=0:
		source.erase(d.work[0])
		source.push_front(d.work[0])
	for k in source:
		var r := row(k)
		var n := C.district(k)
		var complete: bool = r[C.FLAGS]==C.COMPLETE
		var intro: String = C.STORES[k] if complete else C.ABANDONED[k]
		var mark := "대기" if not open(n) else "입주" if complete else "공사" if k==d.work[0] else "빈집"
		var line: String = C.DISTRICTS[n]+"  ·  "+(C.PEOPLE[k] if complete else C.STORES[k])
		if mark=="대기": line += "  ·  별 %d개"%[n*4]
		ui.card(mark,intro,line,"살펴보기",show_home.bind(k))
	ui.card("축제","둘이 만드는 행사","같이 준비하고 주민을 초대해요.","축제와 기념일",game.life.gather.show_tab)
	ui.card("기록","우리 마을 연대기","입주, 집과 차량, 가게 변화를 한눈에","연대기",game.life.history.show_tab)
