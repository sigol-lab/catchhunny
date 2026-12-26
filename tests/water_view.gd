extends "res://tests/showcase.gd"
## Same inputs in the small wash and the three-vehicle wash. GPU captures
## probe near and distant framing. No account, drive or online save is used.
var postfix := "_after"

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.book.path = "res://.tests/liquid_%d.json"%OS.get_process_id()
	g.album.folder = "res://.tests/water_album"
	g.album.enabled = false
	g.online = true
	g.started = true
	g.enter()
	caption = g.panel(24,26,480,53)
	line = g.label_at(caption,"",19,12,20,"275b55")
	caption.hide()
	scene(4)
	var anchor = g.truck
	anchor.transform = Transform3D(Basis.IDENTITY,g.PAD)
	anchor.force_update_transform()
	g.players[0].position = g.PAD+Vector3(-4.12,0.053,-0.93)
	g.players[1].position = g.PAD+Vector3(-4.12,0.053,1.28)
	for p in g.players:
		p.rotation.y = PI/2
		p.force_update_transform()
	for j in [2,3,4,6]:
		g.spots[j].value = 2.0
	g.acting = [true,true]
	await run_frames(26)
	check(g.aiming[0]>=0 and g.aiming[1]>=0,"both wash tools")
	check(g.film.active and g.film.patches.size()==24 and not g.film.panes.is_empty(),"GLB wash film")
	for i in 2:
		var jet = g.jets[i]
		var muzzle: Vector3 = g.sprayers[i].transform*Vector3(0,0.1,0.7)
		check(jet.visible and jet.position.distance_to(muzzle)<0.002,"spray from nozzle")
		check(absf(jet.flow.get_shader_parameter("foam")-(1.0-i))<0.002,"separate water & foam")
		var stamp: Dictionary = g.spots[g.aiming[i]]
		check(jet.end_point.distance_to(g.truck.transform*stamp.p)<0.04,"panel contact")
		check(absf(g.film.patches[g.aiming[i]].w-stamp.value)<0.001,"physical spot matches visual")
	view(g.PAD+Vector3(-2.44,1.13,0.22),Vector3(-3.22,2.56,5.84))
	await capture("pair")
	view(g.PAD+Vector3(-2.46,1.14,-0.86),Vector3(-0.71,1.24,-3.63))
	await capture("foam")
	view(g.PAD+Vector3(-2.48,0.93,1.25),Vector3(-1.38,0.99,3.39))
	await capture("water")
	await run_frames(23)
	view(g.PAD+Vector3(-2.41,1.42,-0.91),Vector3(-2.26,1.9,-4.99))
	await capture("panel")
	g.acting = [false,false]
	await run_frames(43)
	view(g.PAD+Vector3(-1.37,1.02,-0.19),Vector3(-3.28,2.58,1.25))
	await capture("coat")
	check(not g.jets[0].visible and not g.jets[1].visible,"released triggers")
	g.nozzle = [1,2]
	g.acting = [true,true]
	g.water_level = [1.0,0.0]
	g.players[1].position = g.PAD+Vector3(-2.79,0.05,1.21)
	g.animate(1./60)
	check(not g.jets[0].visible and not g.jets[1].visible,"brush and empty sprayer")
	scene(1)
	g.acting = [true,true]
	g.players[0].position = g.truck.position+Vector3(-2.12,0.04,-0.92)
	g.players[1].position = g.truck.position+Vector3(6.58,0.04,1.19)
	g.players[1].rotation.y = PI/2.
	await run_frames(3)
	check(g.jets[0].visible and g.jets[0].basis.is_finite() and g.jets[0].end_point.is_finite(),"close hand wash")
	check(g.jets[1].visible and g.jets[1].end_point.y<0.06,"free jet hits ground")
	shot("pump")
	check(not g.film.active and g.film.panes[0].material_overlay==null,"no leftover overlay")
	caption.hide()
	for i in 52:
		frame = i
		input("pump")
		await run_frames(1)
	for i in 2:
		var arm = g.site.rigs[i].tool
		check(arm.spray.visible and arm.particles.is_empty(),"pump jet, no beads")
		for j in 21:
			var u := float(j)/20.0
			check(arm.spray.arc_point(u).distance_to(arm.liquid_point(arm.spray_span*u))<0.003,"rendered arc and physics")
	frame_camera("pump",0.5)
	await capture("pumpjets")
	var a = g.site.rigs[0]
	view(a.position+Vector3(0,2.18,-4.1),Vector3(-8.07,1.56,1.35))
	await capture("cannon")
	g.sound.stop_all()
	if DisplayServer.get_name()!="headless":
		for j in 10: await process_frame
	g.online = false
	g.started = false
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS hose and foam captures" if not errors else "FAIL water")
	quit(mini(1,errors))

func run_frames(n: int):
	for i in n:
		await physics_frame
		g.tick(1.0/60)
		g.animate(1.0/60)

func capture(which: String):
	if DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tests/water20_"+which+postfix+".png")
