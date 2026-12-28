extends "res://tests/click.gd"
## Shared solo viewport setup. This deliberately boots the actual practice
## entry point, including HUD, character switching and controller routing.
const Chapter = preload("res://village/chapter.gd")

func town(id:=41):
	set_meta("practice_job",id)
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.solo.follow = false
	await frames(12)
	check(g.solo and g.job==id and g.online and g.book.memory_only and not g.cloud and not g.link.active,"practice isolation")

func switch(p: int):
	if g.my!=p: key(KEY_F2)
	check(g.my==p,"change actor %d"%p)

func place(p: int,pos: Vector2,y:=.08):
	var u = g.current(p)
	var at: Vector3 = Chapter.point(pos,y)-u.road_origin()
	if not at.is_finite(): at = Chapter.point(pos,y)
	u.players[p].position = at
	u.players[p].velocity = Vector3.ZERO
	u.players[p].reset_physics_interpolation()
	u.motion[p] = Vector2.ZERO

func shot(tag: String,where:=Vector3.INF,eye:=Vector3.INF):
	if DisplayServer.get_name()=="headless" or "--inspect-art" not in OS.get_cmdline_user_args(): return
	if where.is_finite() and eye.is_finite():
		g.cam.global_position = eye
		g.cam.look_at(where)
		preload("res://village/collection.gd").sightline(eye,where)
		g.cam.reset_physics_interpolation()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var folder := "res://.tests/road20/"
	DirAccess.make_dir_recursive_absolute(folder)
	check(root.get_texture().get_image().save_png(folder+tag+".png")==OK,"screenshot "+tag)

func end(msg: String):
	if not errors: print("PASS "+msg)
	g.sound.stop_all()
	# Match yard.close_game. The dummy mixer also releases stopped streams
	# on its next block, which is asynchronous to the render loop.
	if DisplayServer.get_name()!="headless":
		var cutoff := Time.get_ticks_msec()+175
		while Time.get_ticks_msec()<cutoff: await process_frame
	quit(int(errors>0))
