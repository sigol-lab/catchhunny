extends SceneTree
# Full three-car contract with only 2D control vectors and action events.
const Journey = preload("res://tests/town_walk.gd")
var from_town := "--from-town" in OS.get_cmdline_user_args()
const Game = preload("res://net/session.gd")
var g := Game.new()
var frames := 0
var intermission := "--resume" in OS.get_cmdline_user_args()
var phase := 0
var car := 0
var paths := [[],[]]
var stage := [0,0]
var direction := [1,1]
var last_done := 0
var last_change := 0
var debug := 0

var foot := "--foot" in OS.get_cmdline_user_args()
func _initialize():
	call_deferred("start")

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/wash_%d.json"%OS.get_process_id()
	if from_town:
		if not await Journey.approach(g,4):
			quit(1)
			return
	else:
		g.configure_work(4,false)
	physics_frame.connect(run)

func v2(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func cc(p: int, end: int) -> Vector2:
	return Vector2(g.SIDES[p]*2.32,end*3.45)

func course(p: int):
	var side: int = g.SIDES[p]
	var front := [10,23,9,8,11,7] if p==0 else []
	var back := [] if p==0 else [22,21,20,19]
	var route := [cc(p,-1)]+front+[cc(p,-1)]
	for n in [0,5,1,2,3,6,4]:
		route.append(n+p*12)
	route += [cc(p,1)]+back+[cc(p,1),Vector2(side*4.79,0)]
	if stage[p]%2:
		route.reverse()
	paths[p] = route

func aim(i: int, to: Vector2) -> bool:
	var d := to-v2(g.players[i].position)
	g.motion[i] = (d*2.8).limit_length()
	return d.length()<0.18

func run_tools(p: int):
	if stage[p]>2:
		aim(p,v2(g.truck.position)+Vector2(g.SIDES[p]*2.2,0.94))
		return
	if not foot and g.nozzle[p]!=stage[p]:
		g.act(p,"strap")
		return
	if paths[p].is_empty():
		stage[p] += 1
		if stage[p]<=2:
			course(p)
		return
	var k = paths[p][0]
	if k is Vector2:
		if aim(p,v2(g.truck.position)+k):
			paths[p].pop_front()
		return
	var mark: Dictionary = g.spots[k]
	if mark.value>=stage[p]+1:
		paths[p].pop_front()
		return
	var target := v2(mark.p)
	var n := v2(mark.normal)
	# The windshield is set back from the bumper.
	var extra := 1.15 if k in [11,23] else (0.75 if stage[p]==1 else 0.95)
	var world := v2(g.truck.position)+target+n*extra
	var pos := v2(g.players[p].position)
	var gap := pos-world
	if gap.length()<0.61 or g.aiming[p]==k:
		g.acting[p] = true
		if foot or stage[p]==1:
			var tangent := Vector2(n.y,-n.x)
			if direction[p]*tangent.dot(gap)>0.27:
				direction[p] *= -1
			g.motion[p] = (tangent*direction[p]-n*gap.dot(n)*3).limit_length()
			return
		else:
			g.motion[p] = (world-pos).limit_length()
			return
	aim(p,world)

func drive(z: float) -> bool:
	var gap := g.truck.position.z-z
	if gap>maxf(0.22,g.speed*g.speed/24.0):
		g.motion[0] = Vector2(0,-0.88)
		return false
	return absf(g.speed)<0.01

func run():
	frames += 1
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	g.sprinting = [foot and phase==2,foot and phase==2]
	match phase:
		0:
			for p in 2:
				if g.seat[p]:
					continue
				var spot := v2(g.truck.position)+Vector2(g.SIDES[p]*2.22,1.3)
				if aim(p,spot):
					if p==0 or g.seat[0]:
						g.act(p,"ride")
			if g.seat[0] and g.seat[1]:
				phase = 1
		1:
			if drive(-9):
				for p in 2:
					g.act(p,"ride")
					stage[p] = 0
					course(p)
				phase = 2
		2:
			for p in 2:
				run_tools(p)
			if g.van_complete():
				phase = 3
		3:
			for p in 2:
				if not g.seat[p] and aim(p,v2(g.truck.position)+Vector2(g.SIDES[p]*2.26,1.2)):
					if p==0 or g.seat[0]:
						g.act(p,"ride")
			if g.seat[0] and g.seat[1]:
				phase = 4
		4:
			drive(-21)
			if g.fleet_index!=car:
				print("Washed van ",car+1," at ",int(g.elapsed)," s")
				car += 1
				phase = 0
	g.tick(1.0/60)
	if intermission and g.work_done>=36:
		intermission = false
		if not preload("res://tests/shift_break.gd").resume(g):
			print("FAIL unpaid shift ",g.job," ",g.work_done," ",g.elapsed)
			quit(1)
			return
	if frames%120==0:
		var f := g.live_frame()
		if f.size()>1079:
			quit(1)
	if g.work_done!=last_done:
		last_done = g.work_done
		last_change = frames
	if g.finished:
		if g.book.data.cash!=2438 or g.work_done!=g.spots.size()*g.van_count() or g.fleet_index+1!=g.van_count() or g.book.data.rows.size()!=1:
			quit(1)
			return
		print("PASS all %d vans, %d spots, %d passes, payout, %.1f simulated s"%[g.van_count(),g.work_done,g.work_done*3,g.elapsed])
		if "--round-trip" in OS.get_cmdline_user_args():
			physics_frame.disconnect(run)
			if not await preload("res://tests/homeward.gd").check_trip(g):
				quit(1)
				return
		quit()
	elif frames-last_change>11500 or frames>85000:
		print("FAIL after ",int(g.elapsed)," at ",car," phase ",phase," stage ",stage," tank ",g.water_level," seat ",g.seat," driver ",g.driver," pos ",g.truck.position," p ",g.players[0].position," ",g.players[1].position)
		print("Next targets ",paths," aiming ",g.aiming)
		print(g.spots.map(func(e): return snappedf(e.value,0.01)))
		quit(1)
