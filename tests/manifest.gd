extends SceneTree
## Focus on shortcuts, duplicate equipment and old user layouts. The two
## longer road tests cover actual throttle input and the network crossing.
const D = preload("res://tests/drive_steps.gd")
const R = D.R
const L = preload("res://village/layout.gd")
var g := preload("res://net/session.gd").new()
var s
var errors := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,msg: String):
	if not ok:
		print("FAIL ",msg)
		errors += 1

func cancel():
	g.decide(1,"vote41")
	g.decide(0,"vote41")

func desk(pn:=0):
	D.stand(g,pn,s.counter()-Vector3.BACK*0.776)

func pick(k: int):
	s.cooldown[k] = 0
	D.stand(g,k,s.case_spot(k)-Vector3.BACK*0.817)
	g.decide(k,"grab")
	check(s.hand[k]==s.FIRST_KIT+k,"pick case "+str(k))

func beside(k: int,index: int):
	var car = s.rigs[index]
	D.stand(g,k,car.to_global(Vector3((k*2-1)*(car.spec[0]*0.5+0.714),0,car.spec[1]*0.25)))

func wrong_vehicle():
	D.ask(g,0)
	desk()
	D.stand(g,1,s.bay_for(0))
	g.decide(0,"grab")
	check(s.rigs.size()==10,"no lending onto a player")
	D.stand(g,1,s.counter()+Vector3.RIGHT*3)
	pick(0)
	cancel()
	check(s.ticket==0 and s.hand[0]==5 and g.book.data.has("outbound"),"do not confiscate held equipment")
	var fork = s.rigs[8]
	var owned = s.rigs[9]
	var old: Transform3D = fork.transform
	fork.position = s.bay_for(0)
	fork.force_update_transform()
	beside(0,8)
	check(not s.load_case(0,5) and s.drivers[0]<0 and not s.issued[0],"wrong type")
	fork.transform = old
	fork.force_update_transform()
	beside(0,9)
	check(not s.load_case(0,5) and not s.issued[0],"no first loading at a remote garage")
	owned.position = s.bay_for(0)
	owned.rotation.y = 0
	owned.force_update_transform()
	beside(0,9)
	g.decide(0,"grab")
	check(s.hand[0]<0 and s.drivers==[9,-1] and s.owner_id[5]==9,"use personal pickup")
	owned.speed = 5
	s.travel_tick(10.0)
	check(not s.travelled(0),"driverless motion")
	owned.speed = 0
	owned.position = s.gate()+Vector3(-4.62,0,10)
	owned.force_update_transform()
	s.follow_cargo()
	check(s.parked_at_gate(0) and not s.travelled(0),"a parked vehicle alone is insufficient")
	s.cooldown[0] = 0
	D.stand(g,0,s.goods[5].position-Vector3(0.79,s.goods[5].position.y,0))
	g.decide(0,"grab")
	check(s.hand[0]==5,"take back")
	D.stand(g,0,s.check_in())
	g.decide(0,"grab")
	D.stand(g,1,s.check_in()+Vector3.RIGHT*1.31)
	s.travel_tick(1.0)
	check(not s.delivered(0) and not s.has_manifest() and s.ready_for_work,"no mileage bypass")
	desk()
	g.decide(0,"recover")
	check(s.state[5]==s.RACK and s.goods[5].position.distance_to(s.case_spot(0))<0.5 and s.drivers[0]<0,"recover loose case")
	cancel()
	owned.transform = owned.starting
	owned.force_update_transform()
	check(s.ticket<0 and s.state[5]==s.STOWED and not g.book.data.has("outbound"),"clean cancel")

func double_truck():
	D.ask(g,48)
	D.stand(g,1,s.counter()+Vector3.RIGHT*3)
	desk()
	g.decide(0,"grab")
	check(s.rigs.size()==12,"two fire trucks")
	if s.rigs.size()!=12:
		return
	for k in 2:
		pick(k)
		if k==1:
			beside(1,10)
			check(not s.load_case(1,6) and s.drivers[1]<0,"one case on each engine")
		beside(k,10+k)
		g.decide(k,"grab")
	check(s.drivers==[10,11] and s.owner_id[5]==10 and s.owner_id[6]==11,"two independent assignments")
	for i in 2:
		s.rigs[10+i].pilot = i
		s.rigs[10+i].speed = 8.0 if i==0 else 0
	s.travel_tick(5)
	check(s.travelled(0) and not s.travelled(1),"mileage is per loaded rig")
	for i in 2:
		s.rigs[10+i].pilot = -1
		s.rigs[10+i].speed = 0
	var first = s.rigs[10]
	first.position = s.gate()+Vector3(-4.621,0,10)
	first.force_update_transform()
	s.follow_cargo()
	s.cooldown = [0.0,0.0]
	for k in 2:
		var case_pos: Vector3 = s.goods[5+k].position
		D.stand(g,k,Vector3(case_pos.x+0.84*(k*2-1),0,case_pos.z))
		g.decide(k,"grab")
		s.path.update(s,k)
		var dest: Vector2 = s.flat(s.check_in() if k==0 else s.rigs[11].position)
		check(s.hand[k]==5+k and s.path.destination.is_equal_approx(dest),"local route %d %s to %s, got %s"%[k,s.hand,dest,s.path.destination])
		s.unhold(k)
	cancel()
	check(s.ticket<0 and s.owner_id[5]<0 and s.owner_id[6]<0,"unpin both on cancellation")

func staging():
	D.ask(g,0)
	var reason := D.approach(g)
	check(reason.is_empty(),"enter with gear "+reason)
	if reason:
		return
	var parked: Vector3 = s.rigs[10].position
	g.truck.position = Vector3.ZERO
	g.truck.force_update_transform()
	D.stand(g,1,parked)
	check(not g.visit.gate_ready(g),"do not restore a parked truck on the crew")
	cancel()
	check(g.job==0,"hold at gate")
	D.stand(g,1,Vector3(0.8,0,parked.z))
	var origin: Transform3D = s.rigs[0].transform
	s.rigs[0].position = parked
	check(not g.visit.gate_ready(g),"reserve the new support car's parking space")
	s.rigs[0].transform = origin
	g.truck.position = s.rigs[8].position
	check(not s.obstruction(0).is_empty(),"garage sees actual work vehicle")
	g.truck.position = Vector3.ZERO
	cancel()
	check(g.job==41 and s.rigs[10].visible,"clear space and leave")

func backup_depot():
	check(s.art.belt.depot_at==R.ANNEX and s.depot_point()==Vector3(-20,0,184),"legacy decorations retained")
	check(g.village.layout.rows[0][L.OUT]==1,"still placed")
	D.ask(g,14)
	check(D.equip(g)=="","load at annex")
	check(g.shifts.save_current(g),"save equipment")
	var words: PackedFloat32Array = g.encode_state().to_float32_array()
	s.art.belt.locate_depot(R.OFFICE)
	s.unpack_freight(words)
	check(s.art.belt.depot_at==R.ANNEX,"warehouse independent of layout packet order")
	cancel()

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = "res://.tests/manifest_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.started = true
	g.online = true
	g.configure_work(41,true)
	s = g.site
	await physics_frame
	wrong_vehicle()
	double_truck()
	staging()
	var old := L.empty()
	old.last = 1
	old.rev = 1
	old.rows = [[1,0,136,4,0,0,1,1]]
	g.book.data.village = old
	g.configure_work(0,true)
	g.configure_work(41,true)
	s = g.site
	await physics_frame
	backup_depot()
	g.started = false
	g.online = false
	g.free()
	await process_frame
	if errors==0:
		print("PASS personal and loaned fleet, wrong loads, missing mileage, separate fire engines, no respawn overlap, legacy warehouse and shared location")
	quit(int(errors>0))
