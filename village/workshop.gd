extends "res://village/chapter.gd"
const Market = preload("res://village/motor_book.gd")
const Bay = preload("res://village/service_bay.gd")
const Fleet = Market.Fleet
var bay := Bay.new()
var lot := -1
var bid := 0
var waiting := false
var timer := 0.
var epoch := 0
var requested := [-1,-1]
var held := [-1,-1]
var cost := [0,0]
var confirm := ""
var question_until := 0.

func begin():
	lot = -1
	bid = 0
	epoch = 0
	waiting = false
	timer = 0.
	confirm = ""
	requested.fill(-1)
	held.fill(-1)
	cost.fill(0)

func stop():
	bay.close()
	if is_instance_valid(bay.shape): bay.shape.collision_layer = 0
	super.stop()

func mount(s):
	super.mount(s)
	bay.mount(game,s,area)

func data() -> Dictionary:
	return game.life.state().get("market",Market.EMPTY)

func row() -> Array:
	return data().w

func rev() -> int:
	return int(data().v)

func by_desk(p: int) -> bool:
	return game.street() and can_walk(p) and (near(p,Fleet.ENTRY,3.71) or near(p,Market.WORK,9.774))

func lot_id() -> int:
	return int(row()[0]) if not row().is_empty() else -1

func at_lift(p: int) -> bool:
	return can_walk(p) and near(p,Market.WORK,5.38) and lot_id()>=0

func cue(p: int) -> String:
	if requested[p]<0: return ""
	if held[p]<0:
		return "선반   ·   "+Market.PARTS[requested[p]]+"   좌클릭으로 가져오기"
	return Market.METHODS[held[p]]+"   ·   내 색의 표시에서 좌클릭"

func local_action(p: int,key: String) -> String:
	if requested[p]<0 or key!="grab": return ""
	return "hand/%d/%d/%d"%[lot_id(),requested[p],held[p]]

func once(cmd: String,val: int,stamp: int):
	if cmd in ["strip","sell","keep","skip"]:
		var test := cmd+str(stamp)
		if confirm!=test or game.life.pulse>question_until:
			confirm = test
			question_until = game.life.pulse+4.6
			return
		confirm = ""
	game.life.ask(code+"/%s/%d/%d"%[cmd,val,stamp])
	if cmd in ["kit","drop"]: game.life.journal.close()

func label(txt: String,cmd: String) -> String:
	return "한 번 더 확인" if confirm==cmd+str(rev()) and game.life.pulse<question_until else txt

func open():
	game.motor_desk.close()
	game.life.journal.open(game.life.modules.find(self))

func cards(ui):
	var p: int = game.my
	var d := data()
	var w: Array = d.w
	var info := "수리 후 A·B칸에서 꺼내거나 장터에 판매할 수 있어요."
	var here0 := by_desk(p)
	if game.life.edition<17:
		ui.describe("다음 경매 준비 중","중고차 거래는 1.7 마을에서 열려요.","기존 딜러의 차는 계속 이용할 수 있어요.")
		return
	ui.describe("토크의 차고   ·   %d 코인"%game.book.data.cash,"A·B칸 사이의 노란 작업선에서 수리해요. 진단 전까지 차량 상태는 비밀이에요.",info)
	if not here0:
		ui.card("위치","차량 딜러 토크","직접 찾아가서 입찰하고 차를 살펴보세요.","길 찾기",ui.route.bind(Fleet.ENTRY,"토크의 차고"))
	if w.is_empty():
		if lot>=0:
			var item_name: String = Market.Car.NAMES[Market.kind(lot)]
			var leading := bid>=Market.reserve(lot) and not waiting
			var msg := "토크가 입찰을 받고 있어요." if waiting else "낙찰 대기 중 · 결제할 때 공용 코인이 나가요." if leading else "마을 손님이 5코인을 더 불렀어요."
			var amount := bid if leading else bid+5
			var cmd := "buy" if leading else "bid"
			ui.card("응찰",item_name+"   ·   현재 %d 코인"%bid,msg,("낙찰 %d"%bid if leading else "+5 입찰 %d"%amount) if not waiting else "응찰 확인 중",once.bind(cmd,lot,epoch) if here0 and not waiting else Callable())
			ui.card("중지","이 입찰을 접기","경매대금은 차가 들어올 때만 나가요.","입찰 취소",once.bind("leave",lot,epoch) if here0 else Callable())
		else:
			for i in 3:
				var item := int(d.n)*3+i
				var id := Market.kind(item)
				var name0: String = Market.Car.NAMES[id]
				var km := 30000+(item*13743+1887)%194449
				ui.card("0%d"%(i+1),"%s     %d km"%[name0,km],"시작가 %d 코인    ·    신차 %d 코인    ·    고장 미확인"%[Market.opening(item),Fleet.PRICES[id]],"입찰 시작",once.bind("bid",item,epoch) if here0 else Callable())
			ui.card("다음","다음 세 대 보기","이번 경매는 마감해요. 참가비는 없어요.",label("매물 교체","skip"),once.bind("skip",0,rev()) if here0 else Callable())
	else:
		var model := Market.kind(int(w[0]))
		var idtext: String = Market.Car.NAMES[model]
		var state0 := "고장 미확인" if not int(w[3]) else "주행 준비 완료" if not int(w[2]) else "정비 필요"
		if requested[p]>=0:
			ui.card("부품",Market.METHODS[requested[p]],"노란 정비대 옆 청록색 선반에서 가져온 뒤 표시된 곳으로 가세요.","작업 취소",once.bind("drop",0,rev()))
		ui.card("진단",idtext+"   ·   "+state0,"낙찰 %d 코인    ·    완전 수리 후 %d 코인"%[w[1],Fleet.PRICES[model]*69/100],"진단하기" if not w[3] else "진단 완료",once.bind("peek",0,rev()) if at_lift(p) and not w[3] else Callable())
		if w[3]:
			for k in 8:
				if not int(w[2])&(1<<k): continue
				var used: bool = int(d.s[k])>0
				var desc: String = Market.METHODS[k]+"   ·   "+("재생 부품 사용" if used else "%d 코인"%Market.PRICES[k])
				var ready: bool = here0 and requested[1-p]!=k and requested[p]<0
				ui.card("수리",Market.PARTS[k],desc,"부품 준비" if ready else "작업 중" if requested.has(k) else "대기",once.bind("kit",k,rev()) if ready else Callable())
		else: ui.card("위치","차체 점검","리프트에 올라간 차의 옆으로 걸어오세요.","길 찾기",ui.route.bind(Market.WORK+Vector2.LEFT*2.28,"정비대"))
		if not w[2]:
			var have: bool = game.street() and (game.street().purchases&(1<<model))!=0
			ui.card("보관","공동 차고에 등록","등록한 차는 토크에게 이야기해서 꺼내요.",label("등록","keep") if not have else "보유 중",once.bind("keep",model,rev()) if here0 and not have else Callable())
		var free: bool = here0 and requested==[-1,-1]
		ui.card("판매","%d 코인"%Market.exit_price(w),"수리하지 않은 채로 넘기면 낙찰가의 40%만 받아요.",label("판매","sell"),once.bind("sell",0,rev()) if free else Callable())
		ui.card("분해","멀쩡한 부품만 회수","차체는 사라져요. 부위마다 다섯 개까지 비축해요.",label("해체","strip"),once.bind("strip",0,rev()) if free else Callable())
	for j in 2:
		var labels := PackedStringArray()
		for k in range(4*j,4*j+4): labels.append("%s %d"%[Market.PARTS[k],d.s[k]])
		ui.card("선반","재생 부품   ·   %d / 2"%(j+1),"    ".join(labels),"공용")
	ui.card("기록","지금까지 %d대 판매"%d.sold,"차고의 매출과 정비비는 공용 가계부에 남아요.","꾸미기",jump_tuning)

func jump_tuning():
	if game.life.registry.has("tune"): game.life.journal.select(game.life.modules.find(game.life.registry.tune))

func act(p: int,a: PackedStringArray):
	if game.life.edition<17 or not game.street() or a.size()<3 or not a[1].is_valid_int() or not a[2].is_valid_int(): return
	var cmd := a[0]
	var which := int(a[1])
	var stamp := int(a[2])
	if cmd=="drop" and stamp==rev():
		clear_hand(p)
		send()
		return
	if not by_desk(p) or game.current(p).playtime.kind[p] or game.current(p).hit[p]>.1: return
	if cmd=="hand":
		if a.size()!=4 or which!=lot_id() or not a[3].is_valid_int() or requested[p]!=stamp or stamp<0 or int(a[3])!=held[p]: return
		if held[p]<0:
			if not near(p,Bay.BENCH,2.691):
				say(p,"토크 앞 청록색 부품 선반으로 가요.")
				return
			held[p] = stamp
			send()
		else:
			if not near(p,Bay.spot(Market.kind(which),stamp),1.723): return
			if cost[p]!=Market.bill(data(),stamp):
				clear_hand(p)
				send()
				return
			if deal(p,"fix",stamp): clear_hand(p)
			send()
		return
	if a.size()!=3: return
	if cmd in ["bid","leave","buy"]:
		if stamp!=epoch or not row().is_empty(): return
		if cmd=="leave":
			if which==lot: close_bid()
			return
		if which<int(data().n)*3 or which>int(data().n)*3+2 or (lot>=0 and which!=lot) or waiting: return
		if cmd=="bid":
			if lot<0:
				lot = which
				bid = Market.opening(lot)
			elif bid<Market.reserve(lot): bid += 5
			else: return
			waiting = true
			timer = 1.17
			epoch += 1
			send()
		elif lot>=0 and bid==Market.reserve(lot):
			if not bay.vacant(game,game.street(),Market.kind(lot)):
				say(p,"A·B칸 사이의 정비대에서 사람과 짐을 치워 주세요.")
				return
			if deal(p,cmd,lot): close_bid()
		return
	if stamp!=rev() or lot>=0: return
	match cmd:
		"kit":
			var w := row()
			if w.is_empty() or w[3]==0 or which<0 or which>=8 or not (int(w[2])&(1<<which)) or requested[p]>=0 or requested[1-p]==which: return
			requested[p] = which
			cost[p] = Market.bill(data(),which)
			send()
		"peek":
			if at_lift(p): deal(p,cmd,which)
		"sell","strip","keep","skip":
			if requested!=[-1,-1]: return
			if deal(p,cmd,which): close_bid()

func clear_hand(p: int):
	requested[p] = -1
	held[p] = -1
	cost[p] = 0

func peer_left(p: int):
	clear_hand(p)
	send()

func deal(p: int,action: String,id: int) -> bool:
	var next := Market.examine(data(),action,id)
	if next.is_empty(): return false
	var doc: Dictionary = game.life.state().duplicate()
	doc.market = next.data
	var event := {"kind":"register" if action=="keep" else "motor","by":p,"cmd":action,"id":id}
	if not game.life.commit(p,doc,event,next.memo,next.amount,next.own): return false
	var done := {"strip":"차량을 해체해 재생 부품을 선반에 보관했어요.","keep":"공동 차고에 등록했어요.","peek":"진단을 마쳤어요. 수첩에서 고장 부위를 골라요.","skip":"새 매물이 도착했어요."}
	var note: String = next.memo
	if next.amount!=0: note += "   %+d 코인"%next.amount
	elif action=="fix": note += "   ·   재생 부품 사용"
	game.life.broadcast(done.get(action,note))
	return true

func update_view():
	var ui = game.life.journal
	if ui and ui.visible and game.life.modules[ui.section]==self: ui.again = 0.

func close_bid():
	lot = -1
	bid = 0
	waiting = false
	epoch += 1
	send()

func advance(dt: float):
	if authority():
		if waiting:
			timer -= dt
			if timer<=0.:
				waiting = false
				if bid<Market.reserve(lot): bid += 5
				epoch += 1
				update_view()
				send()
		for p in 2:
			if requested[p]>=0 and (not by_desk(p) or game.current(p).hit[p]>.1 or game.life.outings.active(p)):
				clear_hand(p)
				send()
	if is_instance_valid(area):
		bay.update(game,game.street(),self,dt)

func pack() -> Dictionary:
	return {b=[lot,bid,int(waiting),epoch],r=requested,h=held,c=cost}

func read(a: Dictionary):
	if not ints(a.get("b"),4,-1,2147483647) or not ints(a.get("r"),2,-1,7) or not ints(a.get("h"),2,-1,7) or not ints(a.get("c"),2,0,99): return
	if a.b[0]>3000000 or a.b[2] not in [0.,1.] or a.b[3]<epoch: return
	if a.b[0]>=0 and a.b[1]>Market.reserve(int(a.b[0])): return
	for p in 2:
		if a.h[p]!=-1 and a.h[p]!=a.r[p]: return
	lot = int(a.b[0])
	bid = int(a.b[1])
	waiting = bool(a.b[2])
	epoch = int(a.b[3])
	requested = to_ints(a.r)
	held = to_ints(a.h)
	cost = to_ints(a.c)
	update_view()
