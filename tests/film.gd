extends SceneTree
# Record the real local HUD and pilot input via Godot Movie Maker.
const Yard = preload("res://yard.gd")
const Pilot = preload("res://tests/pilot.gd")
var g := Yard.new()
var crew := [Pilot.new(),Pilot.new()]
var frames := 0
var done := [false,false]
var tail := 0

func _initialize():
	call_deferred("start")

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.book.path = "res://.tests/film_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.folder = "res://.tests/album"
	g.album.enabled = false
	g.configure_work(3,false)
	g.quality = "플레이 리플레이"
	g.online = true
	g.enter()
	g.cam.follow(g,1)
	physics_frame.connect(run)

func act(key: String,p: int):
	g.decide(p,key)

func run():
	frames += 1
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
	if tail>53 or frames>3100:
		print("DONE t=",g.elapsed," goal=",g.work_done)
		quit(0 if g.work_done==1 else 1)
