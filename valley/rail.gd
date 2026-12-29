extends "res://valley/star.gd"
## Repairs describe the actual installed contacts. Each new command changes
## one contact. Two people can fix opposite sides in either order.
const Track = preload("res://valley/branch_line.gd")
const Art = preload("res://valley/rail_yard.gd")
const BLANK := {"v":0,"switch0":0,"bar":0,"jack":0}
const NAMES := ["바람골 분기기","숲길 건널목","바람골 승강장"]
const TOP := 6.31
const BRAKE := 2.76
const INSPECT := 12.28
const CLEAR := 24.
var path
var art
var trial := true
var running := false
var dock := 0
var direction := 1
var meters := Track.PAD
var speed := 0.
var brake := false
var obstructed := false
var throttle := 1.
var last_cart := .0
var steps := 0
var stamp := 0
var received := -1
var target := .0
var lag := .0
var send_in := .0
var last := []
var sensor := .0
var repair_in := .0
var clock_hook := false
var heard := false
var viewer := -1
var warned := false

static func valid(d) -> bool:
	return d is Dictionary and d.size()==BLANK.size() and d.has_all(BLANK.keys()) and number(d.v,1,2147483647) and number(d.switch0,0,2) and number(d.bar,0,3) and number(d.jack,0,3)

func sheet() -> Dictionary:
	var data := record()
	return data if data else BLANK

func repaired(i: int) -> bool:
	var d := sheet()
	return [d.switch0==2,d.bar==3,d.jack==3][i]

func ready() -> bool:
	var d := sheet()
	return d.switch0==2 and d.bar==3 and d.jack==3 and path!=null and path.id>=0

func has_clock() -> bool: return int(game.life.heirloom.sheet().won)&1!=0
func loc() -> Vector2: return flat(path.point_at(meters))
func end_pos(i: int) -> Vector2: return flat(path.place(i,Vector3(-Track.PLATFORM,0,0)))
func mid(i: int,local: Vector3) -> Vector2: return flat(path.place(i,local))
func home_m(i: int) -> float: return path.limit if i else Track.PAD
func station_name(i: int) -> String:
	if i: return "소나무 임시역" if path.id==3 else "물빛 강변역"
	return game.life.journey.station_name()

func workable() -> bool:
	return available() and roads() and path!=null and path.id>=0 and art!=null

func gate_down() -> bool:
	return running and absf(path.crossing-meters)<46.2

func begin():
	super.begin()
	steps = 0
	stamp = 0
	received = -1
	path = null
	art = null
	dock = 0
	meters = Track.PAD
	running = false
	speed = 0.
	last.clear()

func reset(i:=0):
	dock = i
	direction = 1-i*2
	running = false
	trial = true
	meters = home_m(i)
	target = meters
	throttle = 1.
	brake = false
	obstructed = false
	speed = 0.
	lag = .0
	warned = false

func mount(s):
	super.mount(s)
	path = Track.new()
	path.survey(game.village.layout.rows)
	if path.id<0: return
	art = Art.new()
	for i in 2:
		footprints.append([end_pos(i),Vector2(10.7,8.5) if not i else Vector2(8.5,10.7)])
		Art.platform(self,i)
	if authority() or received<0: reset()
	last_cart = game.life.roam.track
	art.update(self)
	observed = rev()

func reserved(at: Vector2,half: Vector2,yaw: float) -> bool:
	if super.reserved(at,half,yaw): return true
	if not path or path.id<0: return false
	var k: Vector3 = path.curve.get_closest_point(point(at,Track.HEIGHT))
	return ((at-flat(k)).rotated(yaw).abs()-half).max(Vector2.ZERO).length_squared()<14.44

func stop():
	art = null
	path = null
	super.stop()

func resume():
	super.resume()
	if authority() and path and path.id>=0:
		reset(dock)
		stamp += 1
		publish()

func contact(i: int,j: int) -> Vector2:
	match i:
		0: return Art.SWITCH if not j else Art.CHECK
		1: return Art.ARMS[j]
		_: return mid(0,Art.JACK[j])

func present(p: int,place0: Vector2,radius:=2.47) -> bool:
	return resident(p,place0,radius) and absf(where(p).y-Ground.elevation(place0))<2.31

func ticket_office(p: int) -> int:
	if not workable(): return -1
	for i in 2:
		if present(p,mid(i,Art.TICKET),2.38): return i
	return -1

func beside_bell(p: int) -> int:
	if not workable(): return -1
	for i in 2:
		if present(p,mid(i,Art.BELL),2.46): return i
	return -1

func touching(p: int) -> Vector2i:
	if not workable(): return Vector2i(-1,-1)
	for i in 3:
		if repaired(i): continue
		for j in 2:
			if i==0 and j!=int(sheet().switch0): continue
			if i and int(sheet()["bar" if i==1 else "jack"])&(1<<j): continue
			if present(p,contact(i,j),2.12): return Vector2i(i,j)
	return Vector2i(-1,-1)

func reuse(j: int) -> bool:
	# A sufficiently broad, level hardstand close to a jack already
	# supports that end. It remains part of the owner's town.
	var w = game.life.works
	var b: RigidBody3D = w.cart()
	if b and w.opened() and not shipped(w.K) and b.basis.y.y>.929 and b.linear_velocity.length_squared()<.15 and b.angular_velocity.length_squared()<.16:
		var pos := contact(2,j)
		if flat(b.position).distance_squared_to(pos)<3.6*3.6 and absf(b.position.y-Track.START.y)<1.122: return true
	for a in game.village.layout.rows:
		if not a[L.OUT]: continue
		var pos := L.point(a)
		if pos.distance_squared_to(contact(2,j))>13.*13.: continue
		var info: Array = L.C.DATA[a[L.KIND]]
		if info[L.C.HEIGHT]>.29 and info[L.C.HEIGHT]<1.18 and minf(info[L.C.W],info[L.C.D])>=1.1 and absf(Ground.elevation(pos)-Track.START.y)<.65: return true
	return false

func finish(p: int,i: int,j: int):
	var d := sheet().duplicate(true)
	if repaired(i): return
	if i==0:
		if d.switch0!=j: return
		d.switch0 += 1
	else:
		var key := "bar" if i==1 else "jack"
		if int(d[key])&(1<<j): return
		d[key] = int(d[key])|(1<<j)
	if not save(p,d): return
	repair_in = .0
	wake = .0
	if repaired(i):
		game.life.broadcast(NAMES[i]+" 복구   ·   "+("시운전 준비가 됐어요." if ready() else "다솜에게서 다른 구간 소식을 들을 수 있어요."))
	elif i==0:
		game.life.broadcast("텅, 소리가 났어요. 검차판을 바퀴로 한 번 눌러 볼까요?")

func watch_contacts(dt: float):
	if not authority(): return
	var r = game.life.roam
	if sheet().switch0==1 and r.riders.has(r.TRAIN) and (last_cart-39.)*(r.track-39.)<=0. and absf(last_cart-r.track)>.001:
		finish(r.riders.find(r.TRAIN),0,1)
	last_cart = r.track
	if not rev() or ready(): return
	repair_in -= dt
	if repair_in>.0: return
	repair_in = .33
	var d := sheet()
	if d.jack!=3:
		for j in 2:
			if not (int(d.jack)&(1<<j)) and reuse(j):
				finish(0,2,j)
				return
	if d.switch0==1:
		var h = game.life.haul
		for k in h.units:
			var b: RigidBody3D = h.body(k)
			if b and not h.pinned(k) and b.mass>=13. and flat(b.position).distance_squared_to(Art.CHECK)<2.17 and absf(b.position.y-Track.START.y)<1.5:
				finish(0,0,1)
				break

func along_cross(v: Vector3,span: float) -> bool:
	var d := (flat(v)-Track.CROSS).abs()
	return d.x<8.15+span and d.y<2.18+span and absf(v.y-1.35)<5.9

func blocked() -> bool:
	var s = game.street()
	for p in 2:
		var unit = game.current(p)
		if unit.truck.visible and along_cross(s.scenery.to_local(unit.truck.global_position),3.73): return true
		if unit.field_job() and unit.street_plot:
			for car in unit.site.rigs:
				if car.available and along_cross(s.scenery.to_local(car.global_position),4.54): return true
		# On the return trip the rear bench reaches the road sensor before
		# the centre of the car. Only external walkers may block the train.
		if unit.on_road(p) and along_cross(where(p),.68) and not game.life.carriage.on_train(p): return true
	for car in s.rigs:
		if not car.available: continue
		if along_cross(s.scenery.to_local(car.global_position),maxf(2.3,car.spec[1]*.57)): return true
		if car.trail and along_cross(s.scenery.to_local(car.trail.global_position),4.85): return true
	var t = s.traffic
	for k in mini(t.CARS,t.centre.size()):
		if not t.in_bay(k) and along_cross(point(t.centre[k],1.42),2.95): return true
	return false

func depart(demo: bool) -> bool:
	if not workable() or not ready() or not authority() or running: return false
	if demo and (game.life.journey.sheet().live or not game.life.carriage.empty()): return false
	trial = demo
	direction = 1-dock*2
	running = true
	speed = .0
	brake = false
	throttle = 1.
	obstructed = false
	warned = false
	stamp += 1
	send_in = .0
	publish()
	return true

func halt():
	running = false
	obstructed = false
	meters = home_m(dock)
	speed = .0
	brake = false
	stamp += 1
	wake = 0.
	publish()

func travel(dt: float):
	var gap: float = (path.crossing-meters)*direction
	var stop: float = CLEAR if direction>0 else CLEAR-4.
	var before: bool = gap>(15.4 if direction>0 else 7.3) and gap<72.
	sensor -= dt
	if before:
		if sensor<=0.:
			sensor = .034 if gap<35. else .091
			obstructed = blocked()
			if obstructed and not warned:
				warned = true
				game.life.broadcast("건널목에 차나 사람이 있어 잠시 기다립니다.")
	else:
		obstructed = false
		warned = false
	var remaining := absf(home_m(1-dock)-meters)
	var reach := minf(remaining,maxf(.0,gap-stop)) if obstructed else remaining
	var v := minf(INSPECT if trial else TOP*throttle,sqrt(2.*BRAKE*reach))
	if obstructed and reach<.04 or brake: v = 0.
	speed = move_toward(speed,v,dt*(1.371 if speed<v else 5.22 if brake else BRAKE+.39))
	var ds := minf(speed*dt,reach)
	meters += ds*direction
	if obstructed and reach<=ds+.001: speed = .0
	if remaining<=ds+.011:
		dock = 1-dock
		halt()
		game.life.carriage.arrived()
		game.life.broadcast(station_name(dock)+"에 도착했어요.")

func pack() -> Dictionary:
	if not workable(): return {}
	return {"t":steps,"r":[path.id,stamp,dock,direction,roundi(meters*100),roundi(speed*100),int(running),int(trial),int(obstructed),int(brake),roundi(throttle*100)]}

func read(d: Dictionary):
	if authority() or not number(d.get("t"),received+1,2147483647) or not row_ok(d.get("r"),[[0,3],[0,2147483647],[0,1],[-1,1],[1500,235000],[0,1300],[0,1],[0,1],[0,1],[0,1],[0,120]]): return
	var v: Array = d.r
	if not v[3] or int(v[3])!=1-int(v[2])*2 and v[6]: return
	if path and (path.id!=int(v[0]) or float(v[4])>100.*path.limit+1.): return
	var prime := received<0
	received = int(d.t)
	stamp = int(v[1])
	dock = int(v[2])
	direction = int(v[3])
	target = v[4]*.01
	speed = v[5]*.01
	running = bool(v[6])
	trial = bool(v[7])
	obstructed = bool(v[8])
	brake = bool(v[9])
	throttle = v[10]*.01
	lag = .0
	if prime or absf(meters-target)>13. or not running: meters = target

func publish():
	steps += 1
	send()

func advance(dt: float):
	if not workable(): return
	if not ready(): watch_contacts(dt)
	else:
		if authority():
			if running and not trial: game.life.carriage.govern()
			if running: travel(dt)
			send_in -= dt
			if send_in<=0.:
				send_in = .108 if running else .523
				var frame := pack()
				if frame.r!=last:
					last = frame.r
					publish()
		elif running and received>=0:
			lag += dt
			var aim := target+speed*direction*minf(.129,lag)
			meters = clampf(lerpf(meters,aim,1.-exp(-14.*dt)),Track.PAD,path.limit)
	wake -= dt
	if wake<=0. or observed!=rev() or viewer!=game.my:
		viewer = game.my
		observed = rev()
		wake = .242 if running else .426
		art.update(self)
	if art.train or art.toggle or art.gate or art.stations[0]: art.animate(self,dt)
	if gate_down() and not heard and art.train:
		heard = true
		game.sound.spatial("horn",-16.,art.train.n.global_position)
	elif not gate_down(): heard = false

func local_action(p: int,key: String) -> String:
	if not workable() or key!="grab": return ""
	var index := touching(p)
	if index.x>=0: return "touch/%d/%d"%[index.x,index.y]
	if ticket_office(p)>=0:
		local_dialog(p,show_tab)
		return "board"
	if ready() and not running and beside_bell(p)==dock:
		local_dialog(p,game.life.journey.show_tab)
		return "board"
	return ""

func act(p: int,a: PackedStringArray):
	if not authority() or not workable() or a.is_empty(): return
	match a[0]:
		"touch":
			if a.size()!=3 or not whole(a[1],0,2) or not whole(a[2],0,1): return
			var i := int(a[1])
			var j := int(a[2])
			if Vector2i(i,j)!=touching(p): return
			finish(p,i,j)
		"trial":
			if a.size()!=2 or a[1]!=str(stamp) or running or dock not in [ticket_office(p),beside_bell(p)]: return
			if depart(true): game.life.broadcast("빈 기관차 시운전   ·   건널목에서 경적을 울려요.")
		"return":
			if a.size()!=2 or a[1]!=str(stamp) or not running or not trial or ticket_office(p)<0: return
			halt()

func cue(p: int) -> String:
	if not workable(): return ""
	var a := touching(p)
	if a.x==0: return "좌클릭   ·   굳은 레버 당기기" if not a.y else "좌클릭   ·   검차 바퀴 눌러 보기"
	if a.x==1: return "좌클릭   ·   차단기 접점 연결"
	if a.x==2: return "좌클릭   ·   승강장 받침 고정"
	if ticket_office(p)>=0: return "좌클릭   ·   철도 복구반"
	if ready() and not running and beside_bell(p)==dock: return "좌클릭   ·   출발 종"
	return ""

func cards(ui):
	if hint_off(ui): return
	ui.describe(title,"옛 선로의 레버, 도로 양쪽 접점과 승강장 받침을 확인해 주세요.","한 곳씩 맡아도 돼요. 손수레와 우리 마을의 시설도 쓸 수 있어요.")
	if not workable():
		ui.card("안내","마을에서 선로 확인","기존 시설이 겹치면 철로를 보류해요. 마을 배치는 바뀌지 않아요.","닫기",ui.close)
		return
	var d := sheet()
	for i in 3:
		var detail: String = ["검차판을 지나며 바퀴 소리를 들어요." if d.switch0 else "손수레 선로 끝에 녹슨 레버가 있어요.","차단기 양쪽의 배선이 끊어졌대요.","받침을 고정해야 손님이 탈 수 있어요."][i]
		var j := int(bool([int(d.switch0),int(d.bar)&1,int(d.jack)&1][i]))
		route_card(ui,"복구" if not repaired(i) else "완료",NAMES[i],detail if not repaired(i) else "운행 준비가 됐어요.",contact(i,j))
	for i in 2:
		route_card(ui,"역사",station_name(i),"시계공 토리가 벽에 시계를 걸어 뒀어요." if not i and has_clock() else "이곳에서 기차를 볼 수 있어요.",end_pos(i))
	if not ready(): return
	ui.card("운행","별빛 완행열차","역 이름을 바꾸거나 다음 운행을 골라요.","승차권",game.life.journey.show_tab)
	var at := ticket_office(game.my)
	if running:
		route_card(ui,"운행",station_name(1-dock)+" 방면","건널목 대기 중" if obstructed else "남은 거리 %d m"%roundi(absf(meters-home_m(1-dock))),loc())
		if at>=0 and trial: ui.card("정지","시운전 중단","빈 기관차를 마지막 역으로 돌려보내요.","복귀",perform.bind("return/"+str(stamp)))
	elif at==dock:
		ui.card("시운전","기관차만 보내기","길을 비켜 주면 건널목에서 다시 출발해요.","출발",perform.bind("trial/"+str(stamp)))
