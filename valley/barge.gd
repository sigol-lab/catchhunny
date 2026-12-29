extends "res://valley/star.gd"
const Art = preload("res://valley/river_yard.gd")
const Floor = preload("res://valley/rolling_floor.gd")
const Feed = preload("res://valley/deck_feed.gd")
const K := 54
const BLANK := {"v":0,"job":-1,"won":0,"runs":0,"lit":0,"port":0}
const JOB := ["매표소 간판 인양","떠내려간 가판대","야간 등부표 수리"]
const PRICES := [392,457,436]
const GOODS := [["옛 간판",Vector3(2.4,1.152,.429),74.,0],["떠내려간 가판대",Vector3(1.91,1.211,1.234),104.,0],["등부표",Vector3(1.06,1.246,1.06),53.,1]]
const START := [Vector2(801,-187.6),Vector2(885,-176.2),Vector2(846,-189.)]
const LINES := ["매표소 글씨가 아직 보인대요. 어느 쪽 부두에든 무사히 올려 주세요.","가판대 다리가 모래에 박혔어요. 건져서 똑바로 세워 주세요.","어둠 속 작은 불빛을 고쳐 인양품 선 안에 놓아 주세요."]
const ZONE := Rect2(754,-196,205,26)
const RIVER := Rect2(771.1,-196,163.8,26)
var feed = Feed.new()
var deck
var boat
var port := 0
var dock := 0
var pilot := -1
var line := -1
var ramp := 1.
var anchor := true
var heel := .0
var bank := .0
var roll_velocity := .0
var pitch_velocity := .0
var velocity := Vector2.ZERO
var point0: Vector2 = Art.BERTH[0]
var target := Vector2.ZERO
var trim := Vector2.ZERO
var tide := .0
var tick := .0
var steps := 0
var received := -1
var action_id := 0
var last := []
var last_actor := 0
var safe := .0
var detail: Node3D
var load_kg := .0

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=BLANK.size() or not d.has_all(BLANK.keys()): return false
	return number(d.v,1,2147483647) and number(d.job,-1,2) and number(d.won,0,7) and number(d.runs,0,9999999) and number(d.port,0,1) and number(d.lit,0,1) and (not d.lit or d.job==2)

func sheet() -> Dictionary:
	var d := record()
	return d if d else BLANK

func job() -> int: return int(sheet().job)
func object() -> RigidBody3D: return game.life.haul.body(K)
func sitting(p: int) -> bool: return pilot==p and roads() and is_instance_valid(deck)
func definition(slot: int,k: int) -> Array: return GOODS[k] if slot==K and k in [0,1,2] else []
func dress(n: Node3D,k: int,look: int): Art.object(game,n,k,look)
func office(j: int) -> Vector2: return Art.PIER[j]+Vector2(-10.12 if not j else 10.12,2.22)
func address(v: Vector3) -> Vector2: return flat(deck.transform*v) if is_instance_valid(deck) else point0
func goal(j: int,k: int) -> Vector3: return point(Art.GOAL[j],Art.GAUGE+GOODS[k][1].y*.5+.029)
func beside(p: int,v: Vector3,r:=1.88) -> bool:
	return available() and roads() and is_instance_valid(deck) and near(p,address(v),r) and game.in_village(p) and not game.life.haul.busy(p)

func begin():
	super.begin()
	steps = 0
	received = -1
	action_id = 0
	land(int(sheet().port))
	feed.clear()
	last.clear()

func land(i: int):
	port = i
	point0 = Art.BERTH[i]
	target = point0
	velocity = Vector2.ZERO
	dock = i
	pilot = -1
	line = -1
	anchor = true
	ramp = 1.
	heel = 0.
	bank = 0.
	roll_velocity = .0
	pitch_velocity = .0
	safe = 0.
	tide = 0.
	tick = 0.
	load_kg = 0.
	if is_instance_valid(deck): deck.jump(pose())

func pose() -> Transform3D:
	var wave := .0 if dock>=0 else .039*sin(tide*2.14)-minf(.09,load_kg*.00023)
	return Transform3D(Basis.from_euler(Vector3(heel,0,bank)),point(point0,Art.GAUGE+wave))

func mount(s):
	super.mount(s)
	feed.clear()
	boat = null
	deck = null
	detail = null
	if authority() or received<0: land(int(sheet().port))
	for j in 2:
		footprints.append([Art.GOAL[j]+Vector2((-7 if not j else 7),0),Vector2(17.,4.3)])
		Art.pier(game,area,j)
	footprints.append([Vector2(852,-183),Vector2(86,14)])
	deck = Floor.new()
	if not authority(): deck.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	deck.install(area,pose(),Art.WIDTH)
	sync()
	refresh()

func refresh():
	if not roads() or not is_instance_valid(deck): return
	var by := closest(point0,135. if boat else 120.)
	if by and not boat:
		boat = Art.new()
		boat.fit(game,deck,area)
		boat.animate(deck,dock,ramp,velocity.x,0.)
	elif boat and not by:
		remove(boat.rope)
		remove(boat.cable)
		for child in deck.get_children():
			if child!=deck.deck: remove(child)
		boat = null
	var show := closest(Art.GOAL[0],88.) or closest(Art.GOAL[1],88.)
	if show and not is_instance_valid(detail):
		detail = game.group(area)
		for j in 2:
			var n = visitor(detail,point(office(j),Art.GAUGE),["강물","은별"][j],["otter","duck"][j],3+j)
			Shape.plaque(game.street(),n,Vector3(0,2.84,0),"인양 사무소",1.8,.384,"466d69")
	elif not show and is_instance_valid(detail):
		remove(detail)
		detail = null

func stop():
	deck = null
	boat = null
	pilot = -1
	line = -1
	feed.clear()
	super.stop()

func resume():
	super.resume()
	feed.clear()
	pilot = -1
	anchor = true
	line = -1
	if is_instance_valid(deck): deck.jump(pose())
	sync()

func checkpoint_now():
	if not authority() or not roads() or not is_instance_valid(deck): return
	if dock>=0 and dock!=int(sheet().port):
		var d := sheet().duplicate(true)
		d.port = dock
		save(last_actor,d)

func peer_left(p: int):
	if pilot==p:
		pilot = -1
		anchor = true
		velocity = Vector2.ZERO
	if line==p: line = -1
	action_id += 1
	if authority() and roads(): send()

func sync():
	if not roads(): return
	observed = rev()
	if not authority(): return
	var h = game.life.haul
	var k := job()
	if object() and (k<0 or h.units[K].model!=k): h.erase(K)
	if k<0: return
	if not object():
		var b = h.make(K,k,int(sheet().lit),point(START[k],GOODS[k][1].y*.5+.256))
		if b: b.angular_damp = 2.93
	else: h.dress(K,int(sheet().lit))

func strap(k: int) -> bool:
	var h = game.life.haul
	if not is_instance_valid(deck) or not roads() or h.aboard(62) or not h.body(k) or h.units[k].rig>=0: return false
	if k in [52,53] or h.body(k).mass>498.: return false
	return deck.contains(h.body(k).global_position,-.012,2.53)

func tie_pos(k: int) -> Vector3:
	var at: Vector3 = deck.to_local(game.life.haul.body(k).global_position)
	return Vector3(snappedf(clampf(at.x,-1.97,1.97),.01),0.,snappedf(clampf(at.z,-1.71,1.71),.01))

func follow(k: int,display:=false):
	if not is_instance_valid(deck) or not roads(): return
	var row: Dictionary = game.life.haul.units[k]
	var tr: Transform3D = deck.presented_pose() if display else deck.global_transform
	row.b.global_transform = tr.translated_local(row.offset+Vector3.UP*(row.size.y*.5+.026))

func nearest_port() -> int:
	for j in 2:
		if absf(Art.BERTH[j].x-point0.x)<5.18 and absf(Art.BERTH[j].y-point0.y)<3.43: return j
	return -1

func crew_moment() -> Vector3:
	var result := Vector3.ZERO
	for p in 2:
		if not sitting(p) and not deck.crew(game,p): continue
		var pos: Vector3 = deck.to_local(game.current(p).players[p].global_position)
		var m := 82. if game.with_pet(p) else 68.
		result += Vector3(pos.x*m,m,pos.z*m)
	var h = game.life.haul
	for k in h.units:
		var b: RigidBody3D = h.body(k)
		if not b or h.units[k].rig>=0 and h.units[k].rig!=62: continue
		if not deck.contains(b.global_position,.08,2.61): continue
		var pos: Vector3 = deck.to_local(b.global_position)
		result += Vector3(pos.x*b.mass,b.mass,pos.z*b.mass)
	if line>=0: result += Vector3(51.,22.,-122.)
	return result

func simulate(dt: float):
	if pilot>=0 and (not game.in_village(pilot) or not near(pilot,point0,6.33)):
		pilot = -1
		anchor = true
	if line>=0 and (not object() or shipped(K) or not near(line,point0,6.)): line = -1
	var drive := Vector2.ZERO
	if pilot>=0:
		var input: Vector2 = game.current(pilot).motion[pilot]
		drive = Vector2(-input.y,input.x)
	var weight := crew_moment()
	load_kg = weight.y
	var low := .026 if dock>=0 else 1.
	var pull := clampf(weight.z*.00065,-.227,.227)*low
	var side := clampf(-weight.x*.000356,-.158,.158)*low
	roll_velocity += (pull-heel)*dt*11.72
	roll_velocity *= exp(-dt*4.75)
	heel = clampf(heel+roll_velocity*dt,-.286,.286)
	pitch_velocity += (side-bank)*dt*13.
	pitch_velocity *= exp(-dt*5.11)
	bank = clampf(bank+pitch_velocity*dt,-.203,.203)
	if dock>=0:
		var gap: Vector2 = Art.BERTH[dock]-point0
		point0 = point0.move_toward(Art.BERTH[dock],dt*2.98)
		velocity = gap.limit_length(2.98)
		if gap.length()<.023:
			ramp = move_toward(ramp,1.,dt*1.24)
			velocity = Vector2.ZERO
		if ramp==1. and port!=dock:
			port = dock
			checkpoint_now()
	else:
		ramp = move_toward(ramp,0.,dt*1.442)
		var flow := Vector2(.41+.07*sin(tide*.367),.28*cos(tide*.528))
		var max0 := 8.32/(1.+load_kg*.00068)
		var desired := drive*max0+flow
		if anchor or ramp>.19: desired = Vector2.ZERO
		velocity = velocity.move_toward(desired,dt*(5.24 if anchor else 2.64)/(1.+load_kg*.00062))
		point0 += velocity*dt
		var next := point0.clamp(Vector2(777.,-192.27),Vector2(929.,-173.73))
		if next.x!=point0.x: velocity.x = 0.
		if next.y!=point0.y: velocity.y = 0.
		point0 = next
	deck.shift(pose(),dt)
	if pilot>=0: hold_helm()
	move_items(dt)
	safety()
	if job()>=0 and object(): resolve(dt)

func hold_helm(display:=false):
	if pilot<0 or not roads() or not is_instance_valid(deck): return
	var u = game.current(pilot)
	var a: CharacterBody3D = u.players[pilot]
	var tr: Transform3D = deck.presented_pose() if display else deck.global_transform
	a.global_position = tr*(Art.HELM+Vector3(-.822,.041,0.))
	a.rotation.y = PI*.5
	a.velocity = Vector3.ZERO
	u.impulses[pilot] = Vector3.ZERO
	u.footing[pilot].reset()

func move_items(dt: float):
	var h = game.life.haul
	for k in h.units:
		var b: RigidBody3D = h.body(k)
		if not b: continue
		if h.units[k].rig==62:
			follow(k)
			continue
		if h.pinned(k) or b.freeze: continue
		if deck.contains(b.global_position,.04,2.18) and b.position.y>deck.position.y+minf(.13,h.units[k].size.y*.18):
			deck.slide_cargo(b,dt,.84)
		elif RIVER.has_point(flat(b.position)):
			# Keep one free load afloat. A rope, crane or the onboard
			# tackle can still pull it from either landing.
			var level := maxf(.18,minf(.92,h.units[k].size.y*.52))+.091+.052*sin(2.23*tide+k)
			if b.position.y<level+.15 and line<0:
				var rise: float = (level-b.position.y)*45.-b.linear_velocity.y*7.47
				b.apply_central_force(Vector3(.123-b.linear_velocity.x,clampf(9.8+rise,-1.,38.),.16*sin(tide*.357)-b.linear_velocity.z)*b.mass)
				if b.position.z< -193. or b.position.z> -173.:
					b.apply_central_force(Vector3(0.,0.,(-183.-b.position.z)*.52)*b.mass)
	if line<0: return
	var b := object()
	var local: Vector3 = deck.to_local(b.global_position)
	var lift := Vector3(.674,1.16,-.744)
	if absf(local.z)>2.63 or absf(local.x)>3.939: lift.y = 2.22
	if local.length()>15.: line = -1; return
	var to: Vector3 = (deck.transform*lift-b.position)
	var force: Vector3 = (to*5.32).limit_length(4.571)+deck.pace-b.linear_velocity
	b.apply_central_force((force*8.93+Vector3.UP*9.8)*b.mass)
	b.angular_velocity = b.angular_velocity.lerp(b.basis.y.cross(Vector3.UP)*3.4,.16)
	if to.length()<.378 and b.linear_velocity.length()<1.2:
		line = -1
		b.linear_velocity = Vector3.DOWN*.46

func safety():
	for p in 2:
		if sitting(p) or not game.current(p).on_road(p) or game.current(p).seat[p]: continue
		var at := here(p)
		if not ZONE.has_point(at) or deck.crew(game,p) or where(p).y>.22: continue
		if not RIVER.has_point(at) and absf(at.y+183.)<3.61: continue
		var u = game.current(p)
		if game.life.haul.busy(p): game.life.haul.leave(p)
		var v := point(Art.GOAL[0 if at.x<846. else 1],Art.GAUGE+.131)+Vector3(.0,.0,1.41)
		if point0.distance_squared_to(at)<51.: v = deck.transform*Vector3(-2.188,.121,-.321)
		u.players[p].global_position = area.to_global(v)
		u.players[p].velocity = Vector3.ZERO
		u.impulses[p] = Vector3.ZERO
		u.footing[p].reset()
		u.players[p].reset_physics_interpolation()

func resolve(dt: float):
	var b := object()
	if shipped(K) or line>=0 or b.linear_velocity.length_squared()>.135 or b.angular_velocity.length_squared()>.185 or b.basis.y.y<.824 or (job()==2 and not sheet().lit):
		safe = 0.
		return
	var j := 0 if b.position.x<846. else 1
	var delta := (b.position-goal(j,job())).abs()
	if delta.x>1.319 or delta.z>.893 or delta.y>.239:
		safe = 0.
		return
	safe += dt
	if safe<.64: return
	safe = .0
	var k := job()
	var d := sheet().duplicate(true)
	d.won = int(d.won)|(1<<k)
	d.job = -1
	d.runs += 1
	d.lit = 0
	if changed_event(last_actor,d,"deliver",k,JOB[k],PRICES[k]): sync()

func pack() -> Dictionary:
	if not roads() or not is_instance_valid(deck): return {}
	return {"i":steps,"state":[roundi(point0.x*100),roundi(point0.y*100),roundi(velocity.x*100),roundi(velocity.y*100),roundi(heel*1000),roundi(bank*1000),dock,roundi(ramp*100),int(anchor),pilot,line,action_id,roundi((deck.position.y-Art.GAUGE)*1000)],"aboard":feed.frame(game,deck)}

func read(d: Dictionary):
	if authority() or not number(d.get("i"),received+1,2147483647) or not Feed.valid(d.get("aboard")): return
	if not row_ok(d.get("state"),[[77600,93000],[-19300,-17300],[-1010,1010],[-1010,1010],[-296,296],[-221,221],[-1,1],[0,100],[0,1],[-1,1],[-1,1],[0,2147483647],[-150,100]]): return
	var v: Array = d.state
	target = Vector2(v[0],v[1])*.01
	velocity = Vector2(v[2],v[3])*.01
	trim = Vector2(v[4],v[5])*.001
	dock = int(v[6])
	ramp = int(v[7])*.01
	anchor = bool(v[8])
	pilot = int(v[9])
	line = int(v[10])
	action_id = int(v[11])
	received = int(d.i)
	if feed.snap or target.distance_squared_to(point0)>41.:
		point0 = target
		heel = trim.x
		bank = trim.y
		if is_instance_valid(deck): deck.jump(pose())
	feed.read(d.aboard)
	target_height = Art.GAUGE+v[12]*.001
	after_render()

var target_height := Art.GAUGE
func after_render(display:=false):
	if authority() or not roads() or not is_instance_valid(deck): return
	feed.render(game,deck,62,display)
	if pilot>=0: hold_helm(display)

func advance(dt: float):
	if not roads() or not is_instance_valid(deck): return
	wake -= dt
	if wake<=0.:
		wake = .432
		refresh()
	if observed!=rev(): sync()
	if not boat and dock>=0 and ramp==1. and pilot<0 and job()<0 and not game.life.haul.aboard(62) and feed.targets.is_empty(): return
	tide += dt
	if authority():
		simulate(dt)
		tick -= dt
		if tick<=0.:
			tick = .092
			var data := pack()
			var keys := [data.state,data.aboard]
			if keys!=last:
				last = keys
				steps += 1
				data.i = steps
				send(data)
	elif received>=0:
		feed.smooth(dt)
		var w := 1.-exp(-16.*dt)
		var pos := target+velocity*minf(feed.time,.097)
		point0 = point0.lerp(pos,w)
		heel = lerpf(heel,trim.x,w)
		bank = lerpf(bank,trim.y,w)
		var tr := pose()
		tr.origin.y = lerpf(deck.position.y,target_height,w)
		deck.shift(tr,dt)
		after_render()
	if boat:
		boat.animate(deck,dock,ramp,velocity.x,dt)
		boat.cable.visible = line>=0 and object()!=null
		if boat.cable.visible: Art.stretch(boat.cable,deck.transform*(Art.BLOCK+Vector3(0,3.19,-1.588)),object().position,.034)

func winch_ok(p: int) -> bool:
	if not object() or shipped(K): return false
	return beside(p,Art.BLOCK,2.47) and object().position.distance_squared_to(deck.position)<181.

func office_id(p: int) -> int:
	if not vacant(p): return -1
	for i in 2:
		if near(p,office(i),3.02): return i
	return -1

func control(p: int) -> bool: return sitting(p) or beside(p,Art.MOOR,1.52) or beside(p,Art.HELM,1.57)
func token(op: String) -> String: return op+"/%d"%action_id

func local_action(p: int,key: String) -> String:
	if not roads() or not is_instance_valid(deck) or not available(): return ""
	if sitting(p):
		if key in ["ride","recover","escape"]: return token("exit")
		if key=="strap": return token("cast")
		if key=="grab": return token("hold")
		return ""
	if key=="ride" and job()==2 and not sheet().lit and object() and near(p,flat(object().position),2.68) and vacant(p): return "fix/"+str(rev())
	if key=="ride" and (line==p or winch_ok(p)): return token("lift")
	if key=="ride" and pilot<0 and beside(p,Art.HELM,1.98): return token("pilot")
	if key=="strap" and control(p): return token("cast")
	if key=="grab" and office_id(p)>=0:
		local_dialog(p,show_tab)
		return "card/"+str(rev())
	return ""

func act(p: int,a: PackedStringArray):
	if not authority() or not roads() or not is_instance_valid(deck) or a.size()<2: return
	var d := sheet().duplicate(true)
	if a[0] in ["fix","order","release","float","call"]:
		if a[1]!=str(rev()): return
		match a[0]:
			"fix":
				if job()!=2 or d.lit or not object() or not vacant(p) or not near(p,flat(object().position),2.71): return
				d.lit = 1
			"order":
				if a.size()!=3 or not whole(a[2],0,2) or job()>=0 or office_id(p)<0: return
				d.job = int(a[2])
			"release","float":
				if not object() or shipped(K) or line>=0 or object().linear_velocity.length_squared()>.54: return
				if a[0]=="float":
					if office_id(p)<0: return
					object().position = point(START[job()],GOODS[job()][1].y*.5+.22)
					object().rotation = Vector3.ZERO
					object().linear_velocity = Vector3.ZERO
					object().angular_velocity = Vector3.ZERO
					object().reset_physics_interpolation()
					game.life.haul.publish()
					safe = 0.
					return
				d.job = -1
				d.lit = 0
			"call":
				var j := office_id(p)
				if j<0 or pilot>=0 or line>=0 or game.life.haul.aboard(62): return
				if not feed.frame(game,deck).is_empty(): return
				land(j)
				d.port = j
		last_actor = p
		if save(p,d):
			sync()
			if a[0]=="order": game.life.broadcast(LINES[job()])
			if a[0]=="call": tick = 0.
		return
	if a[1]!=str(action_id): return
	match a[0]:
		"pilot":
			if pilot>=0 or line==p or not beside(p,Art.HELM,2.11): return
			pilot = p
			hold_helm()
		"exit":
			if pilot!=p: return
			hold_helm()
			pilot = -1
			anchor = true
		"lift":
			if line!=p and not winch_ok(p): return
			if line>=0 and p!=line: return
			line = p if line<0 else -1
		"cast":
			if not control(p) or (pilot>=0 and pilot!=p): return
			if dock<0:
				dock = nearest_port()
				if dock<0: return say(p,"부두의 황동 기둥 사이로 접근해 주세요.")
				anchor = true
			elif ramp>.98:
				dock = -1
				anchor = false
			else: return
		"hold":
			if not sitting(p) or dock>=0: return
			anchor = not anchor
		_: return
	action_id += 1
	last_actor = p
	steps += 1
	send()

func cue(p: int) -> String:
	if not roads() or not is_instance_valid(deck): return ""
	if sitting(p):
		return "Q  출항   ·   F  조타 내려놓기" if dock>=0 else ("Q  접안    ·    " if nearest_port()>=0 else "")+("좌클릭  닻 감기" if anchor else "좌클릭  닻 내리기")+"   ·   F  일어나기"
	if job()==2 and not sheet().lit and object() and near(p,flat(object().position),2.68): return "F  등부표 수리"
	if line==p or winch_ok(p): return "F  인양줄 풀기" if line==p else "F  인양줄 감기"
	if beside(p,Art.HELM,1.98): return "F  조타    ·    W/S  앞뒤    ·    A/D  옆으로"
	if beside(p,Art.MOOR,1.52): return "Q  계류줄"
	if office_id(p)>=0: return "좌클릭   ·   강변 인양 사무소"
	return ""

func cards(ui):
	if hint_off(ui): return
	ui.describe(title,"서쪽과 동쪽 부두 어디든 건져 올려 주세요. 기존 도선은 북쪽에서 다녀요.","두 부두의 노란 선은 같은 접수처예요.   ·   승선만 해도 좋아요.")
	if not roads():
		ui.card("외출","작업선","마을에서 강변에 갈 수 있어요.","닫기",ui.close)
		return
	var j := office_id(game.my)
	var v := str(rev())
	if job()>=0:
		if object(): route_card(ui,"인양",JOB[job()],LINES[job()],flat(object().position))
		for n in 2: route_card(ui,"접수",["강변 접수처","섬 접수처"][n],"발을 뗀 뒤 받침 위에 세워 주세요.",Art.GOAL[n])
		if j>=0: ui.card("유실","물건 한 점 되찾기","줄과 손을 놓으면 원래 물가에 띄울 수 있어요.","다시 띄우기",perform.bind("float/"+v))
		ui.card("철회","인양만 중단","손이나 장비를 먼저 풀어 주세요.","철회",perform.bind("release/"+v))
	elif j>=0:
		for k in 3: ui.card("부탁",JOB[k]+("   ✓" if int(sheet().won)&(1<<k) else "")," %d코인   ·   "%PRICES[k]+LINES[k],"수락",perform.bind("order/%s/%d"%[v,k]))
	else:
		for n in 2: route_card(ui,"선착장",["강변 인양 사무소","섬 인양 사무소"][n],"간판, 가판대와 등부표 인양을 맡아요.",office(n))
	if j>=0: ui.card("호출","빈 작업선 부르기","갑판에 사람이나 짐이 있으면 호출할 수 없어요.","부르기",perform.bind("call/"+v))
	route_card(ui,"부두","작업선","짐 %d kg   ·   "%roundi(load_kg)+("접안" if dock>=0 else "닻 내림" if anchor else "운항 중"),point0)
