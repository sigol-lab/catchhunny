extends "res://jobs/free_drive.gd"
## The authoritative travel leg. The same rigid cases go from the equipment
## counter to an identified vehicle and eventually onto the receiving mat.
const Roads = preload("res://village/addresses.gd")
const Art = preload("res://village/landscape.gd")
# The satellite only owns its hire vehicles and two cases. Public vehicles,
# residents, user buildings and common cargo live on the main street.
var FIRST_KIT := 5
var HIRES := 10
# Value 15 in a four-bit car slot means a previous shift left this rig on
# the job with a load. A new delivery is then an independent support car.
const STAGED := 14
const RESUME := 100
const RIG_WORDS := 120
const TRADE_OFFSET := FIRST+HEADER+RIG_WORDS+7*GOODS_SIZE
var manifest_offset := TRADE_OFFSET+5+Art.T.FOLK.size()+6
var art := Art.new()
var ticket := -1
var version := 0
var drivers := [-1,-1]
var issued := [false,false]
var loan_nodes := []
var muted := []
var loan_models := []
var loan_rev := 0
var signs := []
var intake: Label3D
# Two pins can refer to the very same position. Automatic navigation
# may release its own pin only, including after a call or a map click.
var goal_generation := 0
var goal := Vector3.INF:
	set(value):
		goal_generation += 1
		goal = value
var ready_for_work := false
var path := preload("res://village/itinerary.gd").new()
var braking := 0.0
var datum := Vector3.ZERO
# Per required model, remember the first vehicle handed over. Its job
# chassis drives the same load until this ticket is closed.
var transfers := [-1,-1]
var working := {}

func map_point(where: Vector3) -> Vector2:
	return flat(where+datum)

func road_body(r: Rig) -> Node3D:
	return working.get(r.machine_id,r)

func road_speed(r: Rig) -> float:
	var body := road_body(r)
	return game.speed if body==game.truck else body.speed

func road_pilot(r: Rig) -> int:
	var body := road_body(r)
	return game.driver if body==game.truck else body.pilot

func mute_vehicle(index: int):
	if not vehicle_parts.has(index) or not rigs[index].available:
		return
	rigs[index].available = false
	if rigs[index].contacts.guard:
		rigs[index].contacts.guard.collision_layer = 0
	for node in vehicle_parts[index]:
		if not is_instance_valid(node):
			continue
		muted.append([node,node.visible,node.collision_layer if node is CollisionObject3D else 0])
		node.hide()
		if node is CollisionObject3D:
			node.collision_layer = 0

func restore_vehicles():
	working.clear()
	for r in rigs:
		r.available = true
		if r.contacts.guard:
			r.contacts.guard.collision_layer = r.contacts.TOOL_LAYER
	for row in muted:
		if not is_instance_valid(row[0]):
			continue
		row[0].visible = row[1]
		if row[0] is CollisionObject3D:
			row[0].collision_layer = row[2]
	muted.clear()

func job_id() -> int:
	return ticket%RESUME if ticket>=0 else -1

func kits() -> Array:
	return Roads.kits(job_id()) if ticket>=0 else []

func models() -> Array:
	return Roads.vehicles(job_id()) if ticket>=0 else []

func bay_for(k: int) -> Vector3:
	var bay := 1-k if game.hub and models().size()==1 else k
	return depot_point()+at((2*bay-1)*4.891,-1.607)

func depot_point() -> Vector3:
	return Art.T.point(art.belt.depot_at)-datum

func counter() -> Vector3:
	return depot_point()+at(3.655 if game.hub else 0.0,6.64)

func gate() -> Vector3:
	return Art.T.point(Roads.gate(job_id()))-datum

func check_in() -> Vector3:
	return gate()+at(0,3.204)

func case_spot(k: int) -> Vector3:
	return depot_point()+at((k*2-1)*1.151,1.447 if game.hub else 3.957)

func setup_freight():
	for k in 2:
		var j := item(case_spot(k),Vector3(0.742,0.611,0.612),11.0+2*k,"","",STOWED)
		var body: Node3D = skin[j]
		var tint: String = ["e98346","358eaf"][k]
		box(body,Vector3.ZERO,dims[j],tint,0.093)
		box(body,Vector3.UP*0.129,Vector3(0.773,0.053,0.644),INK)
		for s in [-1,1]:
			box(body,Vector3(s*0.258,0.1,0),Vector3(0.077,0.235,0.651),OAT)
			box(body,Vector3(s*0.118,0.355,0),Vector3(0.061,0.132,0.081),INK)
		box(body,Vector3.UP*0.4,Vector3(0.284,0.061,0.086),INK)
		var t := sign_at(body,Vector3.UP*0.734,"",tint,0.0059)
		t.visibility_range_begin = 2.7
		t.visibility_range_begin_margin = 0.15
		t.visibility_range_end = 12.5
		signs.append(t)
	intake = sign_at(self,Vector3.ZERO,"",SEA,0.007)
	# The chase camera crosses this floating label a few metres after the cab.
	intake.visibility_range_begin = 4.4
	intake.visibility_range_begin_margin = 0.2
	intake.visibility_range_end = 25.0
	intake.hide()

func new_ticket(next: int):
	if ticket==next:
		return
	ticket = next
	goal = Vector3.INF
	braking = 0.0
	ready_for_work = false
	transfers = [-1,-1]
	drivers = [-1,-1]
	issued = [false,false]
	art.belt.activate(job_id())
	for k in 2:
		var j := FIRST_KIT+k
		amount[j] = 0.0
		if k<kits().size():
			return_item(j)
			signs[k].text = ("B  ·  " if game.hub else "A  ·  ")+kits()[k]
		else:
			store(j)
	intake.visible = ticket>=0
	if ticket>=0:
		intake.position = check_in()+Vector3.UP*1.664
	update_placards()

func update_placards():
	for k in 2:
		var tag: Label3D = art.belt.labels[k]
		var need := k<models().size()
		if k==1 and can_add_spare():
			tag.visible = true
			tag.text = ("B  " if game.hub else "A  ")+Rig.NAMES[models()[0]]+"  ·  추가 대여"
			continue
		tag.visible = need and (loan_models.size()<models().size() or loan_models[k]!=models()[k])
		if need:
			tag.text = ("B  " if game.hub else "A  ")+Rig.NAMES[models()[k]]+"  ·  대여"

func assign(next: int):
	if ticket>=0 or not Roads.LOTS.has(next%RESUME):
		return
	version = (version+1)%900000
	new_ticket(next)
	game.shifts.save_current(game)
	for p in 2:
		game.village.offer(p,"약속했어요  ·  "+Roads.address(job_id())+"    "+("바로 출발해도 돼요  ·  대여는 선택" if kits() else "먼저 도착하면 바로 시작해요"),true)
	latch()

func cancel_reason() -> String:
	for k in 2:
		if hand[k]>=FIRST_KIT:
			return "들고 있는 장비부터 내려 주세요"
	return ""

func end_trip():
	if not game.shifts.remove_outbound(game):
		return
	version = (version+1)%900000
	new_ticket(-1)
	for p in 2:
		game.village.offer(p,"장비 반납 완료  ·  대여 차량은 다음 대여 전까지 이용할 수 있어요",true)

func close_to_counter(pn: int) -> bool:
	var delta := here(pn)-counter()
	return (absf(delta.x)<1.279 if game.hub else absf(delta.x)<2.36) and delta.z<0.25 and delta.z> -1.773 and not vehicle(pn) and hand[pn]<0 and game.hit[pn]<0.1

func can_add_spare() -> bool:
	# Keep the first vehicle, its pilot and any hydraulic load in place.
	# The unused second bay can supply a matching relief vehicle.
	return game.street_plot and models().size()==1 and rigs.size()==HIRES+1 and loan_models==models() and drivers.has(HIRES)

func bay_obstruction(k: int,keep_hires: bool) -> String:
	var spot := bay_for(k)
	var other = game.roster.opposite(game)
	if other:
		var street = other.street()
		var offset: Vector3 = spot+datum-street.datum
		for r in street.rigs:
			var body: Node3D = street.road_body(r)
			var gap := (body.position-offset).abs()
			var radius: float = r.spec[1]*0.5
			if (gap.x<2.41+radius and gap.z<5.46+radius) or (r.trail and r.trail.position.distance_to(offset)<6.4):
				return "다른 의뢰의 차가 있어요  ·  대여 칸을 비워 주세요"
		for j in street.goods.size():
			var gap: Vector3 = (street.goods[j].position-offset).abs()
			if street.state[j]!=STOWED and gap.x<2.87 and gap.z<5.2:
				return "다른 의뢰의 짐이 대여 칸에 있어요"
	var box_area := Rect2(flat(spot)-Vector2(2.513,4.561),Vector2(5.026,10.994))
	for pn in 2:
		if box_area.has_point(flat(here(pn))):
			return "대여 칸에 사람이 있어요"
	for r in rigs:
		if r.machine_id>=HIRES and not keep_hires:
			continue
		var body := road_body(r)
		var trailer = r.trail if body==game.truck else body.trail
		if box_area.grow(r.spec[1]*0.5).has_point(flat(body.position)) or (trailer and box_area.grow(2).has_point(flat(trailer.position))):
			return "대여 칸의 차를 먼저 옮겨 주세요"
	for j in goods.size():
		if state[j]!=STOWED and box_area.grow(0.41).has_point(flat(goods[j].position)):
			return "대여 칸에 놓인 짐을 치워 주세요"
	return ""

func clear_for_rental() -> String:
	if can_add_spare():
		return bay_obstruction(1,true)
	for n in range(HIRES,rigs.size()):
		var r := rigs[n]
		if r.pilot>=0 or r.rider>=0 or absf(r.speed)>0.09 or r.dynamics.engaged() or r.operating or r.pinned or r.snare>=0 or (r.tool and r.tool.raised()):
			return "이전 대여 차를 세우고 장치를 접어 주세요"
		if not r.available or drivers.has(n):
			return "출동 중인 대여 차예요  ·  창고에서 R로 장비를 회수할 수 있어요"
		if owner_id.has(n):
			return "이전 대여 차의 짐부터 내려 주세요"
	for k in models().size():
		var reason := bay_obstruction(k,false)
		if reason:
			return reason
	return ""

func rent(pn: int):
	if not models():
		game.village.offer(pn,"의뢰를 받으면 여기서 차량을 빌릴 수 있어요")
		return
	var reason := clear_for_rental()
	if reason:
		game.village.offer(pn,reason)
		return
	loan_rev = (loan_rev+1)%900000
	if can_add_spare():
		add_spare()
		latch(pn)
		game.village.offer(pn,("왼쪽" if game.hub else "오른쪽")+" 칸에 지원 차량을 준비했어요",true)
		return
	build_loans(models())
	latch(pn)
	for p in 2:
		game.village.offer(p,"업무 차량 대여 완료  ·  "+Roads.list_text(job_id()),true)

func add_spare():
	var first := get_child_count()
	loan_models.append(loan_models[0])
	var r := spawn(loan_models[1],bay_for(1))
	game.detail_ranges(r)
	r.force_update_transform()
	for i in range(first,get_child_count()):
		loan_nodes.append(get_child(i))
	update_placards()

func build_loans(specs: Array):
	# Hooks, tractor trailers and lamps can be siblings of the chassis.
	for n in loan_nodes:
		if is_instance_valid(n):
			n.free()
	loan_nodes.clear()
	rigs.resize(HIRES)
	loan_models = specs.duplicate()
	var first := get_child_count()
	for k in specs.size():
		var rig := spawn(specs[k],bay_for(k))
		game.detail_ranges(rig)
		rig.force_update_transform()
	for j in range(first,get_child_count()):
		loan_nodes.append(get_child(j))
	update_placards()
	snap = true

func can_carry(pn: int,j: int) -> bool:
	if state[j]==CARGO and absf(road_speed(rigs[owner_id[j]]))>0.44:
		return false
	return super.can_carry(pn,j)

func can_grip(r: Rig,j: int) -> bool:
	return j<FIRST_KIT and super.can_grip(r,j)

func tool_load(j: int) -> bool:
	return j<FIRST_KIT

func slot_pose(r: Rig,idx: int,j: int) -> Transform3D:
	if j<FIRST_KIT:
		return super.slot_pose(r,idx,j)
	# Two lockable panniers fit the tool carrier even on a machine with no
	# normal cargo bed. The hook, trailer and bucket remain free for work.
	var side := -1 if idx==6 else 1
	var x: float = side*(r.spec[0]*0.5+0.128)
	var z: float = r.spec[1]*0.29
	var y := 0.917+0.063*sin(r.sway_clock*2.0)*minf(1.0,absf(r.speed)*0.128)
	return road_body(r).transform.translated_local(at(x,z,y))

func invalidate(k: int):
	drivers[k] = -1
	issued[k] = false
	amount[FIRST_KIT+k] = 0

func return_item(j: int):
	if j<FIRST_KIT:
		super.return_item(j)
		return
	var k := j-FIRST_KIT
	invalidate(k)
	start_pose[j] = Transform3D(Basis.IDENTITY,case_spot(k)+Vector3.UP*(dims[j].y*0.5+0.062))
	super.return_item(j)

func required_kind(k: int) -> int:
	return models()[mini(k,models().size()-1)]

func fits(k: int,r: Rig) -> bool:
	if r.home_space or r.kind!=required_kind(k):
		return false
	if kits().size()<2 or drivers[1-k]<0:
		return true
	return models().size()==1 or drivers[1-k]!=r.machine_id

func load_case(pn: int,j: int) -> bool:
	var k := j-FIRST_KIT
	var pick: Rig
	var best := 3.171
	var found_wrong := false
	for r in rigs:
		if absf(road_speed(r))>0.29:
			continue
		var body := road_body(r)
		var rel := Space.local(self,body,here(pn))
		var gap := Vector2(maxf(0,absf(rel.x)-r.spec[0]*0.5),maxf(0,absf(rel.z)-r.spec[1]*0.5))
		if gap.length()>1.8 or rel.z< -0.95 or not clear_path(here(pn),body.position):
			continue
		if not fits(k,r):
			found_wrong = true
			continue
		var d := distance(here(pn),body.position+body.basis.z*r.spec[1]*0.253)
		if d<best:
			best = d
			pick = r
	if not pick:
		if found_wrong:
			game.village.offer(pn,kits()[k]+"  ·  "+Rig.NAMES[required_kind(k)]+"에 실어 주세요"+("  (한 대에 하나씩)" if models().size()==2 else ""))
		return false
	var apron := flat(road_body(pick).position-depot_point()).abs()-Roads.HUB*0.5
	if drivers[k]!=pick.machine_id:
		if apron.x>=3 or apron.y>=3:
			game.village.offer(pn,"창고에서 출발한 차에 다시 실어 주세요")
			return false
		invalidate(k)
	if not issued[k] and apron.x<3 and apron.y<3:
		issued[k] = true
	if not issued[k]:
		game.village.offer(pn,"출동 창고에서 장비를 실어 주세요")
		return false
	drivers[k] = pick.machine_id
	update_placards()
	attach_case(pn,k,pick,Space.local(self,road_body(pick),here(pn)).x<0)
	game.village.offer(pn,kits()[k]+" 고정  ·  "+Rig.NAMES[pick.kind],true)
	return true

func attach_case(pn: int,k: int,pick: Rig,left: bool):
	var j := FIRST_KIT+k
	var other := FIRST_KIT+1-k
	if owner_id[other]==pick.machine_id:
		left = slot[other]!=6
	var idx := 6 if left else 7
	pin(j,CARGO,slot_pose(pick,idx,j))
	owner_id[j] = pick.machine_id
	slot[j] = idx
	latch(pn)

func delivered(k: int) -> bool:
	return state[FIRST_KIT+k]==FIXED

func at_lot(p: Vector3) -> bool:
	var offset := p-gate()
	return absf(offset.x)<9.2 and offset.z>3.182 and offset.z<16.654

func other_load(id: int) -> bool:
	for j in FIRST_KIT:
		if owner_id[j]==id:
			return true
	return false

# A town chassis is still fully usable inside the lot. Its partner may be
# occupied, on a hook, secured to a deck, or the other end of a cable. Their
# ids belong to the town, so do not exchange just one half for a job rig.
static func free_chassis(r: Rig) -> bool:
	if r.home_space: return false
	if r.axles and r.axles.trailer>=0: return false
	if r.site and r.site.game.get("life") and r.site==r.site.game.street() and r.site.game.life.haul.aboard(r.machine_id): return false
	if r.dynamics.engaged() or r.controls_cab.raised or r.pinned or r.operating or r.snare>=0 or r.pusher>=0 or r.helper>=0:
		return false
	return not (r.tool and r.tool.raised()) and not (r.kind==Rig.TOW and r.attached)

func pending_kit(id: int) -> bool:
	for k in 2:
		if drivers[k]==id and not delivered(k): return true
	return false

func parked_at_gate(k: int) -> bool:
	var id: int = drivers[k]
	if id<0 or id>=rigs.size():
		return false
	var r := rigs[id]
	var body := road_body(r)
	if r.kind!=required_kind(k) or not at_lot(body.position) or other_load(id) or absf(road_speed(r))>=0.24:
		return false
	return body==game.truck or free_chassis(body)

func travelled(k: int) -> bool:
	return issued[k] and amount[FIRST_KIT+k]>=minf(32.0,distance(depot_point(),check_in())*0.48)

func drop(pn: int,j: int) -> bool:
	if j<FIRST_KIT:
		return super.drop(pn,j)
	var k := j-FIRST_KIT
	if minf(distance(here(pn),check_in()),distance(goods[j].position,check_in()))<2.132:
		if drivers[k]>=0 and other_load(drivers[k]):
			game.village.offer(pn,"작업 차량에 실린 일반 짐부터 내려 주세요")
		elif not travelled(k) or not parked_at_gate(k):
			game.village.offer(pn,"장비를 실어 온 차를 입구 주차 칸에 세워 주세요" if travelled(k) else "창고에서 차에 장비를 싣고 직접 운전해 와야 해요")
		else:
			pin(j,FIXED,Transform3D(Basis.IDENTITY,check_in()+at((k*2-1)*0.989,-0.992,0.365)))
			var which := mini(k,models().size()-1)
			if transfers[which]<0:
				transfers[which] = drivers[k]
			latch(pn)
			game.village.offer(pn,kits()[k]+"  ·  인계 완료",true)
			return true
	return load_case(pn,j)

func has_manifest() -> bool:
	for k in kits().size():
		if not travelled(k) or not parked_at_gate(k) or not delivered(k):
			return false
	return ticket>=0

func supplied() -> bool:
	for k in kits().size():
		if not delivered(k) or not travelled(k):
			return false
	return ticket>=0

func met(pn: int) -> bool:
	var where := here(pn)-gate()
	if game.hit[pn]>=0.15 or game.playtime.passenger(pn):
		return false
	if vehicle(pn) or (game.roster.opposite(game) and game.roster.opposite(game).seat[pn]):
		return absf(where.x)<8.74 and where.z>=0 and where.z<4.43
	return here(pn).y<0.54 and ((hand[pn]<0 and distance(here(pn),check_in())<3.296) or (absf(where.x)<7.1 and where.z>=0 and where.z<1.55))

func travel_tick(dt: float):
	if ticket<0:
		return
	for k in kits().size():
		var j := FIRST_KIT+k
		var id: int = drivers[k]
		if id<0:
			continue
		if id>=rigs.size() or rigs[id].kind!=required_kind(k):
			invalidate(k)
			if delivered(k):
				return_item(j)
			continue
		var car := rigs[id]
		if delivered(k):
			var which := mini(k,models().size()-1)
			if transfers[which]<0 and parked_at_gate(k):
				transfers[which] = id
		if state[j]==CARGO and owner_id[j]==id and road_pilot(car)>=0 and issued[k]:
			amount[j] = minf(5000,amount[j]+minf(24,absf(road_speed(car)))*dt)
	if game.street_plot:
		return
	if met(0) or met(1):
		braking += dt
		var other = game.roster.opposite(game)
		if ((vehicle(0) or (other and other.seat[0])) and met(0)) or ((vehicle(1) or (other and other.seat[1])) and met(1)):
			braking = 0.5
	else:
		braking = 0
	ready_for_work = braking>=0.44

func freight_action(pn: int,key: String) -> bool:
	if key=="grab" and close_to_counter(pn) and nearest(pn)<0:
		rent(pn)
		return true
	return false

# A case lost by an older host can be hundreds of metres from its truck.
# Only recover loose, unclaimed freight with a recorded journey, while
# its own vehicle is parked here. This never hands in or issues a case.
func recoverable_case(pn: int) -> int:
	if ticket<0 or game.seat[pn] or hand[pn]>=0 or pushing[pn]>=0:
		return -1
	if game.playtime.seated(game,pn) or game.holding_work(pn) or game.with_pet(pn):
		return -1
	if distance(here(pn),check_in())>=2.132 or absf(here(pn).y-check_in().y)>0.65:
		return -1
	for k in kits().size():
		var j := FIRST_KIT+k
		if state[j]==LOOSE and not hand.has(j) and travelled(k) and parked_at_gate(k):
			return k
	return -1

func recover(pn: int):
	var lost := recoverable_case(pn)
	if lost>=0:
		attach_case(pn,lost,rigs[drivers[lost]],lost==0)
		game.village.offer(pn,kits()[lost]+"  ·  운반해 온 차량에 다시 고정했어요",true)
		return
	if close_to_counter(pn) and ticket>=0:
		var returned := false
		for k in kits().size():
			var j := FIRST_KIT+k
			if not hand.has(j) and state[j] in [RACK,LOOSE]:
				return_item(j)
				returned = true
		if returned:
			game.village.offer(pn,"흩어진 장비를 창고로 회수했어요",true)
			return
	super.recover(pn)

func road_surface(pos: Vector3) -> int:
	var cover := art.surfaces.runs.coverage(map_point(pos))
	if cover>=.5: return 0
	return 1 if cover<=-.5 else 2

func traction(r: Rig) -> float:
	# One travel gear for every road. Hills, tyre pressure and weather
	# affect acceleration in Rig.steer. Actual mud and damage still cost power.
	if r.kind in [Rig.TROLLEY,Rig.SKATE] or r.operating or r.blade_down or r.pinned:
		return 1.0
	var p := map_point(r.position)
	var base: float = r.spec[2]
	var cruise := minf(17.6,9.9+base*.73)
	var road := absf(art.surfaces.runs.coverage(p))
	if road>=1.: return cruise/base
	var field := maxf(base,5.731)
	if Roads.Coast.Country.in_country(p):
		var grade := maxf(0.,-r.basis.z.y*signf(r.speed))
		field = maxf(base*.79,4.84)*(1.-clampf(grade*.68,0.,.38))
	return lerpf(field,cruise,road)/base

func pack_rigs(f: PackedFloat32Array):
	# The eight public runabouts have no boom, winch, bucket or trailer.
	# Their six unused floats make room for the two contractual vehicles,
	# both cases and the manifest without changing the datagram size.
	var start := f.size()
	for i in rigs.size():
		rigs[i].pack(f,not game.hub and i<8)
	f.resize(start+RIG_WORDS)

func rig_words() -> int:
	return RIG_WORDS

func unpack_rigs(f: PackedFloat32Array,k: int) -> int:
	var end := k+RIG_WORDS
	for i in rigs.size():
		var compact: bool = not game.hub and i<8
		rigs[i].unpack(f,k,snap,compact)
		k += 8 if compact else Rig.SIZE
	return end

func confirmed_transfer(k: int) -> int:
	# A case put down this tick can reserve a vehicle before the switch.
	# Only transmit active job assignments in the independent town stream.
	var id: int = transfers[k]
	if id<0 or id==STAGED or not game.street_plot or working.has(id): return id
	return -1

func pack_freight(f: PackedFloat32Array):
	# Preserve the depot used for this visit even when the last legacy
	# decoration over the original plot has been put in storage.
	var n := (1<<10) if art.belt.depot_at==Roads.ANNEX else 0
	for k in loan_models.size():
		n |= (loan_models[k]+1)<<(5*k)
	var paired: int = drivers[0]+1+16*(drivers[1]+1)
	var progress: int = int(issued[0])+int(issued[1])*2+4*(confirmed_transfer(0)+1)+64*(confirmed_transfer(1)+1)
	if game.street_plot and game.parked_town==self:
		progress |= (game.visit.waiting_for+1)<<10
	f.append_array([ticket,version,n,loan_rev,paired,progress])

func unpack_freight(f: PackedFloat32Array):
	var k := manifest_offset
	var choice := int(f[k])
	if choice!= -1 and (choice<0 or choice>=RESUME+Roads.M.TITLE.size() or not Roads.LOTS.has(choice%RESUME)):
		return
	version = int(f[k+1])
	var codeword := int(f[k+2])
	var depot := Roads.ANNEX if codeword&(1<<10) else Roads.OFFICE
	if depot!=art.belt.depot_at:
		art.belt.locate_depot(depot)
	if ticket!=choice:
		new_ticket(choice)
	var hired := []
	for i in 2:
		var model := ((codeword>>(5*i))&31)-1
		if model<0:
			break
		if model>=Rig.DATA.size() or model in [Rig.BOAT,Rig.TROLLEY,Rig.SKATE]:
			return
		hired.append(model)
	if loan_rev!=int(f[k+3]) or loan_models!=hired:
		loan_rev = int(f[k+3])
		if game.street_plot and hired.size()==2 and hired[0]==hired[1] and loan_models==[hired[0]]:
			add_spare()
		else:
			build_loans(hired)
	for i in 2:
		drivers[i] = clampi(((int(f[k+4])>>(4*i))&15)-1,-1,rigs.size()-1)
		issued[i] = bool(int(f[k+5])&(1<<i))
		var index := ((int(f[k+5])>>(2+4*i))&15)-1
		transfers[i] = index if index==STAGED or index<rigs.size() else -1
	if game.parked_town==self:
		update_placards()
		game.visit.waiting_for = clampi((int(f[k+5])>>10)-1,-1,1)

func needs_pickup(pn: int) -> bool:
	if ticket<0 or kits().is_empty():
		return false
	var car = game.mounted_body(pn) if game.seat[pn] else null
	var held: int = hand[pn]-FIRST_KIT
	if held>=0 and travelled(held) and parked_at_gate(held):
		return false
	for k in kits().size():
		var id := owner_id[FIRST_KIT+k]
		if car and id>=0 and road_body(rigs[id])==car:
			return false
		if not car and held<0 and not delivered(k) and travelled(k) and parked_at_gate(k) and distance(here(pn),check_in())<22:
			return false
	for k in kits().size():
		if not delivered(k) and state[FIRST_KIT+k]!=CARGO:
			if travelled(k) and parked_at_gate(k):
				continue
			return true
	return false

func dispatch_hint(pn: int) -> String:
	var kit: int = hand[pn]-FIRST_KIT
	var at_counter := close_to_counter(pn)
	if ticket<0:
		return "출동 창고   ·   주민에게 의뢰를 받아요" if at_counter else ""
	if vehicle(pn):
		return ""
	if kit>=0:
		if distance(here(pn),check_in())<4.12:
			return "장비 인계   ·   좌클릭  "+kits()[kit]+" 내려놓기"
		return kits()[kit]+"    ·    "+Rig.NAMES[required_kind(kit)]+" 옆에서 좌클릭"
	var lost := recoverable_case(pn)
	if lost>=0:
		return "R  "+kits()[lost]+" 차량으로 회수"
	var j := nearest(pn)
	if j>=FIRST_KIT:
		return "좌클릭   "+kits()[j-FIRST_KIT]+(" 내리기" if state[j]==CARGO else " 챙기기")
	if at_counter and can_add_spare():
		return "출동 창고   ·   좌클릭  지원 차량 추가 대여    R  장비 회수"
	if at_counter and models() and (drivers.has(HIRES) or drivers.has(HIRES+1)):
		return "업무 차량 대여 중   ·   R  흩어진 장비 회수"
	if at_counter and models():
		return ("창고 B" if game.hub else "창고 A")+"   ·   좌클릭  업무 차량 "+("다시 대여" if loan_models==models() else "무료 대여")+"    R  장비 회수"
	if distance(here(pn),check_in())<6.1:
		if supplied():
			return "마을길   ·   자유롭게 출입" if game.street_plot else "입구 발판을 지나 현장으로"
		return "현장 입구   ·   먼저 작업하거나 장비를 내려 주세요"
	return ""

func arrival_caption() -> String:
	if supplied():
		return "현장 입구" if game.street_plot else "먼저 들어가세요"
	var count := 0
	for k in kits().size():
		count += int(delivered(k))
	return "선택 장비   %d / %d"%[count,kits().size()]

func update_street():
	var pn: int = game.my
	if ticket>=0:
		intake.text = arrival_caption()
	if goal.is_finite() and distance(here(pn)+datum,goal)<(7.54 if goal==depot_point()+datum or game.seat[pn] else 2.14):
		var home_game = game.hub if game.hub else game
		# The assisting pin follows its own completion rules. Clearing it
		# here would also discard the destination saved before the detour.
		if not is_instance_valid(home_game.life.radio) or not home_game.life.radio.owns_route(self):
			goal = Vector3.INF
	path.update(self,pn)
