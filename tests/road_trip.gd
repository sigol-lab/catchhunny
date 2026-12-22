extends SceneTree
## Save a moving two-person truck, start a fresh host and finish the same
## appointment. The driver only uses ordinary movement input on the road.
const Session = preload("res://net/session.gd")
const D = preload("res://tests/drive_steps.gd")
const Driver = preload("res://tests/live_drive.gd")
var g := Session.new()
var pilot := Driver.new()
var errors := 0
var finished := false
const DT := 1.0/60
var filename := "res://.tests/road_trip_%d.json"%OS.get_process_id()

func _initialize():
	call_deferred("run")

func check(ok: bool,msg: String) -> bool:
	if not ok:
		errors += 1
		print("FAIL ",msg)
	return ok

func init_host():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = filename
	g.book.load_book()
	g.started = true
	g.configure_work(41,true)
	g.shifts.restore_outbound(g)
	g.online = true
	g.physics_pause(false)
	g.shifts.refresh(g)
	await physics_frame

func advance():
	g.tick(DT)
	g.shifts.advance(g,DT)
	if Engine.get_physics_frames()%6==0:
		g.animate(DT*6)
	await physics_frame

func reboot():
	check(g.shifts.save_current(g),"write outbound")
	g.started = false
	g.online = false
	g.free()
	await process_frame
	g = Session.new()
	await init_host()

func rejoin_on_road():
	# Rebuild the guest in its own world from the actual village snapshot,
	# before any site can supply equipment or place a replacement vehicle.
	var s = g.site
	var car = s.rigs[10]
	var stop: Transform3D = car.transform
	var miles: float = s.amount[5]
	g.on_packet("-",PackedByteArray())
	check(not g.online and is_zero_approx(car.speed) and g.motion==[Vector2.ZERO,Vector2.ZERO],"disconnect coasts to a stop")
	check(g.book.data.has("outbound"),"disconnect saved trip")
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	root.add_child(viewport)
	var peer := Session.new()
	viewport.add_child(peer)
	peer.my = 1
	peer.create_game(false)
	peer.setup_work()
	peer.book.path = filename+".guest"
	peer.started = true
	peer.configure_work(41,true)
	g.on_packet("+",PackedByteArray())
	peer.on_packet("+",PackedByteArray())
	peer.on_packet("F",g.live_frame())
	peer.animate(DT)
	var other = peer.site
	if check(other.ticket==0 and other.rigs.size()==11,"late guest loaded manifest"):
		var copy = other.rigs[10]
		check(other.owner_id[5]==10 and other.drivers[0]==10 and absf(other.amount[5]-miles)<0.08,"guest mileage and attachment")
		check(peer.seat==[true,true] and copy.pilot==0 and copy.rider==1,"late guest seats")
		check(copy.position.distance_to(stop.origin)<0.025 and absf(copy.speed)<0.0001,"late guest joins at same position")
		check(other.goods[5].position.distance_to(s.goods[5].position)<0.15,"late guest mounted case pose")
	check(car.position.distance_to(stop.origin)<0.001 and s.amount[5]==miles,"no progress while waiting")
	peer.online = false
	peer.started = false
	viewport.free()

func test():
	await init_host()
	check(g.book.record(0,-1,3),"seed wallet")
	D.ask(g,0)
	check(g.job==41 and g.book.data.has("outbound"),"invitation in book")
	var reason := D.equip(g)
	if not check(reason.is_empty(),reason):
		return
	var s = g.site
	var truck = s.rigs[10]
	for i in 2:
		D.stand(g,i,truck.position+Vector3((i*2-1)*2.23,0,-1.07))
		g.decide(i,"ride")
	check(g.seat==[true,true] and s.rigs[10].pilot==0,"boarded")
	var restored := false
	var rejoined := false
	for k in 2600:
		g.motion[0] = Vector2.ZERO
		pilot.drive(g,truck)
		await advance()
		if not restored and truck.position.x>=121:
			var location: Vector3 = truck.position
			var distance: float = s.amount[5]
			check(distance>72 and truck.speed>4.2,"moving save")
			await reboot()
			s = g.site
			if not check(s.ticket==0 and s.rigs.size()==11,"appointment lost"):
				return
			truck = s.rigs[10]
			check(location.distance_to(truck.position)<0.02 and absf(distance-s.amount[5])<0.08,"street location and mileage")
			check(g.seat==[true,true] and truck.pilot==0 and truck.rider==1 and is_zero_approx(truck.speed),"restored stopped")
			check(g.book.data.cash==2100 and s.owner_id[5]==10 and s.issued[0],"persistent ownership")
			restored = true
		if restored and not rejoined and truck.position.x>154:
			rejoin_on_road()
			rejoined = true
		if s.parked_at_gate(0) and pilot.way==5:
			break
	if not check(restored and rejoined and s.travelled(0) and s.parked_at_gate(0),"arrive at gate "+str(truck.position)):
		return
	g.decide(1,"ride")
	g.decide(0,"ride")
	check(g.seat==[false,false],"unboarded")
	D.stand(g,1,s.goods[5].position-Vector3(0.85,s.goods[5].position.y,0))
	g.decide(1,"grab")
	check(s.hand[1]==5,"take off truck")
	D.stand(g,1,s.check_in()+Vector3.RIGHT*0.813)
	g.decide(1,"grab")
	check(s.delivered(0),"handover")
	D.stand(g,0,s.counter()-Vector3.BACK*0.68)
	g.decide(0,"grab")
	check(s.parked_at_gate(0) and s.has_manifest(),"remote hire cannot strand a delivered case")
	for i in 48:
		await advance()
	check(g.job==0 and g.parked_town==s and g.on_road(0) and s.close_to_counter(0),"1P at the depot while 2P enters")
	D.stand(g,0,s.check_in()-Vector3.RIGHT*0.796)
	for i in 50:
		await advance()
	check(g.job==0 and g.street_plot and not g.book.data.has("outbound"),"one atomic arrival")
	g.decide(1,"vote41")
	g.decide(0,"vote41")
	check(g.job==41 and not g.street_plot and g.site.ticket<0,"street again")
	await physics_frame
	D.ask(g,14)
	reason = D.equip(g)
	if not check(reason.is_empty(),"two rigs "+reason):
		return
	await reboot()
	s = g.site
	if not check(s.ticket==14 and s.rigs.size()==12 and s.owner_id.slice(5)==PackedInt32Array([10,11]),"two separate vehicles"):
		return
	check(s.models()==s.loan_models,"loan types")
	var old = g.book.data.outbound.duplicate(true)
	g.book.writable = false
	g.decide(1,"vote41")
	g.decide(0,"vote41")
	check(s.ticket==14 and g.shifts.problem,"failed write held ticket")
	g.book.writable = true
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(s.ticket<0 and not g.book.data.has("outbound") and not g.shifts.problem,"cancel")
	g.book.data.outbound = old
	g.book.data.outbound.check = "bad"
	check(not g.shifts.restore_outbound(g) and s.ticket<0,"corrupted trip ignored")
	await reboot()
	check(g.site.ticket<0 and g.book.data.cash==2100 and not g.book.data.has("outbound"),"fresh visit stayed closed")

	finished = true

func run():
	await test()
	check(finished,"full scenario ran")
	g.started = false
	g.online = false
	g.free()
	await process_frame
	if errors==0:
		print("PASS invited trip, actual driving and both seats across a host restart and fresh guest mid-trip, joint arrival, two-vehicle reload, cancellation, stale and broken saves")
	quit(int(errors>0))
