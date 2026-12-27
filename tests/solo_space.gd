extends "res://tests/solo_path.gd"
## Two roles, both sides of a wall, and a corridor with neither side open.
## A follower who is told to wait must not move, even on a collision.
func approach(leader: int,closed: int):
	if g.my!=leader: key(KEY_F2)
	var helper := 1-leader
	barrier = StaticBody3D.new()
	g.add_child(barrier)
	for sign0 in [-1,1]:
		if closed==sign0 or closed==2:
			wall(Vector3(sign0*.63,1.,-3.1),Vector3(.11,2.2,13.4))
	var start0 := Vector3(0,.065,2.)
	var start1 := Vector3(0,.065,1.12)
	await reset_pair(start0,start1)
	var last: Vector3 = g.players[helper].position
	# No steering around a stationary partner or when F3 is off.
	await frames(10)
	check(g.players[helper].position.distance_to(last)<.061,"stationary")
	key(KEY_F3)
	move(true)
	await frames(21)
	move(false)
	await frames(6)
	check(g.players[helper].position.distance_to(last)<.067,"wait for F3")
	key(KEY_F3)
	move(true)
	var side := .0
	var direction := .0
	for i in 83:
		await frames()
		var at: Vector3 = g.players[helper].position
		if absf(at.x)>side:
			side = absf(at.x)
			direction = at.x
		longest = maxf(longest,last.distance_to(at))
		last = at
	move(false)
	await frames(3)
	var walked: float = start0.z-g.players[leader].position.z
	print("Approach ",leader," wall ",closed," leader ",g.players[leader].position," helper ",last," lateral ",direction," metres ",walked)
	check(walked>2.7 and (side>.65 if closed!=2 else side<.35),"forward progress "+str([leader,closed,walked,side]))
	if absi(closed)==1: check(direction*closed<0.,"choose the open shoulder")
	barrier.free()

func start():
	await stage(40)
	for p in 2:
		for barrier_side in [0,1,-1,2]: await approach(p,barrier_side)
	check(longest<.132,"steer never teleport "+str(longest))
	if not errors: print("PASS F3 yields physically on either side, narrow passage, both leaders and standby")
	quit(int(errors>0))
