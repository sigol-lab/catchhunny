extends "res://village/chapter.gd"
## A trim belongs to a garage model. Rental copies use the factory trim.
## The host compares the revision even for a reset, so a delayed edit
## cannot roll back the partner's work or modify a replacement vehicle.
const Book = preload("res://village/motor_book.gd")
const Fleet = Book.Fleet
const Rig = preload("res://jobs/rig.gd")
const HELP := [
	"바퀴가 돌아가고 조향할 때 함께 돌아요.",
	"임도용은 비포장에서, 사계절은 빗길에서 유리해요.",
	"낮추면 민첩하게, 올리면 여유 있게 움직여요.",
	"화물 스프링은 무거운 짐을 실었을 때 덜 기울어요.",
	"경제형은 연료를 아껴요. 8% 이하면 모두 기본 출력이에요.",
	"충돌 시 유리와 엔진이 받는 충격을 줄여요. 무게가 늘어요.",
	"짐받이와 여행 가방을 더하면 무게와 높이가 늘어요.",
	"차량 조명을 켜면 안개등이나 지붕 작업등도 켜져요.",
	"차량 양쪽에 붙어요. 차체 색은 토크에게서 바꿔요.",
	"추가 난간과 미끄러짐을 줄이는 바닥을 함께 달아요.",
	"트랙터에 끌려가는 적재함을 꾸며요. 하중이 늘어요."]
var choice := 1
var stamp := -1
var cached := [0,0,0,0]
var confirm := -1
var expires := 0.

func begin():
	choice = 1
	confirm = -1
	stamp = -1
	cached.fill(0)

func rev() -> int:
	return int(game.life.state().get("tune_v",0))

func spec(model: int) -> Array:
	return game.life.state().get("trims",{}).get(str(model),Book.TRIM)

func ready(model: int) -> String:
	var s = game.street()
	for i in range(Fleet.FIRST,Fleet.FIRST+2):
		if s.rigs.size()<=i: return "차가 도착할 때까지 기다려 주세요."
		var car = s.rigs[i]
		if car.kind!=model: continue
		if s.working.has(i) or not car.available or s.owner_id.has(i) or s.drivers.has(i) or s.pending_kit(i) or s.other_load(i): return "현장과 짐을 정리한 뒤에 바꿀 수 있어요."
		if car.pilot>=0 or car.rider>=0 or car.pusher>=0 or s.underfoot(0)==car or s.underfoot(1)==car: return "두 사람 모두 차에서 내려야 해요."
		if absf(car.speed)>.1 or car.dynamics.engaged() or car.operating or car.snare>=0 or car.pinned or (car.tool and car.tool.raised()) or car.controls_cab.raised: return "장치를 접고 차를 멈춰 주세요."
	return ""

func open(model: int):
	if Fleet.legal(model) and game.street() and int(game.street().purchases)&(1<<model): choice = model
	game.motor_desk.close()
	game.life.journal.open(game.life.modules.find(self))

func change(options: Array):
	choice = options[(options.find(choice)+1)%options.size()]
	confirm = -1

func preview():
	game.life.journal.close()
	if game.motor_desk.open(): game.motor_desk.select(choice)

func edit(txt: String,model: int,version: int) -> String:
	if not txt.is_empty() and (not Book.Family.proper(txt) or txt.length()>7): return "한글, 영문, 숫자와 띄어쓰기로 일곱 자까지 적어 주세요."
	game.life.ask("tune/plate/%d/%d/%s"%[model,version,"-" if txt.is_empty() else txt.to_utf8_buffer().hex_encode()])
	return ""

func reset(model: int,version: int):
	if confirm!=model or game.life.pulse>expires:
		confirm = model
		expires = game.life.pulse+4.
		return
	confirm = -1
	game.life.ask("tune/reset/%d/%d"%[model,version])

func cards(ui):
	var s = game.street()
	var p: int = game.my
	if game.life.edition<17 or not s:
		ui.describe("내 차 꾸미기","1.7부터 마을에 있는 토크의 차고에서 꾸밀 수 있어요.","공동 차고에 보관한 차에 적용돼요.")
		return
	var options := []
	for model in Fleet.PRICES.size():
		if int(s.purchases)&(1<<model) and Fleet.legal(model): options.append(model)
	if options.is_empty(): return
	if not options.has(choice): choice = options.front()
	var model0: String = Book.Car.NAMES[choice]
	var row := spec(choice)
	var version := rev()
	var close: bool = game.life.workshop.by_desk(p)
	var info := ready(choice) if close else "토크의 차고에 가면 부품을 바꿀 수 있어요."
	var ok := info==""
	ui.describe(model0+"   ·   공동 차고","부품 교체는 무료예요. 고를 때마다 이 차종의 소유 차량에 함께 저장돼요.",info if not ok else "부품을 누르면 다음 모양으로 바뀌어요. 대여 차량은 출고 상태로 유지돼요.")
	ui.card("차종",model0+"   ·   %d / %d"%[options.find(choice)+1,options.size()],"차고에 보관된 차량만 보여요.","다른 차",change.bind(options))
	ui.card("번호",row[11] if row[11]!="" else "기본 번호판","직접 적은 글자를 차 앞뒤에 달아요.","글자 바꾸기",ui.begin_text.bind("우리 차 번호판","한글, 영문, 숫자와 띄어쓰기 일곱 자까지  ·  비우면 원래대로",row[11],7,edit.bind(choice,version)) if ok else Callable())
	if s.near_desk(p):
		ui.card("도색",Fleet.FINISHES[game.village.color_for(choice)],"회전 전시대에서 차를 보고 색상을 바꿀 수 있어요.","차량 보기",preview)
	else: ui.card("위치","토크의 차고","차량 전시와 도색은 딜러에게 맡겨요.","길 찾기",ui.route.bind(Fleet.ENTRY,"토크의 차고"))
	for k in 11:
		if not Book.allowed(choice,k): continue
		var next: int = (int(row[k])+1)%Book.CHOICES[k].size()
		ui.card(Book.NAMES[k],Book.CHOICES[k][int(row[k])],HELP[k],Book.CHOICES[k][next],game.life.ask.bind("tune/set/%d/%d/%d/%d"%[choice,version,k,next]) if ok else Callable())
	ui.card("복원","기본 부품으로 되돌리기","도색은 유지하고 부품과 번호판을 초기화해요.","한 번 더 확인" if confirm==choice and game.life.pulse<=expires else "복원",reset.bind(choice,version) if ok and row!=Book.TRIM else Callable())

func act(p: int,a: PackedStringArray):
	if game.life.edition<17 or a.size()<3 or not a[1].is_valid_int() or not a[2].is_valid_int() or not game.life.workshop.by_desk(p): return
	var model := int(a[1])
	if not Fleet.legal(model) or not int(game.street().purchases)&(1<<model): return
	if int(a[2])!=rev() or rev()>=9999999:
		say(p,"이미 바뀐 부품이 있어요. 새 상태를 확인해 주세요.")
		return
	var row := spec(model).duplicate()
	match a[0]:
		"plate":
			if a.size()!=4: return
			if a[3]=="-": row[11] = ""
			else:
				row[11] = Book.Family.name_from_hex(a[3])
				if row[11].is_empty() or row[11].length()>7: return
		"reset":
			if a.size()!=3: return
			row = Book.TRIM
		"set":
			if a.size()!=5 or not a[3].is_valid_int() or not a[4].is_valid_int(): return
			var k := int(a[3])
			if k<0 or k>=11 or not Book.allowed(model,k) or int(a[4])<0 or int(a[4])>=Book.CHOICES[k].size(): return
			row[k] = int(a[4])
		_: return
	if row==spec(model): return
	var reason := ready(model)
	if reason!="":
		say(p,reason)
		return
	var data: Dictionary = game.life.state().duplicate()
	data.trims = data.get("trims",{}).duplicate()
	if row==Book.TRIM: data.trims.erase(str(model))
	else: data.trims[str(model)] = row
	data.tune_v = rev()+1
	if game.life.commit(p,data): advance(0.)

func sync(car,n: int):
	var which: int = car.get_instance_id() if is_instance_valid(car) and car is Rig else 0
	if which==cached[n]: return
	cached[n] = which
	if which: car.tuning.adjust(car,spec(car.kind))

func advance(_dt: float):
	var s = game.street()
	if not s or s.rigs.size()<Fleet.FIRST+2: return
	var v := rev()
	if v!=stamp:
		cached.fill(0)
		stamp = v
	for bay in 2:
		var i := Fleet.FIRST+bay
		sync(s.rigs[i],bay)
		sync(s.working.get(i),bay+2)
