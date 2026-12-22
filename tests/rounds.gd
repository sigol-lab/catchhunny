extends SceneTree
# Isolated fixture tests. End-to-end controller replays are separate.
const Game = preload("res://net/session.gd")
var g := Game.new()
var peer := Game.new()
var errors := 0
var frames := 0
var test_id := -1
var observer := SubViewport.new()

func _initialize():
	call_deferred("start")

func start():
	observer.own_world_3d = true
	root.add_child(observer)
	root.add_child(g)
	observer.add_child(peer)
	peer.my = 1
	for game in [g,peer]:
		game.create_game(false)
		game.setup_work()
	g.book.path = "res://.tests/rounds_%d.json"%OS.get_process_id()
	physics_frame.connect(run)

func check(v: bool,reason: String) -> void:
	if not v:
		errors += 1
		print("FAIL ",test_id," ",reason)

func copy_state():
	var packet := g.live_frame()
	check(packet.size()<1080,"oversize datagram")
	peer.online = true
	peer.on_packet("F",packet)
	check(peer.round_id==g.round_id and peer.job==g.job,"round ID or job mismatch")
	check(peer.work_done==g.work_done,"progress mismatch")
	if g.moving_job():
		check(peer.grabbing==g.grabbing and peer.bay==g.bay and peer.route.shattered==g.route.shattered,"furniture state")
		if g.job==10:
			for k in 6:
				check(absf(peer.route.screens.shift(k)-g.route.screens.shift(k))<0.01,"moving wall")
		for j in 20:
			check(g.loads[j].position.distance_to(peer.loads[j].position)<0.001,"cargo transform")
	if g.job==4:
		check(g.nozzle==peer.nozzle and g.fleet_index==peer.fleet_index,"wash state")
		for j in g.spots.size():
			check(absf(g.spots[j].value-peer.spots[j].value)<0.0001,"wash surface")
	if g.job==5:
		check(peer.gone==g.gone and peer.held==g.held,"clean state")
		check(peer.swept==g.swept and g.binned==peer.binned,"cleanup counts")
		for j in g.SCRAPS:
			check(g.litter[j].position.distance_to(peer.litter[j].position)<0.01,"debris position")
			check(absf(g.litter[j].quaternion.dot(peer.litter[j].quaternion))>0.9998,"debris rotation")

func change(id: int):
	var old := g.round_id
	g.decide(0,"vote"+str(id))
	check(g.round_id==old,"vote by one should not restart")
	g.decide(1,"vote"+str(id))
	check(g.round_id==old+1 and g.job==id,"vote failed")
	copy_state()

func fixture(i: int, at_truck: bool):
	var heavy := g.Catalog.heavy(i)
	var size: Vector3 = g.Catalog.DATA[i][2]
	var b := g.loads[i]
	var origin: Vector3 = g.route.start_map[i]
	if at_truck:
		origin = g.truck.position+Vector3(0 if heavy else -0.65,0.958,1.71)
		b.position = origin+Vector3.UP*(size.y/2+0.06)
		b.rotation = Vector3.ZERO
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
	for p in 2:
		var delta := Vector3((size.x*0.49+0.69)*g.SIDES[p],0.03,0)
		if at_truck:
			delta.x = g.SIDES[p]*(1.975 if heavy else 1.825)-(0.0 if heavy else -0.65)
		if p==1 and not heavy:
			delta.x = 3.1 if at_truck else -signf(origin.x)*3.2
		g.players[p].position = Vector3(origin.x,0,origin.z)+delta
		g.players[p].velocity = Vector3.ZERO
		g.impulses[p] = Vector3.ZERO
		g.players[p].rotation.y = -g.SIDES[p]*PI/2
		if not heavy and not at_truck:
			g.players[p].position.z += 0.38

func pickup(i: int):
	for p in (2 if g.Catalog.heavy(i) else 1):
		g.act(p,"grab")
		check(g.grabbing[p]==i,"failed grip %d actual %s at %s for %s"%[p,g.grabbing,g.players[p].position,g.loads[i].position])

func run():
	frames += 1
	if test_id<0:
		if frames==1:
			for job in [0,1,2,7,8,9,6,3,10,11,3,11,10,4,5]:
				change(job)
			g.route.hit_glass(g.route.panels[0].position,1.1)
			copy_state()
			check(g.route.shattered==1 and g.route.panels[0].collision_layer==0,"window")
			g.held = [1,51]
			g.gone[56] = true
			g.erased[13] = 1.0
			g.erased[2] = 0.763
			g.swept = 1
			g.binned = 1
			g.work_done = 2
			copy_state()
			change(4)
			g.next_van(4)
			g.nozzle = [1,2]
			g.spots[10].value = 2.5
			g.spots[20].value = 1.3
			copy_state()
			print("Eleven jobs and home, votes, state replication ",errors)
			test_id = 0
			frames = 0
		return
	if test_id<20:
		var i := test_id
		var b := g.loads[i]
		match frames:
			1:
				change(3)
				fixture(i,false)
			24:
				pickup(i)
			78:
				check(b.position.y>g.Catalog.DATA[i][2].y*0.5+0.33,"lift height %s"%b.position)
				copy_state()
				for p in 2:
					g.unhold(p)
				fixture(i,true)
			81:
				pickup(i)
			137:
				check(g.available_slot(i)>=0,"no available bed slot %s"%b.position)
				g.act(0,"grab")
				check(g.bay[i]==g.FREE and not b.freeze,"must fall onto bed")
			175:
				check(g.bay[i]>=0,"loading %s"%b.position)
				g.act(0,"strap")
				check(g.straps_on,"belt on")
			186:
				check(g.nearest(0)==-1,"cargo should stay secured")
				g.truck_risk = 1.10
				g.speed = 6
				g.load_motion(i,Vector2(12,19),1.0/60)
				check(g.bay[i]>=0,"strapped cargo slipped")
				g.speed = 0
				copy_state()
			216:
				g.act(0,"strap")
				check(not g.straps_on,"belt off")
				pickup(i)
				check(g.bay[i]==g.FREE,"unload")
			242:
				test_id += 1
				frames = 0
				if test_id==20:
					print("All 20 furniture grips, lifts, load, belt, removal ",errors)
		g.tick(1.0/60)
		return
	if frames==1:
		change(3)
		g.bay[0] = 2
		g.loads[0].freeze = true
		g.truck_risk = 1.1
		g.speed = 6
		g.load_motion(0,Vector2(12,19),1.0/60)
		check(g.bay[0]==g.FREE,"unsecured cargo should slip")
		change(3)
	if frames==7 or frames==180:
		for i in (range(19) if frames==7 else [19]):
			var b := g.loads[i]
			b.position = g.route.target_map[i]+Vector3.UP*(g.Catalog.DATA[i][2].y/2+0.07)
			b.rotation = Vector3.ZERO
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
			b.sleeping = false
	if frames==179:
		check(g.work_done==19 and not g.finished and g.book.data.cash==0,"early pay or inaccessible marker")
	if frames==360:
		copy_state()
		check(g.work_done==20 and g.finished and g.book.data.cash==2100 and g.book.data.rows.size()==1,"pay once")
		if errors==0:
			print("PASS all scenes, cargo, window, loading, 19/20, 20/20 and shared payout")
		else:
			print("FAIL ",errors," checks")
		quit(0 if errors==0 else 1)
	g.tick(1.0/60)
