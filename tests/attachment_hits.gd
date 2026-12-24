extends "res://tests/machines.gd"
# Only stage initial encounters. Use the same boarding, tool mode, axes
# and held inputs as play. No direct tool angle, hit or velocity edits.
func arrange(p: int,point: Vector3):
	g.players[p].position = Vector3(point.x,.055,point.z)
	g.players[p].force_update_transform()

func stage_site(id: int):
	g.configure_work(id,false)
	yard = g.site
	await advance(5)
	sync()

func probe(r: Rig,point: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = r.contacts.TOOL_LAYER
	q.position = point
	for hit in r.get_world_3d().direct_space_state.intersect_point(q):
		if hit.collider==r.contacts.guard: return true
	return false

func digger():
	await stage_site(g.Job.TEST_YARD)
	var dig: Rig = yard.rigs[Rig.DIGGER]
	await board(dig,0)
	g.decide(0,"strap")
	g.decide(0,"punch")
	check(dig.magnetic and dig.operating,"manual hydraulics")
	await drive(Vector2.DOWN,24)
	var pivot := dig.bucket.global_position
	var side := dig.global_basis.x
	arrange(1,pivot+side*1.85)
	await advance(10)
	await drive(Vector2(-side.x,-side.z),45,false,1)
	var offset: float = (g.players[1].position-pivot).dot(side)
	print("stopped bucket clearance=",offset)
	check(offset>.68 and offset<1.25,"cannot walk through idle bucket")
	await drive(Vector2(side.x,side.z),12,false,1)
	var before: Vector3 = g.players[1].position
	check(g.hit[1]==0,"no impact at rest")
	g.motion[0] = Vector2.RIGHT
	var peak := 0.
	var low := INF
	var struck := false
	for tick in 170:
		await advance(1)
		g.animate(1./60)
		if tick==38: g.motion[0] = Vector2.ZERO
		if g.hit[1]>.5 and not struck:
			struck = true
			sync()
			check(absf(peer.hit[1]-g.hit[1])<.02,"replicated impact")
		peak = maxf(peak,g.players[1].position.y)
		low = minf(low,g.dolls[1].head.global_position.y-g.players[1].position.y)
	var gap: float = before.distance_to(g.players[1].position)
	print("bucket vs worker gap=",gap," peak=",peak," low=",low)
	check(struck and gap>.5 and peak>.1 and low<.85,"worker pushed off balance")
	check(g.hit[1]<=0 and g.dolls[1].head.global_position.y>1.05 and g.hit[0]==0,"recovery / driver safe")
	arrange(1,dig.to_global(Vector3(0,0,4.5)))
	await drive(Vector2.LEFT,39)
	check(g.hit[1]==0,"swing misses bystander")
	var car: Rig = yard.rigs[Rig.MINI]
	car.transform = Transform3D(dig.basis,pivot+side*1.88)
	car.position.y = 0
	car.force_update_transform()
	await advance(3)
	var parked := car.position
	await drive(Vector2.RIGHT,32)
	print("bucket vs car ",car.position-parked)
	check((car.position-parked).dot(side)>.26,"parked mini moves in direction of swing")
	parked = car.position
	await advance(14)
	check(parked.distance_to(car.position)<.01,"idle guard does not keep shoving")

func ladder():
	await stage_site(g.Job.MACHINES)
	var r: Rig = yard.rigs[0]
	await board(r,0)
	g.decide(0,"strap")
	await advance(3)
	var initial_height := r.height
	var folded := r.bucket.global_position
	var beyond := r.column.to_global(Vector3(0,.13,8.6))
	check(not probe(r,beyond),"no phantom extension")
	await drive(Vector2.UP,165,true)
	var tip := r.bucket.global_position
	check(tip.distance_to(folded)>6.4 and probe(r,beyond),"full extension reaches probe")
	for index in 3:
		var segment: Node3D = [r.column,r.beam,r.tool.shaft][index]
		check(probe(r,segment.to_global(Vector3(0,0,2.1))),"rungs "+str(index))
		for sign_x in [-1,1]:
			check(probe(r,segment.to_global(Vector3(sign_x*(.52-.083*index),.37,2.1))),"railing "+str(index))
	await drive(Vector2.LEFT,48)
	check(not probe(r,beyond) and probe(r,r.tool.shaft.to_global(Vector3(0,0,2))),"rotated rail follows boom")
	await drive(Vector2.RIGHT,48)
	# Only the outer shaft passes overhead here. Sweep at walking height,
	# then jump into its return path. The basket is over two metres away.
	await drive(Vector2.DOWN,18)
	var cross_point := r.column.to_global(Vector3(0,0,8.6))
	await drive(Vector2.LEFT,24)
	arrange(1,cross_point)
	await advance(8)
	await drive(Vector2.RIGHT,48)
	check(g.hit[1]==0,"walking below elevated shaft")
	g.decide(1,"jump")
	await drive(Vector2.LEFT,24)
	print("shaft y=",r.tool.shaft.to_global(Vector3(0,0,2.06)).y," worker=",g.players[1].position," hit=",g.hit[1])
	check(g.hit[1]>.4,"jump into swinging outer shaft")
	await advance(140)
	arrange(1,r.to_global(Vector3(5,0,0)))
	# Across the final shaft, too far inboard to touch the basket.
	var truck: Rig = yard.rigs[3]
	check(truck.kind==Rig.TIPPER,"dump truck fixture")
	var cab := r.column.to_global(Vector3(2.25,0,8.55))
	truck.transform = Transform3D(r.basis,Vector3(cab.x,0,cab.z)-r.basis.z*truck.spec[5])
	truck.force_update_transform()
	await advance(5)
	var parked := truck.position
	await drive(Vector2.LEFT,9)
	var shove := (truck.position-parked).dot(r.basis.x)
	print("outer shaft vs cab ",shove," y=",truck.position.y)
	check(shove>.1,"extended shaft contacts high cab")
	await drive(Vector2.RIGHT,9)
	await drive(Vector2.DOWN,168,true)
	await drive(Vector2.UP,roundi((initial_height-r.height)*60/.51))
	check(not probe(r,beyond) and r.bucket.global_position.distance_to(folded)<.05,"retract clears outer contact")
	sync()

func start():
	view.own_world_3d = true
	root.add_child(view)
	root.add_child(g)
	view.add_child(peer)
	peer.my = 1
	peer.online = true
	for node in [g,peer]:
		node.create_game(false)
		node.setup_work()
	g.book.path = "res://.tests/hits_%d.json"%Time.get_ticks_usec()
	await digger()
	await ladder()
	if errors==0: print("PASS attachment contacts, free aim, recovery and replicated state")
	quit(int(errors>0))
