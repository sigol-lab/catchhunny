extends SceneTree
## A playthrough uses the same actions as the window. Scripts may inspect
## the host to choose a direction, never to mark a component complete.
const Journey = preload("res://tests/town_walk.gd")
const Game = preload("res://net/session.gd")
const Rig = preload("res://jobs/rig.gd")
const DT := 1.0/60
const HOLD := Vector3.INF
var g := Game.new()
var peer := Game.new()
var viewer := SubViewport.new()
var s
var ticks := 0
var failures := 0
var travel := [0.0,0.0]
var sample := Vector3.ZERO
var creative := "--creative" in OS.get_cmdline_user_args()
var foot := "--foot" in OS.get_cmdline_user_args()
var from_town := "--from-town" in OS.get_cmdline_user_args()
var variant := "--alt" in OS.get_cmdline_user_args()
var detour := "--detour" in OS.get_cmdline_user_args()
var resume_walk := "--resume" in OS.get_cmdline_user_args()
var checkpointed := false
var primary := -1
var ready := false
var peak := 0

func _initialize():
	call_deferred("run")

func run():
	pass

func check(ok: bool,reason: String):
	if not ok:
		failures += 1
		if failures<=5:
			print("FAIL ",reason," at ",floori(g.elapsed),"s positions ",g.players[0].position," ",g.players[1].position," hands ",s.hand," work ",g.work_done)
		if failures==1 and not "--continue" in OS.get_cmdline_user_args():
			quit(1)

func at(x: float,z: float,y:=0.0) -> Vector3:
	return Vector3(x,y,z)

func pos(pn: int) -> Vector3:
	return g.players[pn].position

func begin(id: int):
	viewer.own_world_3d = true
	root.add_child(viewer)
	root.add_child(g)
	viewer.add_child(peer)
	peer.my = 1
	peer.online = true
	for side in [g,peer]:
		side.create_game(false)
		side.setup_work()
	g.started = true
	g.book.path = "res://.tests/field_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	primary = id+int(variant)
	if from_town:
		if not await Journey.approach(g,primary):
			quit(1)
			return
	else:
		choose(primary)
	check(g.job==primary,"board vote")
	s = g.site
	if not from_town: without_fleet()
	await advance(5)
	sync()

func without_fleet():
	if foot:
		g.visit.fleet.clear()
		g.visit.prepare_fleet(g)

func sync():
	var data := g.live_frame()
	peak = maxi(peak,data.size())
	check(data.size()<1080,"snapshot budget")
	peer.on_packet("F",data)
	check(g.job==peer.job and g.round_id==peer.round_id,"site sync")
	if g.site and peer.site:
		check(g.site.hand==peer.site.hand and g.site.state==peer.site.state and g.site.tool==peer.site.tool,"item state")
		check(g.site.pilot_id==peer.site.pilot_id,"seats")
		check(g.site.stage==peer.site.stage and g.work_done==peer.work_done,"progress")
		peer.animate(DT)
		peer.site.info(1)
		peer.site.keys(1)

func choose(id: int):
	for pn in [1,0]:
		g.decide(pn,"vote%d"%id)

func save_resume():
	if from_town:
		# Keep the continuous walk intact. The regular replay leaves home
		# and resumes, here we read the saved snapshot without changing lots.
		check(g.shifts.save_current(g),"store at site")
		var disk := g.Wallet.new()
		disk.path = g.book.path
		disk.load_book()
		check(disk.data.get("shifts",{}).has(str(g.job)) and disk.data.rows.is_empty(),"in-progress save at site")
		sync()
		return
	# Return home, reread the file with a fresh wallet and cast both resume votes.
	var current := g.work_done
	var time := g.elapsed
	var job := g.job
	var hands: Array = s.hand.duplicate()
	var state: PackedInt32Array = s.state.duplicate()
	choose(6)
	check(g.job==6,"home")
	sync()
	var old_path := g.book.path
	g.book = g.Wallet.new()
	g.book.path = old_path
	g.book.load_book()
	g.shifts.refresh(g)
	check(g.shifts.cards.has(job),"continue available")
	choose(100+job)
	check(g.job==job and g.work_done==current,"resume tallies")
	s = g.site
	without_fleet()
	check(absf(g.elapsed-time)<0.02 and hands==s.hand and state==s.state,"resume gear")
	sync()
	if resume_walk:
		check(current>0 and not g.finished and g.book.data.rows.is_empty(),"unpaid partial shift")
		print("RESUMED ",job," ",current," at ",time," s")
	checkpointed = true

func action(pn: int,key: String):
	g.decide(pn,key)

func advance(n:=1):
	for i in n:
		await physics_frame
		ticks += 1
		if foot and ticks%30==0:
			for pair in g.visit.fleet:
				if pair:
					check(not pair[0].visible and not pair[0].available,"dispatch vehicle active")
		var a := pos(0)
		var b := pos(1)
		g.tick(DT)
		if not g.seat[0]:
			travel[0] += s.distance(pos(0),a)
		if not g.seat[1]:
			travel[1] += s.distance(pos(1),b)
		if ticks%127==0:
			g.animate(DT)
			sync()
		if ticks>(300000 if foot else 114000):
			check(false,"too long")
			quit(1)

func stop(pn: int):
	g.motion[pn] = Vector2.ZERO
	g.acting[pn] = false

func face(pn: int,diff: Vector3):
	g.motion[pn] = s.flat(diff).limit_length(1.0)

func toward(pn: int,point: Vector3,eps:=0.17) -> bool:
	if not point.is_finite():
		return true
	var gap := point-pos(pn)
	var v: Vector2 = s.flat(gap)
	if v.length()<=eps:
		g.motion[pn] = Vector2.ZERO
		return true
	g.motion[pn] = (v*4.75).limit_length(1)
	return false

func walk(a: Vector3,b:=HOLD,eps:=0.17,budget:=1480):
	for i in budget:
		var first := toward(0,a,eps)
		var second := toward(1,b,eps)
		if first and second:
			return
		await advance()
	check(false,"walk to %s and %s"%[a,b])

func one(pn: int,point: Vector3,eps:=0.17,budget:=1400):
	await walk(point if pn==0 else HOLD,point if pn==1 else HOLD,eps,budget)

func straight(pn: int,rig: Rig,goal: Vector3,reverse: bool,eps:=0.31,max_ticks:=2400):
	# Track a point ahead on a long street and ease into the stopping zone.
	var sense := -1.0 if reverse else 1.0
	for i in max_ticks:
		var diff := goal-rig.position
		var dist := diff.length()
		var v := absf(rig.speed)
		if dist<eps and v<0.4:
			stop(pn)
			return
		if dist<eps or -diff.z*sense< -0.11:
			stop(pn)
			if v<0.1:
				break
		else:
			var dir := Vector3(diff.x,0,-sense*minf(9.0,maxf(2.0,absf(diff.z))))
			var angle := wrapf(atan2(-sense*dir.x,-sense*dir.z)-rig.rotation.y,-PI,PI)
			var steer := -sense*clampf(angle*1.82-rig.wheel_input*0.23*sense,-0.91,0.91)
			var velocity: float = rig.spec[2]
			var target := sqrt(2*7.8*maxf(0,dist-0.09)/s.inertia(rig))
			var throttle := -sense*minf(target/velocity,0.68 if reverse else 1)
			if v>target:
				throttle = 0
			g.motion[pn] = Vector2(steer,throttle).limit_length()
		await advance()
	stop(pn)
	check(s.distance(goal,rig.position)<eps+0.35,"stop "+str(goal)+" reached "+str(rig.position))

func end():
	sync()
	await advance(12)
	check(g.finished,"completed")
	check(g.book.data.rows.size()==1 and g.book.data.cash==g.Atlas.payment(g.job,g.elapsed),"paid exactly once")
	check(not g.book.data.get("shifts",{}).has(str(g.job)),"retired save")
	check(checkpointed or foot,"no checkpoint")
	if failures==0:
		print("PASS ",g.Wallet.JOBS[g.job]," ",g.work_done," units, ",snappedf(g.elapsed,0.1)," s, walks ",roundi(travel[0])," + ",roundi(travel[1])," m, ",peak," bytes, one payment")
		if "--round-trip" in OS.get_cmdline_user_args():
			if not await preload("res://tests/homeward.gd").check_trip(g):
				quit(1)
				return
	quit(int(failures!=0))
