extends SceneTree
## The same scripted poses verify timing on headless builds and, with a GPU,
## the three complete PNG pairs and their local dates in an isolated album.
const Game = preload("res://yard.gd")
var g := Game.new()
var shots := "res://.tests/memory_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
var failures := 0
var gpu := DisplayServer.get_name()!="headless"

func check(ok: bool,why: String):
	if not ok:
		failures += 1
		print("FAIL ",why)

func _initialize():
	call_deferred("run")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = shots+".json"
	g.album.folder = shots
	g.online = true
	g.enter()
	g.configure_work(41,false)
	var a = g.album
	a.frame_style = 0
	a.enabled = true
	a.toggle()
	check(a.file_list.is_empty(),"fresh empty album")
	a.toggle_auto()
	a.cycle_theme()
	a.frame_style = 0
	a.enabled = true
	a.load_preferences()
	check(not a.enabled and a.frame_style==1,"saved local choice")
	a.toggle()
	g.players[0].position = Vector3(-2.74,0.05,6.9)
	g.players[1].position = Vector3(-1.23,0.05,6.9)
	g.players[0].rotation.y = 1.57
	g.players[1].rotation.y = -1.57
	g.cam.fov = 46
	g.cam.position = Vector3(-2.71,1.986,2.71)
	g.cam.look_at(Vector3(-1.975,1.215,6.91))
	g.decide(0,"pose/14")
	for i in 48:
		await physics_frame
		g.tick(1.0/60)
		a.react(g)
	check(not a.busy and a.next_duo==0,"no capture after disabling auto")
	g.decide(0,"pose/0")
	a.react(g)
	a.toggle_auto()
	a.frame_style = 0
	for i in 3:
		a.next_duo = 0
		var action: int = [14,13,16][i]
		g.decide(0,"pose/%d"%action)
		for frame in (48 if i==0 else 69):
			await physics_frame
			g.tick(1.0/60)
			g.animate(1.0/60)
			a.react(g)
			if frame==34:
				check(a.next_duo==0,"no early shutter")
		check(a.next_duo>Time.get_ticks_msec(),"one shot for active pose")
		check(a.moment(g).is_empty(),"no repeat for held pose")
		while a.busy:
			await process_frame
		if gpu:
			a.toggle()
			check(a.file_list.size()==i+1,"automatic photo count for "+str(i))
			if a.file_list.size()==i+1:
				var stem: String = a.file_list[0].trim_suffix("_frame.png")
				var data = JSON.parse_string(FileAccess.get_file_as_string(stem+".json"))
				check(data.frame==a.THEMES[i] and data.job=="꿀바람 마을" and data.date.left(10)==stem.get_base_dir().get_file(),"frame and local date")
				var frame_file := Image.load_from_file(stem+"_frame.png")
				check(frame_file.get_size()==Vector2i(1536,1056) and FileAccess.file_exists(stem+"_original.png"),"both images saved")
				frame_file.save_png("res://.tests/memory%d.png"%i)
			a.toggle()
		a.cycle_theme()
		g.decide(0,"pose/0")
		a.react(g)
		await physics_frame
	for id in [15,17,18,19]:
		g.playtime.kind = [id,id]
		g.playtime.time = [1.2,1.2]
		a.last_duo = 0
		check(a.moment(g).is_empty(),"recent couple action suppresses duplicates")
		a.last_duo = 0
		a.next_duo = 0
		check(not a.moment(g).is_empty(),"paired moment "+str(id))
	g.playtime.reset()
	g.online = false
	g.started = false
	if not failures:
		print("PASS seven duo triggers, photo cooldown, preference reload and three styles, rendered=",gpu)
	quit(int(failures>0))
