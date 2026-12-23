extends "res://tests/showcase.gd"
## A staged, deterministic review reel. The vehicle motion, exit, dashboard,
## bill, grip and lift all use gameplay code. Does not contact a player account.
const SHOTS := [["town",263],["station",598],["rescue",283],["dig",301],["lift",269]]
const DT := 1.0/60

func start():
	super.start()
	g.started = true
	g.book.data.cash = 0
	g.book.data.rows.clear()
	g.book.record(0,-1,0,116.0)
	g.sync_book()
	g.album.enabled = false
	caption.hide()

func prepare(action: String):
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	g.cam.start_view()
	g.calendar.restore(685)
	match action:
		"town":
			scene(41)
			place(-0.4,5.7)
		"station":
			r = g.site.rigs[2]
			r.transform = Transform3D(Basis.IDENTITY,Vector3(-32.62,0,-18.24))
			r.target_pose = r.transform
			r.force_update_transform()
			r.pilot = 0
			r.rider = 1
			g.site.reseat()
			r.controls_cab.fuel = 36.48
			g.site.goal = Vector3.INF
		"rescue":
			r = g.site.rigs[2]
			r.transform = Transform3D(Basis.IDENTITY,Vector3(98,0,46))
			r.target_pose = r.transform
			r.force_update_transform()
			r.pilot = -1
			r.rider = -1
			g.site.reseat()
			r.controls_cab.fuel = 0.0
			r.controls_cab.ignition = false
			g.players[0].position = r.to_global(Vector3(-1.836,0.026,0.234))
			g.players[1].position = r.to_global(Vector3(1.967,0.026,0.091))
			for body in g.players:
				body.force_update_transform()
		"dig":
			machine(40,4)
			g.players[1].position = r.to_global(Vector3(-2.42,0.03,-4.99))
			g.act(0,"strap")
		"lift":
			machine(40,3)
			g.players[1].position = r.to_global(Vector3(-2.55,0.03,-6.92))
	g.hud.show()
	g.panel_hold = 0.0
	g.cam.fov = 49
	g.cam.fresh = true
	print("Take ",action," ",total)

func drive(action: String):
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	match action:
		"town":
			if frame<86:
				g.motion.fill(Vector2(-0.38,-0.65))
			if frame in [116,251]:
				g.toggle_map()
		"station":
			if frame<210 and r.position.z+38.0>r.speed*r.speed/17.77+0.109:
				g.motion[0] = Vector2.UP
			if frame==233:
				check(absf(r.speed)<0.1 and absf(r.position.z+38)<0.6,"stopped at bay "+str(r.position))
				g.decide(1,"ride")
			if frame==251:
				g.request("ride")
			if frame==300:
				check(g.dashboard.begin(),"at fuel flap")
			if frame==333:
				g.dashboard.end()
				check(g.dashboard.menu.visible and not g.dashboard.buttons.refill.disabled,"pump available")
			if frame==419:
				g.dashboard.select("refill")
				check(g.book.data.cash==386 and r.controls_cab.fuel==100,"payment")
			if frame==487:
				g.dashboard.close()
				g.toggle_book()
			if frame==585:
				g.toggle_book()
		"rescue":
			if frame==36:
				check(g.dashboard.begin(),"rescue action")
			if frame==78:
				g.dashboard.end()
				check(g.dashboard.menu.visible and not g.dashboard.buttons.refill.disabled,"rescue enabled")
			if frame==159:
				g.dashboard.select("refill")
				check(r.controls_cab.fuel<6 and r.controls_cab.fuel>0 and g.book.data.cash==386,"minimum fuel only")
			if frame==241:
				g.dashboard.close()
		"dig":
			if frame>=29:
				frame -= 29
				input("digger")
				frame += 29
		"lift":
			input("fork")
	g.dashboard.advance(DT)

func lens(action: String,t: float):
	match action:
		"town":
			view(g.players[0].position+Vector3(0.65,1.1,0),Vector3(4.27-t*3.11,2.79,6.12))
		"station":
			if frame<218:
				var progress := smoothstep(0.0,208.0,float(frame))
				var eye := Vector3(7.2,4.01,8.36).lerp(Vector3(8.79,3.76,-12.9),progress)
				eye.x += 7.7*sin(progress*PI)
				view(r.position+Vector3(-1.1,1.84,0),eye)
			elif frame<300:
				view(r.position+Vector3(-0.7,1.17,0),Vector3(-0.98,1.42,6.43))
			else:
				view(r.position+Vector3(-2.57,1.22,-0.78),Vector3(4.28,1.48,7.61))
		"rescue":
			view(r.position+Vector3(2.08,1.31,-1.02),Vector3(-5.71,2.62,7.19))
		"dig":
			if frame<118:
				view(r.position+r.basis*Vector3(0,1.69,-1.211),r.basis*Vector3(8.65,1.03,-4.71+t*1.5))
			else:
				frame_camera("digger",t)
		"lift":
			frame_camera("fork",t)

func step():
	if out:
		return
	if sequence==SHOTS.size():
		out = true
		print("PASS service footage" if not errors else "FAIL film errors "+str(errors))
		g.sound.stop_all()
		g.online = false
		g.started = false
		quit(mini(1,errors))
		return
	var action: String = SHOTS[sequence][0]
	var ticks: int = SHOTS[sequence][1]
	if frame==0:
		prepare(action)
	drive(action)
	g.tick(DT)
	g._process(DT)
	lens(action,frame/float(ticks))
	total += 1
	frame += 1
	if frame==ticks:
		sequence += 1
		frame = 0
