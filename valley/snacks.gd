extends "res://valley/star.gd"
## A portable kitchen with one physical dish. The queue is the durable
## stock counter. Cooked or uncooked always represents the same order.
const Art = preload("res://valley/treat_art.gd")
const CART := 52
const FOOD := 53
const NAMES := ["노릇한 호떡","과일 소다","포켓 샌드위치"]
const BACKERS := ["종달빵집","온기 찻집"]
const PEOPLE := [["모래","별이","길동"],["솔","영사 기사","저녁별"],["포구 할머니","물새","다래"],["토리","역장","나래"]]
const DIALOG := ["“한 바퀴 걷다가 냄새를 맡았어요.”","“영화 시작하기 전에 한 입만요.”","“바람이 꽤 차네요. 배 기다리며 먹으려고요.”","“완행열차에도 이 간식을 실을 건가요?”"]
const MONEY := [45,39,56]
const PLACE := ["마을","영화관 앞","강변","바람골역"]
const SIZES := [Vector3(.51,.132,.484),Vector3(.38,.451,.37),Vector3(.512,.278,.421)]
const BASE := {"v":0,"partner":-1,"left":0,"where":-1,"made":0,"served":0,"runs":0,"fans":0,"pose":[]}
var actors: Node3D
var customer: Node3D
var opened_at := Vector3.INF
var tilt := .0
var amount := 0.
var squeeze := .0
var pan := .0
var tipped := 0
var token := 0
var token_rev := -1
var flight := -1.
var catcher := [-1.,-1.]
var contacts := [-9.,-9.]
var interval := .0
var wire := []
var last_serial := -1
var tim := .0
var landed := false

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=BASE.size() or not d.has_all(BASE.keys()): return false
	if not number(d.v,1,2147483647) or not number(d.partner,-1,1) or not number(d.left,0,3) or not number(d.where,-1,3) or not number(d.made,0,1): return false
	if not number(d.served,0,3000000) or not number(d.runs,0,1000000) or not number(d.fans,0,4095): return false
	if int(d.served)+int(d.left)!=int(d.runs)*3: return false
	if d.partner<0: return not d.left and d.where<0 and not d.made and d.pose==[]
	return d.left>0 and pose_valid(d.pose) and (d.where>=0 or not d.made)

func sheet() -> Dictionary:
	var d := record()
	return d if d else BASE

func hired() -> bool: return sheet().partner>=0
func opened() -> bool: return sheet().where>=0
func ready() -> bool: return bool(sheet().made)
func meal() -> int: return (int(sheet().partner)+int(sheet().served)+maxi(0,int(sheet().where)))%3
func cart() -> RigidBody3D: return game.life.haul.body(CART)
func dish() -> RigidBody3D: return game.life.haul.body(FOOD)
func here_cart(p: int) -> bool: return roads() and cart()!=null and near(p,flat(cart().position),2.78) and absf(where(p).y-cart().position.y)<2.85
func patron() -> String: return PEOPLE[sheet().where][meal()] if opened() else ""
func regular(k: int) -> int:
	for i in 4:
		var j := (3-i)*3+k
		if int(sheet().fans)&(1<<j): return 3-i
	return -1

func vendor(k: int) -> Vector2:
	var c = game.life.commons
	var shop := 1 if not k else 5
	return c.go(shop,Vector3(-5.67,0,14.87)) if c.picked(shop/2) else Vector2(-74+5*k,-54)

func place0(k: int) -> Vector3:
	# Leave the tank and its owner on the right of the tea house clear.
	# This is a new rental or an explicit return, never a saved placement.
	return world(vendor(k)+Vector2(2.49 if k==0 else -2.49,1.13),.657)
func position_of(k: int) -> Vector2: return [Vector2.ZERO,game.life.film.cinema(),game.life.film.SHORE,game.life.film.HALT][k]
func venue(at: Vector2) -> int:
	for j in [1,2,3]:
		if at.distance_squared_to(position_of(j))<60.*60.: return j
	return 0

func plate() -> Vector3:
	return cart().transform*(Art.PLATE+Vector3.UP*(float(SIZES[meal()].y)*.51-.06))

func counter() -> Vector2:
	return flat(cart().transform*Vector3(2.73,0,.54)) if cart() else Vector2.INF

func definition(slot: int,k: int) -> Array:
	if slot==CART and k in [0,1]: return [BACKERS[k]+" 조리대",Vector3(1.78,1.11,1.126),62.,1]
	if slot==FOOD and k in [0,1,2]: return [NAMES[k],SIZES[k],1.95 if not k else 2.16,0]
	return []

func dress(n: Node3D,k: int,look: int):
	if n.get_parent().get_meta("label","") in NAMES:
		Art.food(game,n,k,look)
		n.get_parent().angular_damp = .055
	else: Art.cart(game,n,k)

func begin():
	super.begin()
	token_rev = -1
	last_serial = -1
	tim = 0.
	clear_round()

# The guest can receive hire and open in one update, or see the new
# customer before the first pan snapshot. Sequence actions within the
# saved revision, never by counting the number of local mesh refreshes.
func align_token():
	var current := rev()
	if token_rev!=current:
		token_rev = current
		token = 0
	elif authority():
		# A remount of the same order cancels pre-remount button presses.
		token += 1
	wire.clear()

func clear_round():
	align_token()
	pan = 0.
	tipped = 0
	squeeze = 0.
	amount = 0.
	tilt = 0.
	flight = -1.
	catcher.fill(-1.)
	contacts.fill(-9.)
	landed = false

func mount(s):
	super.mount(s)
	actors = null
	customer = null
	last_serial = -1
	opened_at = Vector3.INF
	sync()

func resume():
	super.resume()
	sync()

func stop():
	actors = null
	customer = null
	super.stop()

func sync():
	if not roads(): return
	var h = game.life.haul
	if last_serial!=rev():
		clear_round()
		last_serial = rev()
		remove(customer)
		customer = null
	if authority():
		if not hired():
			h.erase(FOOD)
			h.erase(CART)
		elif not cart():
			var d := sheet()
			h.make(CART,d.partner,0,pose_xyz(d.pose),pose_angles(d.pose))
	if not hired():
		observed = rev()
		return
	if not cart(): return
	if authority():
		if not opened() or (dish() and h.units[FOOD].model!=meal()): h.erase(FOOD)
		if opened() and not dish(): h.make(FOOD,meal(),int(ready()),plate(),cart().rotation)
		if dish():
			h.dress(FOOD,int(ready()))
			if not h.pinned(FOOD): at_plate()
		cart().freeze = opened() or h.units[CART].rig>=0
		h.changed()
	if opened():
		opened_at = cart().position
		if not is_instance_valid(customer):
			customer = visitor(area,world(counter()),patron(),["otter","cat","bunny"][meal()],3+meal())
			Shape.plaque(game.street(),customer,Vector3(.0,2.734,.0),NAMES[meal()],1.741,.41,"6c4c3c")
	else: opened_at = Vector3.INF
	observed = rev()
	draw()

func at_plate():
	if not dish() or not cart() or not opened(): return
	var b := dish()
	b.freeze = not ready()
	b.collision_layer = 32 if ready() else 0
	b.transform = Transform3D(cart().basis,plate())
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.reset_physics_interpolation()
	flight = -1.
	b.sleeping = false

func checkpoint_now():
	if not authority() or not roads() or not hired() or not cart() or shipped(CART) or cart().linear_velocity.length_squared()>.34: return
	var d := sheet().duplicate(true)
	var pos := pose_of(cart())
	if pose_valid(pos) and pos!=d.pose:
		d.pose = pos
		if save(0,d):
			last_serial = rev()
			align_token()

func peer_left(p: int):
	catcher[p] = -1.
	contacts[p] = -9.
	tilt = .0
	if authority() and opened() and not ready():
		if flight>=0: at_plate()
		send()

func storefront():
	if not is_instance_valid(actors) and (closest(vendor(0),71.) or closest(vendor(1),71.)):
		actors = game.group(area)
		for k in 2:
			var person = visitor(actors,world(vendor(k)),BACKERS[k],["duck","hound"][k],k+1)
			game.cylinder(person,Vector3(0,1.92,.0),.251,.208,"fff2da")
			Shape.plaque(game.street(),person,Vector3(0,2.743,0),"간식차 대여",1.572,.416,"6b5842")
	elif is_instance_valid(actors) and not closest(vendor(0),87.) and not closest(vendor(1),87.):
		remove(actors)
		actors = null

func start_day(p: int,k: int):
	if hired() or not resident(p,vendor(k)): return
	var d := sheet().duplicate(true)
	var at := place0(k)
	d.pose = [roundi(at.x*100),roundi(at.y*100),roundi(at.z*100),0,0,0]
	d.partner = k
	d.left = 3
	d.runs += 1
	if changed_event(p,d,"hire",k,"간식차 · 재료 세 묶음",-30): sync()

func set_open(p: int,op: bool):
	if op==opened() or not here_cart(p) or not vacant(p) or cart().basis.y.y<.866: return
	var h = game.life.haul
	if h.held(CART) or shipped(FOOD) or game.life.rigging.tied(0,252) or cart().linear_velocity.length_squared()>.35: return
	if h.units[CART].rig>=0:
		var j: int = h.units[CART].rig
		if j>=game.street().rigs.size() or absf(game.street().rigs[j].speed)>.14: return
	if op and absf(Ground.elevation(counter())-cart().position.y)>3.48: return
	if ready(): return say(p,"포장한 간식을 먼저 건네 주세요.")
	var d := sheet().duplicate(true)
	d.where = venue(flat(cart().position)) if op else -1
	if h.units[CART].rig<0: d.pose = pose_of(cart())
	if save(p,d):
		sync()
		if op: game.life.broadcast(patron()+"   ·   "+DIALOG[d.where])

func finish(p: int):
	if ready() or not opened() or not dish(): return
	var d := sheet().duplicate(true)
	d.made = 1
	if save(p,d):
		sync()
		game.life.broadcast(NAMES[meal()]+"   ·   포장이 끝났어요.")

func sell(p: int):
	if not ready() or not dish() or not cart() or not near(p,counter(),2.69) or not can_walk(p): return
	var h = game.life.haul
	if h.grip[p]!=FOOD and (h.pinned(FOOD) or dish().position.distance_to(world(counter(),1.))>1.62): return
	if h.grip[1-p]==FOOD or game.life.rigging.tied(0,253): return
	var d := sheet().duplicate(true)
	var k := meal()
	d.fans = int(d.fans)|(1<<(d.where*3+k))
	d.made = 0
	d.left -= 1
	d.served += 1
	if not d.left:
		d.partner = -1
		d.where = -1
		d.pose = []
	if changed_event(p,d,"sell",k,"간식차 · "+NAMES[k],MONEY[k]):
		h.erase(FOOD)
		sync()

func serve_key() -> String: return "sell/%d"%rev()

func hand(p: int,key: String) -> String:
	if key=="punch" and ready() and near(p,here(1-p),5.04): return "pass/"+str(rev())
	if not ready() or not near(p,counter(),2.69) or not dish(): return ""
	return serve_key() if key=="ride" else ""

func pass_food(p: int):
	var h = game.life.haul
	if not ready() or h.grip[p]!=FOOD or h.held(FOOD) and h.grip[1-p]==FOOD or not dish(): return
	if not near(p,here(1-p),5.04): return
	var b := dish()
	var diff := where(1-p)+Vector3.UP*1.19-b.position
	if not diff.is_finite() or diff.length()>6.: return
	h.release_slot(p,FOOD)
	b.linear_velocity = (diff/.61)+Vector3.UP*2.99
	b.angular_velocity = Vector3(3.,.42,1.)
	h.publish()

func capture(p: int):
	if not dish() or not vacant(p) or not ready() or shipped(FOOD): return
	var h = game.life.haul
	var at := where(p)+Vector3.UP*1.1
	if dish().position.distance_squared_to(at)>2.45: return
	var ray := PhysicsRayQueryParameters3D.create(dish().global_position,area.to_global(at),1)
	if not area.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return
	h.take(p,FOOD)
	catcher[p] = -1.

func flip(p: int):
	var b := dish()
	if flight>=0. or not b: return
	if b.position.distance_squared_to(plate())>1.12: at_plate()
	b.freeze = false
	b.collision_layer = 32
	b.sleeping = false
	b.angular_velocity = cart().basis.x*5.82
	b.linear_velocity = Vector3.UP*2.81+cart().basis.x*(pan*.89)
	flight = 0.
	landed = false
	tipped = p

func cook(p: int,op: String):
	if not dish() or not opened() or ready() or not here_cart(p) or not vacant(p): return
	token += 1
	contacts[p] = tim
	match meal():
		0:
			if op=="cook": flip(p)
			else: pan = clampf(pan+(.41 if p else -.41),-.9,.9)
		1:
			if op=="cook": tilt = .89 if tilt<.2 else .0
			else: tilt = .43 if tilt<.16 else .0
			if tilt==0. and amount>=.71 and amount<=1.015: finish(p)
		2:
			if op=="cook": squeeze = minf(1.,squeeze+(.61 if tim-contacts[1-p]<1.57 else .38))
			elif squeeze>=.79: finish(p)
	send()

func simulate(dt: float):
	if ready():
		for p in 2:
			if catcher[p]>tim: capture(p)
		return
	match meal():
		0:
			if flight>=0.:
				flight += dt
				var b := dish()
				if not b: return
				var dir := cart().basis.y
				var side := (b.position-plate()).dot(cart().basis.x)
				if flight>.29 and b.basis.y.dot(dir)<-.63:
					landed = true
					for p in 2:
						if catcher[p]>tim and here_cart(p) and b.position.distance_to(where(p)+Vector3.UP*1.16)<2.13:
							finish(p)
							if ready(): game.life.haul.take(p,FOOD)
							return
				if flight>.36 and b.linear_velocity.y<0. and b.position.y<=plate().y+.083 and absf(side)<.656 and b.position.distance_squared_to(plate())<.576:
					if landed: finish(tipped)
					else: at_plate()
				elif flight>1.77:
					if not shipped(FOOD): at_plate()
			pan = move_toward(pan,0.,dt*.123)
		1:
			if tilt>0.:
				amount += dt*(.21 if tilt<.5 else .37)
				if amount>1.02:
					amount = .19
					tilt = .0
					token += 1
					game.life.broadcast("넘친 컵을 닦았어요. 남은 음료로 이어서 따라요.")
		2:
			if squeeze>0. and tim-maxf(contacts[0],contacts[1])>1.67: squeeze = maxf(0.,squeeze-dt*.087)

func draw():
	if not cart() or not roads(): return
	var h = game.life.haul
	var n: Node3D = h.units[CART].skin
	if not is_instance_valid(n) or not n.has_node("Awning"): return
	n.get_node("Awning").visible = opened()
	var idle := opened() and not ready()
	n.get_node("Hotplate").rotation.z = -pan*.197
	n.get_node("Pour").visible = idle and meal()==1
	n.get_node("Pour").rotation.z = -tilt
	n.get_node("Stream").visible = idle and meal()==1 and tilt>0.
	n.get_node("Press").visible = idle and meal()==2
	n.get_node("Press").position.y = 1.008-squeeze*.243
	if not idle or not dish(): return
	var food: Node3D = h.units[FOOD].skin
	if not food: return
	if meal()==1 and food.has_node("Juice"):
		food.get_node("Juice").scale.y = maxf(.035,amount)
		food.get_node("Juice").position.y = -.12+.117*amount
	elif meal()==2: food.scale.y = 1.-squeeze*.381

func advance(dt: float):
	if not roads(): return
	wake -= dt
	if wake<=0.:
		wake = .418
		storefront()
	if not hired() and observed==rev(): return
	tim += dt
	if observed!=rev(): sync()
	if not opened() or not dish() or not cart(): return
	if authority():
		if cart().position.distance_squared_to(opened_at)>4.:
			# A parked pickup may drive away while cooking. Keep the paid
			# order and its original customer. Stop the portable kitchen
			# from drifting through a crowd or changing the current price.
			if game.life.haul.units[CART].rig>=0 and not shipped(FOOD):
				game.life.haul.latch(CART,-1)
				cart().freeze = true
				cart().position = world(flat(opened_at),.569)
				cart().rotation = Vector3(0,cart().rotation.y,0)
				sync()
				game.life.broadcast("차가 출발해 조리대를 가판대에 내려뒀어요.")
		simulate(dt)
		interval -= dt
		if interval<=.0:
			interval = .117
			var now: Array = pack().state
			if wire!=now:
				wire = now
				send()
	if closest(flat(cart().position),55.): draw()

func pack() -> Dictionary:
	return {"v":rev(),"state":[token,roundi(amount*100),roundi(squeeze*100),roundi(pan*100),roundi(tilt*100),int(flight>=0)]}

func read(d: Dictionary):
	if authority() or d.get("v")!=rev() or not row_ok(d.get("state"),[[0,2147483647],[0,103],[0,100],[-100,100],[0,100],[0,1]]): return
	if last_serial!=rev(): sync()
	var a: Array = d.state
	if token_rev==rev() and int(a[0])<token: return
	token_rev = rev()
	token = int(a[0])
	amount = a[1]*.01
	squeeze = a[2]*.01
	pan = a[3]*.01
	tilt = a[4]*.01
	flight = .0 if a[5] else -1.

func uses(p: int,key: String) -> bool:
	if not opened() or not here_cart(p): return false
	return (not ready() and key in ["grab","strap","ride"]) or (key=="ride" and near(p,counter(),2.69))

func local_action(p: int,key: String) -> String:
	if not roads() or not vacant(p): return ""
	if not hired():
		for k in 2:
			if key=="grab" and near(p,vendor(k),2.56):
				local_dialog(p,show_tab)
				return "menu/%d"%rev()
		return ""
	if opened() and ready() and key=="ride" and near(p,counter(),2.69): return serve_key()
	if not here_cart(p): return ""
	if key=="ride" and (ready() or (meal()==0 and flight>=0.)): return "catch/"+str(rev())
	if opened() and not ready() and key in ["grab","strap"]:
		var seq := token if token_rev==rev() else 0
		return ("cook" if key=="grab" else "assist")+"/%d/%d"%[rev(),seq]
	if key=="ride": return "open/%d/%d"%[rev(),int(not opened())]
	return ""

func act(p: int,a: PackedStringArray):
	if not roads() or a.size()<2 or a[1]!=str(rev()): return
	match a[0]:
		"hire":
			if a.size()==3 and whole(a[2],0,1): start_day(p,int(a[2]))
		"open":
			if a.size()==3 and a[2] in ["0","1"]: set_open(p,a[2]=="1")
		"cook","assist":
			if a.size()==3 and a[2]==str(token): cook(p,a[0])
		"catch":
			if not vacant(p) or not opened() or not here_cart(p): return
			catcher[p] = tim+1.48
			if ready(): capture(p)
		"sell": sell(p)
		"pass": pass_food(p)
		"recover":
			if not opened() or not here_cart(p) or shipped(FOOD) or not dish() or dish().linear_velocity.length_squared()>.22: return
			at_plate()
			game.life.haul.changed()
		"pack":
			if not hired() or not cart() or shipped(FOOD) or shipped(CART) or cart().linear_velocity.length_squared()>.18 or not vacant(p) or not near(p,vendor(sheet().partner),2.7): return
			cart().transform = Transform3D(Basis.IDENTITY,place0(sheet().partner))
			cart().reset_physics_interpolation()
			if opened(): sync()
			checkpoint_now()

func cue(p: int) -> String:
	if not roads() or not vacant(p): return ""
	if not hired():
		for k in 2:
			if near(p,vendor(k),2.56): return BACKERS[k]+"   ·   좌클릭  간식차"
	if not here_cart(p): return ""
	if not opened(): return "F   ·   간식차 펼치기"
	if ready(): return "좌클릭  포장 집기    ·    손님 옆에서 F"
	match meal():
		0: return "F  받아 담기" if flight>=0. else "좌클릭  뒤집기    ·    Q  철판 기울이기"
		1: return "좌클릭  기울이기 / 세우기    ·    Q  천천히    ·    %d%%"%roundi(amount*100)
		_: return "좌클릭  누르기    ·    Q  포장    ·    %d%%"%roundi(squeeze*100)

func cards(ui):
	if hint_off(ui): return
	ui.describe(title,"한 번에 세 팀만 받아요. 남은 재료와 포장한 메뉴는 다음에도 남아 있어요.","간식은 동료 쪽으로 G로 던지거나 손님 곁에서 F로 건네요.")
	if not roads():
		ui.card("외출","잠깐 쉬는 시간","재료는 상하지 않아요.","닫기",ui.close)
		return
	if not hired():
		for k in 2:
			if resident(game.my,vendor(k)):
				ui.card("제휴",BACKERS[k],"세 팀 재료 30코인   ·   빈 적재함이나 손수레로 옮길 수 있어요.","빌리기",perform.bind("hire/%d/%d"%[rev(),k]))
			else: route_card(ui,"제휴",BACKERS[k],"가게 앞에서 이동식 조리대를 빌려요.",vendor(k))
	else:
		if cart(): route_card(ui,"영업",BACKERS[sheet().partner]+"   ·   %d팀 남음"%sheet().left,"원하는 곳에 세운 뒤 F로 펼쳐요.",flat(cart().position))
		if opened():
			ui.card("주문",patron()+"   ·   "+NAMES[meal()],DIALOG[sheet().where]+("   포장 완료" if ready() else ""),"다시 담기",perform.bind("recover/"+str(rev())))
		if resident(game.my,vendor(sheet().partner)):
			ui.card("회수","조리대 돌려받기","밧줄이나 짐칸에서 풀어야 해요. 재료 수는 그대로예요.","되찾기",perform.bind("pack/"+str(rev())))
	for j in 3:
		var f := regular(j)
		if f>=0: ui.card("단골",NAMES[j],PLACE[f]+"에서 다시 만나기로 했어요.","")
