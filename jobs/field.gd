extends "res://jobs/cargo.gd"
## Public interface shared with dispatch.gd. A compact, numerical snapshot
## holds one complete visit including any equipment and hand grips.
const Atlas = preload("res://jobs/manifest.gd")
const WIRE_SIZE := 213
const HEADER := 11
const FIRST := 55
var stage := 0
var tool := [0,0]
var spray := [-1,-1]
var machine := 0
var flags := [Vector3.INF,Vector3.INF]
var poles := []
var pilot_id := [-1,-1]
var pushing := [-1,-1]
var main_title := ""
var order_id := -1
var controls := "F 물건    Q 도구·회전    E 승하차·높이    G 작업    R 복구    N 지도"
var total := 0
var completed := 0
var snap := true
var resting_packet := PackedFloat32Array()
enum Exit { OK, MOVING, CARRIED, LOWER, DOCK, DOOR, FALL, ROLL, BUSY }
var exit_note := [0,0]
var exit_until := [0,0]
var exit_vehicle := [-1,-1]
var recent := 0.0
var reading_model := -1
# Profiles use local z coordinates. The overlap during a work visit uses
# the same basis for the street vehicle, the driver, and a lifted load.
var grade_profile := PackedVector2Array()
var grade_width := 0.

func deck_height(pos: Vector3) -> float:
	if grade_profile.is_empty() or absf(pos.x)>grade_width or pos.z<grade_profile[0].x: return 0.
	for k in range(1,grade_profile.size()):
		var b := grade_profile[k]
		if pos.z>b.x: continue
		var a := grade_profile[k-1]
		return lerpf(a.y,b.y,(pos.z-a.x)/(b.x-a.x))
	return 0.

func over_grade(t: Transform3D,span: float) -> Transform3D:
	if absf(t.origin.x)>grade_width or t.origin.z<grade_profile[0].x-span-1. or t.origin.z>grade_profile[-1].x+span+1.: return t
	var axis := Basis(Vector3.UP,atan2(t.basis.z.x,t.basis.z.z))
	var reach := maxf(.68,absf(axis.z.z)*(span+.27)+absf(axis.x.z)*.89)
	var high := deck_height(t.origin+Vector3.BACK*reach)
	var low := deck_height(t.origin-Vector3.BACK*reach)
	t.origin.y = maxf(t.origin.y,(low+high)*.5)
	t.origin.y = maxf(t.origin.y,deck_height(t.origin)-.061)
	t.basis = Basis(Vector3.RIGHT,-atan2(high-low,reach*2.))*axis
	return t

func enter(g,id: int,preparing:=false,progressive:=false):
	game = g
	order_id = id
	alt = (id-Atlas.FIRST)%2==1
	code = Atlas.trade(id)
	main_title = Atlas.TITLE[id]
	if not preparing: clear_yard()
	if preparing: set_meta(&"preparing_field",true)
	assembling = progressive
	if progressive: slice_until = Time.get_ticks_usec()+SLICE_US
	await setup()
	if discarded or (slice_until and await build_pause()): return
	prepare_order()
	game.batch_props(land)
	if slice_until and await build_pause(): return
	if game.street_plot or id==Atlas.VILLAGE:
		game.detail_ranges(self)
	for k in 2:
		var flag := group()
		poles.append(flag)
		box(flag,Vector3.UP*0.9,Vector3(0.061,1.8,0.061),OAT)
		box(flag,at(0.32,0,1.61),Vector3(0.65,0.43,0.074),GOLD if k==0 else SKY)
		flag.hide()
		actor(k).force_update_transform()
	for r in rigs:
		r.force_update_transform()
	if not game.guest_view:
		refresh()
	if preparing: remove_meta(&"preparing_field")
	slice_until = 0
	assembling = false

# Parse a new GLB separately from generating and mounting its scene.
# No shared scene-tree operations run on a worker thread.
func stage_model(kind: int) -> bool:
	const Fleet = preload("res://jobs/fleet_model.gd")
	if kind==Rig.PICKUP or Fleet.cache.has(kind): return await build_pause()
	if slice_until: await build_more
	if discarded: return true
	if not slice_until or Fleet.cache.has(kind): return false
	var source := Fleet.read_source(kind)
	reading_model = kind
	if slice_until: await build_more
	reading_model = -1
	if discarded: return true
	Fleet.pack_source(kind,source)
	return await build_pause()

func clear_yard():
	game.training_area.hide()
	game.training_ground.collision_layer = 0
	game.truck.hide()
	game.truck.collision_layer = 0
	game.truck.transform = Transform3D(Basis.IDENTITY,Vector3.DOWN*12)
	game.truck.force_update_transform()

# The approach already built this site with frozen goods, fake workers
# and the street's origin. Adopt it without rebuilding the scenery.
func activate(g):
	game = g
	clear_yard()
	for r in rigs:
		r.controls_cab.calendar = g.hub.calendar if g.hub else g.calendar
		r.force_update_transform()
	for j in goods.size():
		goods[j].force_update_transform()
		if not g.guest_view: physical(j)
	if not g.guest_view: refresh()

func prepare_order():
	pass

func setup():
	await build_land(20,23,"d7be8b")

func pair_start(pos: Vector3,sep:=1.21,angle:=PI):
	for k in 2:
		actor(k).position = pos+at(game.SIDES[k]*sep,0,0.04)
		actor(k).rotation.y = angle
		game.impulses[k] = Vector3.ZERO

func leave():
	for k in 2:
		unhold(k)
	game.truck.show()
	game.truck.collision_layer = 2
	game.truck.collision_mask = 1
	get_parent().remove_child(self)
	queue_free()

func pause(on: bool):
	pause_bodies = on
	for j in goods.size():
		physical(j)
	for r in rigs:
		# A free load must not bounce off its own instantly stopped truck.
		# Controls are cleared by the session. Coast and brake without input.
		if (tie_down.motion.is_empty() and tie_down.departing.is_empty()) or not tie_down.coasting(r):
			r.speed = 0
		r.pendulum = Vector2.ZERO

func resume():
	pause(false)
	for r in rigs:
		if r.dynamics.pending_bind:
			r.dynamics.restore_binding(r)
	for k in 2:
		if hand[k]>=0:
			actor(k).add_collision_exception_with(goods[hand[k]])
		actor(k).force_update_transform()
	for j in goods.size():
		goods[j].force_update_transform()
	for r in rigs:
		r.force_update_transform()
	reseat()
	refresh()

func vehicle(pn: int) -> Rig:
	return rigs[pilot_id[pn]] if pilot_id[pn]>=0 else null

func driving(pn: int) -> bool:
	var r := vehicle(pn)
	return r!=null and r.pilot==pn

func nearest_rig(pn: int,radius:=1.65) -> Rig:
	var best := radius
	var found: Rig
	for r in rigs:
		if not r.available:
			continue
		var relative := Space.local(self,r,here(pn))
		var delta := Vector2(absf(relative.x)-r.spec[0]*0.5,absf(relative.z)-r.spec[1]*0.5).maxf(0.0)
		if delta.length()<best and clear_path(here(pn),r.position):
			best = delta.length()
			found = r
	return found

func link_crew():
	pilot_id = [-1,-1]
	pushing = [-1,-1]
	for r in rigs:
		if not r.available:
			continue
		if r.pilot>=0 and r.pilot<2: pilot_id[r.pilot] = r.machine_id
		if r.rider>=0 and r.rider<2: pilot_id[r.rider] = r.machine_id
		if r.pusher>=0 and r.pusher<2: pushing[r.pusher] = r.machine_id
	for pn in 2:
		if pilot_id[pn]!=exit_vehicle[pn]: exit_until[pn] = 0

func reseat():
	var previous := pilot_id
	var street: bool = self==game.parked_town
	link_crew()
	if not street:
		game.driver = -1
		game.speed = 0.0
	for pn in 2:
		var r := vehicle(pn)
		if game.hub or game.get("roster")!=null:
			if not r and not game.roster.controls(game,pn):
				actor(pn).collision_layer = 0
				continue
		if street and not r and previous[pn]<0:
			continue
		if not street and game.parked_town and game.parked_town.vehicle(pn):
			continue
		game.seat[pn] = r!=null
		if r:
			actor(pn).collision_layer = 0
			actor(pn).global_position = r.seat_frame(pn).origin
			if r.pilot==pn and not street:
				game.driver = pn
				game.speed = r.speed
		else:
			actor(pn).collision_layer = 0 if game.playtime.on_date(game,pn) or game.playtime.passenger(pn) or game.playtime.seated(game,pn) else 8

func feedback(pn: int,r: Rig,reason: int) -> bool:
	var now := Time.get_ticks_msec()
	if exit_note[pn]==reason and exit_vehicle[pn]==r.machine_id and now+1700<exit_until[pn]: return false
	exit_vehicle[pn] = r.machine_id
	exit_note[pn] = reason
	exit_until[pn] = now+2350
	var main = game.hub if game.hub else game
	if pn==1 and main.my==0 and main.online and not main.solo:
		main.link.send("W",JSON.stringify({"type":"exit","round":game.round_id,"vehicle":r.machine_id,"kind":r.kind,"reason":reason}).to_utf8_buffer())
	return false

func denial(pn: int) -> int:
	return exit_note[pn] if pilot_id[pn]==exit_vehicle[pn] and Time.get_ticks_msec()<exit_until[pn] else Exit.OK

func escape_load(pn: int,r: Rig) -> bool:
	# A parked carrier can be abandoned or its driver can disconnect. A
	# seated worker must still have a path to reach the controls on foot.
	var carrier = r.dynamics.support(r)
	if not carrier or absf(carrier.speed)>.35 or carrier.dynamics.kick.length()>.42: return feedback(pn,r,Exit.BUSY)
	var exit: Vector3 = carrier.exit_place(pn)
	if not exit.is_finite(): return feedback(pn,r,Exit.DOOR)
	r.leave(pn)
	actor(pn).position = exit
	actor(pn).velocity = Vector3.ZERO
	actor(pn).force_update_transform()
	game.footing[pn].reset()
	game.impulses[pn] = Vector3.ZERO
	reseat()
	latch(pn)
	return true

func ride(pn: int):
	var r := vehicle(pn)
	if r:
		if r.dynamics.supported(): return feedback(pn,r,Exit.CARRIED)
		if r.dynamics.mode in [r.dynamics.AIR,r.dynamics.FLIGHT]: return feedback(pn,r,Exit.FALL)
		if r.dynamics.mode==r.dynamics.OVERTURNED: return feedback(pn,r,Exit.ROLL)
		if absf(r.speed)>.66 or r.dynamics.kick.length()>.9: return feedback(pn,r,Exit.MOVING)
		if not can_exit(pn,r): return feedback(pn,r,Exit.DOCK if r.kind==Rig.BOAT else Exit.LOWER)
		var exit := r.exit_place(pn)
		if not exit.is_finite():
			return feedback(pn,r,Exit.DOOR)
		r.leave(pn)
		actor(pn).position = exit
		actor(pn).velocity = Vector3.ZERO
		actor(pn).force_update_transform()
		game.impulses[pn] = Vector3.ZERO
	else:
		if hand[pn]>=0:
			high[pn] = not high[pn]
			return
		r = nearest_rig(pn)
		if not r or not can_enter(pn,r) or not r.board(pn):
			return
		stop_push(pn)
		game.pulling = [false,false]
	exit_until[pn] = 0
	reseat()
	latch(pn)

func can_exit(_pn: int,r: Rig) -> bool:
	return not r.tool or not r.tool.raised()

func can_enter(_pn: int,_r: Rig) -> bool:
	return true

func stream_span(_rig: Rig,t: float) -> float:
	return t

func can_refill(_rig: Rig) -> bool:
	return true

func attachment_action(_rig: Rig,_pn: int) -> bool:
	return false

func attachment_step(_rig: Rig,_dt: float):
	pass

func vehicle_action(_r: Rig,_pn: int,_key: String) -> bool:
	return false

func vehicle_tick(_r: Rig,_dt: float):
	pass

func custom(_pn: int,_key: String) -> bool:
	return false

func stop_push(pn: int):
	if pushing[pn]>=0:
		rigs[pushing[pn]].pusher = -1
		pushing[pn] = -1

func try_push(pn: int) -> bool:
	for r in rigs:
		if r.kind==Rig.TROLLEY and r.pusher<0 and distance(here(pn),Space.point(self,r,at(0,1.27)))<1.21:
			pushing[pn] = r.machine_id
			r.pusher = pn
			game.pulling = [false,false]
			latch(pn)
			return true
	return false

# A single inaccessible objective may be returned to its source. Do not
# take anything out of another pair of hands or undo a completed delivery.
func recall_lost(pn: int) -> bool:
	if game.finished or code in ["village","yard","machines"] or hand[pn]>=0 or game.seat[pn] or cooldown[pn]>0.: return false
	var pos := here(pn)
	var index := -1
	var best := 4.6
	for j in goods.size():
		if state[j]!=LOOSE or hand.has(j) or owner_id[j]>=0 or not can_carry(pn,j): continue
		var b := goods[j]
		var gap := distance(pos,b.position)
		if gap>=best or b.linear_velocity.length_squared()>4.: continue
		# Do not reset accessible items when running past them. A tall stack
		# or an item behind a solid barrier may be out of hand reach.
		if b.position.y-pos.y>=-.46 and b.position.y-pos.y<=2.5 and clear_path(pos,b.position): continue
		var attached := false
		for r in rigs:
			if r.snare==j:
				attached = true
				break
		if attached: continue
		best = gap
		index = j
	if index<0: return false
	return_item(index)
	cooldown[pn] = .36
	latch(pn)
	return true

func recover(pn: int):
	var i: int = hand[pn] if hand[pn]>=0 else nearest(pn)
	if i<0:
		var r := nearest_rig(pn)
		if r:
			r.recover()
		return
	if state[i]!=LOOSE or hand[1-pn]==i:
		return
	var b := goods[i]
	var pos := b.position
	pos.y = dims[i].y*0.5+0.23
	pin(i,LOOSE,Transform3D(Basis.IDENTITY,pos))

func drop(pn: int,j: int) -> bool:
	return pn>=0 and try_cargo(pn,j)

func release(pn: int,throwing: bool):
	var j: int = hand[pn]
	if j<0:
		return
	last_drop[pn] = j
	if not throwing and drop(pn,j):
		return
	unhold(pn)
	if hand[1-pn]!=j and throwing:
		var b := goods[j]
		b.linear_velocity += actor(pn).basis.z*(3 if heavy(j) else 6)+Vector3.UP*2.6
		b.angular_velocity = Vector3(1.6,2.8,1.2)
	last_actor = pn

func consume(pn: int,key: String) -> bool:
	if game.hit[pn]>0.23:
		return true
	if key=="reset":
		return true
	var r := vehicle(pn)
	if r:
		if key=="ride":
			ride(pn)
		else:
			r.action(pn,key)
			reseat()
		return true
	if pushing[pn]>=0 and key in ["grab","pull","ride","recover"]:
		stop_push(pn)
		return true
	if key=="recover":
		if game.sprinting[pn] and recall_lost(pn): return true
		recover(pn)
		return true
	if key=="grab" and game.sprinting[pn] and hand[pn]<0 and code in ["tow","window","salvage","garden","restore","repair","recycle","lights","civil","brigade"]:
		return true
	if custom(pn,key):
		return true
	if key=="ride":
		ride(pn)
		return true
	if key=="grab":
		if hand[pn]>=0:
			release(pn,false)
		elif cooldown[pn]<=0:
			var j := nearest(pn)
			if j>=0:
				take(pn,j)
			else:
				try_push(pn)
		return true
	if key=="strap" and hand[pn]>=0:
		turned[pn] = (turned[pn]+1)%4
		latch(pn)
		return true
	if key=="punch" and hand[pn]>=0:
		release(pn,true)
		return true
	if hand[pn]>=0 and key!="jump":
		return true
	return false

func fixed_view(_pn: int) -> bool:
	return false

func walk_override(_pn: int,_dt: float) -> bool:
	return false

func walk_cart(pn: int) -> bool:
	if pushing[pn]<0:
		return false
	var r := rigs[pushing[pn]]
	var gap := Space.point(self,r,at(0,1.43,0.04))-here(pn)
	if gap.length()>2.1 or game.hit[pn]>0.1 or game.pulling.has(true):
		stop_push(pn)
		return false
	actor(pn).rotation.y = r.rotation.y+PI
	actor(pn).velocity = gap.limit_length(0.5)*18.0
	actor(pn).move_and_slide()
	return true

func walk_crew(dt: float):
	for pn in 2:
		cooldown[pn] = maxf(0,cooldown[pn]-dt)
		bump[pn] = maxf(0,bump[pn]-dt)
		if game.seat[pn]:
			game.punch[pn] = maxf(0,game.punch[pn]-dt)
			game.hit[pn] = maxf(0,game.hit[pn]-dt)
			continue
		if walk_cart(pn):
			continue
		if (game.parked_town and game.on_road(pn)) or not walk_override(pn,dt):
			game.walk(pn,dt)

# Held input is evaluated on the host, including split-site sessions.
func by_hand(pn: int) -> bool:
	return game.sprinting[pn] and game.acting[pn] and not game.seat[pn] and hand[pn]<0 and pushing[pn]<0 and game.hit[pn]<=0.23 and not game.on_road(pn)

func step(_dt: float):
	pass

func refresh():
	pass

# Use the same location/orientation checks for a push, fall, throw or
# direct release. -1 means no player is dropping it, so don't auto-load.
func settle_items(dt: float):
	if not state.has(LOOSE) or code not in ["assemble","camp","ranch","garden","park","boat","restore","repair"]:
		return
	for j in goods.size():
		if state[j]==LOOSE and resting(j,dt,goods[j].position.y<=2.75,.32):
			drop(-1,j)

func underfoot(pn: int):
	var step = game.footing[pn]
	if game.guest_view:
		var id: int = (step.display_tag&31)-1
		if id<0 or id>=rigs.size() or bool(step.display_tag&32)!=(self==game.parked_town): return null
		return rigs[id] if rigs[id].available else null
	if game.seat[pn]: return null
	var r = step.support_vehicle()
	return r if r and r.site==self else null

func payloads():
	# Accumulate once per scene, including offset from the centreline.
	for r in rigs:
		if r.dynamics.load_kg>0.: r.dynamics.clear_payload()
	# A worker on a roof, blade or rail is neither a seat nor a cargo slot.
	# Count their mass before forwarding the supported vehicle's full load.
	for pn in 2:
		var floor_rig = underfoot(pn)
		if floor_rig:
			var pos: Vector3 = game.footing[pn].display_position if game.guest_view else actor(pn).position
			floor_rig.dynamics.add_standing(floor_rig,pos,game.guest_view)
	if game.get("life") and self==game.street() and not game.hub:
		game.life.haul.payloads(self)
		if game.life.extended:
			game.life.motor.payloads(self)
			game.life.coach.payloads(self)
	if state.has(CARGO) or state.has(HOOK):
		for j in goods.size():
			var k := owner_id[j]
			if k>=0 and k<rigs.size() and state[j] in [CARGO,HOOK]:
				var r := rigs[k]
				r.dynamics.add_mass(r,goods[j].mass,goods[j].position)
	for r in rigs:
		if r.dynamics.supported() and r.dynamics.valid(r,r.dynamics.owner_id):
			var carrier := rigs[r.dynamics.owner_id]
			var kg: float = r.dynamics.mass(r)
			if carrier.kind==Rig.TOW and carrier.attached: kg *= Rig.Flatbed.share(carrier,r)
			if kg>0.: carrier.dynamics.add_mass(carrier,kg,r.position)

func tick_rigs(dt: float):
	payloads()
	var active := false
	var pulling := false
	for r in rigs:
		if not r.available: continue
		if r.dynamics.mode==r.dynamics.OVERTURNED:
			# Resting on a roof needs no second pass through the fleet.
			if r.dynamics.lockout>0.: r.dynamics.lockout = maxf(0.,r.dynamics.lockout-dt)
			continue
		if r.dynamics.mode!=r.dynamics.ROAD:
			active = true
			continue
		r.tick(dt)
		active = active or r.dynamics.load_id>=0 or r.dynamics.mode!=r.dynamics.ROAD
		pulling = pulling or r.dynamics.tow_id>=0
	# Resolve after both vehicles have steered. A cable can pull between
	# road bodies, never through a building or around an invisible corner.
	if pulling:
		for r in rigs:
			if r.dynamics.tow_id>=0:
				Rig.Winch.solve(r,dt)
				if r.dynamics.tow_id>=0 and Rig.Flatbed.catch_axles(r): active = true
	# The carrier must finish steering and hydraulics before its load.
	if active:
		for r in rigs:
			if r.available and r.dynamics.mode!=r.dynamics.ROAD:
				r.dynamics.advance(r,dt)
	reseat()

func tick(dt: float):
	game.horn = maxf(0,game.horn-dt)
	recent = maxf(0,recent-dt)
	tick_rigs(dt)
	walk_crew(dt)
	cargo_tick(dt)
	if not game.finished:
		settle_items(dt)
		step(dt)
		if total>0 and completed>=total:
			game.pay_work(last_actor)

func progress(count: int,overall: int):
	completed = count
	total = overall
	game.work_done = count

func animate(dt: float):
	var cable := false
	for r in rigs:
		if r.available:
			r.animate(dt)
			cable = cable or r.dynamics.tow_id>=0 or (r.kind==Rig.TOW and r.attached)
	# Both ends must have consumed the current rendered pose first.
	if cable:
		for r in rigs:
			if r.dynamics.tow_id>=0: r.draw_cable()
			elif r.kind==Rig.TOW and r.attached: r.update_gear()
	if game.guest_view:
		for i in 2:
			if game.footing[i].display_tag: game.footing[i].display(self,i)
		follow_cargo()
		if not display_loads.moving.is_empty(): display_loads.draw(self,dt)
	for k in 2:
		poles[k].visible = flags[k].is_finite()
		if flags[k].is_finite():
			poles[k].position = flags[k]
	refresh()

func seat_pose(pn: int,d: Dictionary):
	var r := vehicle(pn)
	if not r:
		return
	var standing := r.kind==Rig.SKATE or (r.kind in [Rig.LADDER,Rig.SKYLIFT] and (r.operating or r.tool.raised()) and r.rider==pn)
	d.root.global_transform = r.seat_frame(pn).scaled_local(Vector3.ONE*(0.91 if standing else 0.68 if r.pickup else 0.757))
	d.head.rotation = Vector3(0.056*sin(game.clock_time*7),0.16*r.wheel_input,0.0)
	for k in 2:
		var arm: Node3D = d.hands[k]
		arm.rotation = Vector3(-1.19 if r.pilot==pn else -0.62,0,0)
		arm.scale = Vector3.ONE*(1.64 if standing else 1.19)
		arm.get_child(1).scale.y = 0.26
		d.boots[k].position = Vector3(game.SIDES[k]*0.21,0.17 if standing else 0.34,0.1*k if standing else 0.36)

func keys(pn: int) -> String:
	var r := vehicle(pn)
	if r and r.tool and (r.operating or r.kind>=Rig.LADDER):
		if r.tool.platform and r.rider==pn and r.operating:
			return ("W·S 신축" if r.kind==Rig.LADDER else "A·D 돌출")+"    좌클릭 작업    Q 접기    우클릭 시점"
		if r.tool.raised() and not r.operating:
			return "장치 접는 중    완전히 접힌 뒤 E 하차"
		return r.tool.keys().replace("Q 주행     ","" if r.tool.raised() else "Q 주행     ")+("    Q 접기" if r.tool.raised() else "    E 하차")+"    R 복구"
	if r:
		var basic := "WASD 주행    "
		match r.kind:
			Rig.MINI: basic += "Q 뒷자리 접기"
			Rig.PICKUP,Rig.CART: basic += "Q 적재함 문"
			Rig.VAN: basic += "Q 후방 리프트"
			Rig.FORK: basic += "Q 포크 승강·기울기    좌클릭 팔레트"
			Rig.DIGGER: basic += "Q 버킷 작업"
			Rig.CRANE:
				if r.operating:
					return "A·D 선회    W·S 길이    좌클릭+W·S 높이    좌클릭 걸기    G 자석    Q 주행    E 하차"
				basic += "Q 받침·붐"
			Rig.TOW:
				if r.operating:
					return "W·S 길이    A·D 방향    좌클릭 고리·꾹 감기    G 풀기    Q 주행    E 하차"
				basic += "Q 윈치·데크"
			Rig.TRACTOR: basic += "G 트레일러    Q 제설날" if code in ["yard","village"] and not r.attached else "Q 트레일러"
			Rig.SKATE: return basic+"좌클릭 깃발    E 하차    R 복구    N 지도"
			Rig.TROLLEY: return "A·D 조향    Q 발 구르기    E 하차    R 복구"
			Rig.MOWER: basic += "Q 회전날"
			_: basic += "Q 장치    좌클릭 작동    G 보조"
		return basic+"    E 하차    H 교대·정차    Space 경적    R 복구    N 지도"
	return "WASD 이동    "+controls+"    우클릭 시점"

func tally(_pn: int) -> String:
	return "%d / %d"%[game.work_done,total]

func info(pn: int) -> String:
	var r := vehicle(pn)
	var suffix := ""
	if r:
		suffix = "     %s · %s"%[r.NAMES[r.kind],r.tag()]
	elif hand[pn]>=0:
		suffix = "     %d kg"%goods[hand[pn]].mass
	elif code in ["tow","window","salvage","garden","restore","repair","recycle","lights","civil","brigade"]:
		suffix = "   ·   "+game.binds.label("sprint")+" + 좌클릭  손작업" if game.get("binds")!=null else ""
	return main_title+"     "+tally(pn)+suffix

func toggle_flag(spot: Vector3,pn: int):
	flags[pn] = Vector3.INF if flags[pn].is_finite() and distance(spot,flags[pn])<1.6 else spot
	latch(pn)

func pack_extra(_f: PackedFloat32Array):
	pass

func restore_extra(_f: PackedFloat32Array,_k: int):
	pass

func pack_rigs(f: PackedFloat32Array):
	for r in rigs:
		r.pack(f)

func rig_words() -> int:
	return rigs.size()*Rig.SIZE

func unpack_rigs(f: PackedFloat32Array,k: int) -> int:
	for r in rigs:
		r.unpack(f,k,snap)
		k += Rig.SIZE
	return k

func pack(f: PackedFloat32Array):
	var start := f.size()
	var grip: int = int(high[0])+int(high[1])*2+int(grip_side[0]>0)*4+int(grip_side[1]>0)*8+turned[0]*16+turned[1]*64
	f.append_array([stage,hand[0],hand[1],grip,tool[0],tool[1],last_latch])
	for k in 2:
		var pos: Vector3 = flags[k]
		f.append_array([pos.x,pos.z] if pos.is_finite() else [999.0,999.0])
	pack_rigs(f)
	pack_goods(f)
	pack_extra(f)
	if f.size()>start+WIRE_SIZE:
		push_error("Work site exceeds the snapshot budget: %s (%s)"%[code,f.size()-start])
		return
	f.resize(start+WIRE_SIZE)

func unpack(f: PackedFloat32Array):
	var k := FIRST
	stage = clampi(int(f[k]),0,255)
	var grip := int(f[k+3])
	for pn in 2:
		hand[pn] = clampi(int(f[k+1+pn]),-1,goods.size()-1)
		high[pn] = bool(grip&(1<<pn))
		grip_side[pn] = 1 if grip&(4<<pn) else -1
		turned[pn] = (grip>>(4+2*pn))&3
		tool[pn] = clampi(int(f[k+4+pn]),0,15)
		flags[pn] = at(f[k+7+pn*2],f[k+8+pn*2]) if f[k+7+pn*2]<998 else Vector3.INF
	last_latch = int(f[k+6])
	k += HEADER
	var end := k+rig_words()+GOODS_SIZE*goods.size()
	# Compare the entire physical section including handles and inventory.
	# NPCs, timers, quest progress and the live render still update below.
	var cached := false
	var words := PackedFloat32Array()
	if game.guest_view and not snap and not resting_packet.is_empty() and not game.footing[0].display_tag and not game.footing[1].display_tag:
		words = f.slice(FIRST,end)
		cached = words==resting_packet
	if not cached:
		restore_bodies(f,k)
		if game.guest_view and parked_fleet_unchanged():
			resting_packet = f.slice(FIRST,end) if words.is_empty() else words
		elif not resting_packet.is_empty(): resting_packet.clear()
	restore_extra(f,end)
	snap = false
	refresh()

func parked_fleet_unchanged() -> bool:
	if game.footing[0].display_tag or game.footing[1].display_tag: return false
	if hand[0]>=0 or hand[1]>=0 or not tie_down.motion.is_empty() or state.has(HOOK): return false
	for r in rigs:
		if r.pilot>=0 or r.rider>=0 or r.pusher>=0 or r.helper>=0 or r.snare>=0 or r.speed!=0. or r.operating or r.dynamics.engaged(): return false
	return true

func restore_bodies(f: PackedFloat32Array,k: int):
	k = unpack_rigs(f,k)
	unpack_goods(f,k,snap)
	payloads()
	for r in rigs:
		r.dynamics.load_id = -1
	for r in rigs:
		if r.dynamics.pending_bind and r.dynamics.valid(r,r.dynamics.owner_id):
			if game.guest_view:
				rigs[r.dynamics.owner_id].dynamics.load_id = r.machine_id
			else:
				r.dynamics.restore_binding(r)
		elif r.dynamics.tow_id>=0:
			Rig.Winch.restore(r)
	validate_trays()
	link_crew()

func validate_trays():
	for r in rigs:
		if r.kind==Rig.TOW and r.attached:
			var car = r.dynamics.load_body(r)
			if not car or car.dynamics.mode!=car.dynamics.BED:
				Rig.Flatbed.clear(r)
			else:
				r.update_gear()
				r.contacts.sync_guard()
