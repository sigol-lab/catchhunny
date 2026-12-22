extends SceneTree
const Game = preload("res://net/session.gd")
var g := Game.new()
var errors := 0

func _initialize():
	call_deferred("start")

func test(ok: bool,msg: String):
	if not ok:
		print("FAIL ",msg)
		errors += 1

func advance(frames: int):
	for j in frames:
		g.tick(1.0/60)
		await physics_frame

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.configure_work(g.Job.BIG_MOVE,false)
	await advance(24)
	var sofa := g.loads[0]
	g.act(0,"grab")
	var one := g.walk_speed(0)
	await advance(90)
	var angle := asin(sofa.basis.x.y)
	test(angle< -0.17,"one-handed tilt at the actual handle")
	g.act(1,"grab")
	var pair := g.walk_speed(0)
	await advance(2)
	var transition := asin(sofa.basis.x.y)
	test(transition< -0.09,"second player does not snap the sofa flat")
	await advance(104)
	test(sofa.basis.y.y>0.997 and sofa.position.y>0.98 and pair>one*2,"two-person recovery")
	var high := 0.0
	g.act(1,"jump")
	for frame in 43:
		await advance(1)
		high = maxf(high,asin(sofa.basis.x.y))
	print("Angles ",rad_to_deg(angle)," to ",rad_to_deg(transition)," while lifted ",rad_to_deg(high))
	test(high>0.12,"jump raised the right handle")
	await advance(104)
	test(sofa.basis.y.y>0.995 and g.grabbing==[0,0],"damped return after landing")
	g.act(0,"grab")
	await advance(95)
	test(asin(sofa.basis.x.y)>0.16 and g.walk_speed(1)<1,"tilt reverses after other hand releases")
	if not errors:
		print("PASS transition from one hand to two, individual jump, damping, release and reversed tilt")
	quit(mini(errors,1))
