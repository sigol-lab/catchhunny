extends SceneTree
const Journey = preload("res://tests/town_walk.gd")
var from_town := "--from-town" in OS.get_cmdline_user_args()
const Game = preload("res://net/session.gd")
var g := Game.new()
var nav := preload("res://tests/walk_grid.gd").new()
var frames := 0
var intermission := "--resume" in OS.get_cmdline_user_args()
var last := 0
var done := 0
var paths := [[],[]]
var target := [-1,-1]
var phase := [0,0]
var steer := [1,1]
var previous := [Vector3.ZERO,Vector3.ZERO]
var jam := [0,0]
var walked := [0.0,0.0]
var sidestep := [0,0]
var evade := [Vector2.ZERO,Vector2.ZERO]
var crossings := 0

func _initialize():
	call_deferred("start")

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/cleanup_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	if from_town:
		if not await Journey.approach(g,5):
			quit(1)
			return
	else:
		g.configure_work(5,false)
	nav.init(g)
	for panel in g.route.panels:
		nav.block(panel,0.43)
	physics_frame.connect(run)

func horizontal(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func seek(p: int,to: Vector3,dist := 0.22) -> bool:
	var pos := g.players[p].position
	var diff := horizontal(to-pos)
	if diff.length()<dist:
		g.motion[p] = Vector2.ZERO
		return true
	g.motion[p] = (diff*5).limit_length()
	return false

func pos_to_other(p: int) -> float:
	return g.players[p].position.distance_to(g.players[1-p].position)

func pass_at_corner():
	# When agents meet from opposite sides of a corner, their next grid
	# point can be exactly between the two capsules. Aim for the next
	# stretch instead. Both bodies still have to walk around each other.
	if phase!=[2,2] or pos_to_other(0)>1.04: return
	if paths[0].size()<2 or paths[1].size()<2 or paths[0][0]!=paths[1][0]: return
	for p in 2:
		if horizontal(paths[p][0]-g.players[p].position).length()>.70: return
	for p in 2:
		paths[p].pop_front()
		sidestep[p] = 0
		jam[p] = 0
	crossings += 1

func follow(p: int) -> bool:
	var route: Array = paths[p]
	if route.is_empty():
		return true
	if seek(p,route.front(),0.135):
		route.pop_front()
	if sidestep[p]<=0 and (jam[p]>10 or jam[1-p]>9) and pos_to_other(p)<1.27:
		var gap := horizontal(g.players[1].position-g.players[0].position)
		evade[p] = Vector2(gap.y,-gap.x).normalized()*g.SIDES[p]
		sidestep[p] = 12
	if sidestep[p]>0:
		sidestep[p] -= 1
		g.motion[p] = evade[p]
		jam[p] = 0
	if jam[p]>22:
		if g.held[p]>=0:
			paths[p] = nav.path(g.players[p].position,g.CRATES[g.held[p]%3]+Vector3.BACK*2.07)
		if g.held[p]<0:
			g.act(p,"punch")
		g.act(p,"jump")
		jam[p] = 0
	return false

func choose(p: int,stains: bool) -> int:
	var count := g.STAINS if stains else g.SCRAPS
	var pos := g.players[p].position
	var winner := -1
	var score := INF
	for j in count:
		if (g.erased[j]>=1.0 if stains else (g.gone[j] or j in g.held)):
			continue
		if target[1-p]==j and ((phase[1-p]>=4)==stains):
			continue
		var pt: Vector3 = g.mess[j].position if stains else g.litter[j].position
		var d := pt.distance_to(pos)
		if g.SIDES[p]*pt.x<0:
			d += 40
		if d<score:
			winner = j
			score = d
	return winner

func play(p: int):
	var pos := g.players[p].position
	var dist := horizontal(pos-previous[p]).length()
	walked[p] += dist
	jam[p] = (jam[p]+1 if dist<0.004 and g.motion[p].length_squared()>0.12 else 0)
	previous[p] = pos
	g.motion[p] = Vector2.ZERO
	g.acting[p] = false
	var j: int = target[p]
	match phase[p]:
		0:
			j = choose(p,false)
			if j==-1:
				if g.binned==g.scrap_count():
					phase[p] = 4
				else:
					seek(p,Vector3(4.8*signf(pos.x),0,3.5))
				return
			target[p] = j
			paths[p] = nav.path(pos,g.litter[j].position)
			phase[p] = 1
		1:
			if g.gone[j] or g.held.has(j):
				phase[p] = 0
			elif follow(p) or (pos.distance_to(g.litter[j].position)<0.93 and g.accessible_scrap(p)==j):
				g.act(p,"grab")
				if g.held[p]>=0:
					target[p] = g.held[p]
					var bin: Vector3 = g.CRATES[int(g.held[p])%3]
					paths[p] = nav.path(pos,bin+Vector3.BACK*2.07)
					phase[p] = 2
				else:
					phase[p] = 0
		2:
			if g.held[p]<0:
				phase[p] = 0
			elif follow(p):
				phase[p] = 3
		3:
			var bin: Vector3 = g.CRATES[j%3]
			if seek(p,bin+Vector3.BACK*1.16,0.11):
				g.act(p,"grab")
				target[p] = -1
				phase[p] = 0
		4:
			j = choose(p,true)
			if j>=0:
				target[p] = j
				paths[p] = nav.path(pos,g.mess[j].position)
				phase[p] = 5
		5:
			if follow(p):
				g.act(p,"grab")
				phase[p] = 6
		6:
			if g.erased[j]>=1:
				target[p] = -1
				phase[p] = 4
				return
			g.acting[p] = true
			var center: Vector3 = g.mess[j].position
			if steer[p]*(pos.z-center.z)>0.55:
				steer[p] *= -1
			g.motion[p] = Vector2(0,steer[p])

func run():
	frames += 1
	pass_at_corner()
	for p in 2:
		play(p)
	g.tick(1.0/60)
	if intermission and g.work_done>=(g.scrap_count()+g.spill_count())/2:
		intermission = false
		if not preload("res://tests/shift_break.gd").resume(g):
			print("FAIL unpaid shift ",g.job," ",g.work_done," ",g.elapsed)
			quit(1)
			return
	if g.work_done!=done:
		done = g.work_done
		last = frames
		if done%12==0:
			print(done," done at ",int(g.elapsed))
	if g.finished:
		if g.binned!=g.scrap_count() or g.swept!=g.spill_count() or g.book.data.rows.size()!=1 or g.book.data.cash!=2500 or g.book.data.cash!=g.Atlas.payment(g.job,g.elapsed):
			print("FAIL cleanup ",g.binned," items + ",g.swept," spills, ",g.book.data.rows.size()," payments, ",g.book.data.cash," coins")
			quit(1)
			return
		print("PASS full cleanup ",g.binned," items + ",g.swept," spills. Time ",int(g.elapsed)," s, walks ",walked," m, shared corners ",crossings)
		if "--round-trip" in OS.get_cmdline_user_args():
			physics_frame.disconnect(run)
			if not await preload("res://tests/homeward.gd").check_trip(g):
				quit(1)
				return
		quit(0)
	elif frames>last+2400 or frames>=89000:
		print("FAIL ",int(g.elapsed)," done ",done," phase ",phase," targets ",target," held ",g.held," panes ",g.route.shattered)
		for p in 2:
			print(p," at ",g.players[p].position," aiming ",g.motion[p]," path ",paths[p].slice(0,3))
		quit(1)
