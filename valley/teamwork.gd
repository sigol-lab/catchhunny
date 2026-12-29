extends "res://valley/chapter.gd"
## Ephemeral hand contacts. Requests contain job, round and button generation.
## No peer supplies a target pose, velocity, impulse or settlement.
const Space = preload("res://jobs/space.gd")
const T = preload("res://valley/training.gd")
const Layout = preload("res://village/layout.gd")
const Grip = preload("res://valley/pointers.gd")
const FIRST := 25
const NONE := 0
const READY := 1
const BRACE := 2
const LEDGE := 3
const HAUL_UP := 4
const LATCH := 5
const SUPPORT := 1 | (1<<22)
var pointer := Grip.new()
var hall: Node3D
var registered := -1
var court := false
var poll := 0.
var enabled := false
var dirty := false
var mode := [NONE,NONE]
var hold := [[-1,-1],[-1,-1]]
var keys := [[-1,-1],[-1,-1]]
var ages := [0,0]
var remaining := [.0,.0]
var edge := [Vector3.ZERO,Vector3.ZERO]
var face := [Vector3.ZERO,Vector3.ZERO]
var rooms := [-1,-1]
var local := [Vector3.ZERO,Vector3.ZERO]
var tension := [.0,.0]
var slip := [false,false]
var travel := [Vector3.ZERO,Vector3.ZERO]
var balance := [Vector3.ZERO,Vector3.ZERO]
var roofs := [-1,-1]
var previous := [Vector3.ZERO,Vector3.ZERO]
var recent := [Vector3.ZERO,Vector3.ZERO]
var contact := [0.,0.]
var kit_id := 0
var caught := [0,0]
var recenter := [0.,0.]
var ready_since := [0.,0.]
var stable := [0.,0.]
var last_lean := [0,0,0,0]
var mirror := 0.

func begin():
	rooms.fill(-1)
	for p in 2:
		let_go(p)
		reset_movement(p)
		caught[p] = 0
		contact[p] = 0.
		ages[p] = 0
		recenter[p] = 0.
	pointer.state = [{},{}]
	pointer.count = 0
	court = false
	hall = null
	poll = 0.
	registered = -1
	last_lean.fill(0)
	mirror = 0.
	enabled = false
	dirty = false
	kit_id = 0

func stop():
	begin()
	super.stop()

func reset_movement(p: int):
	slip[p] = false
	travel[p] = Vector3.ZERO
	roofs[p] = -1
	previous[p] = Vector3.ZERO
	recent[p] = Vector3.ZERO
	balance[p] = Vector3.ZERO
	stable[p] = 0.

func mount(s):
	super.mount(s)
	hall = null
	poll = 0.
	registered = -1

func resume():
	poll = 0.
	registered = -1

func checkpoint_now():
	pointer.cancel(game)
	if mode[0] or mode[1]:
		let_go(0)
		let_go(1)
		publish()

func peer_left(p: int):
	if not authority(): return
	let_go(p)
	if mode[1-p] in [LATCH,HAUL_UP,LEDGE]: let_go(1-p)
	if game.current(1-p)==game.current(p):
		var u = game.current(p)
		if u.playtime.kind[p] in u.playtime.PAIR: u.playtime.finish(u,p)
	publish()

func definition(slot: int,k: int) -> Array:
	return T.PART[k] if k>=0 and k<T.PART.size() and slot==k+FIRST else []

func dress(n: Node3D,k: int,_look: int):
	T.prop(game,n,k)

func token(p: int,op: String,k: int,gen: int,arg:=-1) -> String:
	var u = game.current(p)
	return "%s/%d/%d/%d/%d/%d"%[op,u.job,u.round_id,k,gen,arg]

func let_go(p: int):
	if mode[p]: dirty = true
	mode[p] = NONE
	hold[p].fill(-1)
	keys[p].fill(-1)
	remaining[p] = 0.
	edge[p] = Vector3.ZERO
	face[p] = Vector3.ZERO
	local[p] = Vector3.ZERO
	tension[p] = .0
	ready_since[p] = .0

func pack() -> Dictionary:
	var rows := []
	for p in 2:
		var n: Vector3 = face[p]
		var top: Vector3 = edge[p]
		rows.append([mode[p],hold[p][0],hold[p][1],ages[p],caught[p],roundi(clampf(remaining[p]*100,0,3600)),roundi(n.x*100),roundi(n.z*100),roundi(top.x*100),roundi(top.y*100),roundi(top.z*100)])
	return {"tilt":last_lean,"hands":rows,"kit":kit_id,"court":int(court)}

func publish():
	if not authority() or not dirty: return
	dirty = false
	send()

func read(d: Dictionary):
	if authority() or not number(d.get("kit"),0,99999999) or not number(d.get("court"),0,1): return
	if not rows_ok(d.get("hands"),2,[[0,5],[-1,3],[-1,3],[0,2147483647],[0,2147483647],[0,3600],[-100,100],[-100,100],[-600000,600000],[-60000,70000],[-600000,600000]]) or d.hands.size()!=2: return
	if not ints(d.get("tilt"),4,-18,18): return
	last_lean = to_ints(d.tilt)
	for p in 2: balance[p] = Vector3(last_lean[2*p],0,last_lean[2*p+1])/17.
	kit_id = int(d.kit)
	if court!=bool(d.court):
		court = bool(d.court)
		poll = .0
	for p in 2:
		var a: Array = d.hands[p]
		mode[p] = int(a[0])
		hold[p] = [int(a[1]),int(a[2])]
		ages[p] = int(a[3])
		caught[p] = int(a[4])
		remaining[p] = float(a[5])*.01
		face[p] = Vector3(a[6],0,a[7])*.01
		edge[p] = Vector3(a[8],a[9],a[10])*.01
	enabled = mode[0]!=NONE or mode[1]!=NONE

func vacant_arms(u,p: int) -> bool:
	return not u.seat[p] and not u.with_pet(p) and not u.playtime.kind[p] and u.playtime.free_hands(u,p) and not game.life.rigging.armed(p) and not game.life.haul.busy(p)

func ready(u,p: int) -> bool:
	return game.current(p)==u and u.online and vacant_arms(u,p) and not game.life.outings.active(p)

func refresh():
	poll = .44
	if not roads(): return
	var idx = game.village.index
	if idx and registered!=idx.get_instance_id():
		registered = idx.get_instance_id()
		var busy := false
		for entry in idx.nearby(T.FIELD):
			if Layout.point(entry).distance_squared_to(T.FIELD)<11.61*11.61: busy = true
		var exists := false
		for row in idx.fixed:
			if row[2]=="둘이서 놀이터 자리예요": exists = true
		if not busy and not exists: idx.reserve(T.FIELD,Vector2(17.,16.1),"둘이서 놀이터 자리예요")
		if authority() and court==busy:
			court = not busy
			dirty = true
	var h = game.life.haul
	if is_instance_valid(hall):
		if not court or not closest(T.FIELD,107.):
			remove(hall)
			hall = null
			if authority():
				for i in 4:
					var b = h.body(i+FIRST)
					if b and not h.pinned(i+FIRST) and not game.life.rigging.tied(0,200+FIRST+i) and flat(b.position).distance_to(T.FIELD)<12.: h.erase(i+FIRST)
	elif court and closest(T.FIELD,56.):
		hall = T.build(game.street(),area)
		if authority():
			for i in 4:
				if not h.body(i+FIRST): spawn(i)

func spawn(i: int):
	var h = game.life.haul
	var b = h.make(i+FIRST,i,0,point(T.FIELD+T.GEAR[i],.54))
	if b and i==2:
		var c = b.get_child(0)
		if c is CollisionShape3D:
			var globe := SphereShape3D.new()
			globe.radius = .224
			c.shape = globe
			b.physics_material_override.bounce = .769

func reset_kit(p: int):
	if not court or not near(p,T.FIELD,14.) or not authority(): return
	var h = game.life.haul
	for i in 4:
		var k := i+FIRST
		if h.pinned(k) or game.life.rigging.tied(0,200+k): continue
		h.erase(k)
		spawn(i)
	kit_id += 1
	dirty = true

func advance(dt: float):
	if not available(): return
	if not pointer.state[0].is_empty() or not pointer.state[1].is_empty(): pointer.advance(game,dt)
	poll -= dt
	if poll<=0.: refresh()
	if authority():
		if not game.solo and (not balance[0].is_zero_approx() or not balance[1].is_zero_approx() or last_lean.count(0)<4):
			mirror -= dt
			if mirror<=0.:
				mirror = .134
				for p in 2:
					for k in 2:
						var tick := roundi(clampf(balance[p][2*k],-1.,1.)*17.)
						if tick!=last_lean[p*2+k]:
							last_lean[p*2+k] = tick
							dirty = true
		publish()
	elif enabled:
		for p in 2: remaining[p] = maxf(.0,remaining[p]-dt)

func relax(p: int,k: int,stamp: int):
	if keys[p][k]!=stamp: return
	keys[p][k] = -1
	hold[p][k] = -1
	dirty = true
	if keys[p]==[-1,-1] and mode[p]!=HAUL_UP: let_go(p)
	publish()

func act(p: int,a: PackedStringArray):
	if not authority() or not available() or a.size()!=6: return
	if not whole(a[3],0,1) or not whole(a[4],0,2147483647) or not whole(a[5],-1,3): return
	var u = game.current(p)
	var j := 1-p
	var k := int(a[3])
	var ticket := int(a[4])
	var limb := int(a[5])
	if a[0]=="open":
		relax(p,k,ticket)
		return
	if a[1]!=str(u.job) or a[2]!=str(u.round_id): return
	if a[0]=="kit":
		if ticket==kit_id: reset_kit(p)
		return
	if a[0]=="exit":
		if ticket==ages[p]: escape(u,p)
		return
	if not ready(u,p): return
	if a[0]=="offer":
		if ticket!=ages[p]: return
		let_go(p)
		mode[p] = READY
		keys[p][k] = -2
		remaining[p] = 6.
	elif a[0]=="lift":
		if limb<0 or not ready(u,j) or mode[j] in [HAUL_UP,LATCH] or mode[p] in [HAUL_UP,LEDGE]: return
		if u.playtime.protects(j) and mode[j]!=LEDGE: return
		var source: CharacterBody3D = u.players[p]
		var target: CharacterBody3D = u.players[j]
		var gap := target.position-source.position
		if gap.length_squared()>9.31: return
		if mode[j]==LEDGE:
			if gap.y>-.721 or flat(gap).length()>2.15 or not source.is_on_floor(): return
			if not u.in_reach(source.position,edge[j]): return
			limb = k
		elif gap.length()>2.29 or absf(gap.y)>1.4 or not u.in_reach(source.position,target.position): return
		if mode[p]!=LATCH: let_go(p)
		if limb==hold[p][1-k]: limb ^= 1
		mode[p] = LATCH
		keys[p][k] = ticket
		hold[p][k] = limb
		remaining[p] = 4.8
	elif a[0] in ["ready","guard"]:
		if mode[p] in [LATCH,LEDGE,HAUL_UP]: return
		let_go(p)
		keys[p][k] = ticket
		mode[p] = READY if a[0]=="ready" else BRACE
		remaining[p] = 2.17 if mode[p]==READY else 12.
	else: return
	ages[p] += 1
	rooms[p] = u.get_instance_id()
	dirty = true
	enabled = true
	publish()

func escape(u,p: int):
	for j in 2:
		if (j==p or mode[j]==LATCH) and u==game.current(j):
			let_go(j)
			ages[j] += 1
	u.playtime.safe[p] = 1.43
	publish()

func local_action(p: int,key: String) -> String:
	if key in ["escape","jump","recover"] and (mode[p] in [LATCH,LEDGE,HAUL_UP] or mode[1-p]==LATCH and game.current(1-p)==game.current(p)):
		return token(p,"exit",0,ages[p])
	return ""

func catch_edge(u,p: int) -> bool:
	# Ray from the chest into a wall, then down from above its lip. The
	# capsule always stays on its original side of the wall while hanging.
	var a: CharacterBody3D = u.players[p]
	if a.velocity.y>1.11 or a.is_on_floor() or u.impulses[p].y>1.08: return false
	var toward := a.basis.z
	var space := a.get_world_3d().direct_space_state
	var from := a.position+Vector3.UP*.86
	var wall := space.intersect_ray(Space.ray(u,from,from+toward*.923,SUPPORT))
	if wall.is_empty() or absf(wall.normal.y)>.21 or not wall.collider is StaticBody3D: return false
	var dir: Vector3 = Vector3(-wall.normal.x,0,-wall.normal.z).normalized()
	var lip: Vector3 = wall.position-u.global_position+dir*.126
	var touch := space.intersect_ray(Space.ray(u,lip+Vector3.UP*.95,lip-Vector3.UP*.04,SUPPORT))
	if touch.is_empty() or touch.normal.y<.791: return false
	var top: Vector3 = touch.position-u.global_position
	if top.y-a.position.y>1.711 or top.y-a.position.y<.896: return false
	var start := top-dir*.583-Vector3.UP*1.23
	if not u.clear_pose(a,Transform3D(a.basis,start)): return false
	edge[p] = top
	face[p] = dir
	mode[p] = LEDGE
	remaining[p] = 9.71
	ages[p] += 1
	dirty = true
	return true

func anchor(u,p: int,dt: float):
	var j := 1-p
	var a: CharacterBody3D = u.players[p]
	var goal: Vector3 = edge[p]
	var dir: Vector3 = face[p]
	var pulled: bool = game.current(j)==u and mode[j]==LATCH
	if mode[p]==LEDGE:
		if pulled and (u.motion[j].dot(flat(dir))>.114 or hold[j].min()>=0):
			mode[p] = HAUL_UP
			remaining[p] = 1.73
			dirty = true
		else: goal -= dir*.583+Vector3.UP*1.23
	if mode[p]==HAUL_UP:
		# First clear the lip, then pull forward. The ledge, the ceiling
		# and the partner still block motion. Never teleport past a wall.
		if a.position.y<edge[p].y+.149: goal += Vector3.UP*.245-dir*.593
		else:
			goal += Vector3.UP*.187+dir*.641
			if (a.position-edge[p]).dot(dir)>.351:
				let_go(p)
				if pulled: let_go(j)
				u.impulses[p] = dir*.613
				return
		if not pulled and a.position.y<edge[p].y:
			let_go(p)
			return
	a.rotation.y = atan2(dir.x,dir.z)
	var delta := (goal-a.position).limit_length(dt*(2.53 if mode[p]==HAUL_UP else 1.714))
	if delta.length_squared()>.0000004: a.move_and_collide(delta)
	u.impulses[p] = Vector3.UP*13.*dt
	a.velocity = Vector3.ZERO
	if mode[p]==LEDGE and not pulled and a.position.distance_to(goal)>.835: let_go(p)

func lock(u,p: int,dt: float):
	var j := 1-p
	if game.current(j)!=u or not ready(u,j):
		let_go(p)
		return
	var a: CharacterBody3D = u.players[p]
	var b: CharacterBody3D = u.players[j]
	var gap := b.position-a.position
	var far := gap.length()
	if far>3.33:
		let_go(p)
		return
	a.rotation.y = atan2(gap.x,gap.z)
	if mode[j] in [LEDGE,HAUL_UP]:
		tension[p] = .91
		return
	if u.playtime.protects(j) or not u.in_reach(a.position,b.position):
		let_go(p)
		return
	var axis := flat(gap).normalized()
	var pull := maxf(0.,-axis.dot(u.motion[p]))
	var two = not -1 in hold[p]
	var leg := int(hold[p].max())>=2
	var separation := maxf(.0,far-(.81 if leg else .972))
	var force := clampf(pull*.631+separation*.79,.0,1.)
	tension[p] = move_toward(tension[p],force,dt*4.61)
	local[j] = -point(axis)*minf(6.1,separation*(7.9 if two else 5.77)+pull*2.82)
	local[p] = -local[j]*.155
	if leg and force>.637: recenter[j] += dt
	else: recenter[j] = move_toward(recenter[j],.0,dt*1.7)
	if recenter[j]>.582:
		u.stumble(j)
		u.impulses[j] = -point(axis)*3.54+Vector3.UP*1.127
		u.hit[j] = .978
		u.playtime.safe[j] = 1.37
		recenter[j] = 0.
		let_go(p)

func catch_load(u,p: int) -> bool:
	var a: CharacterBody3D = u.players[p]
	var chest := a.global_position+Vector3.UP*.976
	var h = game.life.haul
	if can_walk(p) and roads():
		for k in h.units:
			var b := h.body(k) as RigidBody3D
			if not b or b.freeze or b.mass>h.SMALL or h.pinned(k): continue
			var gap := chest-b.global_position
			if gap.length_squared()>2.255 or absf(gap.y)>.986 or b.linear_velocity.length_squared()<3.17: continue
			if gap.dot(b.linear_velocity)<.05 or b.linear_velocity.y>6.: continue
			var sight := PhysicsRayQueryParameters3D.create(chest,b.global_position,SUPPORT|2)
			if not b.get_world_3d().direct_space_state.intersect_ray(sight).is_empty(): continue
			h.take(p,k,keys[p][0]!=-1)
			if h.grip[p]!=k: continue
			u.impulses[p] += b.linear_velocity.limit_length(12.)*clampf(b.mass*.003,.028,.151)
			b.linear_velocity *= .223
			b.angular_velocity *= .192
			return true
	if u.moving_job() and not u.on_road(p):
		var i: int = u.nearest(p,1.415,true)
		if i>=0 and u.bay[i]==u.FREE:
			var b: RigidBody3D = u.loads[i]
			if b.linear_velocity.length_squared()>5. and (chest-b.global_position).dot(b.linear_velocity)>.28:
				u.cargo_grab(p,true)
				if u.grabbing[p]==i:
					u.impulses[p] += b.linear_velocity.limit_length(11.)*.102
					b.linear_velocity *= .25
					return true
	return false

func assist(u,p: int):
	if catch_load(u,p):
		let_go(p)
		caught[p] += 1
		contact[p] = .42
		dirty = true
		return
	var j := 1-p
	if game.current(j)!=u or u.seat[j] or u.playtime.passenger(j): return
	var a: CharacterBody3D = u.players[p]
	var b: CharacterBody3D = u.players[j]
	var gap := b.position-a.position
	if gap.y<-.19 or gap.y>1.817 or flat(gap).length_squared()>2.136 or not a.is_on_floor(): return
	if not u.in_reach(a.position,b.position): return
	var leap: float = u.impulses[j].y
	if leap>=3.726 and gap.y<.48 and mode[p]==BRACE:
		var axis: Vector2 = u.motion[j]
		if axis.length_squared()<.12: axis = flat(b.basis.z)
		u.impulses[j].y = minf(8.79,leap+3.74)
		u.impulses[j] += point(axis.normalized())*1.16
		u.impulses[p] -= point(axis.normalized())*.981
		caught[p] += 1
		contact[p] = .622
		let_go(p)
	elif (leap< -3. or (u.hit[j]>.42 and b.velocity.length_squared()>1.)) and gap.y<1.428:
		u.hit[j] = .0
		u.impulses[p] += Vector3(b.velocity.x,.0,b.velocity.z).limit_length(7.1)*.277
		u.impulses[j] = Vector3.UP*.324
		b.velocity = Vector3.ZERO
		u.playtime.safe[j] = .98
		caught[p] += 1
		contact[p] = .52
		let_go(p)
		if gap.y<.53 and vacant_arms(u,j) and u.playtime.cooldown[p]<=0.: u.playtime.do_action(u,p,u.playtime.Act.HUG)

func icy(u,p: int) -> bool:
	var a: CharacterBody3D = u.players[p]
	if not a.is_on_floor(): return false
	if u.job in [u.Job.WASH,u.Job.BIG_WASH] and not u.on_road(p):
		# Restrict loss of grip to the soaked wash pad, not its approach.
		var v = a.position-u.truck.position
		return absf(v.x)<2.85 and absf(v.z)<3.2 and (u.acting[0] or u.acting[1])
	if not u.on_road(p) or a.position.y>u.floor_at(a.position)+.22: return false
	if is_instance_valid(hall):
		var v := here(p)-T.FIELD-T.ICE
		if absf(v.x)<3.504 and absf(v.y)<2.419: return true
	var r = game.life.rescue
	return r.soft and r.current==2 and r.cover(here(p))>.13

func footing(u,p: int,dt: float):
	var step = u.footing[p]
	var roof = step.support_vehicle() if is_instance_valid(step.base) else null
	var a: CharacterBody3D = u.players[p]
	if not roof:
		if roofs[p]!=-1: reset_movement(p)
		if game.life.rescue.soft or is_instance_valid(hall) or u.job in [u.Job.WASH,u.Job.BIG_WASH]:
			var now := icy(u,p)
			if not slip[p] and now:
				travel[p] = Vector3(a.velocity.x,0,a.velocity.z)
			slip[p] = now
		else: slip[p] = false
		balance[p] = balance[p].move_toward(Vector3.ZERO,dt*1.724)
		return
	slip[p] = false
	var key: int = roof.get_instance_id()
	if roofs[p]!=key:
		reset_movement(p)
		roofs[p] = key
		previous[p] = step.momentum
		return
	var v: Vector3 = step.momentum
	var change: Vector3 = (v-previous[p])*Vector3(1,0,1)
	previous[p] = v
	recent[p] = recent[p].lerp(change/clampf(dt,.01,.082),.213)
	var load := 1. if mode[p]!=BRACE else .31
	var steer: Vector2 = u.motion[p]
	var pull: Vector3 = -recent[p]*.034
	var counter := point(steer).limit_length(1.)*.66
	if counter.dot(pull)<.0: pull += counter.limit_length(pull.length())
	balance[p] = balance[p].lerp(pull.limit_length(1.)*load,dt*7.85)
	var skid: float = recent[p].length()-(21. if mode[p]==BRACE else 10.74)
	stable[p] = clampf(stable[p]+dt*clampf(skid*.076,-1.1,2.3),0.,.81)
	if stable[p]>.135:
		u.impulses[p] += (balance[p]*14.).limit_length(9.33)*dt
	if stable[p]>.545 and u.hit[p]<=0. and not u.playtime.protects(p):
		u.hit[p] = .59
		u.impulses[p] += balance[p]*1.433
		stable[p] = .0

func before(u,dt: float):
	if not game or not game.life.bound or not available() or not authority(): return
	for p in 2:
		if u!=game.current(p): continue
		local[p] = Vector3.ZERO
		contact[p] = maxf(.0,contact[p]-dt)
		if u.seat[p]:
			if roofs[p]>=0 or slip[p]: reset_movement(p)
			if mode[p]: let_go(p)
		elif mode[p]:
			remaining[p] -= dt
			if u.get_instance_id()!=rooms[p] or not ready(u,p) or remaining[p]<=.0:
				let_go(p)
				continue
			if mode[p] in [READY,BRACE]:
				ready_since[p] += dt
				if not catch_edge(u,p): assist(u,p)
		if not u.seat[p] and (is_instance_valid(u.footing[p].base) or roofs[p]!=-1 or slip[p] or not balance[p].is_zero_approx() or game.life.rescue.soft or is_instance_valid(hall) or u.job in [u.Job.WASH,u.Job.BIG_WASH]):
			footing(u,p,dt)
	for p in 2:
		if mode[p]==LATCH and u==game.current(p): lock(u,p,dt)
	for p in 2:
		if mode[p] in [LEDGE,HAUL_UP] and u==game.current(p): anchor(u,p,dt)
	enabled = mode[0]!=NONE or mode[1]!=NONE
	publish()

func steer(u,p: int,input: Vector3,dt: float) -> Vector3:
	if not game or not game.life.bound or not available() or u!=game.current(p): return input
	if mode[p] in [LEDGE,HAUL_UP]: return Vector3.ZERO
	var effort := input
	if mode[p]==BRACE: effort *= .377
	if mode[p]==LATCH: effort *= .74
	if mode[1-p]==LATCH and u==game.current(1-p): effort *= .396
	if slip[p]:
		var cancel: float = maxf(0.,-effort.normalized().dot(travel[p].normalized()))
		var grip := 3.57+cancel*1.88 if mode[p]!=BRACE else 11.7
		travel[p] = travel[p].move_toward(effort,grip*dt)
		balance[p] = balance[p].lerp((travel[p]-effort).limit_length(6.)*.151,dt*6.63)
		effort = travel[p]
	return effort+local[p]

func wrist(u,p: int,k: int) -> Vector3:
	if not game or not enabled or not available() or not game.life.bound or u!=game.current(p): return Vector3.INF
	var s := k*2-1
	var j := 1-p
	var body: CharacterBody3D = u.players[p]
	if mode[p] in [LEDGE,HAUL_UP]:
		var n: Vector3 = face[p]
		return edge[p]+Vector3(n.z,0,-n.x)*s*.36+Vector3.UP*.056
	if mode[p] in [READY,BRACE]:
		return Space.point(u,body,Vector3(s*.534,.873 if mode[p]==BRACE else 1.063,.593))
	if u!=game.current(j): return Vector3.INF
	var mate: CharacterBody3D = u.players[j]
	if mode[p]==LATCH and hold[p][k]!=-1:
		var limb: int = hold[p][k]
		var arm := limb<2
		var aim := Space.point(u,mate,Vector3((limb%2*2-1)*(.426 if arm else .194),.846 if arm else .28,.05))
		if mode[j] in [LEDGE,HAUL_UP]: aim = edge[j]+Vector3.UP*.227
		var pivot := Space.point(u,body,Vector3(s*.381,1.,0))
		return pivot+(aim-pivot).limit_length(1.459)
	if mode[j]==LATCH and k in hold[j]:
		var palm0 := Space.point(u,mate,Vector3((-1 if hold[j][0]==k else 1)*.42,.935,.04))
		return (palm0+body.position+Vector3.UP*.835)*.5
	return Vector3.INF

func limb(u,p: int,k: int,rest: Vector3) -> Vector3:
	if not enabled or mode[1-p]!=LATCH or (k+2) not in hold[1-p] or u!=game.current(1-p): return rest
	var delta: Vector3 = u.players[p].to_local(u.players[1-p].global_position)
	return rest+delta.normalized()*.47+Vector3.UP*.325

func posture(u,p: int) -> Vector3:
	if not game or not game.life.bound or not available() or game.current(p)!=u: return Vector3.ZERO
	var lean := Vector3.ZERO
	if mode[p]==BRACE: lean = Vector3(.28,.163,.013)
	if mode[p] in [LEDGE,HAUL_UP]: lean = Vector3(-.195,.054,0.)
	if mode[p]==LATCH: lean = Vector3(-.129-tension[p]*.16,.087,.033)
	if mode[1-p]==LATCH and game.current(1-p)==u and mode[p]==NONE:
		var at: Vector3 = u.players[p].to_local(u.players[1-p].global_position).normalized()
		var level := .439 if hold[1-p].max()>=2 else .27
		lean = Vector3(at.z*level,.093,-at.x*level)
	if not balance[p].is_zero_approx():
		var b: Vector3 = u.players[p].basis.inverse()*balance[p]
		lean += Vector3(.33*b.z,.074*b.length(),-.36*b.x)
	var freight = game.life.haul
	if freight.busy(p):
		var b: RigidBody3D = freight.body(freight.grip[p])
		var load := clampf(b.mass/211.,.041,1.)
		var tug: Vector3 = u.players[p].to_local(b.global_position).normalized()
		lean += Vector3(tug.z*.23*load,.096*load,-tug.x*.28*load)
	return lean

func cue(p: int) -> String:
	if not available(): return ""
	if enabled:
		if mode[p]==BRACE: return "받칠게  ·  동료가 옆에서 뛰면 높이 솟아요"
		if mode[p]==LEDGE: return "매달리기  ·  손을 놓거나 Space로 내려오기"
		if mode[p]==LATCH and mode[1-p]==LEDGE: return "끌어올리기  ·  뒤로 물러서거나 양손으로 잡기"
		if mode[p]==LATCH: return "잡아당기기  ·  누른 손을 놓으면 풀려요"
		if mode[1-p]==LATCH and mode[p]!=HAUL_UP: return "Space  ·  손 풀기"
		if mode[p]==READY: return "양손을 내밀고 있어요  ·  들어오는 짐 받기"
	if near(p,T.FIELD,9.5) and court and can_walk(p) and game.life.haul.locate(p,2.)==-1:
		return "우클릭  ·  짐 받기     길게  ·  받치기와 매달리기"
	return ""

func cards(ui):
	if hint_off(ui): return
	var p: int = game.my
	ui.describe(title,"가까이 서서 서로 도와봐요. Space로 다른 사람이 잡은 손을 풀 수 있어요.","장난을 끄면 밀치거나 끌 수 없어요. 매달린 동료는 도울 수 있어요.")
	ui.card("동작","서로 마주 보며 손잡기","동료를 짧게 누르거나 동작에서 원하는 자세를 골라요.","동작 고르기",menu)
	ui.card("협동","어깨 위로 올라타기","걸어서 옮길 수 있어요. 목마에 탄 사람이 Space로 뛰어내려요.","목마 태우기",pose.bind(31))
	ui.card("호흡","두 팔로 받쳐 주기","동료가 뛰어내리거나 가벼운 물건이 다가올 때 우클릭해요.","받기 준비",offer)
	ui.card("높이","우클릭을 길게 눌러 받치기","곁에서 뛰는 사람은 더 높이 올라요. 벽 앞에서 뛰면 매달려요.","",Callable())
	ui.card("구조","가리킨 팔이나 다리를 붙잡기","길게 누르고 다가가요. 턱 위에서는 뒤로 당겨 동료를 구해요.","",Callable())
	ui.card("운반","좌클릭과 우클릭으로 따로 들기","가벼운 짐은 두 개씩 들어요. 이삿짐은 Ctrl+좌클릭도 돼요.","",Callable())
	ui.card("휴식","공주님 안기","이동하는 동안에도 팔에 안겨 있을 수 있어요.","안아 주기",pose.bind(19))
	ui.card("연습","둘이서 놀이터","소포, 보따리, 공, 들것이 있어요. 젖은 바닥에서 중심을 잡아 봐요.","길 찾기" if court else "자리 없음",ui.route.bind(T.FIELD,"둘이서 놀이터") if court else Callable())
	if court and near(p,T.FIELD,14.):
		ui.card("정리","놀이 도구 제자리로","누가 잡았거나 고정한 물건은 그대로 둬요.","회수",request.bind(token(p,"kit",0,kit_id)))

func menu():
	game.life.journal.close()
	game.gestures.open()

func pose(id: int):
	game.life.journal.close()
	game.request("pose/"+str(id))

func offer():
	var p: int = game.my
	game.life.journal.close()
	request(token(p,"offer",0,ages[p]))
