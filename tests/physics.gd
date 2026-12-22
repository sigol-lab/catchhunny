extends SceneTree
const Game = preload("res://net/session.gd")
const Pilot = preload("res://tests/pilot.gd")
var g := Game.new()
var pilots := [Pilot.new(),Pilot.new()]
var frames := 0
var ok := [false,false]

func _initialize():
	call_deferred("start")

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/physics_%d.json"%OS.get_process_id()
	g.configure_work(3,false)
	physics_frame.connect(run)

func action(key: String, i: int):
	g.decide(i,key)

func run():
	frames += 1
	for i in 2:
		ok[i] = pilots[i].step(g,i,1.0/60,action.bind(i))
	g.tick(1.0/60)
	if ok[0] and ok[1]:
		var bot = pilots[0]
		print("Solo end angle: %.1f, paired centre height: %.2f"%[rad_to_deg(asin(bot.solo_angle)),bot.pair_height])
		if bot.solo_angle<0.065 or g.encode_state().size()>1079:
			quit(2)
			return
		print("PASS single-handed tilt, lift, loading, belt, slalom, unload, carry to rug (%d s)"%g.elapsed)
		quit(0)
	elif frames>3600:
		print("FAIL timeout ",pilots[0].phase," ",pilots[1].phase,"  ",g.grabbing," ",g.seat," ",g.truck.rotation.y)
		quit(1)
