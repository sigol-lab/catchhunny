extends SceneTree
# Record the real local HUD and pilot input via Godot Movie Maker.
const Yard = preload("res://yard.gd")
const Pilot = preload("res://tests/pilot.gd")
var g := Yard.new()
var crew := [Pilot.new(),Pilot.new()]
var frames := 0
var done := [false,false]
var tail := 0
var second_house := "--ivy" in OS.get_cmdline_user_args()
var jumped := false

func _initialize():
	call_deferred("start")

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.book.path = "res://.tests/film_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.folder = "res://.tests/album"
	g.album.enabled = false
	g.configure_work(10 if second_house else 3,false)
	if second_house:
		g.my = 1
		g.panel_hold = 0.0
	g.quality = "플레이 리플레이"
	g.online = true
	g.enter()
	g.cam.follow(g,1)
	physics_frame.connect(run)

func act(key: String,p: int):
	g.decide(p,key)

func run():
	frames += 1
	if second_house:
		# Cut from the passenger's view to the driver's at the start of the trip.
		g.last_frame = Time.get_ticks_msec()
		if g.seat[0] and g.my==1:
			g.my = 0
			g.cam.fresh = true
		if not jumped and crew[0].phase==2 and g.grabbing==[0,0]:
			g.act(1,"jump")
			jumped = true
	for i in 2:
		done[i] = crew[i].step(g,i,1.0/60,act.bind(i))
	g.tick(1.0/60)
	if g.seat[1] and g.truck.position.z< -10 and not g.cab_damage:
		g.act(1,"punch")
		g.act(0,"jump")
	g.acting[1] = g.seat[1] and g.truck.position.z< -14 and g.truck.position.z> -39
	if done==[true,true]:
		tail += 1
	if tail==40:
		g.sound.stop_all()
	if tail>53 or frames>4750:
		print("DONE t=",g.elapsed," goal=",g.work_done)
		if g.work_done==1:
			print("PASS 2 players at both entrances")
		quit(0 if g.work_done==1 else 1)
