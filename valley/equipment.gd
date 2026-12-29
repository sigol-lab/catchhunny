extends RefCounted
## The home pickup already participates in the normal vehicle protocol.
## Only send the moving frame. Riders and the truck follow the same plate.
const K = preload("res://valley/build_kit.gd")
const S = preload("res://valley/shape.gd")
const G = preload("res://valley/chapter.gd")
const FLOOR := -4.25
const BAY := Vector3(2.853,2.372,5.244)
var tools := {}
var driving := -1
var lock := -1
var dirty := false
var cooldown := .0
var outside := false

func reset():
	tools.clear()
	driving = -1
	lock = -1
	dirty = false
	cooldown = .0
	outside = false

func open(rec):
	var shaft: bool = rec.kind==K.DECK
	var high := FLOOR if shaft else (1.421 if rec.kind==K.LIFT else 1.068)
	var start := K.floor_y(rec.level)
	tools[rec.id] = {"rec":rec,"height":high,"base":start,"y":0.,"goal":0,"cargo":false,
		"offset":Vector2.ZERO,"pilot":-1,"epoch":0,"at":Vector2.ZERO,"pull":.0,"sway":Vector2.ZERO,
		"speed":Vector2.ZERO,"a":Vector2.ZERO,"held":[]}
	pose(tools[rec.id])

func busy(id: int) -> bool:
	if not tools.has(id): return false
	var t: Dictionary = tools[id]
	return t.cargo or t.pilot>=0 or t.goal!=0 or t.y>.001

func position_in(t: Dictionary,pos: Vector3) -> Vector3:
	return t.rec.root.transform.affine_inverse()*pos

func reaches(g,t: Dictionary,p: int) -> bool:
	var v := position_in(t,g.truck.position if g.seat[p] else g.players[p].position)
	var r: Array = t.rec.row
	if absf(v.y)>1.77 and absf(v.y-t.y*t.height)>1.82 and not (t.rec.kind==K.DECK and absf(v.y-FLOOR)<1.63): return false
	return absf(v.x)<r[K.W]*.005+1.693 and absf(v.z)<r[K.D]*.005+1.599

func overlap_car(g,t: Dictionary) -> bool:
	var row: Array = t.rec.row
	return S.overlap(g.truck.position,Vector3(BAY.x,50.,BAY.z),g.truck.rotation.y,K.origin(row),K.span(row),K.yaw(row))

func centered(g,t: Dictionary) -> bool:
	var row: Array = t.rec.row
	var rel := position_in(t,g.truck.position)
	var turn := absf(wrapf(g.truck.rotation.y-K.yaw(row),-PI*.5,PI*.5))
	var w := (cos(turn)*BAY.x+sin(turn)*BAY.z)*.5
	var d := (sin(turn)*BAY.x+cos(turn)*BAY.z)*.5
	var spare := .427 if t.rec.kind==K.DECK else .259
	return absf(rel.x)+w<=row[K.W]*.005-spare and absf(rel.z)+d<=row[K.D]*.005-.116

func safety(g,t: Dictionary,down: bool) -> String:
	if absf(g.speed)>.087 and overlap_car(g,t): return "먼저 차를 완전히 멈춰 주세요."
	var row: Array = t.rec.row
	var y0: float = t.y*t.height
	var will_load := false
	var current: Vector3 = g.truck.position
	var end_y: float = t.height if down else .0
	if overlap_car(g,t):
		var rel := position_in(t,current)
		if not centered(g,t): return "네 바퀴를 발판 가운데 맞춰 주세요."
		if absf(rel.y-y0)>.263: return "아래쪽에 차량이 있어요."
		if lock!=-1 and lock!=t.rec.id: return "다른 장비에 차량이 걸려 있어요."
		if t.rec.kind==K.CRANE and (K.axis(rel)-t.at).length()>1.187: return "후크를 트럭 중앙에 맞춰 주세요."
		var motion := Vector3.UP*(end_y-y0)
		if g.truck.test_move(g.truck.global_transform,motion,null,.002,false): return "차량 위아래로 움직일 공간이 부족해요."
		will_load = true
	var crew := []
	for p in 2:
		if g.seat[p]: continue
		var at: Vector3 = g.players[p].position
		if not K.contact(row,K.axis(at),.338): continue
		var v := position_in(t,at)
		if v.y>maxf(y0,end_y)+2.51 or v.y<minf(y0,end_y)-1.754: continue
		if will_load:
			var local: Vector3 = g.truck.transform.affine_inverse()*at
			if absf(local.x)<1.84 and absf(local.z)<3.07: return "동료가 차량 바로 옆이나 위아래에 있어요."
		if t.rec.kind!=K.DECK: continue
		if absf(v.y-y0)>.425: return "승강기 위아래와 가장자리를 비워 주세요."
		if not K.contact(row,K.axis(at),-.384): return "발판에 완전히 올라서거나 한 걸음 물러나세요."
		crew.append(p)
	if t.rec.kind==K.CRANE and not will_load: return "후크 아래에 차를 세워 주세요."
	t.held = crew
	t.cargo = will_load
	if will_load:
		g.speed = 0.
		lock = t.rec.id
		t.offset = K.axis(position_in(t,current))-t.at
	return ""

func stamp(t: Dictionary,verb: String) -> String:
	return "%s/%d/%d"%[verb,t.rec.id,t.epoch]

func local_action(g,p: int,key: String) -> String:
	if tools.is_empty(): return ""
	if driving==p:
		for t in tools.values():
			if t.pilot==p:
				if key in ["strap","ride","recover","escape"]: return stamp(t,"stop")
				if key=="grab": return stamp(t,"move")
		return ""
	if key!="strap": return ""
	for t in tools.values():
		if not reaches(g,t,p): continue
		if t.rec.kind==K.CRANE: return stamp(t,"operate")
		return stamp(t,"move")
	return ""

func stop(g,t: Dictionary,p: int):
	t.pilot = -1
	driving = -1
	g.motion[p] = Vector2.ZERO
	t.speed = Vector2.ZERO
	t.epoch += 1
	dirty = true

func abandon(g,p: int):
	if p!=driving: return
	for t in tools.values():
		if t.pilot==p: stop(g,t,p)

func use(g,p: int,a: PackedStringArray) -> String:
	if a.size()!=3 or not G.whole(a[1],1,9999999) or not G.whole(a[2],0,2147483647): return ""
	var id := int(a[1])
	var t: Dictionary = tools.get(id,{})
	if t.is_empty() or t.epoch!=int(a[2]) or not reaches(g,t,p): return ""
	if a[0]=="stop":
		if t.pilot==p: stop(g,t,p)
		return ""
	if not g.seat[p] and (g.hit[p]>.17 or g.home.seated[p]>0 or g.playtime.kind[p] or g.pulling.has(true)): return "빈손으로 장비 옆에 서 주세요."
	if a[0]=="operate":
		if g.seat[p]: return "차에서 내려 기둥 옆에서 조작해요."
		if t.rec.kind!=K.CRANE or driving>=0: return "이미 사용 중인 크레인이에요."
		driving = p
		t.pilot = p
		t.epoch += 1
		dirty = true
		return "이동키로 대차 이동  ·  좌클릭 인양과 하강  ·  Q 그만"
	if a[0]!="move" or t.rec.kind==K.CRANE and t.pilot!=p: return ""
	if absf(t.y-t.goal)>.0001: return "이동 중이에요."
	var note := safety(g,t,t.goal==0)
	if note: return note
	t.goal = 1-t.goal
	t.epoch += 1
	dirty = true
	if t.rec.kind==K.DECK: return "지하 차고로 내려갑니다." if t.goal else "마당으로 올라갑니다."
	return "위로 들어 올려요." if t.goal else "내려놓을게요."

func pose(t: Dictionary):
	var rec = t.rec
	if not is_instance_valid(rec.root): return
	if rec.kind!=K.CRANE:
		rec.deck.position.y = t.height*t.y
	else:
		rec.cart.position.x = t.at.x
		rec.cart.position.z = t.at.y
		var depth: float = 1.484-float(t.y)*t.height
		var q := Vector3(t.sway.x,-depth,t.sway.y)
		rec.cable.position = q*.5
		rec.cable.basis = Basis(Quaternion(Vector3.DOWN,q.normalized())).scaled_local(Vector3(1,q.length(),1))
		rec.hook.position = q

func truck(g,t: Dictionary):
	if not t.cargo: return
	var p: Vector3 = g.truck.position
	p.y = t.base+t.height*t.y
	if t.rec.kind==K.CRANE:
		var center: Vector2 = t.at+t.offset+t.sway
		p = t.rec.root.transform*Vector3(center.x,t.height*t.y,center.y)
	g.truck.position = p
	g.speed = 0.
	for i in 2:
		if g.seat[i]: g.players[i].position = g.truck.transform*Vector3(-.59 if g.driver==i else .59,1.1,g.seat_z())

func bar(g,t: Dictionary,v: Vector2) -> bool:
	var u := K.transform(t.rec.row)*Vector3(v.x+t.offset.x,t.height*t.y,v.y+t.offset.y)
	for p in 2:
		if g.seat[p]: continue
		var mid: Vector3 = g.players[p].position
		if S.overlap(u+Vector3.UP*1.179,BAY,g.truck.rotation.y,mid+Vector3.UP*.847,Vector3(.91,1.823,.91),.0,.028): return true
	return g.truck.test_move(g.truck.global_transform,u-g.truck.position)

func traverse(g,t: Dictionary,dt: float):
	var axes := Vector2.ZERO
	if t.pilot>=0:
		if not reaches(g,t,t.pilot): stop(g,t,t.pilot)
		else: axes = g.motion[t.pilot].rotated(K.yaw(t.rec.row)).limit_length()
	var previous: Vector2 = t.speed
	t.speed = t.speed.move_toward(axes*(1.486 if t.cargo else 2.581),dt*4.19)
	var range0: Vector2 = K.axis(K.span(t.rec.row))*.5
	range0 -= Vector2(2.022,2.931) if t.cargo else Vector2(.739,.639)
	range0 = range0.max(Vector2(.3,.3))
	var dest: Vector2 = (t.at+t.speed*dt).clamp(-range0,range0)
	var load: Vector2 = t.sway
	if t.cargo and t.y<.862:
		t.speed = Vector2.ZERO
		return
	var feed: Vector2 = (previous-t.speed)*.36
	t.a += ((-t.sway*16.8-t.a*4.363)*dt+feed)
	t.sway = (t.sway+t.a*dt).limit_length(.177 if t.cargo else .43)
	if t.cargo and bar(g,t,dest+t.sway):
		t.speed = Vector2.ZERO
		t.sway = load
		t.a = Vector2.ZERO
	else: t.at = dest

func unsafe(g,t: Dictionary) -> bool:
	var row: Array = t.rec.row
	var y0: float = t.base+t.y*t.height
	var y1: float = t.base+t.height*t.goal
	for p in 2:
		if p in t.held or g.seat[p]: continue
		var v: Vector3 = g.players[p].position
		if v.y>maxf(y0,y1)+2.56 or v.y+1.727<minf(y0,y1)-.14: continue
		if t.rec.kind==K.DECK and K.contact(row,K.axis(v),.256): return true
		if t.cargo:
			var q: Vector3 = g.truck.transform.affine_inverse()*v
			if absf(q.x)<1.866 and absf(q.z)<3.061: return true
	return false

func carried(p: int) -> bool:
	if driving==p: return true
	for t in tools.values():
		if p in t.held: return true
	return false

func guide(g,t: Dictionary):
	if t.cargo: truck(g,t)
	for p in t.held:
		if g.seat[p]: continue
		g.players[p].position.y = t.base+t.y*t.height+.062
		g.players[p].velocity = Vector3.ZERO
		g.impulses[p] = Vector3.ZERO

func tick(g,dt: float,host: bool):
	if tools.is_empty(): return
	cooldown -= dt
	for t in tools.values():
		var moving: bool = t.y!=float(t.goal)
		var rolling: bool = t.pilot>=0 or t.speed.length_squared()>.0001 or t.sway.length_squared()>.00001
		if moving:
			if host and unsafe(g,t):
				if not t.get("paused",false):
					t.paused = true
					g.life.broadcast("일시 정지  ·  장비 아래에서 떨어지면 다시 움직여요.")
					dirty = true
				continue
			if host: t.paused = false
			if not t.get("paused",false):
				t.y = move_toward(t.y,t.goal,dt*(.305 if t.rec.kind==K.DECK else .63))
		if host and t.rec.kind==K.CRANE and rolling: traverse(g,t,dt)
		pose(t)
		guide(g,t)
		if moving and t.y==float(t.goal) and host:
			if t.rec.kind==K.DECK or t.goal==0:
				if t.cargo: lock = -1
				t.cargo = false
			t.held.clear()
			dirty = true
		if host and (moving or rolling) and cooldown<=0.: dirty = true
	if dirty: cooldown = .129

func return_drive(g,before: Transform3D):
	# Stop a wheel at an empty shaft edge. Deliberately don't move or snap
	# an occupied vehicle back onto the ground floor while it is downstairs.
	outside = false
	for t in tools.values():
		if t.rec.kind!=K.DECK or not overlap_car(g,t): continue
		if absf(g.truck.position.y-t.y*t.height)>.221:
			g.truck.transform = before
			g.speed = 0.
			outside = true
			return
	for t in tools.values():
		if t.rec.kind==K.CRANE and t.pilot>=0 and t.cargo: guide(g,t)

func pack() -> Array:
	var rows := []
	for id in tools:
		var t = tools[id]
		rows.append([id,roundi(t.y*10000.),t.goal,int(t.cargo),t.pilot,t.epoch,roundi(t.at.x*1000.),roundi(t.at.y*1000.),
			roundi(t.offset.x*1000.),roundi(t.offset.y*1000.),roundi(t.sway.x*1000.),roundi(t.sway.y*1000.),
			int(t.held.has(0))+2*int(t.held.has(1)),int(t.get("paused",false))])
	return rows

static func legal(rows) -> bool:
	if not G.rows_ok(rows,3,[[1,9999999],[0,10000],[0,1],[0,1],[-1,1],[0,2147483647],[-5200,5200],[-5200,5200],[-2600,2600],[-2600,2600],[-560,560],[-560,560],[0,3],[0,1]],0): return false
	var driving0 := 0
	var rig0 := 0
	for item in rows:
		driving0 += int(item[4]>=0)
		rig0 += int(item[3])
	return rig0<=1 and driving0<=1

func read(rows: Array):
	driving = -1
	lock = -1
	for r in rows:
		var id := int(r[0])
		if not tools.has(id): continue
		var t: Dictionary = tools[id]
		# A delayed report for this stroke must not pull an advancing lift
		# backward. Honour the exact position at stops and safety pauses.
		var y: float = r[1]*.0001
		var goal := int(r[2])
		if t.epoch==int(r[5]) and r[13]==0 and goal==t.goal and absi(int(r[1])-goal*10000)>0 and absf(y-t.y)<.123:
			if goal==1: y = maxf(y,t.y)
			else: y = minf(y,t.y)
		t.y = y
		t.goal = goal
		t.cargo = r[3]==1
		t.pilot = int(r[4])
		t.epoch = int(r[5])
		t.at = Vector2(r[6],r[7])*.001
		t.offset = Vector2(r[8],r[9])*.001
		t.sway = Vector2(r[10],r[11])*.001
		t.held.clear()
		for p in 2:
			if int(r[12])&(1<<p): t.held.append(p)
		t.paused = r[13]==1
		if t.cargo: lock = id
		if t.pilot>=0: driving = t.pilot
		pose(t)
