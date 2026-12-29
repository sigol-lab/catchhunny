extends "res://tests/contract_play.gd"
const F = preload("res://valley/finds.gd")

func start():
	await town()
	s = g.street()
	var r
	for car in s.rigs:
		if car.visible and car.available and car.pickup: r = car
	check(r!=null,"pickup staged")
	if errors: return await end("")
	r.position = Vector3(572,.036,-12.)
	r.rotation = Vector3(0,PI*.5,0)
	r.force_update_transform()
	r.update_gear()
	var h = g.life.haul
	here(0,r.to_global(Vector3(-1.61,.05,1.385)))
	await run_for(11)
	var hook = h.hook(r,{"size":F.A.SIZE[4]})
	var b = h.make(4,4,0,hook.origin-r.global_basis.x*.42+Vector3.UP*.106,r.rotation)
	await run_for(5)
	key(KEY_Q)
	await run_for(28)
	check(h.units[4].rig==r.machine_id and h.units[4].offset.x<-.22,"retained placement left of bed "+str(h.units[4].offset))
	check(r.dynamics.moment.x< -9.,"over axle")
	var saved = h.pack()
	check(saved.u.filter(func(v): return v[0]==4 and v[4]< -21).size()==1,"offset on wire")
	key(KEY_Q)
	await run_for(5)
	check(not b.freeze,"release")
	h.erase(4)
	here(0,r.to_global(Vector3(-1.91,.06,r.spec[5])))
	await run_for(11)
	key(KEY_F)
	await run_for(13)
	check(r.pilot==0,"drive before upset")
	# The two runs use the same turn inputs with a 1.8 t fixture, changing
	# only its mounting point and the approach speed. No flip flag is set.
	var takeoff := -1
	var first_pose: Transform3D = r.transform
	for pass_id in 2:
		r.transform = first_pose
		r.speed = 2.3 if pass_id==0 else 15.2
		r.wheel_input = 0.
		for t in 72:
			await physics_frame
			g.motion[0] = Vector2(1.,-.32 if pass_id==0 else -1.)
			r.dynamics.clear_payload()
			r.dynamics.add_mass(r,1800.,r.transform*(Vector3(0,.41,0) if pass_id==0 else Vector3(-1.3,3.96,-.13)))
			r.tick(DT)
			if r.dynamics.mode!=r.dynamics.ROAD:
				takeoff = t
				break
		if pass_id==0: check(takeoff<0,"low and slow")
		else: check(takeoff>=0 and r.dynamics.mode==r.dynamics.AIR,"raised load leads to rolling "+str(takeoff))
	await run_for(166)
	check(r.transform.is_finite() and r.dynamics.mode in [r.dynamics.ROAD,r.dynamics.OVERTURNED],"settle after rollover")
	if r.dynamics.mode==r.dynamics.OVERTURNED:
		g.request("recover")
		await run_for(85)
	check(r.dynamics.mode==r.dynamics.ROAD,"can recover a flipped vehicle")
	await end("3.2 off-centre tie-down and payload moment, careful turn, high-CG upset frame %d, recovery"%takeoff)
