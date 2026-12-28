extends SceneTree
## Real post-draw frames of a delayed invitation, two independent frame
## limits and a full guest restart during a ferry crossing. Capture is
## opt-in and uses only our temporary game viewport, never the desktop.
class Watch:
	extends "res://tests/road_pair.gd".Pair
	var deltas := PackedInt64Array()
	var after := PackedInt64Array()
	var previous := 0
	var sailing := 0
	var d_max := 0.
	var slip_over := 0
	var second_peak := 0.
	var deck_mode := false
	var car_mode := false
	var s_max := 0.
	var span := 0.
	var last_point := INF
	var backwards := 0.
	var samples := 0
	var next_frame := 0
	var recording := "--capture-crossing" in OS.get_cmdline_user_args()

	# During the optional film, turn the passenger's view toward the cabin.
	# Use the ordinary seat camera. Never capture or warp the OS cursor.
	func _process(dt: float):
		if recording and my==1 and online and restarted and round_stage in [10,11] and seat[1]:
			var t := smoothstep(5.,17.,life.voyage.ferry.clock)
			cam.relative_yaw = minf(2.65,lerpf(.87,1.91,t)*exp(7.5*dt))
			cam.pitch = lerpf(.542,.32,t)
			cam.distance = 8.65
		super._process(dt)

	func drawn():
		if closing: return
		if not online or not hud.visible or (my==1 and target.is_empty()):
			previous = 0
			sailing = 0
			return
		var now := Time.get_ticks_usec()
		if previous: deltas.append(now-previous)
		previous = now
		var f = life.voyage.ferry
		if round_stage!=11 or not restarted:
			if f.moving and is_instance_valid(f.view.ship) and f.view.ship.is_physics_interpolated_and_enabled():
				f.view.ship.get_global_transform_interpolated()
			return
		if not f.moving: return
		var r = street().rigs[2]
		if not is_instance_valid(f.view.ship) or not f.view.ship.is_visible_in_tree():
			fail("ferry out of view")
			return
		if recording and now>=next_frame:
			if not next_frame: next_frame = now
			next_frame = maxi(now,next_frame+33333)
			var clock := roundi(Time.get_unix_time_from_system()*1000.)
			var frame := get_viewport().get_texture().get_image()
			if frame.get_size()!=Vector2i(1280,720) or frame.save_jpg("res://.tests/watch/%d_%d.jpg"%[my,clock],.939)!=OK:
				fail("cannot record")
				return
			samples += 1
		if f.clock>=16.5: return
		car_mode = r.is_physics_interpolated_and_enabled()
		deck_mode = f.view.ship.is_physics_interpolated_and_enabled()
		var rt: Transform3D = r.get_global_transform_interpolated() if car_mode else r.global_transform
		var deck: Transform3D = f.view.ship.get_global_transform_interpolated() if deck_mode else f.view.ship.global_transform
		var rider: Vector3 = players[1].get_global_transform_interpolated().origin if players[1].is_physics_interpolated_and_enabled() else players[1].global_position
		var offset: Vector3 = r.to_local(r.seat_frame(1).origin)
		var slip := absf(rt.origin.x-deck.origin.x)
		d_max = maxf(d_max,slip)
		if slip>.04: slip_over += 1
		if after.size()>15: second_peak = maxf(second_peak,slip)
		s_max = maxf(s_max,(rt*offset).distance_to(rider))
		if sailing:
			after.append(now-sailing)
			backwards = maxf(backwards,last_point-deck.origin.x)
			span += deck.origin.x-last_point
		last_point = deck.origin.x
		sailing = now

	func stats(a: PackedInt64Array,note: String):
		a.sort()
		var count := a.size()
		var elapsed := 0
		var stalls := 0
		for tick in a:
			elapsed += tick
			if tick>100000: stalls += 1
		print(note," role=",my," cap=",Engine.max_fps," frames=",count," fps=",snappedf(count*1e6/elapsed,.01)," median_us=",a[count/2]," p95_us=",a[95*count/100]," p99_us=",a[99*count/100]," max_us=",a[-1]," over100ms=",stalls)

	func _exit_tree():
		RenderingServer.frame_post_draw.disconnect(drawn)
		if deltas.size()<30: print("FAIL short rendered run ",deltas.size())
		else: stats(deltas,"Rendered pair")
		if not my or "--returning" in args:
			print("Crossing interpolation car=",car_mode," floor=",deck_mode," gt4cm=",slip_over," late_peak=",second_peak)
			print("Crossing display drift deck=",d_max," rider=",s_max," backwards=",backwards," course=",span," jpg=",samples)
			if car_mode!=deck_mode or car_mode!=(my==0) or slip_over:
				print("FAIL misaligned render clocks or displacement above 4 cm")
			if after.size()<45 or d_max>.04 or s_max>.432 or span<35. or (recording and samples<80):
				print("FAIL passenger or deck separated in view or short passage")
			if after.size(): stats(after,"Crossing steady")
		super._exit_tree()

func _initialize():
	var args := OS.get_cmdline_user_args()
	if not "--smoke" in args or not "--rejoin" in args or not "--scenario=chapter20boat" in args or not OS.get_environment("CH_TEST_INVITE").is_absolute_path() or DisplayServer.get_name()=="headless":
		printerr("Use tests/two_pcs.py --scenario chapter20boat --caps with a local delayed room")
		quit(1)
		return
	var g := Watch.new()
	for arg in args:
		if arg.begins_with("--rtt="): g.lag_ms = int(arg.get_slice("=",1))/2
		if arg.begins_with("--jitter="): g.jitter_ms = int(arg.get_slice("=",1))
		if arg.begins_with("--loss="): g.loss_percent = int(arg.get_slice("=",1))
	if g.lag_ms<=0 or g.jitter_ms>g.lag_ms:
		g.free()
		quit(1)
		return
	g.check_name = "chapter20boat"
	g.extension = preload("res://tests/live_crossing.gd").new()
	g.lag_rng.seed = 7101 if "--host" in args else 8231
	RenderingServer.frame_post_draw.connect(g.drawn)
	root.add_child.call_deferred(g)
