extends SceneTree
const Game = preload("res://net/session.gd")
var g := Game.new()
var errors := 0

func _initialize():
	call_deferred("start")

func check(value: bool,msg: String):
	if not value:
		errors += 1
		print("FAIL ",msg)

func wait_steps(count: int):
	for k in count:
		g.tick(1.0/60)
		await physics_frame

func both(id: int):
	for p in 2:
		g.decide(p,"vote"+str(id))

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/shutters_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.started = true
	both(10)
	var tracks := g.route.screens
	var initial := tracks.starts[0]
	var axis := tracks.signs[0]
	await wait_steps(20)
	check(tracks.leaves.size()==6 and g.route.panels.size()==6,"different entrances")
	g.players[1].position = initial+Vector3(0,0.05,-axis*1.79)
	g.motion[1] = Vector2(0,axis)
	await wait_steps(42)
	print("body ",tracks.shift(0))
	check(tracks.shift(0)>0.42,"panel responds to a shoulder")
	g.motion[1] = Vector2.ZERO
	await wait_steps(40)
	check(tracks.shift(0)<=2.57,"bump stop")
	g.players[1].position = initial+Vector3(-0.92,0.03,0)
	g.act(1,"punch")
	await wait_steps(68)
	var glass: Vector3 = g.route.panels[0].position
	check(g.route.hit_glass(glass,1.2),"glass between rooms")
	var dist := tracks.shift(0)
	both(3)
	check(g.job==3 and not g.route.ivy and tracks.leaves[0].collision_layer==0,"deactivation")
	await wait_steps(22)
	both(6)
	check(g.shifts.cards.has(3) and g.shifts.cards.has(10),"separate moving checkpoints")
	both(110)
	check(g.route.ivy and g.route.shattered==1 and absf(tracks.shift(0)-dist)<0.001,"restore door and passage")
	check(not tracks.leaves[0].freeze,"host sim resumes")
	var at: Vector3 = tracks.starts[3]
	var s := tracks.signs[3]
	var load := g.loads[2]
	load.position = at+Vector3(0,0.66,-1.76*s)
	load.linear_velocity = Vector3(0,0,6.5*s)
	load.sleeping = false
	await wait_steps(36)
	print("cargo ",tracks.shift(3))
	check(tracks.shift(3)>0.1,"cargo bump")
	var frame := g.encode_state()
	check(frame.size()==916,"frame budget")
	g.physics_pause(true)
	check(tracks.leaves[0].freeze,"disconnect freeze")
	g.physics_pause(false)
	both(10)
	await wait_steps(20)
	check(absf(tracks.shift(3))<0.01 and g.route.shattered==0,"fresh resets")
	if not errors:
		print("PASS body and furniture contact, travel stops, rotated panes, independent saves, physical resume, fresh start")
	quit(1 if errors else 0)
