extends SceneTree
## Delay delivery inside two real clients, after the ordinary room transport.
## Invitations, login, session changes and the production Python helper are
## untouched. Only disposable smoke sessions can run this driver.
class Observer:
	extends "res://yard.gd"
	const REPORTS := ["M","F","B","T","S","Y","Z"]
	var queues := {}
	const Outfits = preload("res://home/outfit.gd")
	var dressing := "--wardrobe" in OS.get_cmdline_user_args()
	var dressed := false
	var resumed := "--returning" in OS.get_cmdline_user_args()
	var connections := 0
	var ready_check := false
	var last_expected := []

	func start_play():
		if dressing:
			resumed = connections>0 or "--returning" in args
			connections += 1
			dressed = false
			ready_check = false
			# Only the new process is seeded. The host must remember through
			# disconnect, and both seats must republish the correct outfit.
			if connections==1: outfits.mine = Outfits.SETS[my+(2 if resumed else 0)].duplicate()
		super.start_play()

	func test_clothes() -> bool:
		var offset := 2 if resumed else 0
		var expected := [Outfits.SETS[offset+2],Outfits.SETS[offset+3]]
		if not dressed and (not hud.visible or not hand_available()): return false
		if not dressed and outfits.worn[1-my]==Outfits.SETS[offset+(0 if my else 3)]:
			var funds: int = book.data.cash
			var entries: int = book.data.rows.size()
			wardrobe.open()
			if not wardrobe.visible(): return false
			wardrobe.choose(offset+2+my)
			if dolls[my].look!=Outfits.SETS[offset+my]: print("FAIL dressing affected the world before confirmation")
			wardrobe.apply()
			dressed = true
			if funds!=book.data.cash or entries!=book.data.rows.size() or wardrobe.visible() or outfits.mine!=expected[my]:
				print("FAIL equipment charged or not applied ",my)
				get_tree().quit(1)
		if not dressed or outfits.worn!=expected: return false
		if not ready_check:
			print("Wardrobe both looks received ",my," resumed=",resumed)
			ready_check = true
			last_expected = expected
		return true

	func smoke(dt: float) -> void:
		if dressing and online:
			if not ready_check and not test_clothes(): return
			for unit in [self,roster.second]:
				if not unit: continue
				for p in 2:
					if unit.dolls[p].look!=last_expected[p] or not unit.dolls[p].pieces[1][0].visible:
						print("FAIL lost outfit at side quest ",job,"/",p)
						get_tree().quit(1)
						return
		super.smoke(dt)

	var lag_rng := RandomNumberGenerator.new()
	var simulate_delay := true
	var lag_ms := 0
	var jitter_ms := 0
	var loss_percent := 0
	var discarded_reports := 0
	# Test-only. Count decoded application payloads before artificial loss.
	# This is the receive side after the link has coalesced transient bursts,
	# not an estimate of TCP/TLS/IP overhead. Never retain any packet content.
	var first_rx := -1
	var last_rx := -1
	var rx_bytes := 0
	var rx_count := 0
	var rx_peak := 0
	var rx_bucket := -1
	var rx_bucket_bytes := 0
	var rx_max_packet := 0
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
		if not simulate_delay:
			super.on_packet(kind,body)
			return
		if kind in ["+","-"]: queues.clear()
		if not body.is_empty():
			last_rx = Time.get_ticks_msec()
			if first_rx<0: first_rx = last_rx
			var second := int((last_rx-first_rx)*.001)
			if rx_bucket!=second:
				rx_bucket = second
				rx_bucket_bytes = 0
			rx_bytes += body.size()
			rx_count += 1
			rx_bucket_bytes += body.size()
			rx_peak = maxi(rx_peak,rx_bucket_bytes)
			rx_max_packet = maxi(rx_max_packet,body.size())
		var report := kind in REPORTS
		if not report and kind not in ["A","L","W","V"] and not (kind=="U" and online):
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
		if not simulate_delay:
			super._physics_process(dt)
			return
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
		if not simulate_delay:
			super._exit_tree()
			return
		if split_check:
			print("Split clock role=",my," ",",".join(milestones)," stop ",snappedf(test_age,.01)," longest ms ",max_frame_ms," at ",stall_at)
		if foot_check:
			print("Walk clock ",",".join(milestones)," stop ",snappedf(test_age,.01)," exit m ",snappedf(exit_dist,.01)," longest ms ",max_frame_ms," at ",stall_at)
		if delayed_frames<2 or handled_reports<2 or wait_sum<delayed_frames*(lag_ms-jitter_ms):
			print("FAIL failed to exercise delayed delivery")
		print("Received application bodies role=",my," duration_ms=",last_rx-first_rx," messages=",rx_count," bytes=",rx_bytes," peak_1s_bytes=",rx_peak," largest_body=",rx_max_packet)
		print("Delayed pair role=",my," target_ms=",lag_ms," actual_mean_ms=",snappedf(float(wait_sum)/maxi(1,delayed_frames),.1)," peak_ms=",wait_peak," frames=",delayed_frames," reports=",handled_reports," dropped=",discarded_reports)
		super._exit_tree()

	func configure_delay(params: PackedStringArray) -> bool:
		for arg in params:
			if arg.begins_with("--rtt="): lag_ms = int(arg.get_slice("=",1))/2
			if arg.begins_with("--jitter="): jitter_ms = int(arg.get_slice("=",1))
			if arg.begins_with("--loss="): loss_percent = int(arg.get_slice("=",1))
		if lag_ms<(0 if dressing else 1) or lag_ms>500 or jitter_ms<0 or jitter_ms>lag_ms or loss_percent<0 or loss_percent>20:
			printerr("Bad delay profile")
			return false
		lag_rng.seed = 1311 if "--host" in params else 3559
		return true

func _initialize():
	var args := OS.get_cmdline_user_args()
	if not "--smoke" in args or not OS.get_environment("CH_TEST_INVITE").is_absolute_path() or DisplayServer.get_name()!="headless":
		printerr("Use tests/two_pcs.py with --rtt")
		quit(1)
		return
	var g := Observer.new()
	if not g.configure_delay(args):
		g.free()
		quit(1)
		return
	root.add_child.call_deferred(g)
