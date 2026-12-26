extends SceneTree
## Time simulation work only. Rendering and waiting for engine frames are excluded.
const Game = preload("res://net/session.gd")
var g := Game.new()
var ok := true

func _initialize():
	call_deferred("run")

func sample(job: int,n: int):
	g.configure_work(job,false)
	var ticks := PackedInt64Array()
	var bytes := 0
	for i in n+120:
		await physics_frame
		var t := Time.get_ticks_usec()
		g.tick(1./60)
		if i%2==0: bytes = maxi(bytes,g.live_frame().size())
		if i>=120: ticks.append(Time.get_ticks_usec()-t)
		if i%4==0: g.animate(1./15)
	ticks.sort()
	print("step ",job," median_us=",ticks[n/2]," p95_us=",ticks[n*95/100]," p99_us=",ticks[n*99/100]," bytes=",bytes)
	ok = ok and bytes<=1076

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = "res://.tests/bench_%d.json"%Time.get_ticks_usec()
	for job in [40,42,41]:
		await sample(job,1200)
	if ok: print("PASS host step sample and packet budget")
	quit(int(not ok))
