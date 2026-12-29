extends "res://valley/chapter.gd"
## Optional call-outs use disposable road works and a separate identity per
## operation. User-owned village rows and personal plots are never targets.
const A = preload("res://valley/incidents.gd")
const L = preload("res://village/layout.gd")
const FIRST := 19
const COUNT := 8
const PERIOD := [0,3600,1800,900]
const DELAY := ["끄기","60분","30분","15분"]
const WHERE := [[-228000,228000],[-150000,150000],[-3150,3150]]
var scenery := {}
var last_v := -1
var recent := .0
var pulse := 0.
var current := -1
var registered := -1
var gusts := false
var bridge := false
var soft := false
var center := Vector2.INF
var flooded := []
var origin_idx := -1
var phase_clock := 0.
var crossed := [0,0]
var last_job := -1
var progress_time := 0.
var next_due := 0.
var fading := .0
var confirm := -1
var advert := -1
var inspection := .0
var default0 := initial()

static func initial() -> Dictionary:
	return {"v":0,"rate":1,"next":3600,"event":0,"won":0,"id":-1,"lot":-1,"bits":0,"loads":[]}

static func all(id: int) -> int:
	return (1<<(A.OBJECTS[id].size()+int(id==7)))-1

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=9 or not number(d.get("v"),1,2147483647): return false
	if not number(d.get("rate"),0,3) or not number(d.get("next"),0,2147483647): return false
	if not number(d.get("event"),0,9999999) or not number(d.get("won"),0,int(d.event)): return false
	if not number(d.get("id"),-1,7) or not number(d.get("lot"),-1,7) or not number(d.get("bits"),0,63): return false
	if not rows_ok(d.get("loads"),6,WHERE): return false
	if d.id<0: return d.lot<0 and d.bits==0 and d.loads.is_empty()
	return d.lot>=0 and d.won<d.event and d.loads.size()==A.OBJECTS[d.id].size() and d.bits<=all(d.id)

func book() -> Dictionary:
	var d := record()
	return default0 if d.is_empty() else d

func definition(slot: int,k: int) -> Array:
	return A.manifest(k) if slot>=FIRST and slot<FIRST+6 else []

func dress(n: Node3D,k: int,look: int):
	A.shape(game,n,k,look)

func begin():
	last_v = -1
	recent = 0.
	pulse = 0.
	current = -1
	gusts = false
	bridge = false
	soft = false
	center = Vector2.INF
	flooded.clear()
	phase_clock = 0.
	progress_time = 0.
	next_due = 0.
	inspection = 0.
	crossed.fill(0)
	registered = -1
	origin_idx = -1
	last_job = -1
	fading = 0.
	confirm = -1
	advert = -1

func mount(s):
	clear_site()
	super.mount(s)
	last_v = -1
	pulse = 0.
	recent = 0.

func resume():
	pulse = 0.
	recent = 0.
	crossed.fill(0)

func stop():
	clear_site()
	begin()
	super.stop()

func peer_left(p: int):
	crossed[p] = 0
	if authority() and current>=0: checkpoint_now()

func clear_site():
	if not flooded.is_empty():
		game.life.motor.dynamic_water.erase(flooded)
		flooded = []
	bridge = false
	soft = false
	gusts = false
	if not scenery.is_empty(): remove(scenery.root)
	scenery.clear()

func cleanup():
	if authority():
		var h = game.life.haul
		for i in range(FIRST,FIRST+6):
			if h.body(i): h.erase(i)
		if h.waiting: h.publish()

func candidates(k: int) -> int:
	if not roads(): return -1
	var index = game.village.index
	for i in COUNT:
		var id := (k+i)%COUNT
		var blocked := false
		for loc in [A.SITES[id],A.SUPPLY[id]] if k==5 else [A.SITES[id]]:
			for row in index.nearby(loc):
				if L.point(row).distance_squared_to(loc)<18.*18.:
					blocked = true
					break
			if blocked: break
			for r in game.street().rigs:
				if r.available and r.visible and flat(r.position+r.site.datum).distance_squared_to(loc)<10.8*10.8:
					blocked = true
					break
		if not blocked: return id
	return -1

func protect():
	var idx = game.village.index
	if not idx or registered==idx.get_instance_id(): return
	registered = idx.get_instance_id()
	for row in idx.fixed:
		if row[2]=="긴급 복구용 우회 도로예요": return
	for i in COUNT:
		idx.reserve(A.SITES[i],Vector2(19.2,17.6),"긴급 복구용 우회 도로예요")
		idx.reserve(A.SUPPLY[i],Vector2(4.21,4.21),"비상 발전기를 받는 자리예요")

func seconds() -> int:
	return floori(game.calendar.seconds)

func good_time(stamp: int) -> int:
	var c = game.calendar
	var pick := int(stamp)%8
	match c.weather():
		c.RAIN: return [0,1,3,7][pick%4]
		c.SNOW: return 2 if pick%2 else 4
		c.WIND: return 6 if pick%3 else 3
	return [1,4,5,7,4,6,0,7][pick]

func start_call(p: int,k: int) -> bool:
	if not roads() or book().id!=-1 or k<0 or k>=COUNT or not authority(): return false
	var lot := candidates(k)
	if lot==-1:
		say(p,"이번에는 작업 차량을 세울 자리가 없어요. 조금 뒤에 다시 시도해 주세요.")
		return false
	var d := book().duplicate(true)
	d.event += 1
	d.id = k
	d.lot = lot
	d.bits = 0
	d.loads = []
	d.next = seconds()+PERIOD[d.rate]
	for row in A.OBJECTS[k]:
		var position0 := Vector2(row[1],row[2])
		position0 += A.SUPPLY[lot] if row[0]==A.GENERATOR else A.SITES[lot]
		d.loads.append([roundi(position0.x*100.),roundi(position0.y*100.),0])
	if not save(p,d): return false
	sync_event()
	game.life.broadcast("구조 요청  ·  "+A.TITLE[k]+"    수첩에서 길을 표시할 수 있어요.")
	return true

func finish_call(p: int,reward: bool):
	var d := book().duplicate(true)
	if d.id<0: return
	var id: int = d.id
	if reward and d.bits!=all(id): return
	d.next = seconds()+PERIOD[d.rate]
	d.id = -1
	d.lot = -1
	d.loads.clear()
	d.bits = 0
	if reward:
		d.won += 1
		if not save(p,d,"clear",id,"긴급 복구 · "+A.TITLE[id],A.PAY[id]): return
		game.life.broadcast("복구 완료  ·  "+A.TITLE[id]+"  +%d코인"%A.PAY[id])
	elif not save(p,d): return
	cleanup()
	sync_event()
	confirm = -1

func sync_event():
	var d := book()
	if current!=d.id or last_job!=d.event or origin_idx!=d.lot:
		if current>=0: clear_site()
		crossed.fill(0)
		current = d.id
		last_job = d.event
		origin_idx = d.lot
		center = A.SITES[d.lot] if d.id>=0 else Vector2.INF
		pulse = 0.
		fading = 0.
		phase_clock = 0.
		progress_time = 0.
		confirm = -1
	if current>=0 and not scenery.is_empty(): style()
	last_v = d.v

func site(k: int) -> Vector2:
	return Vector2(book().loads[k][0],book().loads[k][1])*.01

func location(k: int) -> Vector2:
	var b = game.life.haul.body(FIRST+k)
	return flat(b.position) if b else site(k)

func model(k: int) -> int:
	return int(A.OBJECTS[current][k][0])

func solved(k: int) -> bool:
	return bool(book().bits&(1<<k))

func ensure_objects():
	if not authority(): return
	var h = game.life.haul
	var d := book()
	for i in d.loads.size():
		var slot = FIRST+i
		if solved(i) or h.body(slot): continue
		var at := site(i)
		if not closest(at,54.): continue
		var material := model(i)
		var b = h.make(slot,material,i,point(at,A.DIMS[material].y*.5+.147),Vector3(0,d.loads[i][2]*.001,0))
		if b:
			if material in [A.SNOW,A.SLED,A.CAR,A.STONE,A.DIRT]:
				b.physics_material_override.friction = .187 if material in [A.CAR,A.SLED] else .421
			b.linear_damp = .63 if current==6 else .23
			pulse = .053
			return

func style():
	if scenery.is_empty() or current<0: return
	var bits: int = book().bits
	if bits==scenery.prev: return
	scenery.prev = bits
	var still0 := 0
	for i in book().loads.size():
		if not solved(i):
			still0 += 1
			continue
		if scenery.finished.has(i) or current in [0,1,4] or (current==2 and i!=4): continue
		var at := site(i)-center
		var p := point(at,A.DIMS[model(i)].y*.5+.087)
		scenery.finished[i] = A.repaired(game,scenery.root,current,i,p,book().loads[i][2]*.001)
	match current:
		0:
			var depth := .092+(.468 if not bits&1 else 0.)+(.468 if not bits&2 else 0.)
			if flooded.is_empty():
				flooded = [center,Vector2(7.826,4.087),depth]
				game.life.motor.dynamic_water.append(flooded)
			flooded[2] = depth
			scenery.water.position.y = depth
		1,2:
			soft = still0>0
			scenery.water.visible = still0>0
			scenery.water.scale.y = float(still0)/book().loads.size()
		5: scenery.water.visible = bits==all(5)
		6: gusts = still0>0
		7:
			bridge = true
			scenery.water.position.y = .084
			if bits&7!=7:
				if flooded.is_empty():
					flooded = [center,Vector2(2.33,3.227),.78]
					game.life.motor.dynamic_water.append(flooded)
			elif not flooded.is_empty():
				game.life.motor.dynamic_water.erase(flooded)
				flooded = []

func refresh():
	protect()
	pulse = .291
	if current<0: return
	var near0 := closest(center,69.)
	if near0 and scenery.is_empty():
		scenery = A.road(game.street(),area,center,current)
		style()
	elif not scenery.is_empty() and not near0 and not closest(center,123.):
		clear_site()
	if not scenery.is_empty():
		var w: CPUParticles3D = scenery.weather
		if current in [0,2,3,6] and w.emitting!=near0: w.emitting = near0
	if not authority(): return
	ensure_objects()
	var h = game.life.haul
	for i in book().loads.size():
		var b = h.body(i+FIRST)
		if not b or h.pinned(i+FIRST) or game.life.rigging.tied(0,200+FIRST+i): continue
		if not closest(flat(b.position),121.) and b.linear_velocity.length_squared()<.12:
			checkpoint_now()
			if site(i).distance_to(flat(b.position))<.25: h.erase(i+FIRST)

func write_positions(d: Dictionary) -> bool:
	var changed := false
	for i in d.loads.size():
		if d.bits&(1<<i): continue
		var b = game.life.haul.body(FIRST+i)
		if not b or not b.position.is_finite() or not game.life.bounded(flat(b.position)): continue
		var point0 := [roundi(b.position.x*100.),roundi(b.position.z*100.),roundi(b.rotation.y*1000.)]
		var r: Array = d.loads[i]
		if absi(point0[0]-r[0])+absi(point0[1]-r[1])<11 and absi(point0[2]-r[2])<114: continue
		d.loads[i] = point0
		changed = true
	return changed

func checkpoint_now():
	if not authority() or not roads() or book().id<0: return
	var d := book().duplicate(true)
	if write_positions(d): save(0,d)

func wind(k: int,b: RigidBody3D,_dt: float):
	if not gusts or current!=6 or not authority() or not roads(): return
	var dir := flat(b.position)-center
	if dir.length_squared()>112. or game.life.haul.pinned(k) or game.life.rigging.tied(0,200+k): return
	var relative := Vector3(sin(phase_clock*.979+k*.157),.118+.18*cos(2.17*phase_clock),cos(phase_clock*.557))*(11.4+5.*sin(phase_clock*2.4))-b.linear_velocity
	if dir.length_squared()>59.: relative = relative*.26-point(dir)*1.7
	if relative.length_squared()>16.:
		b.sleeping = false
		b.apply_central_force(relative*minf(31.,b.mass)*.915)
		b.apply_torque(Vector3(0,relative.x*.74,relative.z*.08)*minf(1.,21./b.mass))

func cover(at: Vector2) -> float:
	if not soft or not center.is_finite(): return 0.
	var p := (at-center)/Vector2(8.37,3.85)
	var edge := p.length_squared()
	return clampf((1.-edge)*1.62,0.,1.)*(.87 if current==1 else .392)

func level(at: Vector2) -> float:
	if not bridge: return 0.
	var v := at-center
	if absf(v.y)>2.684 or absf(v.x)>=8.75: return 0.
	if absf(v.x)>2.21: return .482*clampf((8.75-absf(v.x))/2.,0.,1.)
	for i in 3:
		if solved(i) and absf(site(i).y-at.y)<.898: return .486
	return 0.

func floor_level(u,pos: Vector3,h: float) -> float:
	if not roads(): return h
	var ground: Vector3 = u.road_origin()
	if not ground.is_finite(): return h
	var height0 := level(flat(pos+ground))
	return maxf(h,height0-ground.y) if height0>0. else h

func grade(u,pose: Transform3D,wheelbase: float) -> Transform3D:
	if not roads(): return pose
	var datum: Vector3 = u.road_origin()
	if not datum.is_finite(): return pose
	var at := flat(pose.origin+datum)
	if at.distance_squared_to(center)>148.: return pose
	var axis := flat(pose.basis.z).normalized()
	var length := clampf(wheelbase,.62,2.79)
	var front := level(at-axis*length)
	var back := level(at+axis*length)
	var height0 := maxf(level(at),(front+back)*.5)
	if height0>0. and height0-datum.y>pose.origin.y:
		pose.origin.y = height0-datum.y
		pose.basis = Basis(Vector3.UP,atan2(axis.x,axis.y))*Basis(Vector3.RIGHT,atan2(front-back,length*2.))
	return pose

func crossing():
	if not bridge or book().bits&7!=7 or solved(3): return
	for p in 2:
		var pos := here(p)-center
		if absf(pos.x)>10.24 or absf(pos.y)>2.76:
			crossed[p] = 0
			continue
		if not crossed[p] and absf(pos.x)>=4.62:
			crossed[p] = int(signf(pos.x))
		elif absi(crossed[p])==1 and absf(pos.x)<1.97:
			# A loose body below the deck or a helicopter above it is no
			# proof that a person or a wheeled vehicle can actually cross.
			var car = game.street().vehicle(p)
			var high: float = (car.position.y+game.street().datum.y) if car else where(p).y
			if high<.303 or high>1.15: continue
			crossed[p] *= 2
		elif absi(crossed[p])==2 and pos.x*crossed[p]<-9.22:
			var d := book().duplicate(true)
			d.bits |= 8
			if save(p,d):
				fading = .92
				sync_event()
			return

func fit(i: int,pos: Vector2) -> Vector2:
	var v := pos-center
	match current:
		0:
			if i<2:
				var start: Array = A.OBJECTS[0][i]
				if v.distance_to(Vector2(start[1],start[2]))>=2.17 and (absf(v.y)>3.59 or absf(v.x)>7.93): return pos
			elif absf(v.x)>7.479 or absf(v.y)>4.337: return pos
		1,2,4:
			if current!=2 or i<4:
				var rad: float = .52 if model(i)!=A.CAR else 1.07
				if absf(v.y)>3.37+rad or absf(v.x)>7.67+rad: return pos
			elif v.distance_to(A.TARGETS[2][4])<2.147: return center+A.TARGETS[2][4]
		3,5,7:
			var best := Vector2.INF
			var delta := 2.137 if current==7 else 1.921
			for j in book().loads.size():
				if model(i)!=model(j): continue
				var goal: Vector2 = center+A.TARGETS[current][j]
				var gap := goal.distance_to(pos)
				if gap>=delta: continue
				var blocked := false
				for m in book().loads.size():
					if solved(m) and site(m).distance_to(goal)<.56: blocked = true
				if not blocked:
					best = goal
					delta = gap
			return best
		6:
			if absf(v.y)>3.61 or absf(v.x)>7.783: return pos
	return Vector2.INF

func resolve(k: int,p: int,manual:=false) -> bool:
	if current<0 or k<0 or k>=book().loads.size() or solved(k): return false
	var slot := FIRST+k
	var h = game.life.haul
	var b = h.body(slot)
	if not b or h.held(slot): return false
	var pos0 := flat(b.position)
	var dest := fit(k,pos0)
	if not dest.is_finite(): return false
	var off_lane := current in [0,1,4] or (current==2 and k!=4)
	if not off_lane and b.position.y>A.DIMS[model(k)].y*.5+1.527: return false
	if current==6:
		if not manual and not h.pinned(slot) and not game.life.rigging.tied(0,200+slot): return false
		if manual and (not vacant(p) or not near(p,pos0,3.23)): return false
	elif not off_lane and b.linear_velocity.length_squared()>3.24: return false
	elif off_lane and b.position.y>3.5 and not h.pinned(slot): return false
	var d := book().duplicate(true)
	write_positions(d)
	d.bits |= 1<<k
	d.loads[k] = [roundi(dest.x*100.),roundi(dest.y*100.),roundi(b.rotation.y*1000.) if current==6 else 0]
	if not save(p,d): return false
	h.erase(slot)
	h.publish()
	fading = 1.284
	sync_event()
	return true

func examine():
	if current<0 or not authority(): return
	var h = game.life.haul
	var d := book()
	if d.bits==all(current):
		if fading<=0.: finish_call(0,true)
		return
	for i in d.loads.size():
		if solved(i) or not h.body(FIRST+i): continue
		var at := location(i)
		var p := 1 if near(1,at,8.) and not near(0,at,8.) else 0
		if resolve(i,p): break

func advance(dt: float):
	if not roads(): return
	if last_v!=rev(): sync_event()
	pulse -= dt
	fading -= dt
	if pulse<=0.: refresh()
	if current<0:
		next_due -= dt
		if authority() and next_due<=0.:
			next_due = 1.24
			var d := book()
			if d.rate>0 and seconds()>=d.next: start_call(0,good_time(d.event+floori(seconds()/480.)))
		return
	phase_clock += dt
	if not authority(): return
	if bridge: crossing()
	inspection -= dt
	if inspection<=0.:
		inspection = .185
		examine()
	progress_time += dt
	if progress_time>=13.7:
		progress_time = 0.
		checkpoint_now()

func act(p: int,a: PackedStringArray):
	if not authority() or not roads() or a.size()!=3 or not whole(a[1],0,2147483647) or not whole(a[2],0,7): return
	var k := int(a[2])
	if a[0]=="stake":
		if current==6 and a[1]==str(book().event): resolve(k,p,true)
		return
	if a[1]!=str(rev()): return
	var d := book().duplicate(true)
	match a[0]:
		"rate":
			if k>3 or k==d.rate: return
			d.rate = k
			d.next = seconds()+PERIOD[k]
			save(p,d)
		"report":
			if d.id<0: start_call(p,k)
		"quit":
			if d.id==k: finish_call(p,false)
		"locate":
			if current<0 or k>=d.loads.size() or solved(k): return
			var h = game.life.haul
			if h.held(k+FIRST) or closest(location(k),8.) or h.pinned(k+FIRST) or game.life.rigging.tied(0,200+k+FIRST): return
			var row: Array = A.OBJECTS[current][k]
			var pos: Vector2 = (A.SUPPLY[d.lot] if row[0]==A.GENERATOR else center)+Vector2(row[1],row[2])
			d.loads[k] = [roundi(pos.x*100),roundi(pos.y*100),0]
			if save(p,d):
				h.erase(k+FIRST)
				h.publish()
				pulse = 0.

func stake(p: int) -> int:
	if not gusts or not vacant(p) or not roads(): return -1
	for k in book().loads.size():
		if solved(k) or not game.life.haul.body(FIRST+k): continue
		var at := location(k)
		if near(p,at,2.94) and fit(k,at).is_finite(): return k
	return -1

func local_action(p: int,key: String) -> String:
	if key!="strap" or not gusts: return ""
	var k := stake(p)
	return "stake/%d/%d"%[book().event,k] if k>=0 else ""

func cue(p: int) -> String:
	if current<0 or not roads() or not near(p,center,19.7): return ""
	if current==6 and stake(p)>=0: return "강풍  ·  Q  바닥에 고정"
	if current==7 and book().bits&7==7: return "복구 확인  ·  다리 양 끝까지 건너 보세요"
	return "긴급 복구  ·  "+A.TITLE[current]+"   "+progress()

func progress() -> String:
	var d := book()
	if d.id<0: return ""
	var n := 0
	var count: int = d.loads.size()+int(d.id==7)
	for i in count: n += int(bool(d.bits&(1<<i)))
	return "%d / %d"%[n,count]

func confirm_leave(token: String):
	if confirm==book().event:
		request(token)
		confirm = -1
	else:
		confirm = book().event
		game.life.journal.refresh()

func cards(ui):
	if hint_off(ui): return
	var d := book()
	var v := str(d.v)
	var enabled := roads()
	var label = DELAY[d.rate]
	ui.describe(title,"자동 요청  ·  "+label+"     복구한 현장  %d곳"%d.won,"내 가구와 마을 시설은 보호돼요. 긴급 복구는 의뢰 칸을 쓰지 않아요.")
	if d.id>=0:
		var k: int = d.id
		ui.describe(A.TITLE[k]+"   "+progress(),A.TEXT[k],"어떤 방법이든 결과가 맞으면 마무리돼요. 완료 시 %d코인"%A.PAY[k])
		ui.card("현장","우회로로 가기","두 사람이 따로 가도 돼요. 접근하면 현장과 짐을 볼 수 있어요.","길 찾기",ui.route.bind(A.SITES[d.lot],A.TITLE[k]))
		for i in d.loads.size():
			if d.bits&(1<<i): continue
			var j: int = A.OBJECTS[k][i][0]
			var dest := location(i)
			var note := "가까이 가면 손이나 차량으로 옮길 수 있어요."
			if k==6: note = "차로 밖에서 Q로 박거나 줄로 묶어요."
			elif k==7: note = "빈 받침에 널판 중심을 걸치면 난간 쪽부터 고정돼요."
			elif k==5 and i==0: note = "발전기를 싣고 배전함 사이로 가져가요."
			ui.card("%d"%(i+1),A.LABEL[j]+"   ·   %dkg"%A.KG[j],note,"짐 찾기",ui.route.bind(dest,A.LABEL[j]))
		if d.id==7 and d.bits&7==7: ui.card("개통","다리 통행 시험","걸어서 또는 운전해서 양 끝을 이어요.","길 찾기",ui.route.bind(A.SITES[d.lot]+Vector2.RIGHT*6.8,"교량 동단"))
		ui.card("종료","현장 반납","눌러서 한 번 더 확인해요. 현장 소품만 정리하고 보상은 받지 않아요.","정말 반납" if confirm==d.event else "반납",confirm_leave.bind("quit/"+v+"/"+str(k)) if enabled else Callable())
	ui.card("빈도","자동 발생  ·  "+label,"끄기와 60분, 30분, 15분 간격 중 선택해요. 현재 현장은 유지돼요.","다음 설정",request.bind("rate/"+v+"/"+str((int(d.rate)+1)%4)) if enabled else Callable())
	if d.id<0:
		for k in COUNT:
			ui.card("긴급",A.TITLE[k]+"  ·  %d코인"%A.PAY[k],A.TEXT[k],"현장 요청",request.bind("report/"+v+"/"+str(k)) if enabled else Callable())
	else:
		for i in d.loads.size():
			if d.bits&(1<<i): continue
			ui.card("회수",A.LABEL[A.OBJECTS[d.id][i][0]],"멀리 벗어난 짐을 처음 자리로 되돌려요. 들거나 고정한 짐은 그대로 둬요.","처음 위치",request.bind("locate/"+v+"/"+str(i)) if enabled else Callable())
