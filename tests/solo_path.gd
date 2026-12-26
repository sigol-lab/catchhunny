extends "res://tests/solo.gd"
## Use real walk input and the game's colliders, including the narrow
## passage on the west side of the village fountain beside Doto.
var longest := 0.
var trips := 0
var barrier: StaticBody3D

func flat(p: Vector3):
	return Vector2(p.x,p.z)

func visible_friend():
	var a := g.players[0].global_position+Vector3.UP*.83
	var b := g.players[1].global_position+Vector3.UP*.83
	if a.distance_to(b)>1.72: return false
	var q := PhysicsRayQueryParameters3D.create(a,b,1|2|4|32)
	return g.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func reset_pair(a: Vector3,b: Vector3):
	if g.solo.follow: key(KEY_F3)
	for i in 2:
		g.players[i].position = a if g.my==i else b
		g.players[i].velocity = Vector3.ZERO
		g.players[i].force_update_transform()
		g.impulses[i] = Vector3.ZERO
	await frames(10)
	check(not g.solo.follow and g.players[1-g.my].position.distance_to(b)<.26,"F3 wait")
	key(KEY_F3)

func walk_pair(name: String,ticks:=470):
	var actor := g.players[1-g.my]
	var start := actor.position
	var distance := 0.
	var old := start
	var arrived := 0
	var radius := 0.
	for k in ticks:
		await frames()
		var step := actor.position.distance_to(old)
		longest = maxf(step,longest)
		distance += step
		old = actor.position
		radius = maxf(radius,absf(old.z))
		if visible_friend():
			arrived += 1
			if arrived>=9:
				print(name," arrived tick ",k," walked %.2f m"%distance," from ",start," to ",actor.position)
				trips += 1
				return radius
		else:
			arrived = 0
	print("FAIL ",name," stopped ",actor.position," leader ",g.players[g.my].position," state ",g.solo.state," delta ",g.motion[1-g.my])
	errors += 1
	return radius

func wall(at: Vector3,size: Vector3):
	g.solid(barrier,at,size)

func beyond_wall():
	await reset(0)
	barrier = StaticBody3D.new()
	g.add_child(barrier)
	wall(Vector3(3.45,1,3),Vector3(.1,2,4.84))
	await reset_pair(Vector3(-1.95,.06,3),Vector3(5.41,.06,3))
	click()
	await frames(3)
	check(g.carried==[-1,0],"only near grip first")
	var farthest := 0.
	for k in 360:
		var before := g.players[1].position
		await frames()
		longest = maxf(longest,before.distance_to(g.players[1].position))
		farthest = maxf(farthest,absf(g.players[1].position.z-3.))
		if g.carried[1]: break
	print("helper ",g.players[1].position," farthest ",farthest," grips ",g.carried," sofa ",g.sofa.position)
	check(g.carried==[-1,1] and farthest>2.75,"physical approach to other handle")
	if g.carried==[-1,1]:
		for k in 24:
			key(KEY_F2)
			await frames()
			check(g.carried==[-1,1],"switch while lifting")
		key(KEY_F4)
		await frames(3)
		check(g.carried==[-1,0] and not g.solo.assist and g.solo.follow,"release only 2P on F4")
		key(KEY_F4)
		await frames(32)
		check(g.carried==[-1,1],"resume")

func narrow_turn():
	await reset(40)
	barrier = StaticBody3D.new()
	g.add_child(barrier)
	# A two-corner path with no straight line from either end.
	wall(Vector3(-1.6,1,1.86),Vector3(.18,2,7.3))
	wall(Vector3(1.6,1,-1.86),Vector3(.18,2,7.3))
	await reset_pair(Vector3(4,.08,0),Vector3(-4,.08,0))
	await frames(55)
	key(KEY_F3)
	var at := g.players[1].position
	await frames(45)
	check(g.players[1].position.distance_to(at)<.04 and not g.solo.follow,"wait during route")
	key(KEY_F3)
	await walk_pair("S bend",710)
	barrier.free()

func sealed():
	barrier = StaticBody3D.new()
	g.add_child(barrier)
	for d in [-1,1]:
		wall(Vector3(0,1,d*1.5),Vector3(3,2,.14))
		wall(Vector3(d*1.5,1,0),Vector3(.14,2,3))
	await reset_pair(Vector3(3.4,.08,0),Vector3(0,.08,0))
	var count: int = g.solo.detour.searches
	await frames(192)
	check(g.solo.detour.unreachable and g.solo.detour.searches-count in [2,3,4],"bounded retry at a dead end")
	check(absf(g.players[1].position.x)<1.11,"no escape via teleport")
	print("sealed ",g.players[1].position," state ",g.solo.state)
	barrier.get_child(-1).disabled = true
	await walk_pair("opening a blocked passage",220)
	barrier.free()

func opening():
	# Just wider than two 34 cm radii. A follower approaching the
	# partition obliquely should take the opening, not cross a wall.
	barrier = StaticBody3D.new()
	g.add_child(barrier)
	var gap := .86
	var z := .71
	for d in [-1,1]:
		wall(Vector3(0,1,z+d*(5.4+gap*.5)),Vector3(.23,2,10.8))
	await reset_pair(Vector3(-2.53,.08,1.24),Vector3(2.21,.08,-3.11))
	await walk_pair("narrow door",440)
	await reset_pair(Vector3(-2.53,.08,-1.92),Vector3(2.21,.08,-1.92))
	await walk_pair("offset door",440)
	barrier.free()

func stumble():
	await reset_pair(Vector3(-.72,.08,-1.2),Vector3(.72,.08,-1.2))
	g.request("punch")
	await frames(1)
	check(g.hit[1]>.8,"hit registered")
	var idle := 0
	for j in 160:
		if g.hit[1]<.02: break
		await frames(1)
		check(g.motion[1]==Vector2.ZERO and not g.solo.detour.active(),"no steering while down")
		idle += 1
	check(idle>50,"recovery time")
	await walk_pair("standing back up",180)

func start():
	await stage(41)
	await reset_pair(Vector3(-10.88,.08,1.24),Vector3(-.964,.08,5.8))
	await walk_pair("Doto",360)
	await reset(40)
	barrier = StaticBody3D.new()
	g.add_child(barrier)
	wall(Vector3(0,1,0),Vector3(.12,2,5.4))
	await reset_pair(Vector3(-2,.08,0),Vector3(2,.08,0))
	var span: float = await walk_pair("wall")
	check(span>3.0,"went all the way round")
	key(KEY_F2)
	await reset_pair(Vector3(.68,.08,0),Vector3(-.68,.08,0))
	span = await walk_pair("close through wall")
	check(span>3.0,"no stopping face to face through the wall")
	barrier.free()
	await reset(g.Job.HILL_MOVE)
	var ramp: Array = g.route.hill.ramps[0]
	var z: float = ramp[1]
	await reset_pair(Vector3(-6.82,1.50,z),Vector3(-1.64,.08,z))
	await walk_pair("hill")
	check(g.players[1].position.y>.85,"both on ramp")
	await narrow_turn()
	await sealed()
	await opening()
	await stumble()
	await beyond_wall()
	print("trips ",trips," largest step ",longest)
	check(trips==9,"all routes")
	check(longest<.18,"walk, never teleport")
	if not errors: print("PASS follow around Doto, near and far sides of walls, F2, F3, F4, slope, S bend, closed passage, narrow doors, knockdown and automatic grip")
	quit(int(errors>0))
