extends SceneTree
# Two independent workers, mirroring their inputs across the courtyard.
const Journey = preload("res://tests/town_walk.gd")
var from_town := "--from-town" in OS.get_cmdline_user_args()
const Game = preload("res://net/session.gd")
var visual := "--visual" in OS.get_cmdline_user_args()
var g: Game = preload("res://yard.gd").new() if visual else Game.new()
var q: Game.Inn
var peer := Game.new()
var viewport := SubViewport.new()
var row := 1
var slot := 0
var task := ""
var trace := false
var frames := 0
var errors := 0
var once := false
var overnight := false
var aim := Vector2.ZERO

func _initialize():
	call_deferred("start")

func fail(why: String):
	if not errors:
		print("FAIL ",task," id ",slot," ",why," t=",int(g.elapsed)," pos ",g.players[0].position," ",g.players[1].position," hand ",q.hand," stock ",q.stock," walls ",q.state," score ",g.work_done)
		for i in q.PLACES:
			if q.stock[i]!=q.ABSENT:
				print("Loose ",i," ",q.planks[i].position)
		for p in 2:
			if q.hand[p]>=0:
				print("Part ",p," ",q.planks[q.hand[p]].position)
			print("Near ",p," ",q.closest(p)," rack ",q.near_rack(p)," slots ",q.near_slot(g.players[p].position,[0,1,2,3],1.62))
	errors += 1
	quit(1)

func simulate():
	frames += 1
	g.tick(1.0/60)
	if not visual and frames%10==0:
		g.animate(0.06)
	if frames%90==0:
		var packet := g.live_frame()
		if packet.size()>1079:
			fail("packet size")
		peer.on_packet("F",packet)
		peer.animate(0.06)
		if not peer.inn or peer.work_done!=g.work_done or peer.inn.stock!=q.stock or peer.inn.state!=q.state or peer.inn.hand!=q.hand:
			fail("not in sync")
	if frames>108000:
		fail("overrun")

func wait_frames(n: int):
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	for k in n:
		await physics_frame

func both(key: String):
	for p in 2:
		g.act(p,key)

func mid() -> float:
	return row*7.36

func id(p: int) -> int:
	return (p+(2 if row>0 else 0))*7+slot

func target() -> Vector2:
	var at := q.panel_bodies[id(1)].position
	if slot<5:
		return Vector2(at.x-1.26,at.z)
	return Vector2(at.x,at.z+(1.25 if slot==5 else -1.25))

func walk(x: float,z: float,cap := 1.0):
	aim = Vector2(x,z)
	if trace:
		print("Walk ",aim)
	for k in 666:
		var ready := true
		for p in 2:
			var body := g.players[p]
			var delta := Vector2(x*g.SIDES[p]-body.position.x,z-body.position.z)
			g.motion[p] = (delta*4.62).limit_length(cap)
			if delta.length()>0.093:
				ready = false
		if ready:
			await wait_frames(6)
			return
		await physics_frame
	fail("walking to %s"%aim)

func repair_pipe():
	task = "pipes"
	await walk(3,mid())
	await walk(8.4,mid())
	await walk(10.16,mid()+1.63*row)
	await wait_frames(26)
	both("punch")
	await wait_frames(24)
	if q.valves_fixed.count(true)!=(2 if row>0 else 4):
		fail("valve")
	await walk(8.1,mid())
	await walk(3.03,mid())

func tear():
	task = "break"
	var pos := target()
	if slot>=2:
		await walk(3.0,mid())
		await walk(8.44,mid())
		if slot<5:
			await walk(8.44,pos.y)
	else:
		await walk(3.02,mid())
	await walk(pos.x,pos.y)
	for k in 2:
		both("punch")
		await wait_frames(36)
	for p in 2:
		if q.state[id(p)]!=q.OPEN:
			fail("not torn")
	both("grab")
	await wait_frames(23)
	if q.hand.min()<0:
		fail("reclaim timber")
	task = "skip"
	if slot>=2:
		await walk(8.47,pos.y)
		await walk(8.47,mid())
		await walk(3.03,mid())
	await walk(2.48,row*3.42)
	await walk(1.38,row*2.04)
	await wait_frames(22)
	both("grab")
	await wait_frames(22)
	if q.stock.has(q.SCRAP):
		fail("skip not clean")
	print("Dismantled ",slot," from ",row," at ",int(g.elapsed))

func build_wall():
	task = "timber"
	await walk(2.06,4.58*row)
	both("grab")
	await wait_frames(35)
	if q.hand.min()<0 or q.hand[0]==q.hand[1]:
		fail("pick new board")
	task = "mount"
	var pos := target()
	if slot in [2,4,0,1]:
		pos.y = move_toward(pos.y,mid(),0.92)
	if slot>=2:
		await walk(2.5,mid())
		await walk(8.44,mid())
		if slot<5:
			await walk(8.44,pos.y)
	else:
		await walk(2.04,pos.y)
	await walk(pos.x,pos.y)
	await wait_frames(41)
	for p in 2:
		if q.hand[p]<0:
			fail("lost grip")
			return
	both("grab")
	await wait_frames(17)
	for p in 2:
		if q.state[id(p)]!=q.FIT:
			fail("missed socket "+str(q.panel_bodies[id(p)].position))
	both("punch")
	await wait_frames(33)
	for p in 2:
		if q.state[id(p)]!=q.NAILED:
			fail("nail missing")
	task = "paint"
	for p in 2:
		for k in p+(3 if row<0 else 1):
			g.act(p,"strap")
	g.acting = [true,true]
	for k in 269:
		if q.state[id(0)]==q.FINISH and q.state[id(1)]==q.FINISH:
			break
		await physics_frame
	g.acting = [false,false]
	both("ride")
	if q.state[id(0)]!=q.FINISH or q.state[id(1)]!=q.FINISH:
		fail("paint incomplete")
	if slot>=2:
		await walk(8.39,mid())
		await walk(2.94,mid())
	else:
		await walk(2.66,pos.y)
	print("Finished ",slot," from ",row," at ",int(g.elapsed))

func save_and_return():
	var before := g.work_done
	var now := g.elapsed
	for p in 2:
		g.decide(p,"vote6")
	await wait_frames(6)
	var path := g.book.path
	g.book = g.Wallet.new()
	g.book.path = path
	g.book.load_book()
	g.shifts.refresh(g)
	for p in 2:
		g.decide(p,"vote109")
	if g.job!=9 or before!=g.work_done or absf(g.elapsed-now)>0.02:
		fail("resumed work")
	print("RESUMED ",g.job," ",before," at ",now," s")
	await wait_frames(8)

func start():
	var options := OS.get_cmdline_user_args()
	trace = "--trace" in options
	overnight = "--overnight" in options
	once = "--demo" in options
	root.add_child(g)
	viewport.own_world_3d = true
	root.add_child(viewport)
	viewport.add_child(peer)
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
	g.book.path = "res://.tests/inn_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.started = true
	if from_town:
		if not await Journey.approach(g,9):
			quit(1)
			return
	else:
		g.configure_work(9,false)
	q = g.inn
	physics_frame.connect(simulate)
	await wait_frames(30)
	for r in [1,-1]:
		row = r
		await repair_pipe()
		for k in 7:
			if not q.needs_wall(k): continue
			slot = k
			await tear()
		if overnight and r==1:
			await save_and_return()
		for k in [2,3,4,5,6,0,1]:
			if not q.needs_wall(k): continue
			slot = k
			await build_wall()
		if once:
			break
	if not once and (not g.finished or g.work_done!=q.wall_count()*5+4 or g.book.data.cash!=3125 or g.book.data.rows.size()!=1 or g.book.data.get("shifts",{}).has("9")):
		fail("payout")
		return
	if not once:
		print("PASS inn %d sections, 4 leaks, 4 paints, progress, shared payment at "%q.wall_count(),int(g.elapsed)," s, ",g.live_frame().size()," bytes")
		if "--round-trip" in OS.get_cmdline_user_args():
			physics_frame.disconnect(simulate)
			if not await preload("res://tests/homeward.gd").check_trip(g):
				quit(1)
				return
	if visual:
		g.get("sound").stop_all()
		await wait_frames(15)
	quit(mini(1,errors))
