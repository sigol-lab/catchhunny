extends SceneTree
## Reproduce unloading the tall 54 kg fridge. After placing the two actors
## and a free object in the room we only use the real grab buttons and wait.
const Game = preload("res://net/session.gd")
const PIECE := 11
var g := Game.new()
var cases := 0
var slowest := 0
var failures := 0

func _initialize():
	call_deferred("run")

func steps(count: int):
	for n in count:
		await physics_frame
		g.tick(1.0/60.0)

func check(state: bool, context: Array):
	if not state:
		failures += 1
		print("FAIL ",context)

func trial(job: int, first: int, gap: int):
	g.configure_work(job,false)
	var b: RigidBody3D = g.loads[PIECE]
	var spot: Vector3 = g.route.target_map[PIECE]
	var h: float = g.Catalog.DATA[PIECE][2].y*0.5
	b.position = spot+Vector3.UP*(h+0.06)
	b.rotation = Vector3.ZERO
	b.force_update_transform()
	b.sleeping = false
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	for p in 2:
		g.players[p].position = spot+Vector3((2*p-1)*1.26,0.019,0.)
		g.players[p].velocity = Vector3.ZERO
		g.players[p].force_update_transform()
	await steps(5)
	for p in 2: g.act(p,"grab")
	await steps(78)
	check(g.grabbing==[11,11] and b.position.y>spot.y+h+0.3,["lift",g.grabbing,b.position,job,gap])
	g.act(first,"grab")
	await steps(gap)
	check(g.grabbing[1-first]==11 and g.bay[PIECE]==g.FREE and g.work_done==0,["early credit",job,first,gap,g.grabbing])
	g.act(1-first,"grab")
	var frames := 0
	while frames<240 and g.bay[PIECE]!=g.DONE:
		await steps(1)
		frames += 1
	print("Landing ",job," first ",first," gap ",gap," timer ",frames," end ",b.position," up ",b.basis.y.y)
	check(g.grabbing==[-1,-1] and g.bay[PIECE]==g.DONE and g.work_done==1 and g.book.data.rows.is_empty(),["unsettled",job,first,gap,b.position,b.rotation,b.linear_velocity])
	await steps(32)
	check(g.work_done==1 and g.bay[PIECE]==g.DONE,["duplicate credit",job,first,gap])
	slowest = maxi(slowest,frames)
	cases += 1

func run():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/fridge_%d.json"%OS.get_process_id()
	for job in [g.Job.BIG_MOVE,g.Job.IVY_MOVE,g.Job.HILL_MOVE]:
		for first in 2:
			for gap in [0,3,6,8,9,12,18,30,42,60]:
				await trial(job,first,gap)
	if not failures: print("PASS ",cases," fridge releases in three houses, slowest ",slowest," ticks after releasing second hand")
	quit(mini(failures,1))
