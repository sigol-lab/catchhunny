extends SceneTree
const Play = preload("res://jobs/playful.gd")
const Game = preload("res://yard.gd")
var g := Game.new()
var peer := Game.new()
var view := SubViewport.new()
var failed := 0
var render := false

func _initialize():
	call_deferred("start")

func check(ok: bool,note: String):
	if not ok:
		failed += 1
		if failed<10:
			print("FAIL ",note)

func reset():
	g.playtime.reset()
	g.pulling = [false,false]
	g.impulses = [Vector3.ZERO,Vector3.ZERO]
	g.punch = [0.0,0.0]
	g.hit = [0.0,0.0]
	for i in 2:
		var p: CharacterBody3D = g.players[i]
		p.collision_layer = 8
		p.position = Vector3(g.SIDES[i]*0.793,0.051,3.821)
		p.rotation.y = g.SIDES[i]*-0.235
		p.velocity = Vector3.ZERO
		g.motion[i] = Vector2.ZERO
		p.force_update_transform()

func start():
	view.own_world_3d = true
	root.add_child(view)
	root.add_child(g)
	view.add_child(peer)
	for game in [g,peer]:
		game.set_process(false)
		game.set_physics_process(false)
		game.book.path = "res://.tests/pose%d.json"%game.get_instance_id()
		game.online = true
		game.enter()
		game.configure_work(41,false)
		game.ui.hide()
	peer.my = 1
	render = DisplayServer.get_name()!="headless"
	var dt := 1.0/60
	await physics_frame
	var pose = g.playtime
	for id in range(1,Play.LABELS.size()):
		if render and OS.get_cmdline_user_args().size() and not str(id) in OS.get_cmdline_user_args():
			continue
		reset()
		for game in [g,peer]:
			for p in 2:
				game.outfits.show(game,p,game.outfits.Outfit.SETS[(id+5*p)%12])
		g.decide(0,"pose/%d"%id)
		check(pose.kind[0]==id,"trigger "+str(id))
		if id in Play.PAIR:
			check(pose.kind[1]==id,"paired")
		var frames: int = 31
		if id==14:
			frames = 48
		if id in [9,10,11]:
			frames = 23
		for j in frames:
			g.tick(dt)
			g.animate(dt)
			if j%7==1:
				peer.on_packet("F",g.live_frame())
				peer.animate(dt)
		check(pose.kind==peer.playtime.kind and absf(pose.time[0]-peer.playtime.time[0])<0.15,"guest pose sync")
		if id in Play.ROUGH:
			check(g.hit[1]>0,"impulse "+str(id))
		for d in g.dolls:
			var rig = d.rig
			check(rig.skeleton.get_bone_count()==28,"bone count")
			for k in 2:
				check(d.pieces[1][k].get_parent()==rig.ankles[k],"boot attachment")
				check(d.boots[k].transform.is_equal_approx(rig.local[14+11*k]),"shoe follows physical ankle")
			check(d.pieces[0][0].get_parent()==rig.torso,"shirt on spine")
			for k in 28:
				check(rig.skeleton.get_bone_global_pose(k).is_finite(),"finite")
		if id==14:
			var left: Vector3 = g.dolls[0].root.to_global(g.dolls[0].rig.local[21].origin)
			var right: Vector3 = g.dolls[1].root.to_global(g.dolls[1].rig.local[10].origin)
			check(left.distance_to(right)<0.287 and left.y>1.32,"high five hand contact")
		if render:
			var aim: Vector3 = g.players[0].position.lerp(g.players[1].position,0.5)+Vector3.UP*0.943
			g.cam.position = aim+Vector3(1.48 if id in Play.PAIR else 0.379,0.688,4.372)
			g.cam.look_at(aim)
			g.animate(dt)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.tests/pose%d.png"%id)
			# move_and_slide reads the engine physics step, not the render delta.
			await physics_frame
		if id in Play.HELD:
			check(g.players[1].collision_layer==0,"attached")
			var from: float = g.players[1].position.x
			g.motion[0] = Vector2.RIGHT
			for j in 45:
				g.tick(dt)
			check(g.players[1].position.x>from+1.18 and g.players[1].position.distance_to(g.players[0].position)<1.22,"follow the carrier     %s - %s   vs %s   %s"%[g.players[1].position,from,g.players[0].position,pose.kind])
			g.decide(1,"jump")
			check(pose.kind==[0,0] and g.players[1].collision_layer==8,"passenger release")
		else:
			g.decide(0,"pose/0")
	reset()
	g.decide(1,"gentle")
	g.decide(0,"pose/11")
	g.decide(0,"punch")
	check(pose.kind==[0,0] and g.hit[1]==0,"gentle")
	g.decide(0,"pull")
	check(not g.pulling.has(true),"no hair pull when a partner opts out")
	g.punch[0] = 0.0
	g.decide(1,"gentle")
	g.decide(0,"pull")
	check(g.pulling[0],"pull")
	for j in 126:
		g.tick(dt)
	check(not g.pulling.has(true),"auto-release")
	g.decide(0,"pull")
	check(not g.pulling.has(true),"cooldown")
	# Both players can stand at the same valve while the no-pranks toggle
	# is active, or immediately after escaping a tug.
	g.configure_work(g.Job.REMODEL,false)
	await physics_frame
	g.decide(1,"gentle")
	for k in 2:
		for p in 2:
			g.players[p].position = g.inn.valves[k].position+Vector3(0,0.0,0.81*p)
			g.players[p].position.y = 0.05
			g.players[p].force_update_transform()
		g.punch[0] = 0.0
		if k==1:
			g.decide(1,"gentle")
			pose.safe[1] = 0.7
		g.decide(0,"punch")
		check(g.inn.valves_fixed[k] and g.hit[1]==0,"close repair during protection "+str(k))
	g.configure_work(g.Job.VILLAGE,false)
	g.online = false
	peer.online = false
	if not failed:
		print("PASS 28-bone rig, ",Play.LABELS.size()-1," actions, matching hands, carried partner, remote poses, gentle play and release")
	g.sound.stop_all()
	peer.sound.stop_all()
	g.queue_free()
	view.queue_free()
	await process_frame
	await process_frame
	quit(mini(1,failed))
