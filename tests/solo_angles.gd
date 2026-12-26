extends "res://tests/solo_path.gd"
## The same partition at off-grid angles, followed by a parked pickup.
func start():
	await stage(40)
	barrier = StaticBody3D.new()
	g.add_child(barrier)
	wall(Vector3(0,1,0),Vector3(.22,2.,5.16))
	var timing := PackedInt64Array()
	var trials := 36 if "--long" in OS.get_cmdline_user_args() else 8
	for i in trials:
		var angle := TAU*i/trials+.103
		var center := Vector3(cos(angle*2)*.303,0,sin(angle*3)*.228)
		barrier.transform = Transform3D(Basis(Vector3.UP,angle),center)
		var axis := barrier.basis.x
		await reset_pair(center+axis*2.54+Vector3.UP*.07,center-axis*2.54+Vector3.UP*.07)
		var route = g.solo.detour
		var before: int = route.searches
		for k in 5:
			route.clear()
			var stamp := Time.get_ticks_usec()
			route.plan(g,1,g.players[1].position,g.players[0].position)
			timing.append(Time.get_ticks_usec()-stamp)
			check(route.active(),"exists "+str(angle))
		route.clear()
		await walk_pair("angle "+str(i),295)
		check(route.searches-before<=9,"repeated replan "+str(i))
		if i%3==2: key(KEY_F2)
	barrier.free()
	var car = g.site.rigs[g.site.Rig.PICKUP]
	var park := Vector3(.14,0,.15)
	g.solo.Layout.place(car,park,.37)
	await reset_pair(Vector3(-3.8,.08,0),Vector3(3.8,.08,0))
	await walk_pair("angled pickup")
	check(car.position.distance_to(park)<.1 and car.pilot<0 and car.rider<0 and not g.seat.has(true),"no moving or boarding a parked obstacle")
	timing.sort()
	print("search us ",timing[timing.size()/2],"/",timing[timing.size()*95/100],"/",timing[-1]," n=",timing.size())
	check(longest<.18 and trips==trials+1,"no skips")
	if not errors: print("PASS ",trials," rotated walls, parked pickup, real walking, no jumps or warps")
	quit(int(errors>0))
