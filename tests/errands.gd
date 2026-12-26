extends SceneTree
## Finish the two short practice jobs with player input, then read the shared
## ledger from disk. The third short trip starts in town in road_return.gd.
const Journey = preload("res://tests/town_walk.gd")
var from_town := "--from-town" in OS.get_cmdline_user_args()
const Game = preload("res://net/session.gd")
const DT := 1.0/60
var g := Game.new()
var frame := 0
var rinse_start := 0
var next_check := 0
var worker := 0
var wash_time := 0.0
var stop := false

var foot := "--foot" in OS.get_cmdline_user_args()
func _initialize():
	call_deferred("start")

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/errands_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	if from_town:
		if not await Journey.approach(g,g.Job.WASH):
			quit(1)
			return
	else:
		g.configure_work(g.Job.WASH,false)
	if foot:
		g.sprinting = [true,true]
	else:
		g.act(1,"ride") # Start on foam on both sides of the truck.
	physics_frame.connect(step)

func approach(p: int,target: Vector3,radius: float) -> bool:
	var gap := target - g.players[p].position
	var walk := Vector2(gap.x,gap.z)
	g.motion[p] = (walk*3.0).limit_length()
	return walk.length()<radius

func fail(message: String):
	stop = true
	print("FAIL ",message," at ",g.elapsed," s, ",g.work_done," done, ",g.players[0].position," ",g.players[1].position," hands ",g.held)
	quit(1)

func wash():
	# Foam and then rinse, walking the full length of the truck each way.
	var ready := true
	for spot in g.spots:
		if spot.value<1.0:
			ready = false
	if not foot and ready and g.foam_mode[0]:
		for p in 2:
			g.act(p,"ride")
		rinse_start = frame
	var phase := (frame-rinse_start)%600
	for p in 2:
		var end := 1.0 if phase<300 else -1.0
		approach(p,g.truck.position+Vector3(2.43*g.SIDES[p],0,3.63*end),0.1)
		g.acting[p] = true

func clean():
	var p := worker
	var partner := 1-p
	approach(partner,Vector3(6.3*g.SIDES[partner],0,7.0),0.2)
	var j: int = g.held[p]
	if j<0:
		var best := INF
		for i in g.items.size():
			if not g.disposed[i]:
				var d := g.players[p].position.distance_to(g.items[i].position)
				if d<best:
					best = d
					j = i
		if j>=0 and approach(p,g.items[j].position,0.98):
			g.act(p,"grab")
	elif approach(p,g.BIN_POSITIONS[j%2],1.27):
		g.act(p,"grab")
		if not g.disposed[j]:
			fail("misplaced item %d"%j)
		worker = partner

func step():
	if stop:
		return
	frame += 1
	if not g.finished:
		if g.job==g.Job.WASH:
			wash()
		else:
			clean()
	else:
		# A held spray or another interaction after completion cannot pay twice.
		if g.job==g.Job.CLEAN:
			g.act(worker,"grab")
	g.tick(DT)
	if frame>9000:
		fail("timed out")
		return
	if not g.finished:
		next_check = frame+45
		return
	if frame<next_check:
		return
	var saved := g.Wallet.new()
	saved.path = g.book.path
	saved.load_book()
	if g.job==g.Job.WASH:
		if g.work_done!=24 or saved.data.rows.size()!=1 or saved.data.cash!=375:
			fail("wash count or payout")
			return
		wash_time = g.elapsed
		g.sprinting = [false,false]
		if from_town:
			physics_frame.disconnect(step)
			g.acting = [false,false]
			g.motion = [Vector2.ZERO,Vector2.ZERO]
			if "--round-trip" in OS.get_cmdline_user_args():
				if not await preload("res://tests/homeward.gd").check_trip(g):
					quit(1)
					return
			if not await Journey.approach(g,g.Job.CLEAN):
				fail("walk to cleanup")
				return
			physics_frame.connect(step)
		else:
			g.configure_work(g.Job.CLEAN,false)
		frame = 0
		return
	if g.work_done!=12 or saved.data.rows.size()!=2 or saved.data.cash!=775:
		fail("cleanup count or payout")
		return
	print("PASS 24 foamed and rinsed in %.1f s, 12 sorted in %.1f s, saved 375+400 once each"%[wash_time,g.elapsed])
	if "--round-trip" in OS.get_cmdline_user_args():
		physics_frame.disconnect(step)
		if not await preload("res://tests/homeward.gd").check_trip(g):
			quit(1)
			return
	stop = true
	quit()
