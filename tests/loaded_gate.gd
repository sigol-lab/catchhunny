extends "res://tests/town_carry.gd"
## A gate changes origin, job controls and the active road roster. Start in
## town facing a physical entrance, then use the normal seat, tool, brake and
## steering actions. No staging inside the property or at the return gate.
var old_town := PackedByteArray()

func observe(recreate:=false):
	if recreate:
		peer.free()
		peer = Game.new()
		view.add_child(peer)
		peer.my = 1
		peer.create_game(false)
		peer.setup_work()
		peer.book.memory_only = true
		peer.started = true
		peer.configure_work(0,true)
		peer.start_play()
	var msg := g.live_frame()
	var street := g.visit.live_packet(g)
	check(msg.size()<=1076 and street.size()==860,"packet budget")
	if recreate: peer.on_packet("T",street)
	peer.on_packet("F",msg)
	peer.on_packet("T",street)
	if not old_town.is_empty(): peer.on_packet("T",old_town)
	old_town = street
	peer.view.render(peer,.5)
	peer.animate(.5)
	check(g.street_plot and peer.street_plot and peer.job==g.job and peer.seat==g.seat,"job and seats")
	check(peer.parked_town.transfers==yard.transfers and peer.visit.incoming_cars.size()==g.visit.incoming_cars.size(),"handoff agrees")
	for r in [fork,car]:
		var copy: Rig = peer.parked_town.rigs[r.machine_id]
		check(copy.available==r.available and copy.pilot==r.pilot and copy.rider==r.rider,"chassis and crew")
		check(copy.dynamics.mode==r.dynamics.mode and copy.dynamics.owner_id==r.dynamics.owner_id and copy.dynamics.load_id==r.dynamics.load_id,"rigging")
		check(copy.dynamics.tow_id==r.dynamics.tow_id and copy.dynamics.tow_owner==r.dynamics.tow_owner,"tow link")
		if r.available:
			check(r.position.distance_to(copy.target_pose.origin)<.006,"pose "+str([r.position,copy.target_pose.origin]))

func checkpoint():
	check(g.shifts.save_current(g) and g.book.data.has("visit"),"parked town and live job")
	var raw := JSON.stringify(g.book.data)
	var before := car.position
	var job := g.job
	var id := fork.machine_id
	g.started = false
	g.free()
	g = Game.new()
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.memory_only = true
	check(g.book.restore(JSON.parse_string(raw)),"isolated wallet")
	g.started = true
	g.configure_work(g.Job.VILLAGE,true)
	check(g.shifts.restore_outbound(g) and g.job==job,"resume while loaded")
	g.start_play()
	yard = g.street()
	car = yard.rigs[3]
	fork = yard.rigs[id]
	old_town.clear()
	observe(true)
	await advance(9)
	observe()
	check(car.position.distance_to(before)<.1 and g.seat==[true,true],"resume without dropping "+str([before,car.position,g.seat]))

func keep(tag: String):
	check(fork.available and car.available and g.seat==[true,true] and fork.pilot==0 and car.pilot==1,"no duplicate cab "+tag)
	check(yard.working.is_empty() and g.visit.incoming_cars.is_empty(),"through vehicle "+tag)
	check(car.position.y>1.55 and car.dynamics.mode==D.FORKS and fork.dynamics.load_id==car.machine_id and car.dynamics.owner_id==fork.machine_id,"raised "+tag)

func lift_at_gate():
	g.round_id += 1
	await stage_site(g.Job.VILLAGE)
	refs()
	yard.assign(14)
	var pos: Vector3 = yard.gate()+Vector3(0,0,16.)
	line(fork,pos)
	line(car,pos+Vector3(0,0,-2.65),PI*.5)
	arrange(1,car.to_global(Vector3(1.86,.08,-.29)))
	await advance(3)
	g.act(1,"ride")
	check(car.pilot==1,"car occupant enters from outside")
	await board(fork,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,16)
	await drive(Vector2.UP,120)
	await advance(36)
	verify_lift("before")
	g.decide(0,"strap")
	g.motion[0] = Vector2.UP
	for step in 370:
		await advance(1)
		if not fork.available or g.street_plot and fork.position.z<yard.gate().z-4.: break
	g.motion[0] = Vector2.ZERO
	await advance(80)
	print("Inside ",g.job," forklift ",fork.position-yard.gate()," passenger ",car.position-yard.gate()," speed ",fork.speed)
	check(g.job==14 and fork.position.z<yard.gate().z-3.9,"cross ground seam")
	keep("inside")
	if errors: return
	observe()
	g.on_packet("-",PackedByteArray())
	var stopped := car.position
	for i in 12: await physics_frame
	check(car.position.distance_to(stopped)<.003,"frozen load")
	g.start_play()
	observe(true)
	keep("rejoin")
	await checkpoint()
	keep("restart")
	if errors: return
	await after_stop()

func after_stop():
	g.decide(0,"strap")
	await drive(Vector2.DOWN,141)
	await advance(30)
	print("Landed ",car.position-yard.gate()," height ",fork.height," controls ",fork.operating)
	check(car.position.y<.03 and car.dynamics.mode==D.ROAD and fork.dynamics.load_id<0,"controlled landing")
	g.decide(0,"strap")
	g.decide(1,"ride")
	await advance(5)
	check(g.seat==[true,false],"passenger exits on ground")
	observe()
	var low := fork.height
	g.motion[0] = Vector2.DOWN
	for step in 480:
		await advance(1)
		if yard.working.has(fork.machine_id): break
	g.motion[0] = Vector2.ZERO
	await advance(88)
	observe()
	check(yard.working.has(fork.machine_id) and not fork.available,"free forklift switches once")
	if errors: return
	var active: Rig = yard.working[fork.machine_id]
	check(g.visit.incoming_cars.size()==1 and g.mounted_body(0)==active and active.pilot==0,"driver follows handoff")
	check(peer.mounted_body(0)==peer.site.rigs[active.machine_id],"guest sees active cab")
	check(fork.contacts.guard.collision_layer==0 and active.contacts.guard.collision_layer!=0,"single guard")
	check(absf(active.height-low)<.005,"fork height preserved on transfer")
	var replica_rig: Rig = peer.site.rigs[active.machine_id]
	check(replica_rig.contacts.guard.collision_layer!=0 and peer.parked_town.rigs[fork.machine_id].contacts.guard.collision_layer==0,"guest tool guard")
	check(probe(active,active.contacts.pose(active.contacts.links[1]).origin),"active mast collision")
	g.decide(0,"ride")
	await advance(6)
	observe()
	check(not g.seat.has(true) and not g.finished and g.book.data.rows.is_empty(),"free exit no payment")

func success_text() -> String:
	return "PASS loaded village forklift across active gate, restart, tool, dismount and one free handoff"

func start():
	setup_pair()
	g.started = true
	g.book.memory_only = true
	peer.book.memory_only = true
	g.online = true
	await lift_at_gate()
	if not errors: print(success_text())
	quit(int(errors>0))
