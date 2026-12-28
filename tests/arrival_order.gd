extends "res://tests/split_shift.gd"
## Leave packet generation and vehicle ownership on the real host. Put a
## delivery on the step after the property is already open. A report for
## the street may beat the next work report, or the reverse. The guest
## must always have exactly one visible and collidable vehicle at the gate.
var checks := 0
var worst := 0.

func only_one(k: int,spot: Vector3,label: String,confirm:=false):
	var town = peer.street()
	var retired = town.rigs[town.HIRES+k]
	var work = peer.visit.fleet[k][0]
	var swapped: bool = town.working.has(retired.machine_id)
	var car = work if swapped else retired
	var parked = retired if swapped else work
	var gap: float = car.position.distance_to(spot)
	worst = maxf(worst,gap)
	checks += 1
	if not car.visible or car.collision_layer==0 or parked.visible or parked.collision_layer!=0 or gap>.07 or (confirm and not swapped):
		check(false,"handover "+str([label,k,swapped,work.visible,work.position,work.collision_layer,retired.visible,retired.position,retired.collision_layer,spot]))
		return false
	return true

func run_order(id: int,street_first: bool):
	D.ask(g,id)
	var reason := D.equip(g)
	if not check(reason=="","could not rent "+reason): return
	var s = g.street()
	var count: int = s.models().size()
	if not check(s.kits().size()==count and count>0,"one kit per rig"): return
	for k in count:
		await park(s.HIRES+k,2*k-1)
		s.amount[s.FIRST_KIT+k] = 140.
	D.stand(g,1,s.check_in()+Vector3(1,0,8))
	await enter_alone(0,id)
	if errors: return
	for k in count:
		var old := g.visit.live_packet(g)
		var pending := g.live_frame()
		var origin: Vector3 = s.rigs[s.HIRES+k].position
		if not only_one(k,origin,"initial"): return
		deliver(1,k)
		await advance(3)
		if not check(s.working.has(s.HIRES+k),"transferred at door"): return
		var work = s.working[s.HIRES+k]
		if not check(work.position.distance_to(origin)<.07,"stationary host"): return
		var frame := g.live_frame()
		var traffic := g.visit.live_packet(g)
		if not check(frame.size()<=1076 and traffic.size()==860,"unchanged packet sizes"): return
		if street_first:
			peer.on_packet("T",traffic)
			if not only_one(k,origin,"town only"): return
			peer.on_packet("F",pending)
		else:
			peer.on_packet("F",frame)
		for tick in 24:
			peer.view.render(peer,DT)
			peer.animate(DT)
			if not only_one(k,origin,"other stream delayed"): return
		if street_first:
			peer.on_packet("F",frame)
		else:
			peer.on_packet("T",traffic)
		if not only_one(k,origin,"both received",true): return
		peer.on_packet("T",old)
		peer.on_packet("T",traffic)
		for tick in 16:
			peer.view.render(peer,DT)
			peer.animate(DT)
			if not only_one(k,origin,"reordered",true): return
		check(peer.visit.incoming_cars.size()==k+1,"one car per transfer")
		print("Handoff ",id," street first ",street_first," car ",k," entry ",origin," work ",work.position)
		if k+1<count: mirror()
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	D.stand(g,0,s.check_in()+Vector3.LEFT)
	D.stand(g,1,s.check_in()+Vector3.RIGHT)
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==41 and g.book.data.rows.is_empty(),"no reward for delivering equipment")
	await advance(3)

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	for pair in [[0,true],[0,false],[14,true],[14,false]]:
		await run_order(pair[0],pair[1])
		if errors: break
	g.online = false
	g.started = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors: print("PASS delayed transfer in both orders, one collision body at gate, samples ",checks," peak ",worst)
	quit(int(errors>0))
