extends "res://tests/fleet_film.gd"
## Isolated art preview in the actual yard. No save, network, physics replay
## or input simulation. The game places the panels and tools on their joints.
const Trim = preload("res://jobs/tool_fittings.gd")
const Paint = preload("res://village/fleet.gd")
const OUT := "res://.tests/coachwork/stills/"
const SPOT := Vector3(29,0,-12)
var stills := 0

func start():
	super.start()
	if not g.book.memory_only or g.link.active or g.cloud: return
	physics_frame.disconnect(step)
	root.msaa_3d = Viewport.MSAA_4X
	var args := OS.get_cmdline_user_args()
	var amount := 3
	var order: Array[int] = []
	for arg in args:
		if arg.begins_with("frames="):
			amount = clampi(arg.substr(7).to_int(),2,120)
		elif arg.is_valid_int() and int(arg)>=0 and int(arg)<=25:
			order.append(int(arg))
	if order.is_empty(): order.assign(IDS)
	DirAccess.make_dir_recursive_absolute(OUT)
	scene(41)
	for id in order:
		k = id
		stage_model()
		validate_paint()
		if k!=25 and k!=12:
			for layer in r.glass:
				check(layer.mesh!=null and layer.is_visible_in_tree(),"pane "+str(k))
		for j in amount:
			var t := j/float(amount-1)
			var a := smoothstep(.05,.93,t)
			pose(a,t)
			compose(t)
			await RenderingServer.frame_post_draw
			if j==0:
				await RenderingServer.frame_post_draw
			var photo := root.get_texture().get_image()
			var err := photo.save_jpg(OUT+"v%02d_%03d.jpg"%[k,j],.973)
			check(err==OK,"write")
			if stills==0: print("Frame ",photo.get_size())
			stills += 1
		print("Rig ",k,"   views ",amount)
	if not Trim.parts.is_empty(): check(Trim.parts.size()==18,"shared fittings")
	print("SHOWROOM ",stills," frames, ",errors," errors")
	g.online = false
	g.started = false
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	await process_frame
	quit(mini(errors,1))

func stage_model():
	if k==25:
		scene(0)
		r = g.truck
	elif k==12:
		scene(34)
		r = g.site.rigs[0]
	else:
		if g.job!=41: scene(41)
		g.site.bring_out(0,k)
		r = g.site.rigs[g.site.Fleet.FIRST]
		var at := SPOT
		if k in [5,13]: at.x += 2.77
		if k in [14,16,17,22,23,24]: at.x += 8.
		r.transform = Transform3D(Basis(Vector3.UP,-PI/2),at)
		r.target_pose = r.transform
		r.force_update_transform()
		r.update_gear()
		if k==8:
			r.trailer_yaw = r.rotation.y
			r.trail.rotation.y = r.rotation.y
			r.trail.position = r.trailer_center()
		r.mode_light.hide()
	caption.hide()
	place(21,-6)
	var hour := 1432 if k not in [18,6,9,17] else (1706 if k!=18 else 1747)
	g.calendar.restore(147*2400+hour)
	g.calendar.light(g)
	g.animate(.1)
	for person in g.players: person.hide()
	if g.job==41:
		for unit in g.site.traffic.visuals:
			if unit: unit.root.hide()
		g.site.art.shade_layers.update(g.site)
	for item in g.find_children("*","Label3D",true,false):
		item.hide()
	for item in g.find_children("*","CanvasLayer",true,false):
		item.hide()

func validate_paint():
	var rig = g.starter_model if k==25 else (r.pickup if k==1 else r.fleet_model)
	check(rig!=null and not rig.panels.is_empty(),"body "+str(k))
	if not rig: return
	for shade in [1,6,0]:
		var color := Color(Paint.COLORS[shade]) if shade else Color.TRANSPARENT
		if k==25: rig.set_finish(color)
		else: r.set_finish(shade)
		for face in rig.panels:
			var panel: MeshInstance3D = face if k==1 else face[0]
			var surface: int = 0 if k==1 else face[1]
			var base: BaseMaterial3D = panel.mesh.surface_get_material(surface)
			var current: BaseMaterial3D = panel.get_surface_override_material(surface)
			if shade:
				check(current and current.albedo_color.is_equal_approx(color) and current.albedo_texture==base.albedo_texture and current.normal_texture==base.normal_texture and current.next_pass==base.next_pass and current.next_pass!=null,"coat "+str(k))
			else:
				check(not current,"factory "+str(k))

func pose(a: float,t: float):
	if k==25: return
	if k in [1,2,6,18]:
		var cab = r.controls_cab
		cab.lights = true
		cab.lamps(g,r.lights,r.blinkers,true,false,false)
		if k==1:
			cab.hinge = 2
			cab.down = 2
			cab.animate(.012,true,true,0.)
			if cab.doors.size()==2: cab.doors[1].rotation.y = 1.069*a
			if cab.windows.size()==2: cab.windows[1].scale.y = 1.-.79*a
			r.tail.rotation.x = 1.49*a
	if k in [3,4,5,13,14,15,16,17,18,22,23,24]: r.operating = true
	match k:
		3:
			r.height = .284+1.654*a
			r.tilt = .113*a
		4:
			r.height = .728+1.601*a
			r.reach = 4.4-.483*a
			r.yaw_arm = -.202-.236*a
			r.tilt = -.788+.621*a
		5:
			r.height = .639+1.507*a
			r.reach = 3.652+1.21*a
			r.yaw_arm = PI+.282*a
			r.magnetic = true
		13:
			r.reach = 4.159+3.42*a
			r.height = .063+.435*a
			r.yaw_arm = .165*a
		14:
			r.height = .458+2.813*a
			r.reach = .21+.418*a
		15:
			r.height = .535+1.654*a
			r.tilt = -.117+.546*a
		16:
			r.height = .689*a
		17:
			r.yaw_arm = -.366+.766*a
			r.tilt = .477-.189*a
			r.beam.rotation.z = t*3.1
		18:
			r.yaw_arm = .317-.671*a
			r.height = .078+.404*a
		19:
			r.blade_down = true
			for disc in r.tool.drums:
				disc.rotation.y = 6.*t
		21:
			r.height = 1.14-.352*a
			r.tilt = a*.162
		22:
			r.height = 1.418+1.115*a
			r.reach = 3.191+1.022*a
			r.yaw_arm = .405*a
		23:
			r.reach = 2.851+.223*a
			r.height = 1.016-.975*a
			r.bucket.rotation.y = t*4.7
		24:
			r.height = .987*a
	r.update_gear()
	if r.tool:
		for pair in r.tool.rods:
			for i in 2:
				check(pair[i].global_transform.is_finite() and (not pair[i].visible or pair[i].basis.determinant()>0),"hydraulic "+str(k))
	# The sampled rig and all visible piston transforms must remain finite.
	check(r.global_transform.is_finite(),"rig "+str(k))

func compose(t: float):
	g.cam.fov = 39.
	# Height of the aim, distance along camera orbit, longitudinal offset,
	# bearing from nose and elevation. All dimensions are in game metres.
	var spec: Array = {
		0:[1.121,6.485,0.,.751,.231], 1:[1.312,7.697,0.,.684,.159],
		2:[1.663,10.318,0.,.8,.234], 3:[1.593,7.894,-.577,.879,.184],
		4:[1.878,10.65,-1.22,1.161,.171], 5:[2.98,13.68,.497,1.039,.262],
		6:[1.476,9.01,.01,.816,.283], 7:[1.024,5.83,0.,.734,.211],
		8:[1.29,7.7,.893,.977,.218], 9:[.713,3.47,0.,.852,.189],
		10:[.532,3.247,0.,.898,.231], 11:[.682,4.286,0.,.834,.245],
		12:[.726,7.268,0.,-.71,.284], 13:[2.207,11.988,1.348,1.012,.179],
		14:[1.67,8.891,0.,1.985,.179], 15:[1.532,9.457,-1.69,.817,.183],
		16:[1.962,10.751,.0,2.056,.225], 17:[1.704,10.651,.631,2.164,.177],
		18:[1.573,9.519,-.024,.769,.195], 19:[1.084,8.593,-.399,.771,.237],
		20:[1.391,7.21,-.103,.737,.182], 21:[1.126,8.138,-.351,.833,.196],
		22:[2.344,12.675,1.335,2.04,.211], 23:[2.598,11.918,1.456,2.188,.189],
		24:[1.453,10.114,.639,2.298,.212], 25:[1.089,7.849,0.,.86,.234]
	}[k]
	var pan := lerpf(t,smoothstep(0.,1.,t),.384)
	var angle: float = spec[3]+(pan-.5)*.579
	var rise: float = spec[4]+.071*t
	var reach: float = spec[1]*(1.034-.057*t)
	var aim := Vector3(0,spec[0],spec[2])
	if k==13:
		var a := smoothstep(.05,.93,t)
		aim += a*Vector3(0,1.343,1.325)
		reach += 2.039*a
	if k==14:
		var lift := smoothstep(.05,.93,t)
		aim.y += lift*.779
		reach += lift*1.771
	var eye := Vector3(sin(angle)*cos(rise),sin(rise),-cos(angle)*cos(rise))
	view(r.to_global(aim),r.basis*eye*reach)
