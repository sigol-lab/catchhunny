extends "res://tests/starlight_market.gd"
## A scripted 30 fps field reel for visual review, using the practice town.
## Run in a regular window at --fixed-fps 60. Only jump between shots.
const SHOTS := "res://.tests/starlight/film/"
var frame0 := 0

func survey_line(m: float,time0: float):
	g.calendar.restore(2400.*30.+time0)
	g.calendar.light(g)
	rail.meters = m
	c.deck.jump(c.pose())
	for p in 2:
		if c.sitting(p): c.fix_seat(p,true)
	await run_for(108)

func view(a: Vector3,b: Vector3):
	g.cam.global_position = c.deck.to_global(a)
	g.cam.look_at(c.deck.to_global(b),c.deck.global_basis.y)
	g.cam.reset_physics_interpolation()
	g.calendar.light(g)
	c.cabin.animate(rail,.0,false,Vector3.ZERO)
	g.ui.hide()

func shot0(frames0: int,a: Vector3,b: Vector3,focal: Vector3,end_point: Vector3):
	print("Camera ",frame0," ",frames0," @ ",rail.meters," service ",j.sheet().mode," seats ",c.seats," weather ",g.calendar.offset())
	view(a,focal)
	for i in 4: await RenderingServer.frame_post_draw
	for i in frames0:
		var phase0 := float(i)/maxi(1,frames0-1)
		var ease := lerpf(phase0,smoothstep(.0,1.,phase0),.32)
		await step()
		await step()
		g.animate(1./30.)
		view(a.lerp(b,ease),focal.lerp(end_point,ease))
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if picture.save_jpg(SHOTS+"%05d.jpg"%frame0,.966)!=OK:
			check(false,"write frame "+str(frame0))
			return
		frame0 += 1
	check(j.running() and c.seats==[0,1],"both on board between cuts")

func start():
	if DisplayServer.get_name()=="headless" or Engine.max_fps>300:
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(SHOTS)
	await prepare_trip()
	await loaded_history()
	if errors: return await end("")
	g.calendar.restore(2400.*30.+1220.)
	g.calendar.light(g)
	click()
	await run_for(76)
	if not j.running(): check(false,"no train"); return await end("")
	# From the platform past the old handcar, then the rising viaduct.
	await shot0(108,Vector3(14.14,6.26,21.64),Vector3(9.23,3.75,17.63),Vector3(.0,1.52,4.87),Vector3(.0,1.64,8.56))
	await survey_line(448.,1335.)
	await shot0(144,Vector3(-17.84,5.86,17.87),Vector3(-19.73,4.62,6.64),Vector3(.0,1.57,5.22),Vector3(.0,1.5,4.55))
	await survey_line(962.,1716.)
	await shot0(105,Vector3(-4.913,1.801,-3.434),Vector3(-4.16,1.51,-3.993),Vector3(-.831,1.375,-3.806),Vector3(-.831,1.348,-3.806))
	await survey_line(1116.,1775.)
	await shot0(111,Vector3(8.84,2.423,16.03),Vector3(14.493,4.873,19.635),Vector3(.0,1.5,9.594),Vector3(.0,1.635,5.183))
	await survey_line(1924.,1956.)
	await shot0(128,Vector3(-18.342,5.435,16.345),Vector3(-13.453,3.698,12.149),Vector3(.0,1.518,5.471),Vector3(.0,1.291,5.975))
	g.ui.show()
	await final_curve()
	g.calendar.restore(2400.*31.+245.)
	await repeat_mode(2)
	await run_for(58)
	await shot0(89,Vector3(.212,1.42,.572),Vector3(-.365,1.285,.845),Vector3(.12,1.18,4.25),Vector3(.393,1.237,4.25))
	await survey_line(1862.,246.)
	await shot0(116,Vector3(17.363,4.69,-15.364),Vector3(20.417,8.515,-11.49),Vector3(.0,1.345,4.79),Vector3(.0,1.688,4.673))
	check(frame0==801,"reel duration "+str(frame0))
	await end("scripted practice train reel, 801 frames, no album files or network")
