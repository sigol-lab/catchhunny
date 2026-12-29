extends "res://valley/chapter.gd"
## Three independent public rides. Each player may board a different one.
## Travel progress is shared, the guest reconstructs the local seat on the
## moving frame. A station is never required to be visible for a safe exit.
const M = preload("res://valley/range_map.gd")
const Art = preload("res://valley/trail_art.gd")
const Fleet = preload("res://village/fleet.gd")
const EMPTY := {"v":0,"visits":0,"power":0,"keys":0}
const KNOBS := [[M.FAIR,Vector2(-15.,1.)],[M.FAIR,Vector2(9.,-13.)],[M.WORKS,Vector2(-14.42,8.)],[M.SHED,Vector2(-3.177,6.67)]]
const BARNS := [[M.WORKS,Vector2(-12.31,14.),8],[M.SHED,Vector2(-2.,.32),M.CAR]]
const LOAD := 183.
const DROP := 227.
const LINE := 1
const FAIR := 2
const TRAIN := 3
const LINE_TIME := 25.7
const WAIT := 3.65
const MOUNT := ["","구름골 곤돌라","회전목마","철길 손수레"]
var mire := preload("res://valley/mire.gd").new()
var sites := {}
var cable := {}
var poll := .0
var timer := .0
var signal_age := .0
var riders := [0,0]
var sides := [0,0]
var stamp := [0,0]
var t := 0.
var dir := 0
var start_in := 0.
var spin := 0.
var track := -M.RAIL
var velocity := 0.
var tilt := 0.
var pumps := [.0,.0]
var remote_time := -1
var seq := 0
var previous := -1
var across := [[0,0],[0,0]]

static func valid(doc) -> bool:
	if not doc is Dictionary or doc.size()!=4: return false
	if not number(doc.get("v"),1,2147483647) or not number(doc.get("visits"),0,4095) or not number(doc.get("power"),0,15) or not number(doc.get("keys"),0,3): return false
	var flags := int(doc.power)
	var owners := int(doc.keys)
	return owners&((flags>>2)^3)==0 and (int(doc.visits)&(1<<M.SHED)==0 or flags&8)

func book() -> Dictionary:
	var d := record()
	return EMPTY if d.is_empty() else d

func active(p: int) -> bool:
	return riders[p]!=0

func begin():
	mire.reset()
	sites.clear()
	cable.clear()
	riders.fill(0)
	sides.fill(0)
	stamp.fill(0)
	remote_time = -1
	previous = -1
	seq = 0
	poll = 0.
	timer = 0.
	t = 0.
	dir = 0
	start_in = 0.
	spin = 0.
	track = -M.RAIL
	velocity = 0.
	tilt = 0.
	pumps.fill(.0)
	signal_age = 0.
	across = [[0,0],[0,0]]

func stop():
	begin()
	super.stop()

func mount(s):
	super.mount(s)
	mire.close()
	sites.clear()
	cable.clear()
	poll = .0
	previous = -1

func resume():
	previous = -1
	poll = .0

func peer_left(p: int):
	if not authority() or not active(p): return
	leave(p,true)
	push_state()

func checkpoint_now():
	# A disconnect or a home transition must not save a pair in midair.
	if not authority() or not roads(): return
	if not active(0) and not active(1): return
	for p in 2:
		if active(p): leave(p,true)
	push_state()

func ride_state() -> Dictionary:
	seq += 1
	return {"tick":seq,"on":riders.duplicate(),"side":sides.duplicate(),"stamp":stamp.duplicate(),
		"path":[roundi(t*100000),dir,roundi(start_in*100),roundi(fposmod(spin,TAU)*10000),roundi(track*1000),roundi(velocity*1000)]}

func pack() -> Dictionary:
	if not game or not available(): return {}
	var data := ride_state()
	data.merge(mire.snapshot())
	return data

func read(d: Dictionary):
	if d.has("mud"):
		if not number(d.mud,0,2147483647): return
		if d.has("rows") and not rows_ok(d.rows,mire.COUNT,[[0,mire.COUNT-1],[0,mire.LIMIT]],0): return
		mire.restore(d)
	if not number(d.get("tick"),0,2147483647) or d.tick<=remote_time: return
	if not ints(d.get("on"),2,0,3) or not ints(d.get("side"),2,0,7) or not ints(d.get("stamp"),2,0,2147483647): return
	if not row_ok(d.get("path"),[[0,100000],[-1,1],[0,400],[0,62832],[-45180,45180],[-9300,9300]]): return
	var first := remote_time<0
	remote_time = int(d.tick)
	var old := riders
	riders = to_ints(d.on)
	sides = to_ints(d.side)
	stamp = to_ints(d.stamp)
	var latest = d.path[0]*.00001
	dir = int(d.path[1])
	start_in = d.path[2]*.01
	t = latest if first or not dir or absf(latest-t)>.026 else lerpf(t,latest,.29)
	spin = d.path[3]*.0001 if first or not riders.has(FAIR) else lerp_angle(spin,d.path[3]*.0001,.485)
	velocity = d.path[5]*.001
	var x = d.path[4]*.001
	track = x if first or not velocity or absf(track-x)>2.7 else lerpf(track,x,.415)
	for p in 2:
		if old[p] and not riders[p] and roads(): position_exit(p,old[p])
	if roads(): draw()

func push_state():
	signal_age = .427
	send(ride_state())

func style(row: Dictionary):
	var bits: int = book().power
	var found: int = book().keys
	var which: int = row.stop
	var switch0 := 0 if which==M.FAIR else 2 if which==M.WORKS else 3
	for i in row.doors.size():
		row.doors[i].rotation.x = 2.416 if bits&(1<<(switch0+i)) else .18
	if which==M.FAIR:
		for light in row.lamp: light.visible = bits&3==3
	if which==M.SHED: row.detail.position.y = 4.418 if bits&8 else .0
	if which in [M.WORKS,M.SHED] and is_instance_valid(row.discover):
		var complete := found&(1 if which==M.WORKS else 2)
		row.discover.visible = not complete
		row.discover.process_mode = Node.PROCESS_MODE_DISABLED if complete else Node.PROCESS_MODE_INHERIT

func refresh():
	var a := here(0)
	var b := here(1)
	var made := false
	var line := riders.has(LINE)
	var modified := previous!=rev()
	previous = rev()
	for i in M.ORIGINAL:
		var loc: Vector2 = M.SPOTS[i]
		var dist := minf(a.distance_squared_to(loc),b.distance_squared_to(loc))
		if i in [M.VALLEY,M.RIDGE]:
			if dist<LOAD*LOAD: line = true
			if riders.has(LINE) and absf(t-float(i-M.VALLEY))<.5: dist = .0
		if sites.has(i):
			if dist>DROP*DROP:
				if i==M.BOG: mire.close()
				remove(sites[i].root)
				sites.erase(i)
			elif modified: style(sites[i])
		elif dist<LOAD*LOAD:
			if made:
				poll = .017
				continue
			sites[i] = Art.new().build(game.street(),area,i)
			style(sites[i])
			if i==M.BOG: mire.open(sites[i].root)
			made = true
	if line and cable.is_empty():
		if made:
			poll = .017
		else: cable = Art.aerial(game,area)
	elif not line and not cable.is_empty() and not sites.has(M.VALLEY) and not sites.has(M.RIDGE):
		remove(cable.node)
		cable.clear()

func close_to(p: int,i: int,v: Vector2,r: float) -> bool:
	var a: Vector2 = M.SPOTS[i]+v
	return near(p,a,r) and absf(where(p).y-Ground.elevation(a))<1.785

func local_action(p: int,key: String) -> String:
	if not roads(): return ""
	if active(p):
		if key in ["ride","recover"]: return "exit/%d/%d"%[riders[p],stamp[p]]
		if key=="grab" and riders[p]==TRAIN: return "pump/%d"%stamp[p]
		return ""
	if sites.is_empty() or key not in ["ride","grab"] or not vacant(p): return ""
	var bits: int = book().power
	if key=="grab":
		for i in KNOBS.size():
			if bits&(1<<i): continue
			if close_to(p,KNOBS[i][0],KNOBS[i][1],2.555): return "power/%d"%i
		for i in BARNS.size():
			if not bits&(4<<i) or book().keys&(1<<i): continue
			if close_to(p,BARNS[i][0],BARNS[i][1],3.551): return "claim/%d"%i
	else:
		for i in 2:
			if close_to(p,M.VALLEY+i,M.LANDING,4.853):
				if dir: return ""
				if absf(t-i)>.001: return "call/%d"%i
				return "board/%d/%d"%[LINE,i]
		if bits&3==3 and close_to(p,M.FAIR,M.offset(M.FAIR),6.42):
			return "board/%d/0"%FAIR
		if close_to(p,M.STATION,Vector2(track,1.01),3.433): return "board/%d/0"%TRAIN
		if absf(track)>M.RAIL-.01 and not riders.has(TRAIN) and close_to(p,M.STATION,Vector2(-track,1.01),3.982):
			return "rail/%d"%int(track<0)
	return ""

func cue(p: int) -> String:
	if not roads(): return ""
	if active(p):
		match riders[p]:
			LINE:
				if start_in>0.: return "구름골 곤돌라  ·  %d초 후 출발  ·  F 내리기"%ceili(start_in)
				return "구름골 곤돌라  ·  %s 도착 후 자동 하차"%("정상" if dir>0 else "산악역")
			TRAIN: return "W S 방향  ·  좌클릭 힘주기  ·  F 하차"
			_: return "회전목마  ·  F 내리기"
	if sites.is_empty(): return ""
	var cmd := local_action(p,"grab")
	if cmd.begins_with("power/"): return "좌클릭  ·  레버 올리기"
	if cmd.begins_with("claim/"): return "좌클릭  ·  숨겨진 차를 찾아 차고에 등록"
	var ride := local_action(p,"ride")
	if ride.begins_with("board/"): return "F  ·  %s 탑승"%MOUNT[int(ride.get_slice("/",1))]
	if ride.begins_with("call/"): return "F  ·  곤돌라 부르기"
	if ride.begins_with("rail/"): return "F  ·  손수레 부르기"
	if near(p,M.visit(M.FAIR),6.6) and book().power&3!=3: return "양쪽에 떨어져 있는 전원 레버를 찾아보세요."
	for i in BARNS.size():
		if not book().power&(4<<i) and near(p,M.SPOTS[BARNS[i][0]]+BARNS[i][1],5.318): return "근처에 낡은 레버가 있어요."
	return ""

func act(p: int,a: PackedStringArray):
	if not roads() or a.is_empty(): return
	var action := "/".join(a)
	if active(p):
		if action==local_action(p,"ride"):
			if riders[p]==LINE and dir!=0:
				say(p,"운행 중이에요. 다음 역에서 자동으로 내려요.")
				return
			leave(p,false)
			push_state()
		elif riders[p]==TRAIN and action==local_action(p,"grab") and pumps[p]<=0.:
			var axis := 1. if absf(velocity)<.1 and track<0. or velocity>.1 else -1.
			velocity = clampf(velocity+axis*2.95,-9.21,9.21)
			pumps[p] = .22
			push_state()
		return
	if not vacant(p) or game.life.team.mode[p] or game.current(p).playtime.kind[p]: return
	if action!=local_action(p,"grab") and action!=local_action(p,"ride"): return
	if a.size()<2 or not whole(a[1],0,3): return
	var i := int(a[1])
	match a[0]:
		"power":
			var next := book().duplicate()
			next.power |= 1<<i
			if save(p,next):
				var labels := ["배전함을 연결했어요.","배전함을 연결했어요.","트랙터의 시동을 되살렸어요.","느티 창고를 열었어요."]
				say(p,"회전목마 불이 켜졌어요!" if i<2 and next.power&3==3 else labels[i])
				poll = 0.
		"claim":
			var next := book().duplicate()
			next["keys"] |= 1<<i
			var car: int = BARNS[i][2]
			var already: bool = game.book.data.get("garage",Fleet.INITIAL)[0]&(1<<car)!=0
			if save(p,next,"claim",i,"",0,-1 if already else car):
				game.life.broadcast("이미 보유한 차예요. 탐험 수첩에 기록했어요." if already else ("트랙터" if i==0 else "골목 차")+" 발견! 차고에서 꺼낼 수 있어요.")
				poll = 0.
		"call":
			if riders.has(LINE): return
			dir = 1 if i else -1
			push_state()
		"rail":
			if riders.has(TRAIN): return
			velocity = 8.15 if i else -8.15
			push_state()
		"board":
			if i==LINE:
				if dir or (riders.has(LINE) and start_in<.09): return
				if not riders.has(LINE): start_in = WAIT
			var who := 0
			if i==FAIR:
				var v := here(p)-M.visit(M.FAIR)
				who = posmod(roundi((atan2(v.x,v.y)-spin)*4./PI),8)
			if riders[1-p]==i and sides[1-p]==who: who = (who+1)%8
			sides[p] = who
			riders[p] = i
			stamp[p] += 1
			var u = game.current(p)
			u.footing[p].reset()
			u.acting[p] = false
			u.impulses[p] = Vector3.ZERO
			u.players[p].velocity = Vector3.ZERO
			u.pulling.fill(false)
			seat_player(p)
			push_state()

func horse_angle(p: int) -> float:
	return sides[p]*PI*.25+spin

func set_body(p: int,v: Vector3,yaw: float):
	var u = game.current(p)
	var ground: Vector3 = u.road_origin()
	if not ground.is_finite(): return
	u.players[p].position = v-ground
	u.players[p].rotation.y = yaw
	u.impulses[p] = Vector3.ZERO
	u.players[p].velocity = Vector3.ZERO
	u.hit[p] = 0.

func seat_player(p: int):
	var sign0 := 1. if sides[p] else -1.
	match riders[p]:
		LINE: set_body(p,M.cable(t)+Vector3(sign0*.952,.041,0.),-sign0*PI*.5)
		FAIR:
			var a := horse_angle(p)
			var v := Vector3(sin(a)*3.681,1.084,cos(a)*3.681)
			set_body(p,point(M.SPOTS[M.FAIR],M.LEVEL[M.FAIR])+Vector3(-6.,0.,-7.981)+v,a+PI*.5)
		TRAIN:
			var v := Vector3(track+.866*sign0,.247,1.01)
			set_body(p,point(M.SPOTS[M.STATION],M.LEVEL[M.STATION])+v,-sign0*PI*.5)

func position_exit(p: int,k: int):
	var sign0 := 1. if sides[p] else -1.
	var v: Vector3
	match k:
		LINE: v = M.cable(roundf(t))+Vector3(2.262*sign0,.025,.413)
		FAIR:
			var a := horse_angle(p)
			v = point(M.visit(M.FAIR),M.LEVEL[M.FAIR]+.146)+Vector3(sin(a)*5.86,0.,cos(a)*5.86)
		TRAIN: v = point(M.SPOTS[M.STATION],M.LEVEL[M.STATION]+.16)+Vector3(track,.0,1.01+2.538*sign0)
		_: return
	set_body(p,v,sign0*PI*.5)
	game.current(p).players[p].reset_physics_interpolation()

func leave(p: int,forced: bool):
	var ride: int = riders[p]
	if not ride: return
	riders[p] = 0
	stamp[p] += 1
	if ride==LINE and not riders.has(LINE): start_in = 0.
	if ride==TRAIN and not riders.has(TRAIN): velocity = 0.
	if not forced or roads(): position_exit(p,ride)
	game.life.update_ui = 0.

func draw():
	if not cable.is_empty() and is_instance_valid(cable.car): cable.car.position = M.cable(t)
	if sites.has(M.FAIR): sites[M.FAIR].machine.rotation.y = spin
	if sites.has(M.STATION):
		sites[M.STATION].machine.position.x = track
		sites[M.STATION].detail.rotation.z = sin(tilt)*.447
	for p in 2:
		if active(p): seat_player(p)

func after_render():
	if (active(0) or active(1)) and roads(): draw()

func move_rides(dt: float,host: bool):
	var updated := false
	if start_in>0.:
		start_in = maxf(.0,start_in-dt)
		if start_in==0. and riders.has(LINE):
			dir = 1 if t<.5 else -1
			updated = true
	if dir:
		t = clampf(t+dir*dt/LINE_TIME,0.,1.)
		if t>=1. or t<=.0:
			dir = 0
			if host:
				for p in 2:
					if riders[p]==LINE: leave(p,false)
				updated = true
	if riders.has(FAIR): spin = fposmod(spin+dt*.581,TAU)
	if riders.has(TRAIN) and host:
		var thrust := .0
		for p in 2:
			pumps[p] = maxf(.0,pumps[p]-dt)
			if riders[p]!=TRAIN: continue
			var axes: Vector2 = game.motion[p]
			thrust += axes.x if absf(axes.x)>absf(axes.y) else -axes.y
		if absf(thrust)>.08: velocity = move_toward(velocity,clampf(thrust*6.821,-9.1,9.1),dt*5.496)
		else: velocity = move_toward(velocity,.0,dt*.861)
	if velocity:
		track = clampf(track+dt*velocity,-M.RAIL,M.RAIL)
		tilt = fposmod(tilt+dt*velocity*1.061,TAU)
		if absf(track)>=M.RAIL:
			velocity = 0.
			updated = true
	if host and (updated or signal_age<=0.): push_state()

func survey():
	if book().visits==4095: return
	for p in 2:
		var a := here(p)
		if not a.is_finite(): continue
		for k in M.CAPTIONS.size():
			if int(book().visits)&(1<<k): continue
			if not sites.has(M.plot(k)): continue
			if k==M.SHED and not book().power&8: continue
			if k in [M.FORD,M.BOG]:
				var v: Vector2 = a-M.SPOTS[k]
				var w := 7.79 if k==M.BOG else 13.892
				var along := 15.87 if k==M.BOG else 10.04
				if absf(v.y)>w or absf(v.x)>36.:
					across[p][k] = 0
					continue
				if absf(v.x)>along and absi(across[p][k])<2:
					across[p][k] = int(signf(v.x))
				if absi(across[p][k])==1 and absf(v.x)<=3.081: across[p][k] *= 2
				if absi(across[p][k])<2 or signf(across[p][k])*v.x> -along: continue
			else:
				var radius := 1.873 if k in M.HIDDEN else 6.138 if k==M.FAIR else 4.383
				if a.distance_squared_to(M.visit(k))>radius*radius: continue
				if absf(where(p).y-Ground.elevation(a))>2.26: continue
			var doc := book().duplicate()
			doc.visits |= 1<<k
			if save(p,doc):
				game.life.broadcast("산과 바닷길을 모두 걸었어요!" if doc.visits==4095 else "새 탐험 도장  ·  "+M.CAPTIONS[k]+"  /  "+M.BADGES[k])
			return

func advance(dt: float):
	if not roads(): return
	poll -= dt
	timer -= dt
	if poll<=0.:
		poll = .268
		refresh()
	var master := authority()
	if mire.alive or not mire.diffs.is_empty(): mire.tick(dt,master,send)
	if active(0) or active(1) or dir or velocity or start_in>0.:
		signal_age -= dt
		move_rides(dt,master)
		draw()
	elif not sites.is_empty() and poll>.26: draw()
	if master and timer<=0.:
		timer = .175
		if not sites.is_empty(): survey()

func floor_level(u,pos: Vector3,h: float) -> float:
	var datum: Vector3 = u.road_origin()
	if not datum.is_finite(): return h
	var at := flat(pos+datum)
	if not mire.proximity(at): return h
	return maxf(h,mire.BASE+mire.sample(at)-datum.y)

func grade(u,pose: Transform3D,wheelbase: float) -> Transform3D:
	var datum: Vector3 = u.road_origin()
	if not datum.is_finite(): return pose
	var at := flat(pose.origin+datum)
	var off := (at-mire.CENTRE).abs()-mire.HALF
	if maxf(off.x,off.y)>3.291: return pose
	var back := flat(pose.basis.z).normalized()
	var side := Vector2(back.y,-back.x)
	var l := clampf(wheelbase,.593,2.718)
	var w := clampf(l*.661,.42,1.14)
	var fr := mire.sample(at-back*l+side*w)
	var fl := mire.sample(at-back*l-side*w)
	var rr := mire.sample(at+back*l+side*w)
	var rl := mire.sample(at+back*l-side*w)
	var pitch := atan2(fl+fr-rr-rl,4.*l)
	var roll := atan2(fr+rr-rl-fl,4.*w)
	pose.origin.y += (fl+fr+rl+rr)*.25
	pose.basis = Basis(Vector3.UP,atan2(back.x,back.y))*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)
	return pose

func cards(ui):
	if hint_off(ui): return
	var n := 0
	for k in M.CAPTIONS.size(): n += (int(book().visits)>>k)&1
	ui.describe(title,"탐험 도장 %d / 12  ·  산과 들, 바다에 남은 흔적"%n,"길 찾기는 입구까지 안내해요. 두 곳은 직접 찾아보세요.")
	for k in M.CAPTIONS.size():
		var got: bool = int(book().visits)&(1<<k)!=0
		var hidden: bool = k in M.HIDDEN and not got
		var name0: String = "물소리가 나는 곳" if k==M.GROTTO and hidden else "해안 절벽 아래" if hidden else M.CAPTIONS[k]
		var badge: String = "  ·  "+M.BADGES[k] if got else ""
		ui.card("✓" if got else "%02d"%(k+1),name0+badge,M.HINT[k],"입구 안내",ui.route.bind(M.way(M.plot(k)),name0))
