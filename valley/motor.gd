extends "res://valley/chapter.gd"
## One socket, separate service histories for the street fleet and owned
## vehicles. Hires keep their condition during a room, never on the next job.
const Gear = preload("res://jobs/undercarriage.gd")
const Towbar = preload("res://valley/trailer.gd")
const Fleet = preload("res://village/fleet.gd")
const LIMITS := [[0,59],[0,24],[0,2000000000],[0,2047],[0,63],[220,1440],[0,1000],[0,3],
	[0,345],[0,345],[0,345],[0,345],[0,345],[0,345]]
const TAIL := [[-228000,228000],[-150000,150000],[-3142,3142]]
const LIVE := [[0,2000000000],[-1,59],[-1,24],[0,1],[-228000,228000],[-150000,150000],[-3142,3142]]
const MUD := Vector2(-330,-168)
const POOL := Vector2(360,264)
const MECH := Vector2(-108.,127.6)
const WORN := 42
var trailer: Towbar
var prior_wagon := []
var wagon_data := []
var bank := {}
var pending := {}
var rack := {}
var tyres := {}
var subscriptions := {}
var registered := -1
var last_sync := .0
var last_save := 0.
var poll := 0.
var time := 0.
var changed := false
var rescue := 0.
var tracks := []
var last_rut := {}
var dynamic_water := []
var patch := {}
var trailer_dirty := false

static func valid(v) -> bool:
	if not v is Dictionary or not number(v.get("v"),1,2147483647): return false
	if not row_ok(v.get("t"),TAIL) or not rows_ok(v.get("c"),58,LIMITS,0): return false
	for row in v.c:
		var key := int(row[0])
		if (key>=10 and (key-10)%25!=int(row[1])) or key in [8,9]: return false
		if int(row[3])&int(row[4]): return false
		for i in 6:
			var flat0: bool = ((int(row[3])|int(row[4]))&(1<<i))!=0
			if flat0!=(row[8+i]==0) or (not flat0 and row[8+i]<106): return false
	return true

static func eligible(r) -> bool:
	return is_instance_valid(r) and r.kind not in [Rig.BOAT,Rig.TROLLEY,Rig.SKATE] and r.controls_cab.motorized

func begin():
	bank.clear()
	pending.clear()
	tyres.clear()
	prior_wagon.clear()
	wagon_data.clear()
	rack.clear()
	last_rut.clear()
	dynamic_water.clear()
	registered = -1
	last_sync = 0.
	last_save = 15.
	time = 0.
	poll = 0.
	changed = false
	trailer_dirty = false
	for row in record().get("c",[]): bank[int(row[0])] = row.duplicate()

func mount(s):
	super.mount(s)
	subscriptions.clear()
	tracks.clear()
	patch.clear()
	last_rut.clear()
	trailer = null
	registered = -1
	poll = 0.
	if not available(): return
	deploy(s)
	install(s)

func stop():
	if is_instance_valid(trailer): trailer.detach()
	trailer = null
	tracks.clear()
	patch.clear()
	rack.clear()
	bank.clear()
	pending.clear()
	subscriptions.clear()
	super.stop()

func resume():
	registered = -1
	poll = 0.
	if roads():
		install(game.street())
		if not authority() and is_instance_valid(trailer) and not wagon_data.is_empty():
			trailer.remote(game.street(),wagon_data)

func locate_id(s,r) -> int:
	var j: int = r.machine_id
	if j<Fleet.FIRST: return j
	if j<s.HIRES:
		return 10+r.kind+(25 if j>Fleet.FIRST and s.rigs[Fleet.FIRST].kind==r.kind else 0)
	return 100+maxi(0,s.job_id())*5+j-s.HIRES

func deploy(s):
	if not is_instance_valid(trailer):
		trailer = Towbar.new()
		trailer.build(s,area,record().get("t",[]))
		if not wagon_data.is_empty():
			trailer.remote(s,wagon_data)
		prior_wagon = trailer.pack()
	if registered==game.village.index.get_instance_id(): return
	registered = game.village.index.get_instance_id()
	var idx = game.village.index
	for row in idx.fixed:
		if row[2]=="견인봉이 지나갈 자리예요": return
	idx.reserve(Towbar.Yard,Vector2(5.3,12.4),"견인봉이 지나갈 자리예요")
	idx.reserve(POOL,Vector2(17.1,14.2),"침수 시험장 진입로예요")
	idx.reserve(MUD,Vector2(16.7,14.1),"진흙 시험장 진입로예요")

func install(s):
	for r in s.rigs:
		if not eligible(r): continue
		var id := locate_id(s,r)
		if not r.axles:
			r.axles = Gear.new()
			r.axles.fit(r,id)
		if subscriptions.get(r.machine_id)==r.get_instance_id() and r.axles.state_id==id: continue
		subscriptions[r.machine_id] = r.get_instance_id()
		r.axles.state_id = id
		if bank.has(id) and bank[id][1]==r.kind and id<100: r.axles.read(r,bank[id])
		elif r.controls_cab.flat and not r.axles.leaks and r.axles.wheel_count:
			r.axles.leak(0)
			r.axles.touch(r)
		if not authority() and pending.has(r.machine_id):
			apply_row(r,pending[r.machine_id])
		if authority(): r.axles.dirty = true

func store_now():
	if not authority() or not roads() or not is_instance_valid(trailer): return
	for r in game.street().rigs:
		if not r.axles or r.axles.state_id>=100: continue
		var id: int = r.axles.state_id
		if r.axles.base() and not bank.has(id): continue
		bank[id] = r.axles.row()
	var rows := []
	var ids := bank.keys()
	ids.sort()
	for id in ids:
		if id<100: rows.append(bank[id])
	var place := trailer.parked()
	if rows==record().get("c",[]) and place==record().get("t",[-10800,13200,0]): return
	if not save(0,{"t":place,"c":rows}): changed = true

func checkpoint_now():
	store_now()

func state_for(r) -> Array:
	var a: Array = r.axles.row()
	a[0] = r.machine_id
	a.append(roundi(r.axles.bog*100))
	a.append(roundi(r.axles.grip*100))
	a.append(roundi(r.axles.engine*100))
	a.append(roundi(r.axles.yaw_drag*100))
	return a

func pack() -> Dictionary:
	var all := []
	if roads():
		for r in game.street().rigs:
			if r.axles: all.append(state_for(r))
	return {"a":all,"t":trailer.pack() if is_instance_valid(trailer) else wagon_data}

func apply_row(r,a: Array):
	if not r.axles or r.kind!=int(a[1]): return
	var row := a.slice(0,14)
	row[0] = r.axles.state_id
	r.axles.read(r,row)
	r.axles.bog = float(a[14])*.01
	r.axles.grip = float(a[15])*.01
	r.axles.engine = float(a[16])*.01
	r.axles.yaw_drag = float(a[17])*.01

func read(d: Dictionary):
	if authority(): return
	var data = d.get("a",[])
	var wagon = d.get("t",[])
	if not wagon is Array or (not wagon.is_empty() and not row_ok(wagon,LIVE)): return
	if not rows_ok(data,60,LIMITS+[[0,100],[0,100],[0,100],[-55,55]],0): return
	var s = game.street() if roads() else null
	if not wagon.is_empty():
		wagon_data = to_ints(wagon)
		if s and is_instance_valid(trailer):
			trailer.remote(s,wagon_data)
			after_render()
			game.life.haul.follow_decks()
	for a in data:
		var id := int(a[0])
		pending[id] = a
		if s and id<s.rigs.size(): apply_row(s.rigs[id],a)

func send_updates(s,force:=false):
	var stamps := []
	for r in s.rigs:
		if not r.axles: continue
		var axes = r.axles
		if axes.want_persist:
			axes.want_persist = false
			changed = true
		if not axes.dirty and not force and r.pilot<0 and axes.temp<22.15 and r.speed==0. and axes.bog==0.: continue
		if not game.solo:
			var next := state_for(r)
			if tyres.get(r.machine_id)!=next:
				tyres[r.machine_id] = next
				stamps.append(next)
		axes.dirty = false
	var trailer_data := []
	if is_instance_valid(trailer):
		var next := trailer.pack()
		if next!=prior_wagon or trailer_dirty:
			prior_wagon = next
			trailer_data = next
			trailer_dirty = false
	if not stamps.is_empty() or not trailer_data.is_empty(): send({"a":stamps,"t":trailer_data})

func advance(dt: float):
	if not roads(): return
	var s = game.street()
	time += dt
	poll -= dt
	last_save -= dt
	last_sync -= dt
	rescue = maxf(0.,rescue-dt)
	if poll<=0.:
		poll = .24
		deploy(s)
		install(s)
		if authority():
			for r in s.rigs:
				if not r.axles or r.pilot>=0 or r.idle<.85: continue
				if r.axles.temp>22.05 or (r.axles.water>.0 and r.axles.water<45.):
					r.axles.hot(r,.24,0.,depth(s.map_point(r.position)))
		landmarks(s)
	if not authority():
		if is_instance_valid(trailer) and (trailer.socket>=0 or trailer.gate_timer>0. or trailer.target!=trailer.transform):
			trailer.drive(s,dt,false)
			after_render()
			game.life.haul.follow_decks()
		return
	if last_sync<=0.:
		last_sync = .21
		send_updates(s)
	if changed or last_save<=0.:
		changed = false
		last_save = 24.
		store_now()

func after_render():
	if not is_instance_valid(trailer) or trailer.socket<0 or not roads(): return
	var s = game.street()
	var r = trailer.holder(s)
	if r:
		var anchor: Vector3 = s.scenery.to_local(trailer.position_of(r))
		trailer.position = anchor-trailer.basis*Towbar.OFF

func after_drive(dt: float):
	if not roads() or not is_instance_valid(trailer) or not authority(): return
	var s = game.street()
	if trailer.socket>=0 or trailer.gate_timer>0. or trailer.lockout>0.:
		var previous := trailer.socket
		trailer.drive(s,dt,true)
		if previous!=trailer.socket:
			changed = true
			last_sync = 0.

func cargo_mass() -> float:
	var h = game.life.haul
	for k in h.units:
		if h.units[k].rig==Towbar.LINK and h.body(k): return h.body(k).mass
	return 0.

func payloads(s):
	if not is_instance_valid(trailer) or trailer.socket<0: return
	var r = trailer.holder(s)
	if r:
		var kg := cargo_mass()
		var burden := 73.+.19*kg
		r.dynamics.add_mass(r,burden,s.to_local(trailer.to_global(Towbar.OFF)))
		trailer.last_load = kg

func place_trailer(d: Dictionary,max_dist: float) -> bool:
	if not is_instance_valid(trailer) or trailer.unlocked and trailer.socket>=0 or d.size.x>2.16 or d.size.z>3.979: return false
	if trailer.velocity0.length_squared()>2.4 or trailer.cargo(d.size).origin.distance_to(d.b.global_position)>max_dist: return false
	for row in game.life.haul.units.values():
		if row.rig==Towbar.LINK: return false
	return true

func deck_speed(id: int) -> float:
	return trailer.velocity0.length() if id==Towbar.LINK and is_instance_valid(trailer) else 0.

func depth(at: Vector2) -> float:
	const Map = preload("res://valley/range_map.gd")
	var d0: Vector2 = (at-Map.SPOTS[Map.FORD]).abs()
	if d0.x<17.99 and d0.y<67.99: return maxf(.0,Map.FORD_SURFACE-Ground.elevation(at))
	var z := (at-POOL)/Vector2(7.76,6.17)
	var value := clampf((1.-z.length_squared())*1.16,0.,1.14)
	for row in dynamic_water:
		var delta: Vector2 = (at-row[0])/row[1]
		var d := 1.-delta.length_squared()
		if d>0.: value = maxf(value,minf(1.0,2.8*d)*float(row[2]))
	return value

func soil(at: Vector2) -> float:
	var z := (at-MUD)/Vector2(8.27,6.31)
	var value := clampf((1.-z.length_squared())*1.81,0.,1.)
	if game and game.life.roam.mire.alive: value = maxf(value,game.life.roam.mire.mud(at))
	if game and game.life.rescue.soft: value = maxf(value,game.life.rescue.cover(at))
	return value

func track(at: Vector2,r,index: int,fade: float):
	if game and game.life.roam.mire.alive and game.life.roam.mire.proximity(at):
		if authority(): game.life.roam.mire.print_wheel(at,r,index)
		return
	if absf(r.speed)<.142: return
	var key: int = r.machine_id*8+index
	var last: Vector2 = last_rut.get(key,Vector2.INF)
	if last.is_finite() and last.distance_squared_to(at)<.223: return
	last_rut[key] = at
	if not closest(at,43.): return
	var item: Node3D
	if tracks.size()>=64: item = tracks.pop_front()
	else:
		item = game.group(area)
		for j in [-1,1]:
			var ob = game.box(item,Vector3(.063*j,.0,.0),Vector3(.147,.036,.409),"543a2d",.018)
			ob.rotation.y = -.42*j
	item.position = point(at,.077)
	item.rotation.y = r.rotation.y
	item.scale.x = .82+fade*.23
	tracks.append(item)

func landmarks(s):
	for k in 3:
		var at: Vector2 = [Towbar.Yard,MUD,POOL][k]
		if patch.has(k):
			if not closest(at,116.):
				remove(patch[k])
				patch.erase(k)
			continue
		if not closest(at,71.): continue
		var node = game.group(area,point(at))
		patch[k] = node
		var x := -3.17 if k==0 else -7.7
		var base := Vector3(x,0.,2.39)
		game.cylinder(node,base+Vector3.UP*.93,.083,1.86,"996f49")
		Shape.plaque(s,node,base+Vector3.UP*1.73,["공용 트레일러","진흙 웅덩이","도하 연습장"][k],3.14,.65,"385251")
		if k==0:
			Shape.pad(s,node,Vector3.ZERO,3.43,7.4,"777776","ddc186")
		else:
			if is_instance_valid(s.avenue): s.avenue.clear_patch(code+str(k),at,Vector2(8.,6.2))
			var wet0 := k==2
			var bank0 = game.cylinder(node,Vector3(0,.036,0),1.,.05,"77563a")
			bank0.scale = Vector3(8.16,1,6.31)
			if wet0:
				var lake = game.ball(node,Vector3(0,.037,0),Vector3(15.94,1.824,12.5),"539295",44)
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(.19,.55,.64,.68)
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.roughness = .16
				mat.metallic = .31
				lake.material_override = mat
			else:
				for j in 28:
					var a := float(j)*1.232
					var v := .13+fposmod(float(j)*.369,.79)
					Shape.surface(game,game.ball(node,Vector3(7.*cos(a)*v,.06,5.55*sin(a)*v),Vector3(1.17,.041,.73),"6a4532",10),"624737",.06,.27)
			for j in 42:
				var theta := j*TAU/42.
				var pt := Vector3(8.09*cos(theta),.02,6.2*sin(theta))
				if j%5==0:
					for t in 4: game.cylinder(node,pt+Vector3.UP*(.163*t+.071),.062,.164,"c36a43" if t%2 else "f5dfb5")
				else: game.ball(node,pt,Vector3(.82,.186,.72),"7b674e" if j%3 else "9c8263",10)
		game.batch_props(node)
		game.detail_ranges(node)
		break

# 8 reclaimed-part slots, separate from the collectible and order manifests.
# Unused loose metal eventually gives way to newer wreckage. Never steal
# something attached to a person, a hook, a trailer or a length of cable.
func definition(slot: int,part: int) -> Array:
	if slot<WORN or slot>=50 or part<0 or part>10: return []
	if part<6: return ["휠과 타이어",Vector3(.37,.757,.757),24.,1]
	if part<8: return [Gear.PART[part-6],Vector3(.187,1.36,1.28),31.,1]
	if part==8: return ["보닛",Vector3(1.72,.154,.968),22.,1]
	return [Gear.PART[part-6],Vector3(2.12,.206,.239),14.,1]

func dress(n: Node3D,k: int,look: int):
	var tone: String = Rig.TONES[clampi(look,0,Rig.TONES.size()-1)]
	if k<6:
		for j in 3:
			var c = game.cylinder(n,Vector3.ZERO,[.377,.254,.079][j],[.31,.329,.365][j],["30353a","adb5af","535b65"][j])
			c.rotation.z = PI*.5
		for j in 22:
			var theta := TAU*j/22.
			game.box(n,Vector3(0,.368*cos(theta),.368*sin(theta)),Vector3(.298,.023,.062),"1e252a",.008).rotation.x = theta
		for j in 6:
			var theta := TAU*j/6.
			game.cylinder(n,Vector3(.166,.146*cos(theta),.146*sin(theta)),.024,.033,"384147").rotation.z = PI*.5
	elif k<8:
		Shape.surface(game,game.box(n,Vector3(0,-.246,0),Vector3(.169,.812,1.25),tone,.07),tone,.27,.39)
		game.box(n,Vector3(0,.382,0),Vector3(.057,.546,1.19),"577489",.027)
		game.box(n,Vector3(-.066,.029,.424),Vector3(.073,.069,.234),"263642",.02)
	elif k==8:
		Shape.surface(game,game.box(n,Vector3.ZERO,Vector3(1.69,.13,.951),tone,.071),tone,.31,.35)
		for j in [-1.,1.]:
			game.box(n,Vector3(j*.34,.066,0),Vector3(.063,.014,.838),"bdb5a0",.012)
	else:
		game.box(n,Vector3.ZERO,Vector3(2.08,.19,.228),"374751",.06)
		for j in [-1.,1.]:
			game.box(n,Vector3(j*.772,.01,.117),Vector3(.24,.07,.018),"ef8759",.009)
	game.batch_props(n)

func drop(r,j: int,impulse: Vector3):
	if not authority() or not roads(): return
	var h = game.life.haul
	var index := -1
	for i in range(WORN,50):
		if not h.body(i):
			index = i
			break
	if index<0:
		for i in range(WORN,50):
			if not h.pinned(i) and not game.life.rigging.tied(0,200+i) and h.body(i).sleeping:
				h.erase(i)
				index = i
				break
	if index<0: return
	var src: Node3D = r.axles.anchors[j]
	var loc: Vector3 = r.to_local(src.global_position)
	if j<8:
		loc.x = (-1. if loc.x<0 else 1.)*(float(r.spec[0])*.5+.39)
		loc.y = maxf(.63 if j<6 else .93,loc.y)
	else:
		loc.z = (1. if j==10 else -1.)*(r.spec[1]*.5+.88)
		loc.y = maxf(.95,loc.y)
	var a := area.to_local(r.to_global(loc))
	var b = h.make(index,j,r.kind,a,Vector3(0,r.rotation.y,0))
	if b:
		b.linear_velocity = impulse
		b.angular_velocity = Vector3(impulse.z,-impulse.x,impulse.y)*1.33
		rack[index] = Vector3i(r.machine_id,r.kind,j)

func replace(r,k: int):
	if not authority(): return
	var h = game.life.haul
	for index in rack.keys():
		if rack[index]!=Vector3i(r.machine_id,r.kind,k): continue
		var b = h.body(index)
		if not b or h.pinned(index) or game.life.rigging.tied(0,200+index): continue
		if b.global_position.distance_to(r.global_position)<7.4:
			h.erase(index)
			rack.erase(index)
			break
	r.axles.refit(r,k)

func selected(p: int):
	if not roads(): return null
	var actor = game.current(p)
	if not actor.on_road(p): return null
	var origin: Vector3 = actor.players[p].global_position+Vector3.UP*.92
	var which = null
	var gap := 2.5
	for r in game.street().rigs:
		if not r.axles or not r.available or not r.visible or not r.collision_layer: continue
		if r.pilot==p or r.rider==p: return r
		if actor.seat[p]: continue
		var v: Vector3 = r.to_local(origin)
		if absf(v.x)>5. or absf(v.z)>7.: continue
		var ext := Vector3(r.spec[0]*.5,2.36,r.spec[1]*.5)
		var dist := v.distance_to(v.clamp(-ext,ext))
		if dist<gap:
			which = r
			gap = dist
	return which

func accessible(p: int,r) -> bool:
	return r and vacant(p) and r.pilot<0 and r.rider<0 and absf(r.speed)<.17 and r.dynamics.mode==r.dynamics.ROAD and not r.operating and not r.pinned

func nearby(p: int) -> bool:
	if not roads() or not is_instance_valid(trailer) or not vacant(p): return false
	var at := trailer.to_local(game.current(p).players[p].global_position+Vector3.UP*.8)
	return absf(at.x)<3.33 and absf(at.y)<3.1 and at.z<3.83 and at.z> -5.22

func front(p: int) -> bool:
	return nearby(p) and trailer.to_local(game.current(p).players[p].global_position).distance_to(Towbar.OFF)<2.7

func hook_tag() -> String:
	if not trailer: return ""
	return "link/%d/%d/%d"%[trailer.epoch,trailer.socket,trailer.candidate(game.street()) if trailer.socket<0 else -1]

func cue(p: int) -> String:
	if not available() or not roads(): return ""
	if nearby(p) and not game.life.rigging.armed(p):
		if front(p):
			if trailer.socket>=0: return "견인봉   ·   Q  분리"
			return "견인봉   ·   Q  연결" if trailer.candidate(game.street())>=0 else "견인봉   ·   차 뒤를 가까이 대세요."
		if trailer.to_local(game.current(p).players[p].global_position).z>1.86: return "트레일러   ·   Q  뒷문"
	return ""

func local_action(p: int,key: String) -> String:
	if key!="strap" or not nearby(p) or game.life.haul.busy(p): return ""
	if game.life.haul.locate(p,1.8)>=0: return ""
	if front(p): return hook_tag()
	if trailer.to_local(game.current(p).players[p].global_position).z>1.86: return "gate/%d"%trailer.epoch
	return ""

func method(p: int,r,how: String,part: int):
	if not accessible(p,r) or not r.axles: return
	var a = r.axles
	var c = r.controls_cab
	var player = game.current(p).players[p]
	var k: int = a.nearest(r,player.global_position)
	if how in ["more","less","normal","swap","take"]:
		if part<0 or part>=a.wheel_count or part!=k or a.anchors[part].global_position.distance_to(player.global_position)>2.72: return
	match how:
		"more","less","normal":
			if a.adjust(r,k,0 if how=="normal" else (24 if how=="more" else -24)):
				say(p,"%s   %d kPa"%[a.part_name(r,k),a.kpa[k]])
		"jack":
			if not c.jack or r.dynamics.engaged() or r.snare>=0: return
			c.raised = not c.raised
			a.touch(r)
		"take","swap":
			if not c.raised or not a.on_jack():
				say(p,"잭이 바퀴를 들어 올릴 때까지 기다려 주세요.")
				return
			if how=="take" and not a.missing&(1<<k):
				a.unbolt(r,k,Vector3.UP*.38)
			elif how=="swap" and (a.missing|a.leaks)&(1<<k):
				replace(r,k)
				say(p,"새 타이어를 끼웠어요.")
		"panel":
			if part<6 or part>10 or not a.anchors.has(part): return
			if a.missing&(1<<part):
				replace(r,part)
				say(p,a.part_name(r,part)+" 조립 완료")
			elif part in [6,7] and c.hinge&(1<<(part-6)):
				a.unbolt(r,part,Vector3.UP*.13)
			elif part==8 and c.service:
				a.unbolt(r,part,Vector3.UP*.14)
			elif part>=9 and c.raised:
				a.unbolt(r,part,Vector3.UP*.25)
			else: say(p,"문이나 보닛을 여세요. 범퍼를 떼려면 잭을 올려요.")
		"hood":
			if r.dynamics.engaged() or r.snare>=0: return
			c.service = not c.service
			a.touch(r)
		"dry":
			if not c.service or depth(game.street().map_point(r.position))>.17:
				say(p,"물 밖에 차를 세우고 보닛을 여세요.")
				return
			a.water = maxf(0.,a.water-55.)
			a.touch(r)
		"cool":
			if not c.service or a.temp<=Gear.COLD+1.: return
			a.temp = maxf(Gear.COLD,a.temp-42.)
			if a.temp<Gear.CLEAR: a.overheating = false
			a.touch(r)
		"motor":
			if c.service and a.crank: a.refit(r,Gear.CRANK)
		_: return
	last_sync = 0.
	changed = true

func act(p: int,a: PackedStringArray):
	if not authority() or not roads() or a.is_empty() or not is_instance_valid(trailer): return
	var s = game.street()
	if a[0]=="gate" and a.size()==2 and str(trailer.epoch)==a[1]:
		if not nearby(p) or trailer.velocity0.length_squared()>.16: return
		trailer.set_gate(not trailer.unlocked)
		trailer.epoch += 1
		last_sync = 0.
		return
	if a[0]=="link" and a.size()==4 and "/".join(a)==hook_tag():
		if not front(p) or trailer.lockout>0.: return
		var r = trailer.holder(s)
		if r:
			if absf(r.speed)>.2: return
			trailer.connect_to(null)
			say(p,"견인봉을 풀었어요.")
		else:
			var id := int(a[3])
			if id<0 or id>=s.rigs.size(): return
			trailer.connect_to(s.rigs[id])
			say(p,Rig.NAMES[s.rigs[id].kind]+"에 트레일러를 연결했어요.")
		changed = true
		last_sync = 0.
		return
	if a[0]=="return" and a.size()==2 and str(trailer.epoch)==a[1]:
		if not near(p,Towbar.Yard,7.4) or not vacant(p) or trailer.socket>=0 or cargo_mass()>0 or rescue>0.: return
		if flat(trailer.position).distance_to(Towbar.Yard)>12. and closest(flat(trailer.position),5.52): return
		var query := PhysicsShapeQueryParameters3D.new()
		query.transform = Transform3D(Basis.IDENTITY,area.to_global(point(Towbar.Yard,1.08)))
		var box := BoxShape3D.new()
		box.size = Vector3(2.8,1.97,4.95)
		query.shape = box
		query.collision_mask = 2|4|8|32
		query.exclude = [trailer.get_rid()]
		if not trailer.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
			say(p,"먼저 견인장 가운데를 비워 주세요.")
			return
		trailer.load_at(s,[])
		trailer.epoch += 1
		rescue = 10.
		changed = true
		last_sync = 0.
		return
	if a.size()!=6 or not whole(a[5],0,11): return
	var r = selected(p)
	if not r or a[1]!=str(r.machine_id) or a[2]!=str(r.kind) or a[3]!=str(r.axles.state_id) or a[4]!=str(r.axles.epoch): return
	method(p,r,a[0],int(a[5]))

func stamp(r,cmd: String,k:=0) -> String:
	return "%s/%d/%d/%d/%d/%d"%[cmd,r.machine_id,r.kind,r.axles.state_id,r.axles.epoch,k]

func cards(ui):
	if hint_off(ui): return
	var p: int = game.my
	var r = selected(p)
	var summary := "점검할 차나 트레일러 곁에 서거나 차에 올라타세요."
	if r: summary = "%s  ·  냉각수 %.0f°C  ·  흡기 물기 %d%%  ·  %s"%[Rig.NAMES[r.kind],r.axles.temp,r.axles.water,r.axles.label() if r.axles.label() else "운행 가능"]
	ui.describe(title,summary,"정차 후 두 사람이 내리면 수리할 수 있어요. F를 길게 눌러도 열려요.")
	if r:
		var c = r.controls_cab
		var a = r.axles
		var can := accessible(p,r)
		var k: int = a.nearest(r,game.current(p).players[p].global_position)
		if can and c.jack:
			ui.card("정비","잭   ·   "+("올라감" if c.raised else "내려감"),"타이어는 바퀴 앞에 서서 잭을 올리고 바꿔요.","잭 내리기" if c.raised else "잭 올리기",request.bind(stamp(r,"jack")))
		if k>=0:
			var gone: bool = (a.missing|a.leaks)&(1<<k)!=0
			var part: String = a.part_name(r,k)
			ui.card("바퀴",part+"    ·    "+("탈락" if a.missing&(1<<k) else ("펑크" if a.leaks&(1<<k) else "%d kPa"%a.kpa[k])),"잭이 올라가면 탈착할 수 있어요.","교체" if gone else "빼기",request.bind(stamp(r,"swap" if gone else "take",k)) if can and c.raised else Callable())
			if not gone and can:
				for pair in [["more","공기 넣기","고속 주행 전에 압력을 확인해요."],["less","공기 빼기","모래와 진흙에선 접지 면적을 늘려요."],["normal","표준 압력","기본 권장 압력은 228 kPa예요."]]:
					ui.card("압력",part,pair[2],pair[1],request.bind(stamp(r,pair[0],k)))
		if can:
			ui.card("점검","엔진룸","보닛을 열고 시동 모터, 흡기와 냉각수를 점검해요.","닫기" if c.service else "열기",request.bind(stamp(r,"hood")))
			if c.service:
				for row in [["dry","흡기 배수","물 밖에서 배수한 뒤 다시 시동을 걸어요."],["motor","시동 모터 교체","충돌로 손상된 모터를 바꿔요."],["cool","냉각수 보충","열을 식히고 잠시 쉬어 가요."]]:
					ui.card("엔진",row[1],row[2],"수리",request.bind(stamp(r,row[0])))
			for j in range(6,11):
				if not a.anchors.has(j): continue
				var missing: bool = (a.missing&(1<<j))!=0
				ui.card("차체",a.part_name(r,j)+("  ·  이탈" if missing else ""),"문과 보닛은 열고 떼요. 범퍼는 잭을 올려요.","장착" if missing else "분리",request.bind(stamp(r,"panel",j)))
		for j in a.wheel_count:
			ui.card("하중",a.part_name(r,j)+"  ·  %d kPa"%a.kpa[j],"지지 하중 %d kg    ·    바퀴 높이 %d mm"%[a.wheel_load[j],int(a.travel[j]*1000)],"점검 중")
	if is_instance_valid(trailer) and roads():
		if front(p):
			ui.card("견인","공용 트레일러","차의 뒤쪽과 고리를 나란히 맞춘 뒤 Q를 눌러요.","분리" if trailer.socket>=0 else "연결",request.bind(hook_tag()))
		ui.card("짐칸","공용 트레일러   ·   %d kg"%cargo_mass(),"짐을 실은 뒤 가까이에서 Q로 고정해요.","길 찾기",ui.route.bind(flat(trailer.position),"트레일러"))
		if near(p,Towbar.Yard,7.4):
			ui.card("견인","빈 트레일러 복귀","화물과 고리를 풀고 주위와 주차 칸을 비워요.","회수",request.bind("return/%d"%trailer.epoch))
	ui.card("공용","공용 견인장","가벼운 트레일러 한 대를 같이 써요.","길 찾기",ui.route.bind(Towbar.Yard,"견인장"))
	ui.card("연습","도하 연습장","흡기에 물이 차면 밖으로 견인한 뒤 배수해요.","길 찾기",ui.route.bind(POOL,"도하 연습장"))
	ui.card("연습","진흙 웅덩이","접지력이 필요하면 타이어와 공기압을 살펴봐요.","길 찾기",ui.route.bind(MUD,"진흙 웅덩이"))
