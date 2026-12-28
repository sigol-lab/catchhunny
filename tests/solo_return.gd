extends SceneTree
## Run the actual --solo main scene in a window. Move with physical key
## events, talk to Doto by mouse and E, then leave as the other player.
## Do not read pixels or save pictures between post-draw time samples.
var g
var keys := {}
var previous := 0
var last_job := -1
var changes := 0
var watching := false
var failed := false
var after := 0
var spike := 0

func _initialize():
	call_deferred("start")

func draw():
	if not watching: return
	var now := Time.get_ticks_usec()
	if previous:
		var dt := now-previous
		if g.job!=last_job:
			print("Cross ",last_job,"->",g.job," frame_us=",dt," tick=",Engine.get_physics_frames()," p=",g.my)
			changes += 1
			after = 12
			spike = 0
		elif after>0:
			spike = maxi(spike,dt)
			after -= 1
			if not after:
				print("Next12 ",changes," max_us=",spike)
		elif dt>50000:
			print("Long frame ",dt," us after ",changes)
	last_job = g.job
	previous = now

func down(key: Key,active: bool):
	if keys.get(key,false)==active: return
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.pressed = active
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	keys[key] = active

func tap(key: Key):
	down(key,true)
	down(key,false)

func rest():
	for k in keys.keys(): down(k,false)

func wait_for(n: int):
	for i in n: await physics_frame

func click():
	for state in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = Vector2(652,330)
		e.global_position = e.position
		e.pressed = state
		root.push_input(e,true)

func fail_route(msg: String):
	rest()
	failed = true
	print("FAIL ",msg," phase ",changes," p ",g.my," job ",g.job," pos ",g.players[g.my].position," votes ",g.votes," board ",g.board.visible," dialogue ",g.dialogue.job)

func walk(goal: Vector2,near:=false):
	for t in 540:
		var pos: Vector3 = g.players[g.my].position
		var delta := goal-Vector2(pos.x,pos.z)
		var step := delta if g.cam.elevated else delta.rotated(g.cam.yaw)
		if t%120==0: print("Walk t=",t," toward ",goal," from ",pos," yaw ",g.cam.yaw," next ",step)
		if delta.length()<(0.55 if goal.x< -10. and not near else 0.23) or (near and g.site.nearby_resident(g.my)==1 and pos.z<1.91):
			rest()
			await wait_for(10)
			return
		var axis := step.normalized()
		down(KEY_A,axis.x<-.41)
		down(KEY_D,axis.x>.41)
		down(KEY_W,axis.y<-.41)
		down(KEY_S,axis.y>.41)
		await physics_frame
	fail_route("walk")

func transition(target: int):
	if not g.board.visible or g.dialogue.job!=target:
		fail_route("dialogue")
		return
	tap(KEY_ENTER)
	for t in 200:
		await physics_frame
		if g.job==target:
			await wait_for(66)
			return
	fail_route("transition")

func start():
	var args := OS.get_cmdline_user_args()
	if not "--solo" in args or DisplayServer.get_name()=="headless":
		print("FAIL run a graphical window with -- --solo")
		quit(2)
		return
	root.size = Vector2i(1920,1080)
	var began := Time.get_ticks_msec()
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
		quit(1)
		return
	await scene_changed
	g = current_scene
	await RenderingServer.frame_post_draw
	print("Boot ms ",Time.get_ticks_msec()-began," size ",root.size)
	await wait_for(110)
	if not g.solo or not g.book.memory_only or g.cloud or g.link.active or not g.started or g.job!=41:
		print("FAIL isolated solo")
		quit(1)
		return
	var money: int = g.book.data.cash
	var ledger: int = g.book.data.rows.size()
	var ref = g.site.get_instance_id()
	RenderingServer.frame_post_draw.connect(draw)
	watching = true
	for loop in 2:
		# Skirt the parked pickup and turn north along the bench.
		if g.site.nearby_resident(g.my)!=1 and g.players[g.my].position.x>-7.:
			await walk(Vector2(-3.1,5.06))
			if failed: break
		if g.site.nearby_resident(g.my)!=1: await walk(Vector2(-10.88,5.10))
		if failed: break
		await walk(Vector2(-10.88,1.15),true)
		if failed: break
		print("Approached ",g.site.nearby_resident(g.my)," ",g.players[g.my].position)
		if loop==0: click()
		else: tap(KEY_E)
		await wait_for(9)
		await transition(6)
		if failed: break
		if not g.home.space.visible or not g.visit.resting_town or g.visit.resting_town.get_instance_id()!=ref or g.visit.resting_town.visible:
			fail_route("parked town")
			break
		var before: int = g.my
		tap(KEY_F2)
		await wait_for(33)
		if g.my==before:
			fail_route("handoff")
			break
		tap(KEY_ESCAPE)
		await wait_for(8)
		await transition(41)
		if failed: break
		if g.home.space.visible or not g.site or g.site.get_instance_id()!=ref or not g.site.visible:
			fail_route("resumed town")
			break
		tap(KEY_F2)
		await wait_for(34)
	if not failed and (g.book.data.cash!=money or g.book.data.rows.size()!=ledger or g.link.active or g.cloud or changes!=4 or g.my!=0):
		fail_route("final state")
	watching = false
	rest()
	if not failed: print("PASS actual solo walk, LMB, Enter, F2, Esc, E, Doto twice, unchanged cash and players")
	RenderingServer.frame_post_draw.disconnect(draw)
	g.close_game()