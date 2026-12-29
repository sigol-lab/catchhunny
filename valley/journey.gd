extends "res://valley/star.gd"
## One manifest follows the train. A full reconnect at a station can
## continue a dispatch with exactly the same customers and sales cursor.
const Art = preload("res://valley/train_visit.gd")
const Photo = preload("res://valley/window_pair.gd")
const Calendar = preload("res://village/calendar.gd")
const MAIL := 56
const TRAY := 57
const MODES := ["첫 운행","전망 운행","장터 운행","야간 우편"]
const INFO := ["토리와 함께 옛 창가 자리에 앉아 봐요.","둘 다 편히 쉬어도 좋아요. 역 이름과 추억은 그대로예요.","뒷칸에서 챙긴 음식을 앞쪽 손님에게 건네 주세요.","소포 한 점만 부탁해요. 낮에도 출발할 수 있어요."]
const BLANK := {"v":0,"name":"바람골","mode":0,"live":0,"day":0,"from":0,"trips":[0,0,0,0],"first":-1,"ticket":"","served":0,"orders":[9,10,11],"memory":0,"hurt":0}
const PAY := [235,135]
const LINES := ["창가가 비어 있네요. 제가 알던 두 분도 꼭 거기 나란히 앉았어요.","이 능선 너머로는 언제나 늦게까지 빛이 남아요.","지금쯤 극장 막이 올랐을까요? 곧 안내판이 보일 거예요.","어디서 와도 저 강 굽이는 알아보겠어요.","다음엔 두 분의 사진도 저 자리에 걸어 주세요."]
var visit = Art.new()
var prints = Photo.new()
var menu := 0
var edits := -1
var cue_id := 0
var received := -1
var last_mark := -1
var peak_impact := .0
var quiet := 0.
var resetting := 0.
var saved_trip := false
var last_bell := -1
var received_mail := -1
var retry_at := .0
var boarder := 0

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=BLANK.size() or not d.has_all(BLANK.keys()): return false
	if not number(d.from,0,1): return false
	if not number(d.v,1,2147483647) or not number(d.mode,0,3) or not number(d.live,0,1) or not safe_name(d.name,10): return false
	if not number(d.day,0,3649999) or not number(d.first,-1,3649999) or not number(d.hurt,0,2) or not number(d.memory,0,63): return false
	if not number(d.served,0,3) or not ints(d.trips,4,0,9999999) or not ints(d.orders,3,0,11) or d.trips[0]>1: return false
	if d.first<0:
		# A fresh guest validates the full JSON book before canonicalizing its
		# numbers. Array equality treats [0.0] and [0] as different in Godot.
		# ints() already checked length, integral values and non-negativity.
		if d.ticket!="" or d.trips.max()>0 or d.mode!=0: return false
	elif not safe_name(d.ticket,10) or not d.trips[0] or not d.mode: return false
	for j in 3:
		if int(d.orders[j])%3!=j: return false
	if d.served and d.mode!=2 or d.hurt and d.mode!=3: return false
	return true

func sheet() -> Dictionary:
	var d := record()
	return d if d else BLANK
func active() -> bool: return available() and roads() and game.life.carriage.active()
func station_name() -> String:
	var title0: String = sheet().name
	return title0 if title0.ends_with("역") else title0+"역"

func running() -> bool:
	return active() and bool(sheet().live) and game.life.rail.running and not game.life.rail.trial

func selling() -> bool: return running() and sheet().mode==2 and sheet().served<3
func postal() -> bool: return running() and sheet().mode==3
func mail() -> RigidBody3D: return game.life.haul.body(MAIL)
func food() -> RigidBody3D: return game.life.haul.body(TRAY)
func meal() -> int: return (int(sheet().trips[2])+int(sheet().served))%3
func patron() -> String:
	var d := sheet()
	if d.mode==2 and d.served<3:
		var k := meal()
		return game.life.snacks.PEOPLE[int(d.orders[k])/3][k]
	return ["시계공 토리","별자리 사진사","장터 친구들","야간 배달부"][d.mode]

func marks() -> int:
	var life = game.life
	return int(life.rail.has_clock())+2*int(life.film.found(0))+4*(int(life.barge.sheet().won)&1)+8*int(life.snacks.sheet().served>0)+16*int(life.cinema.restored())+32*int(life.film.found(2))

func definition(slot: int,k: int) -> Array:
	if slot==MAIL and not k: return ["별빛 소포",Art.MAIL_SIZE,18.,2]
	if slot==TRAY and k in [0,1,2]:
		var s = game.life.snacks
		return [s.NAMES[k],s.SIZES[k],1.6,2]
	return []

func dress(n: Node3D,k: int,look: int):
	if n.get_parent().get_meta("label","")=="별빛 소포": Art.mail(game,n,look>0)
	else: Art.Food.food(game,n,k,1)

func begin():
	super.begin()
	menu = 0
	cue_id = 0
	received = -1
	last_bell = -1
	boarder = 0
	visit.clear()
	prints.clear()
	reset_clock()

func stop():
	visit.clear()
	prints.clear()
	super.stop()

func mount(s):
	super.mount(s)
	visit.clear()
	reset_clock()

func reset_clock():
	last_mark = -1
	quiet = .0
	resetting = 0.
	peak_impact = 0.
	saved_trip = false
	received_mail = -1
	retry_at = 0.
	wake = .0

func resume():
	super.resume()
	visit.clear()
	reset_clock()
	if authority() and roads():
		# A parked town may retain physical objects. The saved manifest
		# keeps the sales cursor and spawns one new parcel at the last stop.
		erase_assets()

func erase_assets():
	var h = game.life.haul
	for k in [TRAY,MAIL]:
		if h.body(k): h.erase(k)
	if h.waiting: h.publish()

func depart_orders() -> Array:
	var s = game.life.snacks
	var lead := []
	for k in 3:
		var index: int = s.regular(k)
		lead.append(3*(index if index>=0 else 3)+k)
	return lead

func embark(p: int) -> bool:
	if not authority() or not active(): return false
	var c = game.life.carriage
	if not c.aboard(0) and not c.aboard(1):
		say(p,"먼저 한 명이 객차에 올라 주세요.")
		return false
	var d := sheet().duplicate(true)
	if d.live and d.from!=game.life.rail.dock: return false
	if not d.live:
		if not game.calendar.flush(game): return false
		d.day = floori(game.calendar.seconds/Calendar.PERIOD)
		d.from = int(game.life.rail.dock)
		d.orders = depart_orders()
		d.served = 0
		d.hurt = 0
		d.memory = marks()
		d.live = 1
		if not save(p,d): return false
	cue_id += 1
	menu = 0
	last_bell = -1
	boarder = p
	reset_clock()
	send()
	return true

func cancel(p: int) -> bool:
	if not authority() or not active(): return false
	if not sheet().live: return true
	var d := sheet().duplicate(true)
	d.live = 0
	if not save(p,d): return false
	erase_assets()
	reset_clock()
	return true

func delivered() -> bool:
	if not active() or not mail(): return false
	return game.life.carriage.deck.contains(mail().global_position,.16,3.19)

func finish():
	if not authority() or not active() or not sheet().live or saved_trip: return
	var r = game.life.rail
	var c = game.life.carriage
	if r.running or r.trial or sheet().from==r.dock or c.sheet().at!=sheet().from: return
	# The station, ticket and ledger entry form one checkpoint. A dropped
	# response cannot advance the platform without the receipt (or vice versa).
	retry_at = game.life.pulse+1.2
	var d := sheet().duplicate(true)
	var kind := int(d.mode)
	d.trips[kind] += 1
	d.live = 0
	var event := {"kind":"save"}
	var memo := ""
	var coins := 0
	if kind==0:
		d.ticket = d.name
		d.first = d.day
		d.mode = 1
	elif kind==3:
		if received_mail<0: received_mail = int(delivered() and d.hurt!=2)
		if received_mail:
			event = {"kind":"valley","by":boarder,"cmd":"journey.mail","id":int(d.hurt)}
			memo = "별빛 우편 · "+("포장 손상" if d.hurt else "안전 도착")
			coins = PAY[d.hurt]
	var doc: Dictionary = c.sheet().duplicate(true)
	doc.at = r.dock
	doc.v = c.rev()+1
	d.v = rev()+1
	var data: Dictionary = game.life.state().duplicate()
	data.carriage = doc
	data.journey = d
	if not game.life.valid(data,game.life.state()) or not game.life.commit(boarder,data,event,memo,coins): return
	saved_trip = true
	c.last_stop = doc.at
	game.life.update_ui = 0.
	if kind==0: game.life.broadcast("우리의 첫 승차권   ·   토리와 함께   ·   "+date_text(d.first))
	elif coins: game.life.broadcast(memo+"   +%d 코인"%coins)
	elif kind==3: game.life.broadcast("회수한 소포를 다시 묶지 못했어요. 다음에 다시 실어 주세요." if d.hurt==2 else "객차에 소포가 없었어요. 다음에 다시 실어 주세요.")
	erase_assets()
	wake = .0

func mail_origin() -> Vector3:
	var c = game.life.carriage
	return c.deck.transform*Vector3(.064,.482,-4.928)

func spawn_mail():
	if mail(): return
	var h = game.life.haul
	var b = h.make(MAIL,0,int(sheet().hurt),mail_origin(),game.life.carriage.deck.rotation)
	if not b: return
	b.angular_damp = 2.14
	resetting = 1.38
	quiet = .0
	h.publish()

func hurt(p: int,new0: int):
	if not mail() or not postal() or sheet().hurt==new0: return
	var d := sheet().duplicate(true)
	d.hurt = new0
	if save(p,d):
		game.life.haul.dress(MAIL,new0)
		game.life.haul.publish()
		game.life.broadcast(["소포의 포장을 다잡았어요.","종이끈이 헐거워졌어요. 가까이에서 다시 묶을 수 있어요.","회수한 소포는 다시 묶어야 배달할 수 있어요."][new0])
		peak_impact = .0
		resetting = .88

func watch_package(dt: float):
	if not mail(): spawn_mail()
	if not mail(): return
	resetting = maxf(.0,resetting-dt)
	if mail().linear_velocity.length_squared()<.175: quiet += dt
	else: quiet = .0
	if resetting>0. or sheet().hurt or shipped(MAIL): return
	var v: float = mail().linear_velocity.length()
	var thud: float = peak_impact-v
	peak_impact = v
	if thud>3.68 or mail().basis.y.y<.34 and quiet>.37: hurt(boarder,1)

func pickable(p: int) -> bool:
	if not postal() or not mail() or not game.life.carriage.aboard(p): return false
	# Keep F on the front window seat available when a loose parcel at
	# the rear counter needs attention. A held parcel can be raised.
	var gap := where(p).distance_squared_to(mail().position)
	return gap<(6.54 if game.life.haul.grip[p]==MAIL else 2.12)

func interactive(p: int) -> bool:
	return running() and game.life.carriage.aboard(p) and not game.life.carriage.sitting(p)

func at_counter(p: int) -> bool:
	return interactive(p) and game.life.carriage.local_pos(p).distance_to(Art.COUNTER)<2.17

func at_guest(p: int) -> bool:
	return interactive(p) and game.life.carriage.local_pos(p).distance_to(Art.DELIVERY)<2.424

func hand(p: int,key: String) -> String:
	if selling() and game.life.haul.grip[p]==TRAY:
		if key=="ride" and at_guest(p): return "sell/%d/%d"%[rev(),meal()]
		if key=="strap" and at_counter(p): return "put/%d/%d"%[rev(),cue_id]
	if pickable(p) and sheet().hurt and key=="ride": return "pack/"+str(rev())
	return ""

func local_action(p: int,key: String) -> String:
	if not interactive(p): return ""
	if selling() and at_counter(p):
		if key=="strap" and not food(): return "next/%d/%d"%[rev(),cue_id]
		if key=="grab" and not food(): return "take/%d/%d"%[rev(),cue_id]
	if key=="ride" and pickable(p) and sheet().hurt: return "pack/"+str(rev())
	if key=="grab" and at_guest(p):
		local_dialog(p,show_tab)
		return "chat"
	return ""

func serve(p: int,k: int):
	var h = game.life.haul
	if not selling() or not at_guest(p) or not food() or h.grip[p]!=TRAY or k!=meal(): return
	if h.units[TRAY].model!=k:
		say(p,patron()+"의 주문은 "+game.life.snacks.NAMES[k]+"예요. 뒤쪽 매대에서 교환할 수 있어요.")
		return
	if where(p).distance_squared_to(food().position)>9.: return
	var d := sheet().duplicate(true)
	d.served += 1
	var s = game.life.snacks
	if changed_event(p,d,"meal",k,"장터 열차 · "+s.NAMES[k],s.MONEY[k]):
		h.erase(TRAY)
		h.publish()
		wake = .0
		cue_id += 1
		send()

func act(p: int,a: PackedStringArray):
	if not authority() or not active() or a.size()<2 or a[1]!=str(rev()): return
	var c = game.life.carriage
	var h = game.life.haul
	var d := sheet().duplicate(true)
	match a[0]:
		"name","choose":
			if d.live or not c.near_car(p) or not c.stopped() or a.size()!=3: return
			if a[0]=="name":
				var label := decoded(a[2],10)
				if not label or d.name==label: return
				d.name = label
			else:
				if d.first<0 or not whole(a[2],1,3) or int(a[2])==d.mode: return
				d.mode = int(a[2])
				d.served = 0
				d.hurt = 0
			if save(p,d): game.life.rail.wake = .0
		"sell":
			if a.size()==3 and whole(a[2],0,2): serve(p,int(a[2]))
		"take","put","next":
			if a.size()!=3 or a[2]!=str(cue_id) or not selling() or not at_counter(p): return
			if a[0]=="put":
				if h.grip[p]!=TRAY or not food(): return
				h.erase(TRAY)
				h.publish()
			else:
				if food() or not vacant(p): return
				if a[0]=="next": menu = (menu+1)%3
				else:
					var place0: Vector3 = c.deck.transform*(Art.COUNTER+Vector3(0,1.114,.385))
					if not h.make(TRAY,menu,1,place0,c.deck.rotation): return
					h.take(p,TRAY)
					h.publish()
			cue_id += 1
			wake = .0
			send()
		"pack":
			if pickable(p) and d.hurt and (not h.held(MAIL) or h.grip[p]==MAIL): hurt(p,0)
		"restore":
			if not interactive(p) or h.busy(p): return
			var k := MAIL if postal() else TRAY if selling() else -1
			if k<0 or not h.body(k) or shipped(k) or h.body(k).linear_velocity.length_squared()>.62: return
			if k==TRAY: h.erase(TRAY)
			else:
				if d.hurt!=2: hurt(p,2)
				if sheet().hurt!=2: return
				var b = mail()
				b.transform = Transform3D(c.deck.basis,mail_origin())
				b.linear_velocity = Vector3.ZERO
				b.angular_velocity = Vector3.ZERO
				b.reset_physics_interpolation()
				resetting = 1.41
			h.publish()

func cue(p: int) -> String:
	if not interactive(p): return ""
	var h = game.life.haul
	if selling():
		if h.grip[p]==TRAY:
			if at_guest(p): return "F  "+patron()+"에게 건네기"
			if at_counter(p): return "Q  매대에 돌려놓기"
		if at_counter(p) and not food(): return "Q  메뉴   ·   좌클릭  "+game.life.snacks.NAMES[menu]
		if at_guest(p): return patron()+"   ·   "+game.life.snacks.NAMES[meal()]
	if postal() and pickable(p) and sheet().hurt: return "F  포장 다시 묶기"
	return ""

func pack() -> Dictionary:
	return {"n":cue_id,"menu":menu,"by":boarder} if rev() else {}

func read(d: Dictionary):
	if authority() or not number(d.get("n"),received+1,2147483647) or not number(d.get("menu"),0,2) or not number(d.get("by"),0,1): return
	received = int(d.n)
	menu = int(d.menu)
	boarder = int(d.by)
	cue_id = received
	wake = .0

func advance(dt: float):
	if not active(): return
	var r = game.life.rail
	if running():
		if last_bell!=r.stamp:
			last_bell = r.stamp
			visit.ring(game,game.life.carriage.deck)
			wake = .0
		if authority() and postal(): watch_package(dt)
		if not sheet().mode:
			var u: float = absf(r.meters-r.home_m(r.dock))/(r.path.limit-r.Track.PAD)
			var section := 4 if u>.92 else 3 if u>.67 else 2 if u>.233 else 1 if u>.054 else 0
			if section!=last_mark:
				last_mark = section
				if game.life.carriage.aboard(game.my): say_local("토리  ·  "+LINES[section])
	else:
		if authority() and retry_at>0. and not saved_trip and game.life.pulse>=retry_at: finish()
		if last_bell!=-1:
			last_bell = -1
			last_mark = -1
			wake = .0
	wake -= dt
	if wake<=0. or observed!=rev():
		wake = .421
		observed = rev()
		visit.update(self)

func say_local(note: String):
	game.album.announce(note)

static func date_text(d: int) -> String:
	if d<0: return ""
	var yr := d/365+1
	var n := d%365
	var month := 0
	while n>=Calendar.MONTHS[month]:
		n -= Calendar.MONTHS[month]
		month += 1
	return "%d년차  %d월 %d일"%[yr,month+1,n+1]

func rename():
	edits = rev()
	game.life.journal.begin_text("우리 역 이름","10자까지 적어 주세요. 첫 승차권에는 그날의 이름이 남아요.",sheet().name,10,label_changed)
func label_changed(v: String) -> String:
	if not safe_name(v,10): return "이름을 다시 확인해 주세요."
	request("name/%d/"%edits+encoding(v))
	return ""

func cards(ui):
	if hint_off(ui): return
	var d := sheet()
	var r = game.life.rail
	var c = game.life.carriage
	var p: int = game.my
	ui.describe("별빛 완행열차",station_name()+"   ·   "+MODES[d.mode],"첫 승차권에는 출발한 날과 시계공 토리, 역 이름이 남아요.  낮에도 운행해요.")
	if d.first>=0:
		ui.card("승차권",d.ticket+"   ·   "+date_text(d.first),"첫 손님 시계공 토리   ·   둘만의 사진으로 한 장을 꾸며요.","액자 만들기",prints.choose.bind(game))
	if not active():
		ui.card("복구","바람골역","철도 복구반의 세 곳을 살펴봐요. 기념품은 필요 없어요.","복구반",r.show_tab)
		return
	if not running():
		if c.near_car(p) and c.stopped():
			if not d.live: ui.card("이름",station_name(),"두 사람에게 같은 이름으로 보여요.","역 이름",rename)
			ui.card("출발",MODES[d.mode]+("   ·   이어서" if d.live else ""),INFO[d.mode],"종 울리기",c.perform.bind("ring/"+str(r.stamp)))
			if d.first>=0 and not d.live:
				for i in range(1,4):
					ui.card("여행",MODES[i]+"   ·   %d회"%d.trips[i],INFO[i],"선택" if i!=d.mode else "선택됨",perform.bind("choose/%d/%d"%[rev(),i],false) if i!=d.mode else Callable())
		route_card(ui,"승차",r.station_name(r.dock),"시운전 중이에요." if r.running else "승강장 옆으로 올라오세요.",r.end_pos(r.dock))
	else:
		if selling():
			var text: String = game.life.snacks.NAMES[meal()]
			ui.card("장터",patron()+"   ·   "+text,"매대에서 직접 음식을 가져다 주세요. 지금까지 %d팀."%d.served)
		if postal():
			ui.card("우편",["유리 공예 한 점","포장 손상","회수한 소포"][d.hurt],"가까이 가서 F로 다시 묶어야 배달돼요." if d.hurt==2 else "짐받이, 손 운반, 고정하지 않은 짐도 도착한 위치로 확인해요.")
		if interactive(p) and (food() or mail()):
			ui.card("복구","멈춘 물건 되찾기","소포는 포장을 다시 살펴야 해요. 음식은 매대로 돌려놔요.","회수",perform.bind("restore/"+str(rev())))
		if c.sitting(p) and not c.driving(p):
			ui.card("사진","옛 사진과 같은 창가","두 자리가 함께 보이는 구도로 바꿔요. 사진은 직접 찍어 주세요.","구도 변경",prints.pose.bind(game))
		ui.card("도착",r.station_name(1-r.dock),"건널목 대기 중" if r.obstructed else "남은 거리 %d m"%roundi(absf(r.meters-r.home_m(1-r.dock))))
	ui.card("내부",c.sheet().name,"가구 배치와 운행 중 복귀, 짐받이를 관리해요.","객차",c.show_tab)
