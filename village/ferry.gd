extends RefCounted
## The world has a static level floor under both piers. Carry the bodies in
## the same physical frame rather than teleporting either player to a lot.
## Crew, loose cases and the original vehicle keep their IDs, velocities,
## seats and hand/bed ownership. Anything tied to a shore anchor stays put.
const I = preload("res://village/islet.gd")
const G = preload("res://village/gear_target.gd")
const Art = preload("res://village/ferry_art.gd")
const SIDE := [770.,920.]
const DURATION := 18.
const BOARD := Vector2(9.94,6.77)
const RANGE := Rect2(725,-253,237,85)
const WATER := I.DECK_WATER
var view := Art.new()
var game
var dock := 0
var clock := 0.
var moving := false
var id := 0
var due := 0.
var hold := 0.
var drift := 0.
var x := 770.
var prev_x := 770.
var safe_origin := INF
var safety := 1.
var manifest := 0
var riders := 0
var called_by := -1
var was_visible := false
var handles := [0,0]

func reset(g):
	game = g
	handles.fill(0)
	id = 0
	clock = 0.
	x = SIDE[0]
	prev_x = x
	moving = false
	dock = 0
	hold = 0.
	safety = .6
	drift = 0.
	manifest = 0
	riders = 0
	called_by = -1
	view = Art.new()

func mount(s,area: Node3D):
	view.build(s,area)
	resume()

func resume():
	view.update(x,dock,time_left(),true)
	safety = .37

func time_left() -> float:
	return maxf(.001,DURATION-clock) if moving else 0.

# A stopped truck and the deck must be rendered on the same clock even if
# the regular, lossy vehicle stream stalls. Keep actual motion authoritative.
# One optional offset per player travels in the existing slow ship update.
func support(p: int) -> int:
	var u = game.current(p)
	if not u or not u.street(): return -1
	if not u.seat[p]:
		if u.hit[p]>0. or not u.motion[p].is_zero_approx(): return -1
		return 0
	var body = u.mounted_body(p)
	if body==u.truck: return 1 if absf(u.speed)<.031 else -1
	if not body or absf(body.speed)>=.031: return -1
	return 2+body.machine_id

func handle(p: int) -> int:
	if not manifest&(1<<p) or not within(lead(p)): return 0
	var k := support(p)
	if k<0: return 0
	return k*32000+12000+roundi((lead(p).x-x)*1000.)

func pack() -> Array:
	var header := [id,dock,int(moving),roundi(clock*1000.),manifest]
	if moving and manifest: header.append_array([handle(0),handle(1)])
	return header

# Use the final interpolated body pose, after the local player prediction.
# The very first frame may precede its vehicle report, so fall back to the
# timed journey. Disembarking or moving immediately releases the reference.
func render_remote():
	if not moving or not is_instance_valid(view.ship): return
	var when := centre()
	x = when
	for p: int in [1,0]:
		var word: int = handles[p]
		if not word or word/32000!=support(p): continue
		var body := lead(p)
		if absf(body.y-I.SEA)>7.: continue
		var deck := body.x-(word%32000-12000)*.001
		if absf(deck-when)>5.15: continue
		x = clampf(deck,SIDE[0],SIDE[1])
		break
	view.update(x,dock,time_left(),was_visible)

func read(a: Array):
	if a.size() not in [5,7] or a[0]<id or a[1] not in [0,1] or a[2] not in [0,1] or a[3]>18000 or a[4]>3: return
	var t: float = a[3]*.001
	var snap: bool = id!=a[0] or moving!=bool(a[2]) or dock!=a[1] or absf(t-clock)>1.115
	id = a[0]
	dock = a[1]
	moving = bool(a[2])
	manifest = a[4]
	handles = [a[5],a[6]] if a.size()==7 and moving else [0,0]
	if snap or not moving:
		clock = t
		drift = 0.
		x = centre()
		prev_x = x
	else:
		drift = t-clock
	if snap or not moving: view.update(x,dock,time_left(),true)

func centre() -> float:
	if not moving: return SIDE[dock]
	return lerpf(SIDE[dock],SIDE[1-dock],smoothstep(0.,DURATION,clock))

func q(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func within(at: Vector2,pad:=0.) -> bool:
	return absf(at.y-I.SEA)<BOARD.y+pad and absf(at.x-x)<BOARD.x+pad

func lead(p: int) -> Vector2:
	var u = game.current(p)
	if not u or not u.street(): return Vector2.INF
	var body: Node3D = u.mounted_body(p) if u.seat[p] else u.players[p]
	return q(body.position+u.street().datum)

func choice(p: int) -> String:
	if moving or hold>0.: return ""
	var at := lead(p)
	if not RANGE.has_point(at): return ""
	var u = game.current(p)
	if u.seat[p] and not u.mounted_driver(p): return ""
	if not u.seat[p] and not game.in_village(p): return ""
	if within(at,-.68):
		if not u.seat[p] and (u.street().nearest(p)>=0 or absf(at.x-x)>7.72): return ""
		return "sail"
	var next := 1-dock
	var dx: float = (at.x-I.WHARF[next])*(1. if next==1 else -1.)
	if dx>.1 and dx<(8.93 if u.seat[p] else 5.27) and absf(at.y-I.SEA)<6.97: return "call"
	return ""

func cue(p: int) -> String:
	var at := lead(p)
	if not RANGE.has_point(at): return ""
	if moving and (within(at,.2) or absf(at.y-I.SEA)<7.9 and minf(absf(at.x-I.WHARF[0]),absf(at.x-I.WHARF[1]))<8.):
		return "달조개호   ·   "+("섬으로" if dock==0 else "본섬으로")+"   %d초"%ceili(time_left())
	match choice(p):
		"call": return "좌클릭   달조개호 부르기"
		"sail": return "좌클릭   배 출발  ·  "+("달조개섬" if dock==0 else "본섬")
	return ""

func token(p: int) -> String:
	var action := choice(p)
	if action.is_empty(): return ""
	return "%s/%d"%[action,id]

func extent_at(n: Node3D,w: float,d: float) -> Vector2:
	return (q(n.basis.x).abs()*w+q(n.basis.z).abs()*d)*.5

# Return -1 if a body straddles the moving gangway and 1 if fully aboard.
func fit(at: Vector2,extent: Vector2) -> int:
	var gap := (at-Vector2(x,I.SEA)).abs()-BOARD
	if gap.x>=extent.x+.21 or gap.y>=extent.y+.31: return 0
	if gap.x+extent.x>-.22 or gap.y+extent.y>.08: return -1
	return 1

# Departure is a one-off sweep. Town trucks handed to the moving crew
# no longer belong to the street rig pool, nor do their twenty loose items.
func moving_barrier(u,origin: Vector3) -> String:
	if u.truck.visible and u.truck.collision_layer:
		var n := fit(q(u.truck.position+origin),extent_at(u.truck,2.84,5.22))
		if n<0: return "이삿짐 트럭을 경사판에서 조금 더 옮겨 주세요."
		if n>0 and absf(u.speed)>.32: return "이삿짐 트럭을 완전히 세워 주세요."
	if u.moving_job():
		for j in u.loads.size():
			if u.bay[j]!=u.FREE: continue
			var item: RigidBody3D = u.loads[j]
			var size: Vector3 = u.joinery.dimensions(j)
			if fit(q(item.position+origin),extent_at(item,size.x,size.z))<0:
				return "가구가 경사판에 걸쳐 있어요."
	elif u.job==u.Job.MOVE and not u.belted and u.sofa.visible:
		if fit(q(u.sofa.position+origin),extent_at(u.sofa,2.38,1.08))<0:
			return "소파를 경사판에서 옮겨 주세요."
	return ""

func decks() -> Array:
	var list := []
	for u in [game,game.roster.second]:
		if not u or not u.street(): continue
		list.append([u.street(),u.road_origin()])
		if u.street_plot and u.field_job() and u.site!=u.street(): list.append([u.site,u.road_origin()])
	return list

# A host renders mounted rigs one physics tick behind world simulation.
# Keep their deck, loose cargo, parked vehicles and trailers on that same
# clock. Guests already render the deck from the sampled vehicle frame.
func include_crossing(group: Array):
	if not moving or not is_instance_valid(view.ship): return
	group.append(view.ship)
	for k in 2:
		var u = game if k==0 else game.roster.second
		if not u or not u.street(): continue
		var s = u.street()
		var origin: Vector3 = s.datum
		include_freight(group,s,origin)
		if not u.street_plot: continue
		if u.field_job() and u.site!=s: include_freight(group,u.site,origin)
		for body in [u.truck,u.sofa]:
			if is_instance_valid(body) and body.visible and body not in group and within(q(body.position+origin),.36):
				group.append(body)
		if u.moving_job():
			for item in u.loads:
				if item.visible and within(q(item.position+origin),.36): group.append(item)

func include_freight(group: Array,s,origin: Vector3):
	for r in s.rigs:
		if not r.available or not r.visible or not within(q(r.position+origin),.36): continue
		if r not in group: group.append(r)
		if r.trail: group.append(r.trail)
	for j in s.goods.size():
		var item: Node3D = s.goods[j]
		if is_instance_valid(item) and item.visible and within(q(item.position+origin),.36): group.append(item)

func barrier() -> String:
	manifest = 0
	var msg := "경사판 위의 사람이나 짐을 안쪽으로 조금 더 옮겨 주세요."
	for p in 2:
		var who := lead(p)
		if game.current(p).seat[p]:
			if within(who): manifest |= 1<<p
		else:
			var n := fit(who,Vector2.ONE*.34)
			if n<0: return msg
			if n>0: manifest |= 1<<p
	for u in [game,game.roster.second]:
		if u and u.street_plot and u.street():
			var warning := moving_barrier(u,u.road_origin())
			if warning: return warning
	for entry in decks():
		var s = entry[0]
		var origin: Vector3 = entry[1]
		for r in s.rigs:
			if not r.available or not r.visible or not r.collision_layer: continue
			var at := q(r.position+origin)
			var n := fit(at,extent_at(r,r.spec[0],r.spec[1]))
			if n<0: return msg
			if r.trail and n!=fit(q(r.trail.position+origin),extent_at(r.trail,2.61,3.99)): return "트레일러까지 경사판 안에 넣어 주세요."
			if not n: continue
			if absf(r.speed)>.32 or r.operating or r.dynamics.mode==r.dynamics.FLIGHT:
				return "정차하고 작업 장치를 접은 뒤 다시 눌러 주세요."
			if r.dynamics.tow_id>=0:
				var bad: bool = r.dynamics.tow_id>=s.rigs.size()
				if bad or not within(q(s.rigs[r.dynamics.tow_id].position+origin)): return "견인 중인 차도 함께 싣거나 줄을 풀어 주세요."
		for j in s.goods.size():
			if s.state[j] not in [s.LOOSE,s.RACK,s.HOOK,s.CARGO]: continue
			var body: RigidBody3D = s.goods[j]
			if fit(q(body.position+origin),extent_at(body,s.dims[j].x,s.dims[j].z))<0: return msg
	for j in game.life.rigging.joints:
		var onboard := false
		var ashore := false
		for i in [j[2],j[3],j[5]]:
			var obj = G.target(game,j[1],i)
			if not is_instance_valid(obj): continue
			if i<G.STAND and within(q(game.street().scenery.to_local(obj.global_position))): onboard = true
			else: ashore = true
		if onboard and ashore: return "육지 쪽에 연결된 줄을 먼저 풀어 주세요."
	return ""

func request(p: int,a: PackedStringArray) -> bool:
	if a.size()!=2 or not a[1].is_valid_int() or int(a[1])!=id or moving or hold>0.: return false
	if a[0] not in ["call","sail"] or choice(p)!=a[0]: return false
	var problem := barrier()
	if a[0]=="call" and manifest: problem = "동료가 배에 있어요. 배에서 출발해 주세요."
	if not problem.is_empty():
		game.life.notice(p,problem)
		manifest = 0
		return false
	called_by = p
	riders = manifest
	id += 1
	clock = 0.
	due = .67
	moving = true
	view.update(x,dock,time_left(),true)
	return true

func deck_delta(at: Vector2,move_by: float,rescue: bool) -> float:
	if not WATER.has_point(at): return 0.
	if absf(at.x-prev_x)<10.12: return move_by
	if not rescue: return 0.
	# A stopped host may reload a job saved mid-crossing. No ferry pose is
	# written over a work save. Return the entire group to a landing with a
	# common offset; coupled vehicles and any loose loads stay together.
	if absf(at.x-safe_origin)>21.: safe_origin = at.x
	return (739. if safe_origin<845. else 952.)-safe_origin

func translate_rigid(b: RigidBody3D,d: float):
	if d==0.: return
	# Do not detach the hand, re-pin, change the material or discard spin.
	var pose := b.transform.translated(Vector3.RIGHT*d)
	b.transform = pose
	b.force_update_transform()
	if not b.freeze:
		PhysicsServer3D.body_set_state(b.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,b.global_transform)
		b.sleeping = false
	if absf(d)>1.: b.reset_physics_interpolation()

func translate_cars(s,origin: Vector3,move_by: float,rescue: bool):
	for r in s.rigs:
		if not r.available or not r.visible: continue
		var dx := deck_delta(q(r.position+origin),move_by,rescue)
		if not dx: continue
		var delta := Vector3.RIGHT*dx
		r.position += delta
		r.target_pose.origin += delta
		r.tow_pos += delta
		if r.trail:
			r.trail.position += delta
			r.trail.force_update_transform()
		r.force_update_transform()
		if absf(dx)>1.: r.reset_physics_interpolation()
	for j in s.goods.size():
		if s.state[j] not in [s.LOOSE,s.RACK]: continue
		var b: RigidBody3D = s.goods[j]
		translate_rigid(b,deck_delta(q(b.position+origin),move_by,rescue))

func translate_world(move_by: float,rescue:=false):
	# Read each plot's origin once. Either partner may transfer a rig
	# into a second site during a crossing. Never cache nodes across ticks.
	for k in 2:
		var u = game if k==0 else game.roster.second
		if not u: continue
		var street = u.street()
		if not street: continue
		var origin: Vector3 = street.datum
		translate_cars(street,origin,move_by,rescue)
		if not u.street_plot: continue
		if u.field_job() and u.site!=street: translate_cars(u.site,origin,move_by,rescue)
		if u.truck.visible and u.truck.collision_layer:
			var dx := deck_delta(q(u.truck.position+origin),move_by,rescue)
			if dx:
				u.truck.position.x += dx
				u.truck.force_update_transform()
				if absf(dx)>1.: u.truck.reset_physics_interpolation()
		if u.moving_job():
			for j in u.loads.size():
				if u.bay[j]!=u.FREE: continue
				var v: RigidBody3D = u.loads[j]
				translate_rigid(v,deck_delta(q(v.position+origin),move_by,rescue))
		elif u.job==u.Job.MOVE and not u.belted and u.sofa.visible:
			translate_rigid(u.sofa,deck_delta(q(u.sofa.position+origin),move_by,rescue))
	for p in 2:
		var u = game.current(p)
		if not u.street(): continue
		var actor: CharacterBody3D = u.players[p]
		var dx := deck_delta(q(actor.position+u.road_origin()),move_by,rescue)
		if dx:
			actor.position.x += dx
			actor.force_update_transform()
			if absf(dx)>1.: actor.reset_physics_interpolation()
		if moving and not rescue and not within(lead(p),.34): riders &= ~(1<<p)

func travelling(p: int) -> bool:
	return moving and within(lead(p),.41)

# During a trip send small time anchors only. Ordinary movement F/B carries
# the actual actors, rigs and loads, even during an unrelated plot rebase.
func tick(dt: float,authority: bool) -> int:
	if not game.street() or not is_instance_valid(view.ship): return 0
	var seen := RANGE.has_point(lead(game.my))
	var events := 0
	hold = maxf(0.,hold-dt)
	prev_x = x
	if not moving:
		safety -= dt
		if safety<=0. and authority:
			safety = 1.31
			safe_origin = INF
			translate_world(0.,true)
		if seen and not was_visible: view.update(x,dock,0.,seen)
		was_visible = seen
		return 0
	clock += dt
	if not authority:
		var drift_step := clampf(drift,-dt*.14,dt*.14)
		clock += drift_step
		drift -= drift_step
	clock = clampf(clock,0.,DURATION)
	if authority:
		x = centre()
		translate_world(x-prev_x)
		due -= dt
		if clock>=DURATION:
			moving = false
			dock = 1-dock
			clock = 0.
			hold = 1.25
			id += 1
			manifest = 0
			events = 2
		elif due<=0.:
			due = .67
			events = 1
	if authority: view.update(x,dock,time_left(),seen)
	was_visible = seen
	return events
