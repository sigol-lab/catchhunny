extends "res://jobs/field.gd"
const Art = preload("res://village/landscape.gd")
const District = preload("res://village/district.gd")
const Resident = preload("res://village/resident.gd")
const L = preload("res://village/layout.gd")
const D = L.Town
const C = L.C
var art := Art.new()
var avenue := District.new()
var residents: Array[Resident] = []
var seated := [-1,-1]
var seat_index := [0,0]
var supports := [[],[]]
var stall := D.point(Art.STALL)
var goal := Vector3.INF
var compass: Label3D

func setup():
	alt = false
	controls = "F 대화·잡기    E 타기    U 꾸미기    N 지도"
	game.village.prepare(game)
	art.build(self)
	add_child(avenue)
	avenue.setup(self,art)
	for j in D.FOLK.size():
		var friend := Resident.new()
		add_child(friend)
		friend.create(self,j)
		residents.append(friend)
		pins.append([friend.origin,friend.friend_name,D.HUES[D.FOLK[j][3]]])
	var memo: Dictionary = game.village.parking
	for p in Art.PARK:
		var car := spawn(p[0],at(p[1],p[2]),p[3])
		if memo:
			car.transform = memo.cars[car.machine_id]
			car.target_pose = car.transform
	for j in 3:
		item(at(8.51+j*0.994,5.456),Vector3(0.727,0.713,0.692),7+j*2,PALETTE[j],"",RACK)
	pair_start(D.PLAZA,0.964)
	if memo and game.my==0:
		for i in 2:
			var dest: Vector3 = memo.crew[i]
			dest.y = 0.093
			for j in 31:
				var p := dest+Vector3.BACK.rotated(Vector3.UP,TAU*j/7)*(0.186*j)
				if game.bounds.grow(-0.56).has_point(flat(p)) and game.clear_pose(actor(i),Transform3D(actor(i).basis,p)):
					actor(i).position = p
					break
	compass = sign_at(self,Vector3.ZERO,"◇","316b74",0.0088)
	compass.visibility_range_end = 0
	compass.no_depth_test = true
	compass.hide()

func leave():
	if game.my==0 and game.started:
		var cars := []
		for r in rigs:
			cars.append(r.transform)
		game.village.parking = {"cars":cars,"crew":[here(0),here(1)]}
	avenue.daylight(0,true)
	super.leave()

func redraw_area(before: Array,after: Array):
	avenue.rebuild(before,after)

func occupied(id: int) -> bool:
	return id in seated

func nearby_resident(pn: int) -> int:
	if vehicle(pn) or seated[pn]>=0 or hand[pn]>=0 or game.hit[pn]>0.1 or pushing[pn]>=0:
		return -1
	for j in residents.size():
		var anchor := residents[j].position
		if here(pn).distance_to(anchor)<D.TALK and clear_path(here(pn),anchor):
			return j
	return -1

func near_arcade(pn: int) -> bool:
	return not vehicle(pn) and seated[pn]<0 and hand[pn]<0 and distance(here(pn),stall)<3.51

func find_seat(pn: int) -> Array:
	var nearby: Array = game.village.index.nearby(flat(here(pn)))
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
			var a := sin(game.elapsed*2.062)*0.299
			p = at(s*0.686,-2.16*sin(a),2.58-2.16*cos(a))
		45:
			p = at(0,-1.662,0.591)
			pose = pose.rotated_local(Vector3.UP,-s*PI/2)
		62: p.z = 0.296
		75: p = at(s*0.532,0.16,0.403)
		76: p = at(0,0.289,0.261)
	return pose.translated_local(p)

func stand(pn: int):
	if seated[pn]<0:
		return
	seated[pn] = -1
	supports[pn] = []
	var body := actor(pn)
	body.collision_layer = 8
	var src := body.position
	src.y = 0.102
	for length in [0.95,1.32,2.013,2.88,3.526,4.125]:
		for j in 12:
			var p: Vector3 = src+body.basis.z.rotated(Vector3.UP,j*PI/6)*length
			if game.bounds.grow(-0.48).has_point(flat(p)) and game.clear_pose(body,Transform3D(body.basis,p)):
				body.position = p
				return
	body.position = D.PLAZA+at(game.SIDES[pn],0,0.11)

func custom(pn: int,key: String) -> bool:
	if seated[pn]>=0:
		if key in ["grab","ride","jump"]:
			stand(pn)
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
	for r in residents:
		r.live(game.elapsed,dt)
	for pn in 2:
		if game.votes[pn]>=0 and nearby_resident(pn)!=D.resident(game.votes[pn]%100):
			game.votes[pn] = -1

func animate(dt: float):
	super.animate(dt)
	avenue.spin_now(dt)
	var me: int = game.my
	if game.guest_view and game.my==1:
		for r in residents:
			r.live(game.elapsed,dt)
	compass.visible = goal.is_finite()
	if compass.visible:
		var gap := goal-here(me)
		if gap.length()<2.1:
			goal = Vector3.INF
			compass.hide()
		else:
			compass.position = goal+Vector3.UP*4.26
			compass.text = "◆ %d m"%roundi(gap.length())
			compass.pixel_size = clampf(gap.length()*0.00079,0.0073,0.28)

func tally(pn: int) -> String:
	if vehicle(pn):
		return "%s · %d km/h"%[D.district(here(pn)),roundi(absf(vehicle(pn).speed)*3.6)]
	if seated[pn]>=0:
		return "잠깐 쉬어 가기"
	var j := nearby_resident(pn)
	if j>=0:
		return D.FOLK[j][0]+"  ·  좌클릭으로 대화"
	if near_arcade(pn):
		return "별밤 오락실  ·  좌클릭"
	if nearest_rig(pn):
		return "E  타기"
	if not find_seat(pn).is_empty():
		return "좌클릭  앉기"
	return D.district(here(pn))

func pack_extra(f: PackedFloat32Array):
	for r in residents:
		f.append_array([r.position.x,r.position.z])
	for j in 2:
		f.append_array([seated[j]%100000,seated[j]/100000,seat_index[j]])

func restore_extra(f: PackedFloat32Array,k: int):
	for r in residents:
		var target := at(f[k],f[k+1])
		if distance(target,r.origin)<2.1:
			r.position = target
		k += 2
	for j in 2:
		seated[j] = int(f[k])+int(f[k+1])*100000
		seat_index[j] = clampi(int(f[k+2]),-1,1)
		k += 3
