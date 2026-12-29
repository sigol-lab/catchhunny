extends "res://valley/chapter.gd"
## Alternate editions are accepted at the original resident. A physical
## job and a delivery form one contract. Either can be finished first.
const T = preload("res://valley/ticket.gd")
const Yard = preload("res://valley/route_yard.gd")
const CargoArt = preload("res://valley/consignment.gd")
const L = preload("res://village/layout.gd")
const Clock = preload("res://village/calendar.gd")
const WEATHER := [Clock.CLEAR,Clock.RAIN,Clock.SNOW,Clock.WIND,Clock.CLEAR]
const COLORS := ["살구","청록"]
var lots := [[{},{}],[{},{}]]
var ready_for := {}
var seen := [-1,-1]
var warm := -1
var pending := [0.,0.]
var blockers := [0.,0.]
var stall_rig := [-1,-1]
var elapsed := .0
var refresh := .0
var backup := .0
var focus := -1
var confirm := ""
var confirm_until := 0
var next_pay := .0
var guide := {}

static func valid(doc) -> bool:
	return T.valid(doc)

func sheet() -> Dictionary:
	var d := record()
	return d if not d.is_empty() else T.EMPTY

func index_of(id: int) -> int:
	return T.order(record(),id)

func definition(_slot: int,k: int) -> Array:
	if k<0 or k>=T.LOADS.size(): return []
	return T.LOADS[k].slice(0,4)

func dress(n: Node3D,k: int,look: int):
	CargoArt.new().load_model(game,n,k,look)

func begin():
	reset()
	elapsed = 0.
	confirm = ""

func reset():
	guide.clear()
	lots = [[{},{}],[{},{}]]
	ready_for.clear()
	seen.fill(-1)
	stall_rig.fill(-1)
	pending.fill(.0)
	blockers.fill(.0)
	focus = -1
	warm = -1
	refresh = 0.
	backup = 0.
	next_pay = 0.
	if game and game.calendar:
		game.calendar.driver_weather.fill(-1)
		sky(-1)

func stop():
	reset()
	super.stop()

func mount(s):
	super.mount(s)
	reset()

func resume():
	warm = -1
	refresh = 0.

func peer_left(_p: int):
	checkpoint_now()

func sky(sun: int):
	var c = game.calendar
	if not c: return
	var kind: int = WEATHER[sun] if sun>=0 else -1
	var force := sun==T.NIGHT
	if kind!=c.localized or force!=c.after_hours:
		c.needs_render = true
		c.localized = kind
		c.after_hours = force

func vacant_lot(a: Array) -> bool:
	var s = game.street()
	if not s: return false
	for end in [false,true]:
		var place0: int = a[T.TARGET if end else T.SOURCE]
		var r := T.protected_area(place0,end)
		for shape in [r,T.entrance(place0,end)]:
			if game.life.commons.reserved(shape.get_center(),shape.size*.5,0.): return false
			if game.life.star_reserved(shape.get_center(),shape.size*.5,0.): return false
		for p in 2:
			if r.grow(.64).has_point(here(p)): return false
		for car in s.rigs:
			if not car.visible or not car.available: continue
			var body0: Node3D = s.road_body(car)
			if L.intersects(s.map_point(body0.position),Vector2(car.spec[0],car.spec[1])*.5,body0.rotation.y,r.get_center(),r.size*.5,0.): return false
		for k in game.life.haul.units:
			var b = game.life.haul.body(k)
			if b and r.grow(1.6).has_point(flat(b.position)): return false
	return true

func propose(id: int,serial: int,seed0: int,other: Array) -> Array:
	var choices := {}
	var alternative: Array = []
	var least := INF
	var tested := 0
	for i in 60:
		var a := T.variation(id,serial,seed0+i*877)
		if a.is_empty(): return []
		var pair: int = a[T.SOURCE]*T.END.size()+a[T.TARGET]
		if choices.has(pair): continue
		choices[pair] = true
		if not T.feasible(a,other,game.village.layout.rows) or not vacant_lot(a): continue
		T.fit_load(a)
		var cost := T.pace_penalty(a)
		if cost<=.0: return a
		if cost<least:
			alternative = a
			least = cost
		tested += 1
		if tested>=4: break
	return alternative

func reserved(pos: Vector2,ext: Vector2,angle: float) -> bool:
	if not available() or not game.life.bound: return false
	for a in sheet().runs:
		if a.is_empty(): continue
		for finish in [false,true]:
			var i: int = a[T.TARGET if finish else T.SOURCE]
			for r in [T.protected_area(i,finish),T.entrance(i,finish)]:
				if L.intersects(pos,ext,angle,r.get_center(),r.size*.5,.0): return true
	return false

func open_slot(id: int) -> int:
	if not T.paid(id) or not available() or not game.life.bound or index_of(id)>=0: return -1
	if id in game.shifts.cards or game.roster.find_job(game,id) or game.roster.count(game)>=2: return -1
	for j in 2:
		if sheet().runs[j].is_empty(): return j
	return -1

func order(p: int,id: int):
	var slot := open_slot(id)
	if slot<0 or not T.A.available(id,game.life.edition) or not T.R.LOTS.has(id): return
	if not vacant(p) or game.roster.locked(game.current(p),p): return
	if game.street().nearby_resident(p)!=game.Residents.resident(id): return
	var d := sheet().duplicate(true)
	var seed0: int = game.calendar.seconds*61.+game.life.pulse*181.
	var a := propose(id,d.n+1,seed0,d.runs[1-slot])
	if a.is_empty():
		say(p,"짐을 놓을 공간이 막혔어요. 일반 의뢰는 그대로 시작할 수 있어요.")
		return
	d.n += 1
	d.runs[slot] = a
	if not save(p,d): return
	game.roster.take(game,p,id)
	if not game.roster.find_job(game,id):
		d = sheet().duplicate(true)
		d.runs[slot] = []
		save(p,d)
		return
	refresh = 0.
	for who in 2: say(who,"변주 의뢰  ·  "+T.tag(a)+" → "+T.tag(a,true)+"  ·  수첩에서 경로 보기")

# Do not turn an unfinished route into a pending network receipt. It must
# be possible to leave the lot, drive and continue the order independently.
func ready(room,p: int) -> bool:
	var slot := index_of(room.job)
	if slot<0: return true
	var a: Array = sheet().runs[slot]
	if a[T.BASE]<0:
		var d := sheet().duplicate(true)
		d.runs[slot][T.BASE] = clampi(p,0,1)
		if not save(clampi(p,0,1),d): return false
		if not T.delivered(a):
			for who in 2: say(who,"현장 작업 완료  ·  "+T.tag(a,true)+"에 변주 화물을 인계하면 함께 정산해요.")
	return T.delivered(a)

func pay(a: Array):
	if not T.satisfied(a): return
	var room = game.roster.find_job(game,a[T.JOB])
	if not room or not room.street_plot or room.job!=a[T.JOB] or room.finished or room.save_error: return
	room.pay_work(a[T.BASE])

func clear_slot(slot: int):
	for site in lots[slot]:
		if not site.is_empty(): remove(site.root)
	lots[slot] = [{},{}]
	seen[slot] = -1
	blockers[slot] = 0.
	pending[slot] = 0.
	stall_rig[slot] = -1
	for j in T.STRIDE:
		var k := T.start_id(slot)+j
		ready_for.erase(k)
		if authority(): game.life.haul.erase(k)

func spawn(slot: int,a: Array,j: int):
	var haul = game.life.haul
	var k := T.start_id(slot)+j
	if haul.body(k) or int(a[T.DONE])&(1<<j): return
	var r: Array = a[T.PACK][j]
	var loc := T.unpack(r)
	if not game.life.bounded(flat(loc)): loc = T.beginning(a,j)
	var look := j%2 if T.group(a)==T.SORT else slot
	if T.group(a)==T.RINSE: look |= 2
	var b = haul.make(k,r[T.TYPE],look,loc,Vector3(0.,r[T.YAW]*.001,.0))
	if b: haul.units[k].origin = T.beginning(a,j)

func reconcile():
	var d := sheet()
	var master := authority()
	var haul = game.life.haul
	for slot in 2:
		var a: Array = d.runs[slot]
		if seen[slot]>=0 and (a.is_empty() or a[T.SERIAL]!=seen[slot]): clear_slot(slot)
		if a.is_empty(): continue
		if seen[slot]<0:
			seen[slot] = a[T.SERIAL]
			for end in 2: lots[slot][end] = Yard.new().create(game,area,a,bool(end),slot)
		for end in 2:
			var site: Dictionary = lots[slot][end]
			var solid := not open_gate(a,end)
			site.wall.collision_layer = 1 if solid else 0
			if is_instance_valid(site.get("broken")): site.broken.visible = solid
		if master:
			for j in a[T.PACK].size():
				var k = T.start_id(slot)+j
				if int(a[T.DONE])&(1<<j):
					if haul.body(k): haul.erase(k)
					ready_for.erase(k)
				else: spawn(slot,a,j)
	warm = rev()
	if master and haul.waiting: haul.publish()

func open_gate(a: Array,end: int) -> bool:
	return bool(int(a[T.EFFECT])&(T.CLEARED if end else T.OPENED))

func gate(a: Array,end: int) -> bool:
	if open_gate(a,end): return false
	return a[T.EVENT]==T.BLOCK if end else a[T.WALL] in [T.BROKEN,T.COLLAPSE]

# Only clear a waypoint the player chose on this ticket. A manual pin,
# a new pin for a different order, or a partner's call must take priority.
func pin_route(slot: int,serial: int,point: Vector2,label: String,arrival:=false,j:=-1):
	var a: Array = sheet().runs[slot]
	if a.is_empty() or a[T.SERIAL]!=serial: return
	var room = game.roster.find_job(game,a[T.JOB])
	if room: game.roster.select(game,game.my,a[T.JOB])
	game.life.journal.route(point,label)
	var s = game.current(game.my).street()
	if s and s.goal.is_finite():
		guide = {"slot":slot,"serial":serial,"to":arrival,"item":j,"p":game.my,"street":s,"generation":s.goal_generation}

func follow_guide():
	var s = guide.street
	if not is_instance_valid(s) or s.goal_generation!=guide.generation:
		guide.clear()
		return
	var slot: int = guide.slot
	var a: Array = sheet().runs[slot]
	var done: bool = a.is_empty() or a[T.SERIAL]!=guide.serial or T.delivered(a)
	if not done:
		var j: int = guide.item
		if guide.to: return
		if not carrying(slot,guide.p) and (j<0 or not (int(a[T.DONE])&(1<<j))): return
	s.goal = Vector3.INF
	s.path.last_start = Vector2.INF
	guide.clear()

func detail(at: Vector2):
	var pending_art := false
	for slot in 2:
		var a: Array = sheet().runs[slot]
		if a.is_empty(): continue
		for end in 2:
			var site: Dictionary = lots[slot][end]
			var dist: float = site.at.distance_squared_to(at)
			if dist>239.*239.:
				if is_instance_valid(site.props):
					remove(site.props)
					site.props = null
					site.roof = null
					site.spray = null
					site.broken = null
				continue
			if not is_instance_valid(site.props):
				if pending_art: continue
				Yard.new().furnish(game,site,a,slot)
				site.broken.visible = not open_gate(a,end)
				pending_art = true
			site.props.visible = dist<194.*194.
			site.roof.visible = dist>22.*22.
			if is_instance_valid(site.spray): site.spray.visible = pending[slot]>.0 and dist<66.*66.
	for p in 2:
		var active := sky_for(p)
		var mood: int = sheet().runs[active][T.SKY] if active>=0 else -1
		game.calendar.driver_weather[p] = WEATHER[mood] if mood>=0 else -1
		if p==game.my:
			focus = active
			sky(mood)
	refresh = .046 if pending_art else .177

func sky_for(p: int) -> int:
	if game.job==game.Job.HOME: return -1
	var at := here(p)
	var target := -1
	var best := 159.*159.
	for slot in 2:
		var a: Array = sheet().runs[slot]
		if a.is_empty(): continue
		if carrying(slot,p): return slot
		for end in 2:
			var dist := T.point(a,bool(end)).distance_squared_to(at)
			if dist<best:
				best = dist
				target = slot
	if target>=0: return target
	var id: int = game.roster.pins[p]
	return index_of(id) if game.roster.find_job(game,id) else -1

func carrying(slot: int,p: int) -> bool:
	var h = game.life.haul
	for k in range(T.start_id(slot),T.start_id(slot)+T.STRIDE):
		if k in [h.grip[p],h.spare[p]]: return true
		if not h.units.has(k): continue
		var i: int = h.units[k].rig
		if i>=0 and i<game.street().rigs.size() and game.street().rigs[i].pilot==p: return true
	return false

func checkpoint_now():
	if not available() or not authority() or not roads() or record().is_empty(): return
	var h = game.life.haul
	var d := sheet().duplicate(true)
	var dirty := false
	for slot in 2:
		var a: Array = d.runs[slot]
		if a.is_empty() or seen[slot]!=a[T.SERIAL]: continue
		for j in a[T.PACK].size():
			var k = T.start_id(slot)+j
			var b = h.body(k)
			if not b or int(a[T.DONE])&(1<<j) or not b.position.is_finite(): continue
			var r: Array = a[T.PACK][j]
			var loc: Vector3 = b.position
			var dist := loc.distance_to(T.unpack(r))
			if dist<.13 and absf(wrapf(b.rotation.y-r[T.YAW]*.001,-PI,PI))<.062: continue
			if not game.life.bounded(flat(loc)): continue
			var row := T.pose_row(r[T.TYPE],loc,b.rotation.y)
			if not row_ok(row,T.ROW): continue
			a[T.PACK][j] = row
			dirty = true
	if dirty: save(0,d)

func advance(dt: float):
	if not available() or not roads():
		if focus>=0:
			sky(-1)
			game.calendar.driver_weather.fill(-1)
			focus = -1
		return
	if record().is_empty() and warm<0: return
	if warm!=rev(): reconcile()
	if not guide.is_empty(): follow_guide()
	if seen[0]<0 and seen[1]<0:
		if focus>=0: sky(-1)
		game.calendar.driver_weather.fill(-1)
		focus = -1
		return
	elapsed += dt
	refresh -= dt
	if refresh<=.0: detail(here(game.my))
	for j in 2:
		blockers[j] = maxf(.0,blockers[j]-dt)
		pending[j] = maxf(.0,pending[j]-dt)
	if not authority(): return
	backup += dt
	next_pay -= dt
	if backup>19.:
		backup = .0
		checkpoint_now()
	for slot in 2:
		var a: Array = sheet().runs[slot]
		if a.is_empty(): continue
		if next_pay<=0.: pay(a)
		if T.delivered(a): continue
		operate(slot,a,dt)
	if next_pay<=.0: next_pay = .38

func tied(k: int) -> bool:
	return game.life.haul.pinned(k) or game.life.rigging.tied(0,game.life.haul.LOAD+k)

func meets(a: Array,j: int,b: RigidBody3D) -> bool:
	var local: Vector3 = T.frame(a,true).basis.inverse()*(b.position-T.end_centre(a))
	var half := T.end_half(a)
	if absf(local.x)>half.x-.19 or absf(local.z)>half.y-.19 or local.y<.09: return false
	var dims: Vector3 = T.LOADS[a[T.PACK][j][T.TYPE]][T.SIZE]
	var lower := local.y-.5*(absf(b.basis.x.y)*dims.x+absf(b.basis.y.y)*dims.y+absf(b.basis.z.y)*dims.z)
	if lower<-.19 or lower>.281: return false
	match T.group(a):
		T.SORT:
			if local.x*(j%2*2-1)<.23: return false
		T.LEVEL,T.REPLANT:
			if b.basis.y.y<.913: return false
	return b.linear_velocity.length_squared()<.361 and b.angular_velocity.length_squared()<.5

func operate(slot: int,a: Array,dt: float):
	var h = game.life.haul
	var sign0 := float(a[T.SIGN0])
	var is_wind: bool = a[T.SKY]==T.WIND
	var clash := 0
	var dest := T.end_centre(a)
	var rinse := T.group(a)==T.RINSE
	var auto_clear := .0
	for j in a[T.PACK].size():
		if int(a[T.DONE])&(1<<j): continue
		var k = T.start_id(slot)+j
		var b: RigidBody3D = h.body(k)
		if not b: continue
		var d: Dictionary = h.units[k]
		var near_pad := dest.distance_squared_to(b.position)<48.
		var loose: bool = d.rig<0
		# A delayed passenger never drags a latched crate out of its
		# socket. Loose freight can be struck by a gust, even on a truck.
		if is_wind and not near_pad and loose and b.mass<99. and not b.sleeping and flat(b.position).distance_squared_to(T.point(a))>139.:
			var strength := maxf(.0,sin(elapsed*1.208+.67)-.26)
			if strength>.05: b.apply_central_force(Vector3(1.,.139,-1.353)*sign0*strength*134.)
		if not int(a[T.EFFECT])&T.APPLIED and not near_pad:
			if a[T.EVENT]==T.SHIFT and loose and b.linear_velocity.length_squared()>5.474 and not tied(k):
				if mark_effect(slot,T.APPLIED,0):
					b.apply_central_impulse(Vector3(sign0, .342,-.196)*minf(347.,b.mass*2.986))
					for who in 2: say(who,"화물이 쏠렸어요. 고정하거나 천천히 움직이면 안전해요.")
				return
			if a[T.EVENT]==T.STALL:
				var rig: int = d.rig
				if rig<0 and b.linear_velocity.length_squared()>6.:
					# A moving deck is not a valid tie-down socket. For a
					# breakdown we only need physical proximity to its bed.
					for v in game.street().rigs:
						if not v.available or not v.visible or v.pilot<0 or absf(v.speed)<=3.7: continue
						if v.global_position.distance_squared_to(b.global_position)>126.: continue
						if h.hook(v,d).origin.distance_squared_to(b.global_position)<1.77:
							rig = v.machine_id
							break
				if rig>=0 and rig<game.street().rigs.size():
					var truck = game.street().rigs[rig]
					if absf(truck.speed)>3.7 and truck.pilot>=0:
						if mark_effect(slot,T.APPLIED,truck.pilot):
							stall_rig[slot] = rig
							blockers[slot] = 5.32
							send()
							for who in 2: say(who,"엔진 출력이 끊겼어요  ·  잠깐 식히면 다시 움직여요.")
						return
		if not near_pad or tied(k) or not meets(a,j,b):
			ready_for.erase(k)
			continue
		if rinse:
			auto_clear = .38
			if d.look&2: h.dress(k,d.look&1)
		var time: float = ready_for.get(k,.0)+dt
		ready_for[k] = time
		if time>=(1.93 if rinse else .81): clash |= 1<<j
	if auto_clear and pending[slot]<.1:
		pending[slot] = .835
		send()
	if not clash: return
	var doc := sheet().duplicate(true)
	var row: Array = doc.runs[slot]
	if row.is_empty() or row[T.SERIAL]!=a[T.SERIAL]: return
	row[T.DONE] = int(row[T.DONE])|clash
	if not save(0,doc): return
	reconcile()
	var note := "%s  ·  %d / %d  인계"%[T.tag(row,true),T.count_done(row),row[T.PACK].size()]
	if T.delivered(row):
		if row[T.BASE]<0: note += "  ·  이제 현장 마무리"
		else: pay(row)
	if not T.satisfied(row):
		for who in 2: say(who,note)

func mark_effect(slot: int,flag: int,p: int) -> bool:
	var doc := sheet().duplicate(true)
	var a: Array = doc.runs[slot]
	if a.is_empty() or a[T.SERIAL]!=seen[slot] or int(a[T.EFFECT])&flag: return false
	a[T.EFFECT] = int(a[T.EFFECT])|flag
	return save(p,doc)

func pack() -> Dictionary:
	if seen[0]<0 and seen[1]<0: return {}
	var r := []
	for j in 2: r.append([seen[j],stall_rig[j],roundi(blockers[j]*100.),roundi(pending[j]*100.)])
	return {"r":r}

func read(d: Dictionary):
	if authority() or not rows_ok(d.get("r"),2,[[-1,9999999],[-1,63],[0,536],[0,91]]) or d.r.size()!=2: return
	for j in 2:
		var a: Array = sheet().runs[j]
		if a.is_empty() or a[T.SERIAL]!=int(d.r[j][0]): continue
		stall_rig[j] = int(d.r[j][1])
		blockers[j] = d.r[j][2]*.01
		pending[j] = d.r[j][3]*.01

func engine(r) -> bool:
	if (blockers[0]<=0. and blockers[1]<=.0) or not roads(): return false
	for j in 2:
		if blockers[j]>.0 and stall_rig[j]>=0 and stall_rig[j]<game.street().rigs.size() and game.street().rigs[stall_rig[j]]==r: return true
	return false

func contact(p: int) -> Array:
	if not vacant(p) or not roads(): return []
	var where0 := where(p)
	for j in 2:
		var a: Array = sheet().runs[j]
		if a.is_empty() or a[T.SERIAL]!=seen[j]: continue
		for end in 2:
			if not gate(a,end): continue
			var prop: Dictionary = lots[j][end]
			var v: Vector3 = T.frame(a,bool(end))*prop.switch
			if where0.distance_to(v)<3.123: return [j,a[T.SERIAL],end]
	return []

func local_action(p: int,key: String) -> String:
	if key not in ["recover","grab"] or seen[0]<0 and seen[1]<0: return ""
	var obj := contact(p)
	if obj.is_empty(): return ""
	if key=="grab" and game.life.haul.locate(p,2.11)>=0: return ""
	return "clear/%d/%d/%d"%obj

func cue(p: int) -> String:
	if seen[0]<0 and seen[1]<0: return ""
	var obj := contact(p)
	if not obj.is_empty():
		return "좌클릭  ·  통제봉 접기" if obj[2] else "좌클릭  ·  가로막힌 출입구 열기"
	if not roads(): return ""
	for slot in 2:
		var a: Array = sheet().runs[slot]
		if a.is_empty() or T.delivered(a): continue
		if near(p,T.point(a,true),14.):
			var hint = "색이 같은 칸에 내려놔요" if T.group(a)==T.SORT else T.VERB[T.group(a)]
			return hint+"  ·  %d / %d"%[T.count_done(a),a[T.PACK].size()]
		if near(p,T.point(a),16.): return T.tag(a)+"  ·  "+T.ACCESS[a[T.WALL]]+"  →  "+T.tag(a,true)
	return ""

func navigation(s,p: int) -> Array:
	if seen[0]<0 and seen[1]<0 or s.ticket<0 or not roads(): return []
	var slot := index_of(s.job_id())
	if slot<0: return []
	var a: Array = sheet().runs[slot]
	if T.delivered(a): return []
	if carrying(slot,p): return [T.point(a,true),T.tag(a,true),T.END[a[T.TARGET]][2]]
	if a[T.BASE]<0: return []
	var loc := T.point(a)
	var front: Vector2 = T.START[a[T.SOURCE]][2]
	var tag := T.tag(a)
	var dist := INF
	for j in a[T.PACK].size():
		var k = T.start_id(slot)+j
		var b = game.life.haul.body(k)
		if not b or int(a[T.DONE])&(1<<j): continue
		var spot := flat(b.position)
		var gap := spot.distance_squared_to(here(p))
		if gap<dist:
			dist = gap
			if T.point(a).distance_to(spot)>16.:
				loc = spot.snapped(Vector2(2,2))
				front = Vector2.INF
				tag = T.LOADS[a[T.PACK][j][0]][T.NAME]
			else:
				loc = T.point(a)
				tag = T.tag(a)
				front = T.START[a[T.SOURCE]][2]
	return [loc,tag,front]

func act(p: int,parts: PackedStringArray):
	if not authority() or not roads() or not available() or parts.size()<3: return
	if parts[0]=="order":
		if parts.size()==3 and whole(parts[1],0,64) and parts[2]==str(rev()): order(p,int(parts[1]))
		return
	if not whole(parts[1],0,1): return
	var slot := int(parts[1])
	var d := sheet().duplicate(true)
	var a: Array = d.runs[slot]
	if a.is_empty() or parts[2]!=str(a[T.SERIAL]): return
	if parts[0]=="clear" and parts.size()==4 and whole(parts[3],0,1):
		var end := int(parts[3])
		if contact(p)!=[slot,a[T.SERIAL],end]: return
		if mark_effect(slot,T.CLEARED if end else T.OPENED,p):
			reconcile()
			say(p,"통로를 열었어요.")
		return
	if parts[0]=="cancel" and parts.size()==4 and parts[3]==str(rev()):
		if game.roster.find_job(game,a[T.JOB]): return
		for j in a[T.PACK].size():
			if tied(T.start_id(slot)+j): return
		d.runs[slot] = []
		if save(p,d):
			reconcile()
			say(p,"잠시 멈췄던 변주 화물만 정리했어요.")
		return
	if parts[0]!="return" or parts.size()!=5 or parts[4]!=str(rev()) or not whole(parts[3],0,a[T.PACK].size()-1): return
	var j := int(parts[3])
	var k := T.start_id(slot)+j
	if int(a[T.DONE])&(1<<j) or tied(k) or a[T.SERIAL]!=seen[slot]: return
	var h = game.life.haul
	if not h.body(k): return
	var loc := T.beginning(a,j)
	for n in h.units:
		var other = h.body(n)
		if n!=k and other and Shape.overlap(loc,h.units[k].size,T.direction(a),other.position,h.units[n].size,other.rotation.y,.073):
			say(p,"원래 자리에 다른 짐이 있어요.")
			return
	for who in 2:
		if near(who,flat(loc),1.39):
			say(p,"동료가 회수 위치를 벗어나면 다시 시도해 주세요.")
			return
	a[T.PACK][j] = T.pose_row(a[T.PACK][j][0],loc,T.direction(a))
	if save(p,d):
		h.erase(k)
		ready_for.erase(k)
		reconcile()
		say(p,"미완료 화물 하나를 출발지로 회수했어요.")

func confirm_action(token: String):
	if confirm==token and Time.get_ticks_msec()<=confirm_until:
		request(token)
		confirm = ""
	else:
		confirm = token
		confirm_until = Time.get_ticks_msec()+4500
	game.life.update_ui = .0

func button(label: String,token: String) -> String:
	return "한 번 더" if confirm==token and Time.get_ticks_msec()<=confirm_until else label

func cards(ui):
	if hint_off(ui): return
	ui.describe(title,"주민과 이야기할 때 ‘변주로 맡기’를 선택하세요. 완료 %d건"%sheet().wins,"원래 현장과 추가 운송을 마치면 한 번에 정산해요. 순서와 운송 수단은 자유예요.")
	var empty := true
	for slot in 2:
		var a: Array = sheet().runs[slot]
		if a.is_empty(): continue
		empty = false
		var id: int = a[T.JOB]
		var active = game.roster.find_job(game,id)
		var state := "완료" if a[T.BASE]>=0 else "진행" if active else "보류"
		var progress := "%s  ·  %d / %d"%[T.VERB[T.group(a)],T.count_done(a),a[T.PACK].size()]
		var intro = T.A.TITLE[id]
		ui.card(state,intro,progress,"현장 안내",ui.route.bind(T.R.gate(id),intro))
		ui.card("출발",T.tag(a),"%s  ·  %s  ·  %s"%[T.ACCESS[a[T.WALL]],T.WEATHER[a[T.SKY]],T.ISSUE[a[T.EVENT]]],"길 표시",pin_route.bind(slot,a[T.SERIAL],T.point(a),T.tag(a)))
		ui.card("도착",T.tag(a,true),"주황은 왼쪽, 청록은 오른쪽" if T.group(a)==T.SORT else "고정을 풀고 표시 안에 내려놓기","길 표시",pin_route.bind(slot,a[T.SERIAL],T.point(a,true),T.tag(a,true),true))
		for j in a[T.PACK].size():
			var k = T.start_id(slot)+j
			var r: Array = a[T.PACK][j]
			var info: Array = T.LOADS[r[0]]
			var done := bool(int(a[T.DONE])&(1<<j))
			var b = game.life.haul.body(k) if roads() else null
			var loc := flat(b.position) if b else flat(T.unpack(r))
			var label = COLORS[j%2] if T.group(a)==T.SORT else T.GIFT[T.group(a)]
			var token := "return/%d/%d/%d/%d"%[slot,a[T.SERIAL],j,rev()]
			var mark := "%d kg  ·  %s"%[info[T.KG],label]
			ui.card("완료" if done else "짐%d"%(j+1),info[T.NAME],mark,"인계함" if done else "짐 찾기",Callable() if done else pin_route.bind(slot,a[T.SERIAL],loc,info[T.NAME],false,j))
			if not done and roads() and b and not tied(k) and b.position.distance_to(T.beginning(a,j))>3.:
				ui.card("회수",info[T.NAME],"끼거나 잃어버린 짐 하나를 출발지로","%s"%button("원위치",token),confirm_action.bind(token))
		if not active:
			var token := "cancel/%d/%d/%d"%[slot,a[T.SERIAL],rev()]
			ui.card("보류","같은 주민에게서 재개","정리하면 변주만 취소돼요. 고정부터 풀어 주세요.",button("변주 정리",token),confirm_action.bind(token) if roads() else Callable())
	if empty:
		ui.card("변주","동시에 두 건까지","모든 유료 의뢰에 새로운 경로와 화물이 생겨요.","확인",ui.close)
