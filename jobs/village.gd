extends "res://village/freight.gd"
const Fleet = preload("res://village/fleet.gd")
var purchases := Fleet.BONUS
var revisions := [0,0]
var cooldown_until := [0.0,0.0]
var bay_nodes := [[],[]]
const District = preload("res://village/district.gd")
const Resident = preload("res://village/resident.gd")
const L = preload("res://village/layout.gd")
const D = L.Town
const C = L.C
var avenue := District.new()
var residents: Array[Resident] = []
var dealer: Resident
var seated := [-1,-1]
var seat_index := [0,0]
var supports := [[],[]]
var stall := D.point(Art.STALL)
var compass: Label3D
# Streets, NPC routes and player-built scenery use permanent map coordinates.
# Mobile bodies share the crew's physics space, including while a lot is open.
var pets := preload("res://village/critters.gd").new()
var traffic := preload("res://village/traffic.gd").new()
var contacts := preload("res://village/street_physics.gd").new()
var scenery := Node3D.new()
var neighbourhood := preload("res://village/neighbourhood.gd").new()

func water_height(pos: Vector3) -> float:
	var v := pos+datum
	if absf(v.x-62.)>=8. or v.z< -583. or v.z>565.: return -INF
	for road_z in Roads.CROSSINGS:
		if absf(v.z-road_z)<5.27: return -INF
	for road_z in Roads.Coast.WATER_GATES:
		if absf(v.z-road_z)<5.27: return -INF
	return -.1-datum.y

func stock_material(index: int) -> int:
	if index==4: return Flotation.METAL
	if index==2: return Flotation.FOAM
	if index>=FIRST_KIT: return Flotation.FABRIC if index==FIRST_KIT else Flotation.TIMBER
	return Flotation.TIMBER

func rebase(next: Vector3):
	var delta := datum-next
	if delta.is_zero_approx():
		return
	datum = next
	scenery.position = -datum
	if not game.hub and game.life.bound: game.life.haul.rebase()
	contacts.rebase()
	# A return vote can be followed by driving in the same physics tick.
	# Move the collision world before unmuting a vehicle at its new coordinates.
	ground.force_update_transform()
	intake.position += delta
	compass.position += delta
	for i in 2:
		if flags[i].is_finite():
			flags[i] += delta
	for r in rigs:
		r.position += delta
		r.starting = r.starting.translated(delta)
		r.target_pose = r.target_pose.translated(delta)
		r.tow_pos += delta
		if r.trail:
			r.trail.position += delta
			r.trail.force_update_transform()
		Space.place_vehicle(r)
		r.update_gear()
	for j in goods.size():
		var b := goods[j]
		var v := b.linear_velocity
		var spin := b.angular_velocity
		b.freeze = true
		b.position += delta
		start_pose[j] = start_pose[j].translated(delta)
		b.force_update_transform()
		physical(j)
		b.linear_velocity = v
		b.angular_velocity = spin
	path.last_start = Vector2.INF

func town_time() -> float:
	return game.visit.saved_time if self==game.parked_town else game.elapsed

func tick_roads(dt: float):
	game.visit.saved_time += dt
	# The active job owns the shared walking and gesture pass. Only update
	# the independent traffic here, so a player never moves twice per step.
	for pn in 2:
		cooldown[pn] = maxf(0,cooldown[pn]-dt)
		bump[pn] = maxf(0,bump[pn]-dt)
	tick_rigs(dt)

func finish_roads(dt: float):
	# A second job has its own delivery pads, but only the primary street
	# owns ambient animals, cars and walkers.
	if not game.hub:
		pets.move(self,dt)
		traffic.advance(self,dt)
	cargo_tick(dt)
	travel_tick(dt)
	var time := town_time()
	for r in residents:
		r.live(time,dt)

func prepare_annex():
	var shared = game.hub.street()
	game.heightfield = game.hub.heightfield
	if is_instance_valid(game.heightfield):
		game.truck.add_collision_exception_with(game.heightfield)
	FIRST_KIT = 0
	HIRES = 0
	manifest_offset = FIRST+HEADER+RIG_WORDS+2*GOODS_SIZE
	area = Roads.LIMIT
	game.bounds = Rect2(-area,2*area)
	letter.font_names = shared.letter.font_names
	add_child(scenery)
	for item_node in [land,ground,avenue,art.belt.depot]:
		scenery.add_child(item_node)
	art.belt.depot.add_child(art.belt.awning)
	art.belt.depot.add_child(art.belt.shelves)
	art.belt.field = self
	bind_street(shared)
	for k in 2:
		art.belt.labels.append(sign_at(art.belt.depot,at(3.66,4.162,2.22+k*0.55),"", "915242",0.0068))
		art.belt.labels[k].visibility_range_end = 15
	var board := sign_at(art.belt.depot,at(3.697,6.017,2.461),"B   ·   장비 대여","a6553a",0.0072)
	board.visibility_range_end = 27.0
	var desk := group(at(3.68,6.78,1.364),art.belt.depot)
	box(desk,Vector3.ZERO,Vector3(2.92,0.199,0.841),"cb6c48",0.075)
	box(desk,at(0,0,0.21),Vector3(0.63,0.281,0.418),INK)
	setup_freight()
	compass = sign_at(self,Vector3.ZERO,"◇","975239",0.0088)
	compass.visibility_range_end = 0
	preload("res://village/viewfinder.gd").guide(compass)
	compass.no_depth_test = true
	compass.hide()

func bind_street(shared):
	art.surfaces.runs = shared.art.surfaces.runs
	art.belt.closures = shared.art.belt.closures
	art.belt.fronts = shared.art.belt.fronts
	art.belt.posts = shared.art.belt.posts
	art.belt.locate_depot(shared.art.belt.depot_at)

func setup():
	alt = false
	if game.hub:
		prepare_annex()
		return
	controls = "F 대화·잡기    E 타기    U 꾸미기    N 지도"
	game.village.prepare(game)
	art.build(self)
	add_child(avenue)
	avenue.setup(self,art)
	for j in D.FOLK.size():
		var friend := Resident.new()
		add_child(friend)
		friend.create(self,j)
		friend.setup_quest()
		residents.append(friend)
		pins.append([friend.origin,friend.friend_name,D.HUES[D.FOLK[j][3]]])
	dealer = Resident.new()
	add_child(dealer)
	dealer.setup_dealer(self,Fleet.DEALER)
	var streets := get_children()
	add_child(scenery)
	for child in streets:
		child.reparent(scenery,false)
	var memo: Dictionary = game.village.parking
	for p in Art.PARK:
		var car := spawn(p[0],at(p[1],p[2]),p[3])
		if memo and car.machine_id<memo.cars.size():
			car.transform = memo.cars[car.machine_id]
			car.target_pose = car.transform
	var fleet: Array = game.book.data.get("garage",Fleet.INITIAL) if game.my==0 else Fleet.INITIAL
	purchases = fleet[0]
	for bay in 2:
		bring_out(bay,fleet[bay+1])
		var motor := rigs[Fleet.FIRST+bay]
		if memo and motor.machine_id<memo.cars.size():
			motor.transform = memo.cars[motor.machine_id]
			motor.target_pose = motor.transform
			if motor.kind==Rig.TRACTOR:
				motor.trailer_yaw = motor.rotation.y
				motor.trail.position = motor.trailer_center()
				motor.trail.rotation.y = motor.trailer_yaw
	for j in 3:
		item(at(8.51+j*0.994,5.456),Vector3(0.727,0.713,0.692),7+j*2,PALETTE[j],"",RACK)
	# Two identifiable loads for the yard and the village lanes.
	var pl := item(at(-114,120.76),Vector3(1.61,0.48,1.45),46,"","",RACK)
	for n in range(-2,3):
		box(skin[pl],at(n*0.331,0,0.162),Vector3(0.275,0.116,1.45),PLANK)
		if n%2==0:
			box(skin[pl],at(n*0.331,0,-0.053),Vector3(0.153,0.28,1.45),PLANK)
	box(skin[pl],at(0,0,0.489),Vector3(1.46,0.57,1.22),GOLD)
	item(at(-103,120.76),Vector3(0.86,0.73,0.87),26,IRON,"",RACK)
	setup_freight()
	if game.my==0 and memo.has("parked"): restore_parking(memo.parked)
	pets.build(self)
	traffic.build()
	contacts.build(self)
	if art.collection.enabled: art.shade_layers.setup(self)
	restore_crew(memo)
	compass = sign_at(self,Vector3.ZERO,"◇","316b74",0.0088)
	compass.visibility_range_end = 0
	preload("res://village/viewfinder.gd").guide(compass)
	compass.no_depth_test = true
	compass.hide()

func restore_crew(memo: Dictionary):
	pair_start(D.PLAZA,0.964)
	if memo and game.my==0:
		for i in 2:
			var dest: Vector3 = memo.crew[i]
			dest.y = game.floor_at(dest)+0.093
			for j in 31:
				var p := dest+Vector3.BACK.rotated(Vector3.UP,TAU*j/7)*(0.186*j)
				if game.bounds.grow(-0.56).has_point(flat(p)) and game.clear_pose(actor(i),Transform3D(actor(i).basis,p)):
					actor(i).position = p
					break

func park():
	if game.my==0 and game.started:
		var cars := []
		for r in rigs:
			cars.append(r.transform)
		game.village.parking = {"cars":cars,"crew":[here(0),here(1)]}
		if ticket<0 and datum.is_zero_approx() and rigs.size()==Fleet.FIRST+2:
			game.village.parking.parked = parked_fleet()
	avenue.daylight(0,true)

func leave():
	if not game.hub: park()
	super.leave()

# A visit to the house may keep a quiet street and its cargo in the same
# session. A different village, a pending job or a moving vehicle uses the
# normal teardown and the parking snapshot instead.
var home_revision := -1
var home_vehicles := []
var home_paints := {}

func rest_at_home() -> bool:
	if game.hub or ticket>=0 or not game.started or not datum.is_zero_approx() or rigs.size()!=Fleet.FIRST+2:
		return false
	if game.seat.has(true) or hand!=[-1,-1] or seated!=[-1,-1] or pets.carried!=[-1,-1]:
		return false
	for r in rigs:
		if r.pilot>=0 or r.rider>=0 or r.pusher>=0 or absf(r.speed)>.02 or absf(r.lateral)>.02 or r.dynamics.mode in [r.dynamics.AIR,r.dynamics.FLIGHT]:
			return false
	park()
	home_revision = game.village.layout.rev
	home_vehicles = game.book.data.get("garage",Fleet.INITIAL).duplicate()
	home_paints = game.village.vehicle_colors.duplicate()
	pause(true)
	compass.hide()
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED
	game.truck.show()
	game.truck.collision_layer = 2
	game.truck.collision_mask = 1
	return true

func same_property() -> bool:
	return game.started and game.village.layout.rev==home_revision and game.book.data.get("garage",Fleet.INITIAL)==home_vehicles and game.village.vehicle_colors==home_paints

func return_from_home():
	process_mode = Node.PROCESS_MODE_INHERIT
	show()
	restore_crew(game.village.parking)
	resume()
	for r in rigs: r.reset_physics_interpolation()
	for body in goods: body.reset_physics_interpolation()
	for k in 2:
		actor(k).force_update_transform()
		actor(k).reset_physics_interpolation()
	game.calendar.needs_render = true

# Visiting the house releases seats, never the forks underneath a car.
# This is scoped to the current room like the existing parking transforms.
# Active contracts have a separate versioned save path in shifts.gd.
func parked_fleet() -> Dictionary:
	var words := PackedFloat32Array()
	var models := PackedInt32Array()
	for r in rigs:
		models.append(r.kind)
		var start := words.size()
		r.pack(words)
		var load := 81*(r.snare+1)
		if words[start+6]<0.:
			# Preserve support and roll mode while removing all crew roles.
			var marker := -int(words[start+6])-1
			words[start+6] += (marker&4095)-load  # keep fractional spin too
		else:
			words[start+3] = 0.
			words[start+4] = 0.
			words[start+6] = load|(int(words[start+6])&Rig.Winch.TOW_MASK)
	pack_goods(words)
	return {"models":models,"frame":words}

func restore_parking(parking: Dictionary):
	var words: PackedFloat32Array = parking.frame
	if words.size()!=rigs.size()*Rig.SIZE+goods.size()*GOODS_SIZE or parking.models.size()!=rigs.size(): return
	for i in rigs.size():
		if rigs[i].kind!=parking.models[i]: return
	for r in rigs:
		r.unpack(words,r.machine_id*Rig.SIZE,true)
		# The compact frame carries tenths. Keep the exact tank from the
		# authority's ledger so a trip home never tops a car up by rounding.
		r.controls_cab.Fuel.restore_tank(r.controls_cab)
	unpack_goods(words,rigs.size()*Rig.SIZE)
	payloads()
	for r in rigs:
		if r.dynamics.pending_bind: r.dynamics.restore_binding(r)
		if r.dynamics.tow_id>=0: Rig.Winch.restore(r)
		Space.place_vehicle(r)
	validate_trays()
	follow_cargo()

func redraw_area(before: Array,after: Array):
	avenue.rebuild(before,after)
	path.walk.reset()
	path.last_start = Vector2.INF
	# Only the host chooses the lot. Guests receive the exact location
	# with the vehicles, independently of the layout packet ordering.
	if game.my==0 and not game.roster.busy(game) and not before and not after:
		art.belt.choose_depot()

func occupied(id: int) -> bool:
	return id in seated

func nearby_resident(pn: int) -> int:
	if vehicle(pn) or seated[pn]>=0 or hand[pn]>=0 or game.hit[pn]>0.1 or pushing[pn]>=0:
		return -1
	for j in residents.size():
		var anchor := residents[j].global_position
		if here(pn).distance_to(anchor)<D.TALK and clear_path(here(pn),anchor):
			return j
	return -1

func near_arcade(pn: int) -> bool:
	return not vehicle(pn) and seated[pn]<0 and hand[pn]<0 and distance(here(pn),stall-datum)<3.51

func find_seat(pn: int) -> Array:
	var nearby: Array = game.village.index.nearby(map_point(here(pn)))
	var closest := 2.06
	var pick := []
	for row in nearby:
		var k: int = row[L.KIND]
		if k not in C.SEATS:
			continue
		for s in ([0] if k in [33,76] else [-1,1]):
			if seated[1-pn]==row[L.ID] and seat_index[1-pn]==s:
				continue
			var p := bench_pose(row,s)
			var d := distance(p.origin,here(pn))
			if d<closest and clear_path(here(pn)+Vector3.UP*0.48,p.origin+Vector3.UP*0.48):
				pick = [row,s]
				closest = d
	return pick

func bench_pose(row: Array,s: int) -> Transform3D:
	var pose := L.pose(row)
	var p := at(s*0.563,0.26,0.304)
	match row[L.KIND]:
		33: p = at(0,0,0.388)
		34:
			p = at(0,s*0.94,0.313)
			if s>0: pose = pose.rotated_local(Vector3.UP,PI)
			p.z = -0.94
		35:
			p = at(0,-1.103,0.293)
			pose = pose.rotated_local(Vector3.UP,-s*PI/2)
		39: p = at(s*0.51,1.897,0.044)
		43:
			var a := sin(town_time()*2.062)*0.299
			p = at(s*0.686,-2.16*sin(a),2.58-2.16*cos(a))
		45:
			p = at(0,-1.662,0.591)
			pose = pose.rotated_local(Vector3.UP,-s*PI/2)
		62: p.z = 0.296
		75: p = at(s*0.532,0.16,0.403)
		76: p = at(0,0.289,0.261)
	return pose.translated_local(p).translated(-datum)

func stand(pn: int):
	if seated[pn]<0:
		return
	seated[pn] = -1
	supports[pn] = []
	var body := actor(pn)
	body.collision_layer = 8
	var src := body.position
	src.y = game.floor_at(src)+0.102
	for length in [0.95,1.32,2.013,2.88,3.526,4.125]:
		for j in 12:
			var p: Vector3 = src+body.basis.z.rotated(Vector3.UP,j*PI/6)*length
			if game.bounds.grow(-0.48).has_point(flat(p)) and game.clear_pose(body,Transform3D(body.basis,p)):
				body.position = p
				return
	body.position = D.PLAZA-datum+at(game.SIDES[pn],0,0.11)

func custom(pn: int,key: String) -> bool:
	if game.hub:
		return freight_action(pn,key)
	if seated[pn]>=0:
		if key in ["grab","ride","jump"]:
			stand(pn)
		return true
	if freight_action(pn,key):
		return true
	if key=="grab" and hand[pn]<0:
		var seat := find_seat(pn)
		if not seat.is_empty():
			seated[pn] = seat[0][L.ID]
			seat_index[pn] = seat[1]
			supports[pn] = seat[0]
			actor(pn).collision_layer = 0
			actor(pn).velocity = Vector3.ZERO
			game.impulses[pn] = Vector3.ZERO
			game.pulling = [false,false]
			return true
	return false

func walk_override(pn: int,_dt: float) -> bool:
	if seated[pn]<0:
		return false
	if game.motion[pn].length()>0.23 or game.hit[pn]>0.04 or game.pulling.has(true):
		stand(pn)
		return false
	actor(pn).transform = bench_pose(supports[pn],seat_index[pn])
	return true

func step(dt: float):
	if not game.hub:
		pets.move(self,dt)
		traffic.advance(self,dt)
	travel_tick(dt)
	var time := town_time()
	for r in residents:
		r.live(time,dt)
	if game.hub:
		return
	for pn in 2:
		if game.votes[pn]>=0 and game.votes[pn] not in [game.Job.VILLAGE,game.roster.CLOSE_B] and nearby_resident(pn)!=D.resident(game.votes[pn]%100):
			game.votes[pn] = -1

func animate(dt: float):
	super.animate(dt)
	var time := town_time()
	if not game.hub:
		art.belt.rebuild_view(dt)
		avenue.spin_now(dt)
		if game.my==1 and not game.solo:
			dealer.live(time,dt)
		pets.draw(self,dt)
		traffic.draw(self,dt)
		neighbourhood.update(self,dt)
	var me: int = game.my
	if game.guest_view and game.my==1:
		for r in residents:
			r.live(time,dt)
	if not game.hub and game.my==1 and not game.solo:
		contacts.preview(self,dt)
		for i in residents.size():
			if residents[i].visible: residents[i].sway(contacts.users[contacts.residents+i].lean)
		if dealer.visible: dealer.sway(contacts.users[-1].lean)
	if not game.hub:
		art.shade_layers.update(self)
		var active := []
		for room in game.roster.live(game):
			active.append(room.street().job_id())
		var eye: Vector3 = game.current(me).players[me].global_position
		for friend in residents:
			friend.show_quest(active.size()<2,active,eye,time)
	update_street()
	var dest := D.point(path.step)-datum
	var gap := distance(here(me),dest)
	compass.visible = game.roster.following(game,me) and game.on_road(me) and not path.route.is_empty() and gap>10.0
	if compass.visible:
		compass.position = dest+Vector3.UP*(4.26+Roads.Coast.Country.elevation(path.step))
		compass.text = ("◆ " if path.step==path.destination else "◇ ")+"%d m"%roundi(gap)
		compass.pixel_size = clampf(gap*0.00072,0.0073,0.54)

func tally(pn: int) -> String:
	if vehicle(pn):
		return "%s · %d km/h"%[D.district(here(pn)+datum),roundi(absf(vehicle(pn).speed)*3.6)]
	if seated[pn]>=0:
		return "잠깐 쉬어 가기"
	var freight := dispatch_hint(pn)
	if freight:
		return freight
	var j := nearby_resident(pn)
	if j>=0:
		return D.FOLK[j][0]+"  ·  좌클릭으로 대화"
	if near_desk(pn):
		return "토크   ·   좌클릭으로 차량 구매·출차"
	if near_arcade(pn):
		return "별밤 오락실  ·  좌클릭"
	if nearest_rig(pn):
		return "E  타기"
	if not game.hub and not find_seat(pn).is_empty():
		return "좌클릭  앉기"
	return D.district(here(pn)+datum)

func bring_out(bay: int,kind: int):
	# Some cranes and tractors have free-standing parts outside the chassis.
	# Track those siblings as a group, so a swap leaves no cable or collision.
	var id := Fleet.FIRST+bay
	for n in bay_nodes[bay]:
		if n is CollisionObject3D:
			n.collision_layer = 0
			n.collision_mask = 0
		n.hide()
		n.queue_free()
	bay_nodes[bay].clear()
	var first := get_child_count()
	var r := Rig.new()
	r.transform = Transform3D(Basis(Vector3.UP,PI),D.point(Fleet.PADS[bay])-datum)
	add_child(r)
	r.start(self,kind,id,D.point(Fleet.PADS[bay])-datum,PI)
	if rigs.size()==id:
		rigs.append(r)
	else:
		rigs[id] = r
	for j in range(first,get_child_count()):
		bay_nodes[bay].append(get_child(j))
	vehicle_parts[id] = bay_nodes[bay]
	r.set_finish(game.village.color_for(kind))
	r.force_update_transform()

func paint_bays():
	# Both pads can show the same model. Repaint in place without respawning
	# the other pad, moving its occupants, or disturbing an active tool.
	if game.hub:
		return
	for id in [Fleet.FIRST,Fleet.FIRST+1]:
		if id>=rigs.size():
			continue
		var car := rigs[id]
		var color: int = game.village.color_for(car.kind)
		car.set_finish(color)
		if working.has(id):
			if working[id]==game.truck:
				game.decorate()
			else:
				working[id].set_finish(color)

func near_desk(pn: int) -> bool:
	if vehicle(pn) or hand[pn]>=0 or seated[pn]>=0 or pushing[pn]>=0 or game.hit[pn]>0.1 or game.playtime.passenger(pn):
		return false
	var gap := here(pn)+datum-D.point(Fleet.DESK)
	return gap.z>0.52 and gap.length()<3.48 and clear_path(here(pn),D.point(Fleet.DESK)-datum+Vector3.BACK*0.94)

func quote(kind: int) -> int:
	return 0 if purchases&(1<<kind) else Fleet.PRICES[kind]

func obstruction(bay: int) -> String:
	var index := Fleet.FIRST+bay
	var r := rigs[index]
	if r.home_space: return "수첩에서 캠핑카를 먼저 분리해 주세요"
	if r.pilot>=0 or r.rider>=0 or r.pusher>=0:
		return "차를 세우고 둘 다 내려야 해요"
	if underfoot(0)==r or underfoot(1)==r: return "차 위에 사람이 있어요. 내려온 뒤 다시 골라 주세요"
	if r.dynamics.tow_id>=0 or r.dynamics.tow_owner>=0: return "견인 줄을 먼저 풀어 주세요"
	if r.axles and r.axles.trailer>=0: return "공용 트레일러를 먼저 풀어 주세요"
	if game.get("life") and game.life.haul.aboard(index): return "고정한 짐부터 풀어 주세요"
	if r.dynamics.engaged() or r.operating or r.snare>=0 or r.pinned or absf(r.speed)>0.1 or (r.tool and r.tool.raised()) or r.controls_cab.raised:
		return "장치를 접고 정차해 주세요"
	if not r.available or owner_id.has(index) or drivers.has(index):
		return "실린 짐을 먼저 내려 주세요"
	var pad: Vector2 = Fleet.PADS[bay]-flat(datum)
	var lot := Rect2(pad-Vector2(2.55,6.64),Vector2(5.1,11.23))
	for p in 2:
		if lot.has_point(flat(here(p))):
			return "출차 칸에서 한 발짝 비켜 주세요"
	for other in rigs:
		if other.machine_id==index:
			continue
		var body := road_body(other)
		if lot.grow(other.spec[1]*0.53).has_point(flat(body.position)):
			return "다른 차가 출차 칸을 막고 있어요"
		if body!=game.truck and body.trail and lot.grow(1.67).has_point(flat(body.trail.position)):
			return "트레일러가 출차 칸을 막고 있어요"
	for j in goods.size():
		if state[j]!=STOWED and lot.grow(dims[j].length()*0.5).has_point(flat(goods[j].position)):
			return "출차 칸의 짐을 먼저 치워 주세요"
	return ""

func order(pn: int,key: String):
	if game.my!=0 or key.length()>62:
		return
	var words := key.split("/")
	if words.size() not in [6,8] or words[1]!=str(game.round_id):
		return
	for j in range(2,words.size()):
		if not words[j].is_valid_int() or words[j].length()>9:
			return
	var bay := int(words[2])
	var k := int(words[3])
	if bay not in [0,1] or not Fleet.legal(k):
		return
	var price := quote(k)
	if not near_desk(pn):
		game.village.offer(pn,"차량 딜러 토크 앞에서 골라 주세요")
		return
	var previous: int = game.village.color_for(k)
	var shade := int(words[6]) if words.size()==8 else previous
	if shade<0 or shade>=Fleet.COLORS.size():
		return
	if words.size()==8 and int(words[7])!=previous:
		game.village.offer(pn,"동료가 색을 바꿨어요. 다시 확인해 주세요",false)
		return
	if int(words[4])!=price or int(words[5])!=revisions[bay]:
		game.village.offer(pn,"차고가 바뀌었어요. 새 차량과 가격을 확인해 주세요")
		return
	var why := obstruction(bay)
	if not why.is_empty() or town_time()<cooldown_until[bay]:
		game.village.offer(pn,why if why else "차고를 정리하는 중이에요")
		return
	var book = game.book
	if price>book.data.cash:
		game.village.offer(pn,"공용 코인이 부족해요")
		return
	var kinds := [purchases|(1<<k),rigs[Fleet.FIRST].kind,rigs[Fleet.FIRST+1].kind]
	kinds[1+bay] = k
	var nameplate: String = Rig.NAMES[k]
	if price or shade!=previous or kinds!=book.data.get("garage",Fleet.INITIAL):
		var next: Dictionary = book.data.duplicate(true)
		next.garage = kinds
		if shade!=previous:
			var colors: Dictionary = next.get("vehicle_colors",{})
			if shade:
				colors[str(k)] = shade
			else:
				colors.erase(str(k))
			next.vehicle_colors = colors
		if price:
			next.cash -= price
			next.rows.push_front([Time.get_datetime_string_from_system(false,true),pn,"차고 · "+nameplate,-price,next.cash])
		if not book.save(next,{"kind":"vehicle","id":k,"by":pn} if price else {}):
			game.save_error = true
			game.village.offer(pn,"저장하지 못해 주문을 취소했어요")
			return
	if shade!=previous:
		game.village.vehicle_colors = book.data.vehicle_colors
		game.village.send_colors()
	purchases = kinds[0]
	revisions[bay] = (revisions[bay]+1)%1000000
	cooldown_until[bay] = town_time()+0.78
	bring_out(bay,k)
	if shade!=previous:
		paint_bays()
	if ticket>=0:
		game.shifts.save_current(game)
	if price:
		game.sync_book(1)
	latch(pn)
	game.village.offer(pn,("A" if bay==0 else "B")+"칸에 "+nameplate+" · "+Fleet.FINISHES[shade]+" 준비 완료",true)

func pack_extra(f: PackedFloat32Array):
	if game.hub:
		pack_freight(f)
		return
	# A walking resident stays within 1.4 m of the doorstep. Two signed
	# offsets at 1/256 m use 19 bits, inside the state receiver's limit.
	f.append_array([rigs[Fleet.FIRST].kind+32*rigs[Fleet.FIRST+1].kind,revisions[0],revisions[1],purchases&65535,purchases>>16])
	for r in residents:
		var d := r.position-r.origin
		f.append(clampi(roundi(d.x*256)+512,0,1023)+1024*clampi(roundi(d.z*256)+256,0,511))
	for j in 2:
		f.append_array([seated[j]%100000,seated[j]/100000,seat_index[j]])
	pack_freight(f)

func unpack(f: PackedFloat32Array):
	if game.hub:
		unpack_freight(f)
		super.unpack(f)
		return
	# Choose the matching machinery before interpreting the rig-specific fields.
	var k := TRADE_OFFSET
	var codeword := int(f[k])
	var saved := Fleet.clean([int(f[k+3])+65536*int(f[k+4]),codeword&31,(codeword>>5)&31])
	if saved.is_empty():
		return
	purchases = saved[0]
	for bay in 2:
		var model: int = saved[bay+1]
		var serial := int(f[k+1+bay])
		if rigs[Fleet.FIRST+bay].kind!=model or revisions[bay]!=serial:
			bring_out(bay,model)
			snap = true
			revisions[bay] = serial
	unpack_freight(f)
	super.unpack(f)

func restore_extra(f: PackedFloat32Array,k: int):
	if game.hub:
		return
	k += 5
	for r in residents:
		var raw := int(f[k])
		var target := r.origin+at(((raw&1023)-512)/256.0,(((raw>>10)&511)-256)/256.0)
		if distance(target,r.origin)<2.1:
			r.position = target
		k += 1
	for j in 2:
		seated[j] = int(f[k])+int(f[k+1])*100000
		seat_index[j] = clampi(int(f[k+2]),-1,1)
		k += 3
