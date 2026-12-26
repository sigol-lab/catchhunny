extends "res://tests/rig_dynamics.gd"
const B = preload("res://village/backroads.gd")

func run_hill(center: Vector2,dir: Vector2,sprint: bool,idx:=3,throttle:=1.,resume:=false) -> Dictionary:
	g.round_id += 1
	await stage_site(g.Job.VILLAGE)
	var r: Rig = yard.rigs[idx]
	var before := center-dir*41.
	r.transform = B.ground_pose(before,atan2(-dir.x,-dir.y),r.spec[1]*.342)
	r.target_pose = r.transform
	r.update_gear()
	r.contacts.sync_guard()
	g.Space.place_vehicle(r)
	await board(r,0)
	await board(r,1)
	if resume: yard.assign(g.Job.BIG_WASH)
	g.sprinting[0] = sprint
	g.motion[0] = Vector2.UP*throttle
	var restored := false
	var landed := 0.
	var error := 0.
	var largest_turn := 0.
	var speed_change := 0.
	var airborne_start := 0.
	var max_flight := 0.
	var free_time := 0.
	var drag := Vector3.ZERO
	var airborne := 0
	var top := 0.
	var fast := 0.
	var gap := 0.
	var wheels := 0
	var frames := 0
	var limit := 680 if sprint else 1410
	for i in limit:
		var last_rot := r.quaternion
		var was := r.position
		var old := r.dynamics.mode
		await advance(1)
		frames += 1
		var diff: Vector3 = r.position-was
		var here := Vector2(r.position.x,r.position.z)
		fast = maxf(fast,absf(r.speed))
		if old==D.FLIGHT:
			largest_turn = maxf(largest_turn,last_rot.angle_to(r.quaternion))
		if old!=r.dynamics.mode:
			print("mode ",r.dynamics.mode," time ",i," pose ",r.position," velocity ",r.dynamics.loose_velocity," speed ",r.speed)
		if r.dynamics.mode==D.FLIGHT:
			airborne += 1
			top = maxf(top,r.position.y-g.floor_at(r.position))
			gap += Vector2(diff.x,diff.z).length()
			if old==D.ROAD:
				drag = r.dynamics.loose_velocity
				airborne_start = r.position.y
				free_time = 0.
			else:
				free_time += 1./60.
				var y := airborne_start+drag.y*free_time-4.905*free_time*free_time
				error = maxf(error,absf(y-r.position.y))
				speed_change = maxf(speed_change,absf(drag.x-r.dynamics.loose_velocity.x)+absf(drag.z-r.dynamics.loose_velocity.z))
			max_flight = maxf(free_time,max_flight)
			check(g.seat==[true,true] and not r.can_boost(),"seats and input lock")
			if airborne==9:
				g.decide(1,"ride")
				g.decide(0,"recover")
				g.decide(0,"strap")
				check(g.seat==[true,true] and r.dynamics.mode==D.FLIGHT,"no mid-air escape or reset")
				g.motion[0] = Vector2(.7,.7)
			if not airborne%5:
				replica(r,"flight")
				var remote: Rig = peer.site.rigs[idx]
				check(absf(remote.speed-r.speed)<.17 and absf(remote.dynamics.loose_velocity.y-r.dynamics.loose_velocity.y)<.009,"remote flight speed")
				check(g.live_frame().size()==1076,"no datagram growth")
			if resume and not restored and airborne>31:
				restored = true
				var pos := r.position
				var v := r.dynamics.loose_velocity
				var store := {}
				g.shifts.capture(g,store,store,false,false)
				check(store.has("outbound"),"mid-air checkpoint")
				await stage_site(g.Job.TEST_YARD)
				await stage_site(g.Job.VILLAGE)
				g.online = true
				check(g.shifts.restore_slot(g,store),"restore airborne route")
				g.online = false
				r = yard.rigs[idx]
				check(r.dynamics.mode==D.FLIGHT and pos.distance_to(r.position)<.02 and v.distance_to(r.dynamics.loose_velocity)<.33,"restore velocity and pose")
				drag = r.dynamics.loose_velocity
				airborne_start = r.position.y
				free_time = 0.
		if old==D.FLIGHT and r.dynamics.mode==D.ROAD:
			wheels += 1
			landed = r.speed
			g.motion[0] = Vector2.UP*throttle
			g.sprinting[0] = sprint
			check(r.speed>12. and r.position.distance_to(was)<.76,"momentum on landing")
			replica(r,"touchdown")
		if i%27==0 and "--trace" in OS.get_cmdline_user_args():
			print("progress ",(here-center).dot(dir)," speed ",r.speed," y ",r.position.y," grade ",r.basis.z.y)
		if (here-center).dot(dir)>35. and r.dynamics.mode==D.ROAD: break
	g.motion[0] = Vector2.ZERO
	g.sprinting[0] = false
	print("crest ",center," ",r.kind," fast ",sprint," ticks ",frames," max ",fast," beyond ",(Vector2(r.position.x,r.position.z)-center).dot(dir)," air ",airborne," apex ",top," gap ",gap," landed ",wheels)

	check((Vector2(r.position.x,r.position.z)-center).dot(dir)>34. and r.dynamics.mode==D.ROAD,"cross crest and land")
	check(error<.004 and speed_change<.008,"gravity only, no steering or throttle in air")
	check(largest_turn<.19,"stable pitch at touchdown")
	check(g.seat==[true,true] and r.rider==1 and r.pilot==0 and resume==restored,"both occupants stay")
	print("flight error ",error," speed deviation ",speed_change," angle ",largest_turn," restored ",restored)
	return {"height":top,"landed":landed,"time":max_flight,"flights":wheels}

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	var hill := Vector2(180,960)
	var low := await run_hill(hill,Vector2.UP,false,3,.42)
	var normal := await run_hill(hill,Vector2.UP,false)
	var high := await run_hill(hill,Vector2.UP,true)
	check(low.flights==0 and normal.flights==1 and high.flights==1,"low speed stays planted")
	check(normal.height>.6 and high.height>normal.height+1.1 and normal.time<high.time and normal.landed<high.landed,"real speed and tangent affect launch")
	var west := await run_hill(Vector2(-400,1150),-Vector2(1,1).normalized(),true)
	var east := await run_hill(Vector2(1090,840),Vector2(1,1).normalized(),true,2)
	check(west.flights>=2 and east.flights>=2,"oblique double crests")
	await run_hill(hill,Vector2.UP,true,3,1.,true)
	if not errors: print("PASS slow, cruise and boost, 3 real hills, occupied cars, 2 consecutive crests, trajectory and airborne restore")
	quit(int(errors>0))
