extends "res://tests/render_route.gd"
## Drive from outside the prefetch radius toward a village job. This
## windowed test times every rendered frame, including streaming work.
var first_seen := false
var cold_frame := -1
var warm_frame := -1
var address := 14
var car
var origin := Vector3.ZERO

func post():
	var before := last
	super.post()
	if not watch or not before: return
	var now: int = Engine.get_physics_frames()
	if g.visit.preview and not first_seen:
		first_seen = true
		cold_frame = now
		print("approach first preview ",address," at ",now," duration_us ",last-before," pos ",car.position," speed ",car.speed)
	if g.visit.preview and not g.visit.preview.streaming and warm_frame<0:
		warm_frame = now
		print("approach field ",address," at ",now," duration_us ",last-before," distance ",g.site.distance(car.position,g.site.gate()))

func start():
	if DisplayServer.get_name()=="headless":
		print("FAIL window required")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.is_valid_int(): address = arg.to_int()
	if "--cold-control" in OS.get_cmdline_user_args(): preload("res://village/paint_start.gd").loaded = true
	set_meta("practice_job",41)
	set_meta("practice_layout",Layout.FREE)
	var t := Time.get_ticks_msec()
	root.add_child(g)
	if not "--cold-control" in OS.get_cmdline_user_args():
		var warm: Node3D = g.cam.get_node_or_null("InitialSurfaces")
		check(warm!=null,"shader pass")
		if warm:
			for instance in warm.get_children():
				if instance is GeometryInstance3D:
					check(warm.position.z+instance.position.z>.5 and instance.cast_shadow==0,"outside camera")
	await RenderingServer.frame_post_draw
	load_ms = Time.get_ticks_msec()-t
	await ticks(12)
	check(not g.cam.has_node("InitialSurfaces"),"warmup released")
	check(g.solo and g.book.memory_only and not g.link.active and not g.cloud,"isolated")
	g.solo.follow = false
	var s = g.site
	car = s.rigs[3]
	var road: Vector2 = s.Roads.road(address)
	var direction := -1. if road.x>0. else 1.
	if absf(road.x)>408.: direction *= -1.
	origin = Vector3(road.x-direction*263.,0,road.y+direction*1.84)
	Layout.place(car,origin,-direction*PI/2.)
	Layout.near_door(g,0,car,-1)
	g.players[1].position = origin+Vector3.BACK*4.2
	g.players[1].force_update_transform()
	s.new_ticket(address)
	await ticks(44)
	check(not g.visit.preview,"before streaming")
	await tap(KEY_F)
	check(car.pilot==0,"driver")
	await ticks(46)
	RenderingServer.frame_post_draw.connect(post)
	watch = true
	record("outside")
	await ticks(42)
	record("approach")
	pedal(KEY_W,true)
	await ticks(336)
	pedal(KEY_W,false)
	await ticks(40)
	record("coast")
	await ticks(102)
	watch = false
	RenderingServer.frame_post_draw.disconnect(post)
	stats()
	print("approach site ",address," travelled ",car.position.distance_to(origin)," duration_frames ",warm_frame-cold_frame)
	if address==45 and g.visit.preview:
		var set_lights = g.visit.preview.site
		for l in set_lights.lights:
			check(not l.visible and l.light_energy==0.,"preview light")
		# Stand the isolated preview worker at the first pole and compare
		# the first repair with an immediate switch-off beyond its radius.
		var bulb: OmniLight3D = set_lights.lights[0]
		set_lights.actor(0).position = bulb.position
		set_lights.fixes[0] = 1.
		var before := Time.get_ticks_usec()
		set_lights.refresh()
		check(bulb.visible and bulb.light_energy>.0,"lit lantern")
		await RenderingServer.frame_post_draw
		print("light_first_us ",Time.get_ticks_usec()-before)
		set_lights.actor(0).position += Vector3.RIGHT*20.
		set_lights.refresh()
		check(not bulb.visible,"distant lantern")
		set_lights.fixes[0] = 0.
		set_lights.refresh()

	check(car.position.distance_to(origin)>48. and first_seen and warm_frame>=0,"route and field")
	if not errors: print("PASS rendered road approach in solo, job ",address)
	g.close_game()
