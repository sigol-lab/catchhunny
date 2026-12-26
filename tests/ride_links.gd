extends "res://tests/rig_dynamics.gd"

# One fixture per approach. Normal input drives the joints and both
# characters after setup. Never set a support, velocity, hit or seat flag.
func sync_rider(r: Rig,label: String):
	sync()
	check(g.footing[1].on(r.contacts.guard) and g.hit[1]<=0. and not g.seat[1],label+" contact")
	check(not peer.seat[1] and peer.target[1].origin.distance_to(g.players[1].position)<.015,label+" snapshot")

func mounted(kind:int):
	await stage_site(g.Job.MACHINES if kind>=Rig.LADDER else g.Job.TEST_YARD)
	var r: Rig = yard.rigs[kind-Rig.LADDER if kind>=Rig.LADDER else kind]
	if kind<Rig.LADDER: line(r,Vector3(0,0,5))
	await board(r,0)
	g.decide(0,"strap")
	var ref: Node3D = r.bucket
	var at := Vector3.ZERO
	if kind==Rig.FORK:
		await drive(Vector2.DOWN,18)
		at = Vector3(.44,.24,-.93)
		ref = r.plate
	elif kind==Rig.DIGGER:
		g.decide(0,"punch")
		await drive(Vector2.DOWN,24)
		at = Vector3(.0,.23,.46)
	else:
		at = Vector3(0,1.31,0)
	g.players[1].global_position = ref.to_global(at)
	g.players[1].force_update_transform()
	await advance(34)
	sync_rider(r,"landing")
	var origin := ref.to_local(g.players[1].global_position)
	var before := ref.global_position
	if kind>=Rig.LADDER: check(absf(origin.y-.056)<.02,"feet on actual deck")
	for i in 8:
		await drive(Vector2.UP,16,kind==Rig.LADDER)
		sync_rider(r,"moving platform")
	await drive(Vector2.LEFT,27)
	var drift := origin.distance_to(ref.to_local(g.players[1].global_position))
	print("free rider ",kind," drift ",drift," m shift ",before.distance_to(ref.global_position))
	check(drift<.022 and before.distance_to(ref.global_position)>1.7,"follow local support")
	sync_rider(r,"turn")
	if kind>=Rig.LADDER:
		await drive(Vector2.RIGHT,20,false,1)
		sync_rider(r,"lean against rails")
		var edge := ref.to_local(g.players[1].global_position)
		check(edge.x>.38 and edge.x<.57,"rails hold player")
		await drive(Vector2.UP,50,kind==Rig.LADDER)
		sync_rider(r,"extend with passenger in corner")
		check(edge.distance_to(ref.to_local(g.players[1].global_position))<.02,"no slide at corner")
	before = g.players[1].global_position
	g.motion[1] = Vector2.RIGHT
	g.decide(1,"jump")
	await drive(Vector2.RIGHT,14,false,1)
	check(g.players[1].global_position.y>before.y+.34,"feet leave moving surface")
	await drive(Vector2.RIGHT,40,false,1)
	await advance(100)
	check(g.players[1].position.y<.10 and not g.footing[1].on(r.contacts.guard) and not g.seat[1],"walk away from tool")

func low_roof():
	await stage_site(g.Job.TEST_YARD)
	var r: Rig = yard.rigs[Rig.FORK]
	line(r,Vector3(0,0,5))
	await board(r,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,18)
	var p: CharacterBody3D = g.players[1]
	p.global_position = r.plate.to_global(Vector3(.44,.21,-1.02))
	p.force_update_transform()
	var slab := StaticBody3D.new()
	slab.collision_layer = 1
	yard.add_child(slab)
	slab.global_position = r.plate.to_global(Vector3(.44,2.18,-1.02))
	g.solid(slab,Vector3.ZERO,Vector3(2.6,.1,1.1))
	await advance(30)
	sync_rider(r,"under roof")
	for i in 9:
		await drive(Vector2.UP,12)
		check(p.global_position.y+1.54<slab.global_position.y-.05,"head under slab")
	sync_rider(r,"blocked overhead")
	print("ceiling clearance ",slab.global_position.y-1.59-p.global_position.y," m")
	check(r.height>.5 and r.dynamics.blocked,"lift stopped at headroom")
	await drive(Vector2.DOWN,120)
	check(r.height<.12 and not r.dynamics.blocked,"lower away from obstacle")
	sync_rider(r,"back down")
	slab.queue_free()

func stow():
	await stage_site(g.Job.MACHINES)
	var r: Rig = yard.rigs[0]
	await board(r,0)
	await board(r,1)
	g.decide(0,"strap")
	await drive(Vector2.UP,123,true)
	await drive(Vector2.UP,75)
	var slab := StaticBody3D.new()
	slab.collision_layer = 1
	yard.add_child(slab)
	slab.global_position = r.bucket.global_position+Vector3.DOWN*.8
	g.solid(slab,Vector3.ZERO,Vector3(2.55,.088,3.2))
	await advance(4)
	print("high ",r.bucket.global_position," slab ",slab.global_position," seat ",g.players[1].position)
	g.decide(0,"strap")
	await advance(82)
	print("auto fold ",r.bucket.global_position," slab ",slab.global_position," seat ",g.players[1].position," blocked ",r.dynamics.blocked," operating ",r.operating)
	check(not r.operating and r.dynamics.blocked and r.bucket.global_position.y>slab.global_position.y+.119,"automatic return stops on canopy")
	check(g.seat==[true,true] and g.players[1].global_position.distance_to(r.seat_frame(1).origin)<.05,"passenger waits inside")
	sync()
	if not r.operating: g.decide(0,"strap")
	await drive(Vector2.UP,18)
	await drive(Vector2.LEFT,65)
	g.decide(0,"strap")
	await advance(190)
	print("away ",r.bucket.global_position," seat ",g.players[1].position," blocked ",r.dynamics.blocked," raised ",r.tool.raised())
	check(not r.tool.raised() and not r.dynamics.blocked and not r.operating,"reopen and rotate before folding")
	g.decide(1,"ride")
	check(not g.seat[1],"fold then dismount")
	slab.queue_free()
	await advance(4)

func walk_in(kind:int):
	await stage_site(g.Job.MACHINES if kind==Rig.SKYLIFT else g.Job.TEST_YARD)
	var r: Rig = yard.rigs[1 if kind==Rig.SKYLIFT else kind]
	if kind==Rig.FORK: line(r,Vector3(0,0,5))
	await board(r,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,18)
	var ref: Node3D = r.plate if kind==Rig.FORK else r.bucket
	var point := Vector3(.44,0,-2.18) if kind==Rig.FORK else Vector3(1.86,0,0)
	arrange(1,ref.to_global(point))
	await advance(14)
	g.motion[1] = Vector2.DOWN if kind==Rig.FORK else Vector2.LEFT
	g.decide(1,"jump")
	check(g.impulses[1].y>4.,"approach on foot")
	await drive(g.motion[1],5 if kind==Rig.FORK else 33,false,1)
	await advance(60)
	sync_rider(r,"jumped onto "+str(kind))
	var origin := ref.to_local(g.players[1].global_position)
	check(absf(origin.y)<.08,"no invisible roof")
	await drive(Vector2.UP,90)
	sync_rider(r,"rise after jump")
	check(ref.to_local(g.players[1].global_position).distance_to(origin)<.02 and g.players[1].position.y>1.7,"hydraulic ride")

func start():
	setup_pair()
	await walk_in(Rig.FORK)
	await walk_in(Rig.SKYLIFT)
	for k in [Rig.FORK,Rig.DIGGER,Rig.LADDER,Rig.SKYLIFT]:
		await mounted(k)
	await low_roof()
	await stow()
	if errors==0: print("PASS standing on both lifts, fork, bucket, open cages, jump, headroom, return stroke and guest")
	quit(int(errors>0))
