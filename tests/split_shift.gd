extends SceneTree
## A second renderer in an independent world sees only room packets. Fixture
## positions skip long road sections. Steering, work, grips, rental, delivery
## and payment always go through the same actions as normal play.
const Session = preload("res://net/session.gd")
const D = preload("res://tests/drive_steps.gd")
const DT := 1.0/60.0
var g := Session.new()
var peer := Session.new()
var space := SubViewport.new()
var file := "res://.tests/free_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var errors := 0

func _initialize():
	call_deferred("start")

func check(ok: bool,why: String) -> bool:
	if not ok:
		print("FAIL ",why," job=",g.job," seat=",g.seat," at=",g.players[0].position," / ",g.players[1].position)
		errors += 1
	return ok

func boot():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = file
	g.book.load_book()
	g.started = true
	g.configure_work(41,true)
	g.shifts.restore_outbound(g)
	g.on_packet("+",PackedByteArray())
	await physics_frame

func mirror(new_guest:=false):
	if new_guest:
		if peer.is_inside_tree():
			peer.free()
			peer = Session.new()
		space.add_child(peer)
		peer.my = 1
		peer.create_game(false)
		peer.setup_work()
		peer.started = true
		peer.configure_work(0,true)
		peer.on_packet("+",PackedByteArray())
	var frame := g.live_frame()
	var traffic := g.visit.live_packet(g)
	check(frame.size()<=1076 and traffic.size()==860,"separate datagram budgets")
	if new_guest:
		peer.on_packet("T",traffic)
	peer.on_packet("F",frame)
	peer.on_packet("T",traffic)
	peer.view.render(peer,0.75)
	# Catch up the smoothing filter after a fixture has skipped road frames.
	peer.animate(0.5)
	if not check(peer.job==g.job and peer.parked_town!=null and peer.street_plot,"late guest rebuilt both places"):
		return
	var remote = peer.parked_town
	var town = g.parked_town
	check(remote.ticket==town.ticket and remote.drivers==town.drivers and remote.hand==town.hand,"same equipment and grips")
	check(g.work_done==peer.work_done and g.seat==peer.seat and g.visit.waiting_for==peer.visit.waiting_for,"progress and seats")
	check(peer.visit.incoming_cars.size()==g.visit.incoming_cars.size(),"same handed-over vehicles")
	for pn in 2:
		check(peer.on_road(pn)==g.on_road(pn),"local controls "+str(pn))
		check(peer.players[pn].position.distance_to(g.players[pn].position)<0.05,"same world points "+str(pn))
		if g.seat[pn]:
			check(peer.mounted_body(pn).position.distance_to(g.mounted_body(pn).position)<0.14,"same cab %d (%s / %s)"%[pn,peer.mounted_body(pn).position,g.mounted_body(pn).position])

func advance(frames: int):
	for j in frames:
		g.tick(DT)
		if j%6==0:
			g.animate(6*DT)
		await physics_frame

func reboot():
	check(g.shifts.save_current(g) and g.book.data.has("visit"),"save split visit")
	var previous = g.street()
	var position := [g.players[0].position,g.players[1].position]
	var hands: Array = previous.hand.duplicate()
	var seat: Array = g.seat.duplicate()
	var done := g.work_done
	var clock: float = previous.town_time()
	var id := g.job
	g.online = false
	g.started = false
	g.free()
	await process_frame
	g = Session.new()
	await boot()
	if not check(g.job==id and g.street_plot and g.parked_town,"reopen occupied street"):
		return
	for pn in 2:
		check(position[pn].distance_to(g.players[pn].position)<0.15,"reopen same position "+str(pn))
	check(absf(g.street().town_time()-clock)<0.02,"town clock kept during the same visit")
	check(seat==g.seat and done==g.work_done and hands==g.street().hand,"save both roles")
	mirror(true)

func desk(p: int):
	var s = g.street()
	D.stand(g,p,s.counter()-Vector3.BACK*0.795)
	g.decide(p,"grab")
	check(s.rigs.size()==10+s.models().size(),"rent after entry "+s.clear_for_rental())

func load_box(p: int,k: int,index: int):
	var s = g.street()
	var r = s.rigs[index]
	var j: int = s.FIRST_KIT+k
	s.cooldown[p] = 0.0
	D.stand(g,p,s.case_spot(k)-Vector3.BACK*0.791)
	g.decide(p,"grab")
	check(s.hand[p]==j,"pick up at depot")
	D.stand(g,p,s.road_body(r).to_global(Vector3((k*2-1)*(r.spec[0]*0.5+0.78),0,r.spec[1]*0.25)))
	g.decide(p,"grab")
	check(s.owner_id[j]==index and s.issued[k],"tie case "+str(k))

func mount(p: int,r):
	D.stand(g,p,r.to_global(Vector3(-r.spec[0]*0.5-0.762,0,-0.82)))
	g.decide(p,"ride")
	check(g.seat[p] and g.mounted_body(p)==r and g.mounted_driver(p),"board physical car")

func park(index: int,side: int):
	var s = g.street()
	var r = s.rigs[index]
	r.position = s.gate()+Vector3(side*4.621,0,10)
	r.rotation = Vector3.ZERO
	r.speed = 0
	r.force_update_transform()
	r.update_gear()
	s.follow_cargo()
	s.reseat()
	await physics_frame

func deliver(p: int,k: int):
	var s = g.street()
	var j: int = s.FIRST_KIT+k
	var box: Vector3 = s.goods[j].position
	D.stand(g,p,Vector3(box.x+(2*k-1)*0.74,0,box.z))
	s.cooldown[p] = 0
	g.decide(p,"grab")
	check(s.hand[p]==j,"take arriving equipment "+str(k))
	D.stand(g,p,s.check_in()+Vector3((k*2-1)*0.824,0,0))
	g.decide(p,"grab")
	check(s.delivered(k),"hand over at door "+str(k))

func enter_alone(p: int,id: int):
	var s = g.street()
	D.stand(g,p,s.check_in())
	await advance(34)
	check(g.job==id and g.parked_town==s,"one player opens the property")
	if g.job!=id:
		return
	g.motion[p] = Vector2.UP
	await advance(72)
	g.motion[p] = Vector2.ZERO
	check(not g.on_road(p) and g.on_road(1-p),"enter alone through the open gate")
	mirror(true)

func clean_and_supply():
	D.ask(g,2)
	var s = g.street()
	D.stand(g,0,s.counter()-Vector3.BACK*0.795)
	await enter_alone(1,2)
	if g.job!=2:
		return
	check(s.close_to_counter(0),"host stayed at the warehouse")
	var old := g.visit.live_packet(g)
	var initial: float = s.town_time()
	desk(0)
	if s.rigs.size()!=11:
		return
	load_box(0,0,10)
	var van = s.rigs[10]
	mount(0,van)
	g.motion[0] = Vector2.UP
	await advance(44)
	check(van.speed>1.0 and s.amount[5]>0.48,"road truck moves during work")
	for i in g.items.size():
		if g.disposed[i]:
			continue
		var spot: Vector3 = g.items[i].position
		D.stand(g,1,Vector3(spot.x,0,spot.z))
		g.decide(1,"grab")
		var picked: int = g.held[1]
		if not check(picked>=0,"cleaner can work without the courier"):
			break
		D.stand(g,1,g.BIN_POSITIONS[picked%2]+Vector3.BACK)
		g.decide(1,"grab")
		await advance(4)
		check(g.disposed[picked],"worker made progress")
		if i==0:
			mirror()
			peer.on_packet("T",old)
			check(peer.street().rigs.size()==11 and peer.street().owner_id[5]==10,"ignore reordered street packet")
	check(g.work_done==g.items.size() and g.visit.waiting_for==1 and not g.finished and g.book.data.cash==0,"completed work held for delivery")
	g.motion[0] = Vector2.ZERO
	await reboot()
	if not g.parked_town:
		return
	s = g.street()
	van = s.rigs[10]
	check(g.seat==[true,false] and van.pilot==0 and g.visit.waiting_for==1,"driver, worker and settlement survive reboot")
	van.speed = 7.2
	s.travel_tick(5.1)
	await park(10,-1)
	g.decide(0,"ride")
	check(not g.seat[0],"return drive dismount")
	deliver(0,0)
	await advance(15)
	check(s.town_time()>initial+1.04,"town kept running while work ended")
	check(g.finished and g.book.data.cash==g.Wallet.PAY[2] and g.book.data.rows.size()==1 and g.book.data.rows[0][1]==1,"pay the worker exactly once")
	check(not g.book.data.has("visit"),"paid job cannot be resumed after restart")
	mirror()
	D.stand(g,0,s.counter()-Vector3.BACK)
	D.stand(g,1,s.gate()+Vector3.BACK*18)
	await advance(80)
	check(g.job==41 and g.book.data.rows.size()==1,"leave separately after the job")

func restore_and_drive():
	# A restored car has a custom body mesh over the main vehicle collider.
	# The van in town must keep its own driver when the next car is spawned.
	D.ask(g,8)
	var s = g.street()
	D.stand(g,0,s.counter()-Vector3.BACK*0.795)
	await enter_alone(1,8)
	if g.job!=8:
		return
	desk(0)
	mount(0,s.rigs[10])
	var q = g.site
	q.state.fill(q.FIXED)
	q.coats.fill(1.0)
	g.animate(DT)
	D.stand(g,1,Vector3(2.39,0,0.124))
	check(q.finished_paint() and g.near_truck(1) and not g.truck.visible,"restoration has its own model over a live body")
	g.decide(1,"ride")
	check(g.driver==1 and g.in_cab(1) and s.rigs[10].pilot==0,"town driver and customer test driver")
	g.motion[1] = Vector2.UP
	for i in 386:
		if g.truck.position.z< -19.13:
			break
		g.tick(DT)
		await physics_frame
	g.motion[1] = Vector2.ZERO
	await advance(98)
	check(q.stage==1 and not g.seat[1] and g.seat[0] and g.mounted_body(0)==s.rigs[10],"next customer does not eject the courier")
	mirror(true)
	g.decide(0,"ride")
	D.stand(g,1,s.check_in())
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==41 and g.shifts.cards.has(8),"close partly restored shift")

func late_machines():
	D.ask(g,14)
	var s = g.street()
	D.stand(g,0,s.counter()+Vector3.RIGHT*3)
	desk(1)
	if s.rigs.size()!=12:
		return
	load_box(1,1,11)
	mount(1,s.rigs[11])
	g.motion[1] = Vector2.UP
	await advance(39)
	var before: float = s.amount[6]
	await enter_alone(0,14)
	g.motion[1] = Vector2.ZERO
	if g.job!=14:
		return
	check(s.amount[6]>before+1.3 and s.rigs[11].pilot==1,"keep throttle and mileage when partner enters")
	check(g.visit.incoming_cars.is_empty() and not g.site.rigs[0].visible and not g.site.rigs[1].visible,"no free machines")
	for i in 2:
		D.stand(g,0,s.check_in()+Vector3.BACK*15)
		await advance(13)
		check(g.job==14 and g.street_plot and g.on_road(0) and g.on_road(1),"both can make supply runs")
		D.stand(g,0,Vector3.ZERO)
		await advance(4)
		check(not g.on_road(0) and g.job==14,"same site after return")
	var second = s.rigs[11]
	second.speed = 7.0
	s.travel_tick(6.0)
	await park(11,1)
	deliver(0,1)
	await advance(2)
	var fork = g.site.rigs[1]
	check(g.mounted_body(1)==fork and g.seat[1] and fork.visible and not second.visible and fork.pilot==1,"occupied forklift handed off first")
	check(not g.site.rigs[0].visible and not s.supplied(),"excavator is still in town")
	mirror()
	g.motion[1] = Vector2.UP
	await advance(79)
	g.motion[1] = Vector2.ZERO
	check(fork.position.z<s.gate().z+8.5,"work forklift can drive independently")
	load_box(0,0,10)
	mount(0,s.rigs[10])
	g.motion[0] = Vector2.UP
	g.motion[1] = Vector2.UP
	await advance(61)
	check(g.mounted_driver(0) and g.mounted_driver(1) and s.rigs[10].speed>0.9 and fork.speed>0.9,"simultaneous jobs and street drivers")
	mirror(true)
	await reboot()
	if not g.street_plot:
		return
	s = g.street()
	fork = g.site.rigs[1]
	var digger = s.rigs[10]
	check(fork.pilot==1 and digger.pilot==0 and not s.rigs[11].visible,"both vehicles restored in place")
	digger.speed = 7.1
	s.travel_tick(5.0)
	await park(10,-1)
	g.decide(0,"ride")
	deliver(0,0)
	await advance(7)
	check(s.supplied() and g.visit.incoming_cars.size()==2 and g.site.rigs[0].visible and not digger.visible,"two deliveries out of order")
	g.decide(1,"ride")
	check(not g.seat[1],"leave work vehicle")
	D.stand(g,0,s.depot_point()+Vector3.BACK*6)
	D.stand(g,1,s.check_in())
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==41 and not g.book.data.has("visit") and g.shifts.cards.has(14),"save job from two different locations")

func same_truck():
	# Fetch the remaining kit with the very same pickup that was handed
	# over on the first trip. The active work bed is now its real body.
	D.ask(g,10)
	var s = g.street()
	D.stand(g,1,s.counter()+Vector3.RIGHT*3)
	desk(0)
	load_box(0,0,10)
	mount(0,s.rigs[10])
	s.rigs[10].speed = 7.0
	s.travel_tick(6.0)
	await park(10,-1)
	g.decide(0,"ride")
	deliver(0,0)
	D.stand(g,1,s.check_in()+Vector3.BACK*0.6)
	await advance(36)
	if not check(g.job==10 and g.truck.visible and not s.supplied(),"first vehicle arrived before second box"):
		return
	D.stand(g,1,Vector3(-1.91,0,9.08))
	var truck = g.truck
	D.stand(g,0,truck.position+Vector3.LEFT*2.2)
	g.decide(0,"ride")
	check(g.driver==0 and g.in_cab(0),"reuse the work truck")
	truck.position = s.bay_for(0)
	truck.force_update_transform()
	await advance(5)
	g.decide(0,"ride")
	await advance(5)
	check(not g.seat[0] and g.on_road(0) and not g.on_road(1),"walk in depot on second trip")
	load_box(0,1,10)
	s.follow_cargo()
	check(s.goods[6].position.distance_to(truck.position)<2.98,"use real bed at depot")
	D.stand(g,0,truck.position+Vector3.LEFT*2.2)
	g.decide(0,"ride")
	g.motion[0] = Vector2.UP
	await advance(45)
	check(g.driver==0 and g.speed>1.34 and s.amount[6]>0.55,"working pickup carries village cargo")
	g.motion[0] = Vector2.ZERO
	mirror(true)
	g.speed = 7.0
	s.travel_tick(6.0)
	g.speed = 0
	truck.position = s.gate()+Vector3(-4.621,0,10)
	truck.force_update_transform()
	s.follow_cargo()
	await advance(4)
	g.decide(0,"ride")
	deliver(1,1)
	await advance(2)
	check(s.supplied() and s.drivers==[10,10] and g.visit.incoming_cars.size()==1,"one physical truck across two separate deliveries")
	mirror()
	D.stand(g,0,s.depot_point()+Vector3.BACK*6)
	D.stand(g,1,s.check_in())
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==41 and s.ticket<0,"close after a single vehicle's return trip")

func spare_run():
	D.ask(g,3)
	var s = g.street()
	D.stand(g,1,s.counter()+Vector3.RIGHT*3)
	desk(0)
	load_box(0,0,10)
	mount(0,s.rigs[10])
	s.rigs[10].speed = 7.0
	s.travel_tick(6)
	await park(10,-1)
	g.decide(0,"ride")
	deliver(0,0)
	s.cooldown[1] = 0
	D.stand(g,1,s.case_spot(1)-Vector3.BACK*0.88)
	g.decide(1,"grab")
	await advance(37)
	if not check(g.job==3 and s.hand[1]==6 and not s.supplied(),"enter with one kit while second case is in partner's hands"):
		return
	check(g.truck.visible and not s.rigs[10].visible and s.transfers[0]==10,"first pickup is the work vehicle")
	D.stand(g,1,s.case_spot(1)-Vector3.BACK*0.8)
	g.decide(1,"grab")
	s.return_item(6)
	D.stand(g,0,g.truck.position+Vector3.LEFT*2.2)
	g.decide(0,"ride")
	g.motion[0] = Vector2.UP
	await advance(62)
	mirror(true)
	var before: Vector3 = g.truck.position
	var original = s.rigs[10]
	D.stand(g,1,s.counter()-Vector3.BACK*0.802)
	g.decide(1,"grab")
	if not check(s.rigs.size()==12 and s.rigs[10]==original and not original.visible,"second loan preserves deployed vehicle"):
		return
	await advance(10)
	check(g.driver==0 and g.truck.position.z<before.z-0.21,"driver never ejected by new rental")
	g.motion[0] = Vector2.ZERO
	load_box(1,1,11)
	mount(1,s.rigs[11])
	g.motion[1] = Vector2.UP
	await advance(74)
	g.motion[1] = Vector2.ZERO
	mirror()
	check(g.cockpit(0)==g.controls_cab and g.cockpit(1)==s.rigs[11].controls_cab,"independent dashboards")
	g.decide(0,"dash/%d/-1/1/switch"%g.round_id)
	check(g.driver==0 and s.rigs[11].pilot==1,"no switching seats across the village")
	g.decide(0,"ride")
	check(g.driver<0 and not g.seat[0] and g.seat[1],"dismount does not pull partner into another cab")
	s.rigs[11].speed = 7
	s.travel_tick(6.0)
	await park(11,1)
	g.decide(1,"ride")
	deliver(1,1)
	await advance(5)
	check(s.supplied() and s.drivers==[10,11] and g.visit.incoming_cars.size()==1 and s.rigs[11].visible,"second trip stays a separate vehicle")
	mirror()
	D.stand(g,0,s.depot_point()+Vector3.BACK*6)
	D.stand(g,1,s.check_in())
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==41 and s.rigs.size()==12 and s.rigs[10].visible and s.rigs[11].visible,"both pickups remain on the street")

func loaded_revisit():
	# Suspend a main contract with a strapped sofa on the plot. One partner
	# returns early and can work with it while the other rents a spare.
	D.ask(g,3)
	var issue := D.approach(g)
	if not check(issue.is_empty() and g.street_plot,"reach loaded job "+issue):
		return
	var s = g.street()
	var parking: Vector3 = s.gate()-Vector3.BACK*5.6
	g.truck.position = parking
	g.truck.force_update_transform()
	g.loads[0].freeze = true
	g.bay[0] = 0
	g.straps_on = true
	g.loads[0].position = g.truck.to_global(g.slot_at(0,0))
	g.loads[0].force_update_transform()
	D.stand(g,0,s.depot_point()+Vector3.BACK*6)
	D.stand(g,1,s.check_in())
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	if not check(g.job==41 and g.shifts.cards.has(3),"suspend loaded truck"):
		return
	D.ask(g,103)
	D.stand(g,0,s.counter()-Vector3.BACK*0.81)
	g.visit.message_time = 0.0
	await enter_alone(1,3)
	if not check(g.job==3 and g.street_plot and g.truck.visible,"loaded truck stays with the saved load"):
		return
	check(not s.supplied() and s.transfers[0]==s.STAGED,"resuming the load does not deliver new supplies")
	check(g.truck.position.distance_to(parking)<0.04 and g.bay[0]==0 and g.straps_on,"old load hasn't moved")
	check(g.loads[0].position.distance_to(g.truck.to_global(g.slot_at(0,0)))<0.1,"sofa on work bed")
	check(peer.truck.visible and peer.bay[0]==0 and peer.straps_on,"restored load also visible on guest")
	await reboot()
	if not check(g.street_plot and g.truck.visible and g.bay[0]==0,"reboot the loaded shift"):
		return
	s = g.street()
	desk(0)
	load_box(0,0,10)
	mount(0,s.rigs[10])
	g.motion[0] = Vector2.UP
	await advance(25)
	g.motion[0] = Vector2.ZERO
	s.rigs[10].speed = 7.0
	s.travel_tick(6.0)
	await park(10,-1)
	deliver(1,0)
	await advance(2)
	check(s.delivered(0) and g.mounted_body(0)==s.rigs[10] and s.rigs[10].pilot==0,"spare driver keeps their cab")
	check(g.truck.position.distance_to(parking)<0.04 and g.bay[0]==0,"newly delivered equipment did not move the sofa")
	mirror(true)

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	await clean_and_supply()
	if g.job==41:
		await restore_and_drive()
	if g.job==41:
		await late_machines()
	else:
		check(false,"could not start the second task")
	if g.job==41:
		await same_truck()
		if g.job==41:
			await spare_run()
		if g.job==41:
			await loaded_revisit()
	else:
		check(false,"could not start support run")
	g.started = false
	g.online = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors:
		print("PASS solo arrival, live rental and work, delayed payout, simultaneous drivers, reordered street packets, fresh guest and host reload")
	quit(int(errors>0))
