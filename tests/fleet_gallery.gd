extends "res://tests/fleet_film.gd"
## Studio stills for reviewing each imported part in the actual village lighting.
func start():
	super.start()
	physics_frame.disconnect(step)
	var args := OS.get_cmdline_user_args()
	scene(41)
	for id in args:
		if not id.is_valid_int():
			continue
		k = id.to_int()
		if k==25:
			scene(0)
			r = g.truck
		elif k==12:
			scene(34)
			r = g.site.rigs[0]
		else:
			if g.job!=41:
				scene(41)
			g.site.bring_out(0,k)
			r = g.site.rigs[g.site.Fleet.FIRST]
			r.transform = Transform3D(Basis(Vector3.UP,-PI/2),Vector3(28,0,-12))
			r.target_pose = r.transform
			r.force_update_transform()
			r.update_gear()
			if k==8:
				r.trailer_yaw = r.rotation.y
				r.trail.rotation.y = r.rotation.y
				r.trail.position = r.trailer_center()
			r.mode_light.hide()
		if k!=25:
			check(r.kind==k and (r.pickup!=null if k==1 else r.fleet_model!=null),"real rig "+str(k))
		caption.hide()
		place(21,-6)
		g.animate(0.1)
		for person in g.players: person.hide()
		if g.job==41:
			for unit in g.site.traffic.visuals:
				if unit: unit.root.hide()
			g.site.art.shade_layers.update(g.site)
		for j in 2:
			var d := 7.9
			var aim := Vector3(0,1.22,0)
			if k in [9,10,11,7,0]: d = 4.54 if k!=0 else 5.47
			if k in [9,10,11,12]: aim.y = 0.76
			if k in [2,5,13,16,17,18,22,23,24]:
				aim.y = 1.75
				d += 2
			if k==3:
				d = 6.26
				aim = Vector3(0,1.4,-0.66)
			if k==4:
				d = 9.1
				aim = Vector3(0,2,-1.36)
			if k==8:
				d = 9.02
				aim.z = 0.982
			if k==15:
				d = 10.6
				aim = Vector3(0,1.246,-1.54)
			if k in [5,22,23]:
				d = 11.85
				aim = Vector3(0,2.61,0.86)
			var axis := Vector3(-0.685,0.351,-0.79) if j==0 else Vector3(0.751,0.395,0.842)
			view(r.to_global(aim),r.basis*axis*d)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.tests/auto%d.png"%(k*2+j))
	if errors==0: print("PASS vehicle gallery ",args)
	g.started = false
	g.online = false
	g.close_game()
