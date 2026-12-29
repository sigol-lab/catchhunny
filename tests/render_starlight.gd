extends "res://tests/render_route.gd"
## One uninterrupted, rendered first train. Normal engine scheduling, follow
## camera, visible HUD. Only the six platform repairs and boarding positions
## are fixtures. No readback, process stepping or scripted camera cuts.
func start():
	if DisplayServer.get_name()=="headless" or Engine.max_fps>300:
		quit(1)
		return
	set_meta("practice_job",41)
	var boot := Time.get_ticks_msec()
	root.add_child(g)
	g.solo.follow = false
	g.solo.assist = false
	await RenderingServer.frame_post_draw
	load_ms = Time.get_ticks_msec()-boot
	await ticks(80)
	check(g.job==41 and g.solo and g.book.memory_only and not g.link.active and not g.cloud,"practice only")
	var rail = g.life.rail
	var car = g.life.carriage
	var trip = g.life.journey
	for row in [[1,1],[2,0],[0,0],[0,1],[1,0],[2,1]]: rail.finish(0,row[0],row[1])
	await ticks(30)
	check(rail.ready() and car.active() and rail.path.id==0,"unobstructed route")
	if errors: quit(1); return
	for p in 2:
		car.place(p,Vector3(.0,.094,-4.378 if p else -3.241),.0,true)
	await ticks(100)
	for k in [KEY_F,KEY_F2,KEY_F,KEY_F2]:
		await tap(k)
	check(car.seats==[0,1] and g.my==0,"two window seats "+str(car.seats))
	if errors: quit(1); return
	g.calendar.restore(2400.*30.+2272.)
	g.calendar.light(g)
	await ticks(54)
	var cash: int = g.book.data.cash
	var photos: int = g.album.file_list.size()
	var gap := .0
	var packet := 0
	var obstruction := 0
	var physics := []
	var changes := {}
	var warm := "--warm" in OS.get_cmdline_user_args()
	RenderingServer.frame_post_draw.connect(post)
	watch = true
	record("ride")
	var start_ms := Time.get_ticks_msec()
	click()
	await ticks(6)
	check(rail.running and trip.running(),"departure with LMB")
	if errors: quit(1); return
	var n := 0
	while rail.running and n<(255 if warm else 23600):
		await physics_frame
		n += 1
		if not rail.running: break
		physics.append(roundi(1e6*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)))
		if rail.obstructed: obstruction += 1
		if n%18: continue
		if car.seats!=[0,1]:
			check(false,"seat lost before arrival")
			break
		for p in 2:
			gap = maxf(gap,car.local_pos(p).distance_to(car.Art.SEAT[p]))
		changes[trip.last_mark] = true
		packet = maxi(packet,g.live_frame().size())
		if not n%1800:
			print("Travel ",n," meters ",rail.meters," time_ms ",Time.get_ticks_msec()-start_ms," gap ",gap," max_us ",peak)
	var total := Time.get_ticks_msec()-start_ms
	watch = false
	RenderingServer.frame_post_draw.disconnect(post)
	stats()
	physics.sort()
	if physics:
		print("physics_us ",physics[physics.size()/2],"/",physics[physics.size()*95/100],"/",physics[-1]," packet ",packet)
	print("Ride ticks ",n," elapsed_ms ",total," obstruction ",obstruction," seat ",gap," marks ",changes," finish ",rail.meters)
	check(gap<.01 and packet>0 and packet<=1076 and car.seats==[0,1],"frame and seat stability")
	check(g.book.data.cash==cash and g.album.file_list.size()==photos and not g.album.busy,"no auto photo or charge")
	if not warm:
		check(not rail.running and rail.dock==1 and changes.size()==5,"five scenes and arrival")
		check(trip.sheet().trips==[1,0,0,0] and trip.sheet().first==30,"one dated ticket")
	if not errors: print("PASS rendered departure" if warm else "PASS continuous train, both riders with HUD, sunrise and one station arrival")
	g.sound.stop_all()
	quit(int(errors>0))
