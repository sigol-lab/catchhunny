extends SceneTree
## Delay delivery inside two real clients, after the ordinary room transport.
## Invitations, login, session changes and the production Python helper are
## untouched. Only disposable headless smoke sessions can run this driver.
class Observer:
	extends "res://yard.gd"
	const REPORTS := ["M","F","B","T","S","Y","Z"]
	var queues := {}
	var lag_rng := RandomNumberGenerator.new()
	var lag_ms := 0
	var jitter_ms := 0
	var loss_percent := 0
	var discarded_reports := 0
	var handled_reports := 0
	var delayed_frames := 0
	var wait_sum := 0
	var wait_peak := 0
	var last_frame_ms := 0
	var max_frame_ms := 0
	var stall_at := ""
	var last_phase := -1
	var milestones := PackedStringArray()
	var exit_from := Vector3.ZERO
	var exit_dist := 0.
	var foot_check := "--scenario=walk" in OS.get_cmdline_user_args()
	var split_check := "--scenario=split" in OS.get_cmdline_user_args()

	func track_walk(now: int):
		var phase: int = pilot.phase if pilot else -1
		if last_frame_ms and now-last_frame_ms>max_frame_ms:
			max_frame_ms = now-last_frame_ms
			stall_at = "%.2f game s / stage %d / job %d"%[test_age,phase,job]
		last_frame_ms = now
		if phase!=last_phase:
			milestones.append("%d@%.2f"%[phase,test_age])
			last_phase = phase
			if phase==12:
				exit_from = players[my].position
		if phase==12 and job==0:
			exit_dist = maxf(exit_dist,exit_from.distance_to(players[my].position))

	func on_packet(kind: String, body: PackedByteArray) -> void:
		if kind in ["+","-"]: queues.clear()
		var report := kind in REPORTS
		if not report and kind not in ["A","L","W"]:
			super.on_packet(kind,body)
			return
		if report:
			handled_reports += 1
			if loss_percent and lag_rng.randi_range(0,99)<loss_percent:
				discarded_reports += 1
				return
		var lane := kind if report else "reliable"
		if not queues.has(lane): queues[lane] = []
		var fifo: Array = queues[lane]
		var now := Time.get_ticks_msec()
		var due := now+lag_ms+lag_rng.randi_range(-jitter_ms,jitter_ms)
		if not fifo.is_empty(): due = maxi(due,fifo.back()[0])
		fifo.append([due,now,kind,body])

	func _physics_process(dt: float) -> void:
		var now := Time.get_ticks_msec()
		if foot_check or split_check: track_walk(now)
		for lane in queues.keys():
			if not online or not queues.has(lane): break
			var fifo: Array = queues[lane]
			while online and not fifo.is_empty() and fifo.front()[0]<=now:
				var item: Array = fifo.pop_front()
				var waited: int = now-item[1]
				delayed_frames += 1
				wait_sum += waited
				wait_peak = maxi(wait_peak,waited)
				super.on_packet(item[2],item[3])
		super._physics_process(dt)

	func _exit_tree():
		if split_check:
			print("Split clock role=",my," ",",".join(milestones)," stop ",snappedf(test_age,.01)," longest ms ",max_frame_ms," at ",stall_at)
		if foot_check:
			print("Walk clock ",",".join(milestones)," stop ",snappedf(test_age,.01)," exit m ",snappedf(exit_dist,.01)," longest ms ",max_frame_ms," at ",stall_at)
		if delayed_frames<2 or handled_reports<2 or wait_sum<delayed_frames*(lag_ms-jitter_ms):
			print("FAIL failed to exercise delayed delivery")
		print("Delayed pair role=",my," target_ms=",lag_ms," actual_mean_ms=",snappedf(float(wait_sum)/maxi(1,delayed_frames),.1)," peak_ms=",wait_peak," frames=",delayed_frames," reports=",handled_reports," dropped=",discarded_reports)
		super._exit_tree()

func _initialize():
	var args := OS.get_cmdline_user_args()
	if not "--smoke" in args or not OS.get_environment("CH_TEST_INVITE").is_absolute_path() or DisplayServer.get_name()!="headless":
		printerr("Use tests/two_pcs.py with --rtt")
		quit(1)
		return
	var g := Observer.new()
	for arg in args:
		if arg.begins_with("--rtt="): g.lag_ms = int(arg.get_slice("=",1))/2
		if arg.begins_with("--jitter="): g.jitter_ms = int(arg.get_slice("=",1))
		if arg.begins_with("--loss="): g.loss_percent = int(arg.get_slice("=",1))
	if g.lag_ms<1 or g.lag_ms>500 or g.jitter_ms<0 or g.jitter_ms>g.lag_ms or g.loss_percent<0 or g.loss_percent>20:
		printerr("Bad delay profile")
		g.free()
		quit(1)
		return
	g.lag_rng.seed = 1311 if "--host" in args else 3559
	root.add_child.call_deferred(g)
