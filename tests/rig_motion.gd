extends "res://tests/rig_dynamics.gd"

func passenger():
	await stage_site(g.Job.TEST_YARD)
	var car: Rig = yard.rigs[Rig.MINI]
	line(car,Vector3(0,0,6))
	await board(car,0)
	arrange(1,car.to_global(Vector3(-1.54,0,-.23)))
	await advance(10)
	g.motion[1] = Vector2.RIGHT
	g.decide(1,"jump")
	print("jump ",g.impulses[1]," player ",g.players[1].position)
	await advance(39)
	g.motion[1] = Vector2.ZERO
	await advance(50)
	var p: CharacterBody3D = g.players[1]
	var start := car.to_local(p.global_position)
	print("landed ",start, " standing ",g.footing[1].on(car))
	check(start.y>2. and g.footing[1].on(car),"jump onto curved roof")
	await drive(Vector2.UP,68)
	await drive(Vector2(.31,-.9),27)
	var ride := car.to_local(p.global_position)
	print("ride ",ride," car ",car.position)
	check(car.position.z<1. and start.distance_to(ride)<.14 and not g.seat[1],"follow a turn on foot")
	sync()
	check(not peer.seat[1] and peer.target[1].origin.distance_to(p.position)<.02,"passenger sync")
	await drive(Vector2.RIGHT,7,false,1)
	check(car.to_local(p.global_position).x>ride.x+.26,"walk across roof")
	var before := p.position
	g.decide(1,"jump")
	await advance(8)
	check(p.position.y>before.y+.25 and p.position.z<before.z-.14,"jump with momentum")
	await drive(Vector2.LEFT,70,false,1)
	for frame in 26:
		if p.is_on_floor(): break
		await advance(1)
	print("jump off ",p.position," vel ",p.velocity," car ",car.position," hit ",g.hit[1])
	check(p.position.y<.09 and g.hit[1]<=0.,"step off or jump clear")

func smash():
	await stage_site(g.Job.TEST_YARD)
	var van: Rig = yard.rigs[Rig.VAN]
	var car: Rig = yard.rigs[Rig.MINI]
	line(van,Vector3(0,0,8))
	line(car,Vector3(0,0,-3.6),PI*.5)
	await board(van,0)
	await board(car,1)
	g.sprinting[0] = true
	var at := car.position
	await drive(Vector2.UP,117)
	g.sprinting[0] = false
	print("T-bone ",van.position," ",car.position," ",car.dynamics.kick)
	check(car.position.distance_to(at)>.84 and van.speed<11.,"impact transmits momentum")
	check(car.mounted(1) and g.seat==[true,true],"keep both pilots")
	await advance(125)
	replica(car,"collision")
	check(car.position.is_finite() and van.position.is_finite(),"collision finite")

const B = preload("res://village/backroads.gd")
func slope():
	await stage_site(g.Job.VILLAGE)
	var car: Rig = yard.rigs[3]
	# Find a real grade in the mesh, not an artificial pitch or force.
	var here := Transform3D.IDENTITY
	for raw in B.LOOP:
		var pos := Vector2(raw[0],raw[1])
		var pose := B.ground_pose(pos,0.,1.14)
		if pose.origin.y>3. and pose.basis.y.y<here.basis.y.y:
			here = pose
	check(here.basis.y.y<.9965,"grade exists")
	await board(car,0)
	car.transform = here
	car.force_update_transform()
	g.decide(0,"dash/%d/3/1/n"%g.round_id)
	await advance(108)
	print("slope ",here.origin," normal ",here.basis.y," to ",car.position," kick ",car.dynamics.kick)
	check(car.controls_cab.gear==car.controls_cab.NEUTRAL and car.position.y<here.origin.y-.05 and here.origin.distance_to(car.position)>.42,"roll down in neutral")
	g.decide(0,"dash/%d/3/1/brake"%g.round_id)
	await advance(50)
	var stop := car.position
	await advance(120)
	check(car.controls_cab.locked() and stop.distance_to(car.position)<.01,"parking brake holds")
	replica(car,"slope")
	g.decide(0,"dash/%d/3/1/p"%g.round_id)
	g.decide(0,"dash/%d/3/1/brake"%g.round_id)
	await advance(60)
	check(not car.controls_cab.brake and car.controls_cab.gear==1 and stop.distance_to(car.position)<.01,"P holds")

func barrier():
	await stage_site(g.Job.MACHINES)
	var ladder: Rig = yard.rigs[0]
	await board(ladder,0)
	g.decide(0,"strap")
	await advance(3)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	yard.add_child(wall)
	wall.global_transform = ladder.global_transform
	wall.global_position = ladder.column.to_global(Vector3(0,0,8.2))
	g.solid(wall,Vector3.ZERO,Vector3(5,7,.056))
	await advance(4)
	await drive(Vector2.UP,175,true)
	var blocked_at := ladder.reach
	print("outer shaft against concrete ",blocked_at," tip ",ladder.bucket.global_position)
	check(ladder.dynamics.blocked and blocked_at>5. and blocked_at<8.2 and wall.to_local(ladder.bucket.global_position).z<-.53,"thin wall blocks basket")
	await drive(Vector2.DOWN,30,true)
	check(ladder.reach<blocked_at-.91 and not ladder.dynamics.blocked,"unwind safely")
	wall.queue_free()
	await advance(5)
	await drive(Vector2.UP,165,true)
	check(ladder.reach>10.6,"no phantom wall after removal")
	replica(ladder,"clearance")

func emergency():
	await stage_site(g.Job.TEST_YARD)
	var fork: Rig = yard.rigs[Rig.FORK]
	var car: Rig = yard.rigs[Rig.MINI]
	line(fork,Vector3(0,0,2.63))
	line(car,Vector3.ZERO,PI*.5)
	await board(car,1)
	await board(fork,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,18)
	await drive(Vector2.UP,88)
	check(car.dynamics.mode==D.FORKS,"occupied vehicle supported")
	g.decide(0,"strap")
	g.decide(0,"ride")
	await advance(8)
	check(not g.seat[0] and g.seat[1],"carrier abandoned")
	g.decide(1,"recover")
	await advance(6)
	check(not g.seat[1] and g.players[1].position.y<.16 and car.pilot<0,"safe emergency exit beside carrier")
	replica(car,"escape")
	check(car.dynamics.mode==D.FORKS,"escape keeps load secured")

func start():
	setup_pair()
	await passenger()
	await smash()
	await slope()
	await barrier()
	await emergency()
	if errors==0: print("PASS moving platform, jumping and car collision")
	quit(int(errors>0))
