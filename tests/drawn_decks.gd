extends SceneTree
## The two original room clients and the replacement guest run a real window
## with independent frame caps. Sample the transforms used after drawing.
## There is no screenshot readback and no patch to the game's simulation.
class Watch:
	extends "res://tests/road_pair.gd".Pair
	var deltas := PackedInt64Array()
	var steady := PackedInt64Array()
	var last_draw := 0
	var sample_at := 0
	var max_load := .0
	var max_person := .0
	var first_point := Vector3.INF
	var first_rider := Vector3.INF
	var travelled := .0
	var clock_modes := []
	var last_rider := Vector3.INF
	var last_rail := Vector3.INF
	var max_step := .0
	var longest_backstep := .0
	var repeated_floor := 0
	var current_hold_us := 0
	var peak_hold_us := 0

	func presented_frame(n: Node3D) -> Transform3D:
		if n.is_physics_interpolated_and_enabled(): return n.get_global_transform_interpolated()
		return n.global_transform

	func drawn():
		if closing: return
		if not online or not hud.visible:
			last_draw = 0
			sample_at = 0
			return
		var now := Time.get_ticks_usec()
		if last_draw: deltas.append(now-last_draw)
		last_draw = now
		if not life.bound or not restarted: return
		var train := check_name=="chapter49"
		var v = life.carriage if train else life.barge
		if not is_instance_valid(v.deck): return
		var parcel: RigidBody3D = v.bag() if train else v.object()
		if not is_instance_valid(parcel): return
		var p: Node3D = current(1).players[1]
		var floor_pose := presented_frame(v.deck)
		var item_local := floor_pose.affine_inverse()*presented_frame(parcel).origin
		var rider_local := floor_pose.affine_inverse()*presented_frame(p).origin
		if train:
			if round_stage!=12 or v.seats!=[0,1] or not life.rail.running: return
		else:
			if round_stage!=20 or step_id!=5 or v.point0.x<782. or v.point0.x>803.: return
		if not v.deck.is_visible_in_tree() or not parcel.is_visible_in_tree():
			fail("hidden deck or cargo during crossing")
			return
		if not first_point.is_finite():
			first_point = floor_pose.origin
			first_rider = rider_local
			clock_modes = [v.deck.is_physics_interpolated_and_enabled(),parcel.is_physics_interpolated_and_enabled(),p.is_physics_interpolated_and_enabled()]
		var fitted := Vector3(.71,.602,.78)
		var foot := first_rider
		if train:
			fitted = v.Art.STOW+Vector3.UP*.565
			foot = v.Art.SEAT[1]
		if sample_at:
			steady.append(now-sample_at)
			if last_rail.distance_squared_to(floor_pose.origin)<.00000001:
				repeated_floor += 1
				current_hold_us += now-sample_at
				peak_hold_us = maxi(peak_hold_us,current_hold_us)
			else:
				current_hold_us = 0
			max_step = maxf(max_step,last_rider.distance_to(rider_local))
			var axis := (floor_pose.origin-first_point).normalized()
			longest_backstep = maxf(longest_backstep,(last_rail-floor_pose.origin).dot(axis))
		max_load = maxf(max_load,item_local.distance_to(fitted))
		max_person = maxf(max_person,rider_local.distance_to(foot))
		travelled = maxf(travelled,floor_pose.origin.distance_to(first_point))
		sample_at = now
		last_rail = floor_pose.origin
		last_rider = rider_local

	func print_timing(a: PackedInt64Array, title: String):
		if a.size()<20:
			print("FAIL short display measurement ",title," ",a.size())
			return
		a.sort()
		var n := a.size()
		var elapsed := 0
		var over := 0
		for tick in a:
			elapsed += tick
			if tick>100000: over += 1
		print(title," role=",my," cap=",Engine.max_fps," frames=",n," fps=",snappedf(n*1e6/maxi(1,elapsed),.01)," median_us=",a[n/2]," p95_us=",a[n*95/100]," p99_us=",a[n*99/100]," max_us=",a[-1]," over100ms=",over)

	func _exit_tree():
		RenderingServer.frame_post_draw.disconnect(drawn)
		print_timing(deltas,"Rendered pair")
		if not my or "--returning" in args:
			print_timing(steady,"Rendered deck")
			print("Rendered drift role=",my," flags=",clock_modes," samples=",steady.size()," route_m=",travelled," item_m=",max_load," person_m=",max_person," step_m=",max_step," reverse_m=",longest_backstep," repeated=",repeated_floor," hold_us=",peak_hold_us)
			var train := check_name=="chapter49"
			if clock_modes!=[true,my==0,my==0]:
				print("FAIL mixed display interpolation modes")
			if repeated_floor*20>steady.size(): print("FAIL repeated moving floor in more than 5% of frames")
			if steady.size()<30 or travelled<(45. if train else 13.) or max_load>.01 or max_person>(.01 if train else .27):
				print("FAIL short passage, detached passenger or slipped cargo")
		super._exit_tree()

func _initialize():
	var flags := OS.get_cmdline_user_args()
	var train := "--scenario=chapter49" in flags
	if not "--smoke" in flags or not "--rejoin" in flags or (not train and not "--scenario=chapter47" in flags) or not OS.get_environment("CH_TEST_INVITE").is_absolute_path() or DisplayServer.get_name()=="headless":
		printerr("Use tests/two_pcs.py --scenario chapter47 or chapter49 --caps --rejoin with a local delayed room")
		quit(1)
		return
	var pair := Watch.new()
	for arg in flags:
		if arg.begins_with("--rtt="): pair.lag_ms = int(arg.get_slice("=",1))/2
		if arg.begins_with("--jitter="): pair.jitter_ms = int(arg.get_slice("=",1))
		if arg.begins_with("--loss="): pair.loss_percent = int(arg.get_slice("=",1))
	if pair.lag_ms<=0 or pair.jitter_ms>pair.lag_ms:
		pair.free()
		quit(1)
		return
	if train:
		pair.check_name = "chapter49"
		pair.extension = preload("res://tests/live_carriage.gd").new()
		pair.extension.measure_ticks = 780
	else:
		pair.check_name = "chapter47"
		pair.extension = preload("res://tests/live_barge.gd").new()
	pair.lag_rng.seed = 7101 if "--host" in flags else 8231
	RenderingServer.frame_post_draw.connect(pair.drawn)
	root.add_child.call_deferred(pair)
