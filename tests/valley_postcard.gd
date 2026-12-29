extends "res://tests/valley_gather.gd"
## Local 30 fps capture. Replay the real repairs, two signatures and
## anniversary actions from the district tests, with staged approach spots.
const FOLDER := "res://.tests/lanterns40/"
const Line = preload("res://village/collection.gd")
var all_frames := "--film-frames" in OS.get_cmdline_user_args()
var count := 0

func shoot(kind: String,n: int):
	print("Reel ",kind," ",count)
	for i in n:
		var u := float(i)/n
		var eye := Vector3(4.-u*4.,9.236,24.7)
		var at := Vector3(0.,1.61,1.89)
		var fov := 45.
		if kind in ["before","after"]:
			eye = Vector3((1.-u)*4.,9.123,24.764) if kind=="before" else Vector3(-4.*u,9.123,24.764)
			fov = 47.
		if kind=="party":
			at = Vector3(0,2.758,6.123)
			eye = Vector3(-7.+u*9.218,7.58-2.*u,23.185-4.13*u)
			fov = 49.
		if kind=="wish":
			at = Vector3(0.,2.13,9.43)
			eye = Vector3(2.161-4.5*u,3.442-.31*u,17.413+.62*u)
			fov = 41.
		await frames(2)
		var focus: Vector3 = s.scenery.to_global(c.pose(0)*at)
		var vantage: Vector3 = s.scenery.to_global(c.pose(0)*eye)
		g.cam.current = true
		g.cam.global_position = vantage
		g.cam.fov = fov
		g.cam.look_at(focus)
		g.cam.reset_physics_interpolation()
		Line.sightline(vantage,focus)
		if all_frames or (i%33)==0 or i==n-1:
			g.ui.hide()
			await RenderingServer.frame_post_draw
			var path := FOLDER+("%05d.jpg"%count if all_frames else "%s-%04d.jpg"%[kind,i])
			check(root.get_texture().get_image().save_jpg(path,.962)==OK,"still")
			g.ui.show()
		count += 1

func shot(tag: String,_where:=Vector3.INF,_eye:=Vector3.INF):
	if tag=="40_party0": await shoot("party",122)
	if tag=="40_promise": await shoot("wish",141)

func move_in():
	for p in 2:
		await visit(0,p,C.CENTER+Vector3(p*2.-1.,0.,0.))
		g.players[p].rotation.y = .42*(1-p*2)
	await frames(23)

func start():
	if DisplayServer.get_name()=="headless" or not ("--tour" in OS.get_cmdline_user_args() and "--inspect-art" in OS.get_cmdline_user_args()):
		print("FAIL local rendered tour required")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(FOLDER)!=OK:
		quit(1)
		return
	await begin()
	g.calendar.seconds = 1442.
	await move_in()
	await shoot("before",72)
	for shop in 2:
		await build(shop)
		if errors: return await end("")
	await move_in()
	await shoot("after",82)
	g.calendar.seconds = 1812.
	await frames(22)
	await try_start(0)
	if not errors: await pair_wish()
	check(count==417 and g.book.memory_only and c.book().party[C.HELD]==1 and c.book().date[C.TIMES]==1,"one night")
	await end("before and after two shops, lamps and duet")
