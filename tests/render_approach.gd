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
	set_meta("practice_job",41)
	set_meta("practice_layout",Layout.FREE)
	var t := Time.get_ticks_msec()
	root.add_child(g)
	await RenderingServer.frame_post_draw
	load_ms = Time.get_ticks_msec()-t
	await ticks(12)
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
	check(car.position.distance_to(origin)>48. and first_seen and warm_frame>=0,"route and field")
	if not errors: print("PASS rendered road approach in solo, job ",address)
	g.close_game()
