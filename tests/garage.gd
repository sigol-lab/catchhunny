extends SceneTree
# Complete a shift using walk, grab, punch, mode, ride and continuous work inputs.
const Journey = preload("res://tests/town_walk.gd")
var from_town := "--from-town" in OS.get_cmdline_user_args()
const Game = preload("res://net/session.gd")
const Grid = preload("res://tests/walk_grid.gd")
var visual := "--visual" in OS.get_cmdline_user_args()
var g: Game = preload("res://yard.gd").new() if visual else Game.new()
var q: Game.Garage
var repair := false
var actors := [0,1]
var order := [-1,-1]
var count := 3
var label := ""
var frames := 0
var failed := false
var trace := false
var resume := false
var observer := SubViewport.new()
var peer := Game.new()

var foot := "--foot" in OS.get_cmdline_user_args()
func _initialize():
	call_deferred("start")

func fail(msg: String):
	if not failed:
		print("FAIL ",label," ",msg," t=",int(g.elapsed)," ids ",order," poses ",where(0),where(1)," parts ",q.hand," stage ",q.stage," state ",q.state)
		for p in actors:
			var i: int = order[p]
			if i>=0:
				print(p," item ",i," pos ",q.ware[i].position," nearest ",q.nearest(p)," slot ",q.SPEC[i][1]," fits ",q.point_fits(i))
		failed = true
	quit(1)

func moment():
	frames += 1
	g.tick(1.0/60)
	if not visual and frames%10==0:
		g.animate(0.06)
	if frames%100==0:
		var data := g.live_frame()
		if data.size()>=1080:
			fail("wire size")
		peer.on_packet("F",data)
		peer.animate(0.02)
		if peer.job!=g.job or peer.work_done!=g.work_done:
			fail("room or progress mismatch")
		elif g.job==g.Job.HOME:
			if peer.site or peer.home.seated!=g.home.seated:
				fail("home wire mismatch")
		elif not peer.site or peer.site.hand!=q.hand or peer.site.state!=q.state:
			fail("wire mismatch")
	if frames>113000:
		fail("overrun")

func stop(n: int):
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	for k in n:
		await physics_frame

func pt(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func where(p: int) -> Vector2:
	return pt(g.players[p].position)

func walk(dest: Array, who := [0,1], avoid := false, pace := 1.0):
	var paths := [[],[]]
	for p in who:
		var grid := Grid.new()
		grid.init(g,0.48)
		if avoid:
			for i in q.ware.size():
				if q.state[i]==q.LOOSE and i!=q.hand[p] and not q.hand.has(i):
					grid.block(q.ware[i],0.4)
		var end: Vector2 = dest[p]
		paths[p] = grid.path(g.players[p].position,Vector3(end.x,0,end.y))
		paths[p].append(Vector3(end.x,0,end.y))
	if trace:
		print("walk ",dest," ",paths)
	for frame in 1000:
		var completed := true
		for p in who:
			g.motion[p] = Vector2.ZERO
			if paths[p].is_empty():
				continue
			completed = false
			var d := pt(paths[p].front())-where(p)
			if d.length()<(0.21 if paths[p].size()==1 else 0.145):
				paths[p].pop_front()
			else:
				g.motion[p] = (d*4.2).limit_length(pace)
			if frame>0 and frame%140==0:
				g.act(p,"jump")
		if completed:
			await stop(6)
			return
		if frame%126==125 and where(0).distance_to(where(1))<1.0:
			g.motion[0] = Vector2.LEFT
			g.motion[1] = Vector2.RIGHT
			for k in 20:
				await physics_frame
		await physics_frame
	fail("walk %s"%[paths])

func press(key: String):
	for p in actors:
		g.act(p,key)

func service_at(i: int) -> Vector2:
	var delta := pt(q.SPEC[i][1])
	if i<6:
		delta.x = 2.54*signf(delta.x)
	else:
		delta.y = 3.23*signf(delta.y)
	return delta

func hardware(i: int) -> Vector2:
	var qpos := pt(q.ware[i].position)
	if i==10:
		return qpos+Vector2(0,1.0)
	if i<=5:
		return qpos+Vector2(0.95 if i in [0,2,5] else -0.95,0)
	if i in [6,7]:
		return qpos+Vector2(0,1.09)
	return qpos+Vector2(0,-0.89)

func pair(a: int,b: int):
	actors = [0,1] if b>=0 else [0]
	order = [a,b]
	label = "pick"
	var service := [where(0),where(1)]
	var source := [where(0),where(1)]
	var target := [where(0),where(1)]
	for p in actors:
		var i: int = order[p]
		service[p] = service_at(i)
		source[p] = hardware(i) if repair else service[p]
		var mat := pt(q.TARGETS[q.SPEC[i][4]])
		target[p] = mat+Vector2(g.SIDES[p]*1.18,g.SIDES[p]*1.25)
	await walk(source,actors,repair)
	if not repair:
		press("punch")
		await stop(20)
	for p in actors:
		if q.nearest(p)!=order[p]:
			fail("nearest part")
			return
	press("grab")
	await stop(28)
	for p in actors:
		if q.hand[p]!=order[p]:
			fail("pickup")
			return
	label = "bring"
	await walk(service if repair else target,actors,repair)
	if repair:
		for p in actors:
			var end := service_at(order[p])
			g.motion[p] = (pt(q.SPEC[order[p]][1])-end).normalized()
		for f in 19:
			await physics_frame
	await stop(32)
	press("grab")
	await stop(18)
	if repair:
		press("punch")
		await stop(15)
	for p in actors:
		if q.state[order[p]]!=(q.FIXED if repair else q.BANKED):
			fail("set")
			return
	print("  ",order," t=",int(g.elapsed))

func engine():
	label = "motor"
	actors = [0,1]
	order = [11,11]
	var start := pt(q.ware[11].position)
	var dest := Vector2(0.3,-2.94) if repair else Vector2(0,-17.5)
	if not repair:
		start = Vector2(0.3,-3.16)
	await walk([start-Vector2(1.37,0),start+Vector2(1.37,0)],actors,repair)
	if not repair:
		g.act(0,"punch")
		await stop(18)
	press("grab")
	await stop(50)
	if q.hand!=[11,11]:
		fail("motor grip")
		return
	for f in 690:
		var good := true
		for p in 2:
			var d := dest+Vector2(g.SIDES[p]*1.41,0)-where(p)
			g.motion[p] = (d*4.1).limit_length()
			if d.length()>0.12:
				good = false
		if good:
			break
		await physics_frame
	await stop(35)
	g.act(0,"grab")
	if q.hand[1]>=0:
		g.act(1,"grab")
	if repair:
		g.act(1,"punch")
	await stop(34)
	if q.state[11]!=(q.FIXED if repair else q.BANKED):
		fail("engine bank")
	print("  motor t=",int(g.elapsed))

func color():
	label = "painting"
	await walk([Vector2(-2.62,0),Vector2(2.62,0)])
	if foot:
		g.sprinting = [true,true]
	else:
		press("strap")
	g.acting = [true,true]
	for k in 400:
		if q.coats[0]==1.0 and q.coats[1]==1.0:
			break
		await physics_frame
	await walk([Vector2(0,-3.57),Vector2(0,3.57)])
	for k in 400:
		if q.finished_paint():
			break
		await physics_frame
	g.acting = [false,false]
	g.sprinting = [false,false]
	if not q.finished_paint():
		fail("paint "+str(q.coats))

func release_car():
	label = "test lane"
	await walk([Vector2(-2.39,0),Vector2(2.39,0)])
	press("ride")
	if not g.seat.has(true):
		fail("ride")
		return
	g.motion[g.driver] = Vector2.UP
	for k in 456:
		if g.truck.position.z< -19.13:
			break
		await physics_frame
	await stop(95)

func crush():
	label = "press"
	await walk([Vector2(-3.91,3.81),pt(q.SWITCH)])
	if foot:
		g.sprinting[1] = true
		g.acting[1] = true
		await stop(320)
		g.sprinting[1] = false
		g.acting[1] = false
	else:
		g.act(1,"strap")
		await stop(111)

func reload_data():
	var round_time := g.elapsed
	var stage := q.stage
	var done := g.work_done
	var request := 108 if repair else 107
	for p in 2:
		g.decide(p,"vote6")
	await stop(4)
	peer.on_packet("F",g.live_frame())
	if peer.job!=g.Job.HOME or peer.site:
		fail("home before reload")
	var file := g.book.path
	g.book = g.Wallet.new()
	g.book.path = file
	g.book.load_book()
	g.shifts.refresh(g)
	for p in 2:
		g.decide(p,"vote"+str(request))
	if g.site!=q or q.stage!=stage or g.work_done!=done or absf(g.elapsed-round_time)>0.01:
		fail("resume")
	peer.on_packet("F",g.live_frame())
	if peer.job!=g.job or not peer.site or peer.site.state!=q.state or peer.work_done!=done:
		fail("guest after resume")
	print("RESUMED ",g.job," ",done," at ",round_time," s")
	await stop(12)

func start():
	for option in OS.get_cmdline_user_args():
		if option=="--restore":
			repair = true
		if option=="--trace":
			trace = true
		if option=="--overnight":
			resume = true
		if option.begins_with("--cars="):
			count = int(option.get_slice("=",1))
	root.add_child(g)
	observer.own_world_3d = true
	root.add_child(observer)
	observer.add_child(peer)
	peer.my = 1
	peer.online = true
	for game in [g,peer]:
		if game==g and visual:
			game.set_physics_process(false)
			game.album.enabled = false
			game.online = true
			game.quality = "플레이 리플레이"
			game.enter()
		else:
			game.create_game(false)
			game.setup_work()
	g.started = true
	g.book.path = "res://.tests/garage_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	if from_town:
		if not await Journey.approach(g,8 if repair else 7):
			quit(1)
			return
	else:
		g.configure_work(8 if repair else 7,false)
	q = g.garage
	physics_frame.connect(moment)
	await stop(39)
	count = mini(count,q.CARS)
	for visit in count:
		if repair:
			await engine()
			await pair(10,-1)
			await pair(0,1)
			await pair(2,3)
			if resume and visit==0:
				await reload_data()
			await pair(4,5)
			await pair(6,7)
			await pair(8,9)
			await color()
			await release_car()
		else:
			await pair(0,1)
			await pair(2,3)
			await pair(4,5)
			if resume and visit==0:
				await reload_data()
			await pair(8,9)
			await pair(6,7)
			await pair(10,-1)
			await engine()
			await crush()
		if visit+1<q.CARS and q.stage!=visit+1:
			fail("no next car")
			return
		print("Car ",visit+1," progress ",g.work_done," at ",int(g.elapsed))
	if count==q.CARS:
		if not g.finished or g.work_done!=q.CARS*(q.SPEC.size()+1) or g.book.data.rows.size()!=1 or g.book.data.cash!=g.Atlas.payment(g.job,g.elapsed):
			fail("settlement")
			return
		print("PASS full ",g.Wallet.JOBS[g.job]," %d parts, %d cars, paid once at "%[q.SPEC.size()*q.CARS,q.CARS],int(g.elapsed)," s")
		if "--round-trip" in OS.get_cmdline_user_args():
			physics_frame.disconnect(moment)
			if not await preload("res://tests/homeward.gd").check_trip(g):
				quit(1)
				return
	if visual:
		g.get("sound").stop_all()
		await stop(15)
	quit(1 if failed else 0)
