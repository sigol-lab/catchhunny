extends SceneTree
## Measure post-draw cadence while the room is live. The same game and
## smoke pilot run under independently capped host and guest render loops.
class DisplayObserver:
	# This driver can be launched from outside an extracted release.
	extends "delay_pair.gd".Observer
	var previous := 0
	var initial := 0
	var ready_frame := 0
	var delays := PackedInt64Array()
	var longest := 0
	var worst := ""
	var prior_job := -1
	var over33 := 0
	var over50 := 0
	var changes := 0
	var crossing := ""
	var crossing_us := 0
	var after_us := 0
	var follow_frames := 0
	var check_return := "--scenario=return" in OS.get_cmdline_user_args() and "--returning" in OS.get_cmdline_user_args()
	var street_seen := false
	var street_released := false

	func inspect_return():
		var shelf := cam.get_node_or_null("ReturningStreet")
		if shelf:
			if street_seen or shelf.get_child_count()!=6:
				print("FAIL unexpected street material pass")
			for part in shelf.get_children():
				if not part is GeometryInstance3D or part.cast_shadow!=0 or part.position.z+shelf.position.z<3. or not part.material_override:
					print("FAIL visible street warmup")
			street_seen = true
		elif street_seen and not street_released:
			street_released = true
			print("Rendered pair released 6 street samples after initial draw")

	func connected_crew() -> void:
		# A room and its first snapshot can arrive in the same poll.
		if not initial: initial = Time.get_ticks_usec()
		super.connected_crew()

	func smoke(dt: float) -> void:
		super.smoke(dt)
		# The built-in move and wash pilots park at 10 while the two
		# clients finish. The external pilots have their own phase 16.
		# Reuse these grace periods to drain the mixer, as close_game does.
		var settling: bool = test_phase == 10 if not pilot else ("phase" in pilot and pilot.phase == 16)
		if settling and sound.state != 2:
			sound.stop_all()

	func drawn():
		if check_return and not street_released and cam.is_inside_tree(): inspect_return()
		if not online:
			previous = 0
			return
		var now := Time.get_ticks_usec()
		if not initial: initial = now
		if my==1 and target.is_empty() and hud.visible and not ready_frame:
			print("FAIL visible controls before state reception")
		if not hud.visible or (my==1 and target.is_empty()):
			previous = 0
			return
		if not ready_frame: ready_frame = now
		if previous>0:
			var elapsed := now-previous
			delays.append(elapsed)
			if elapsed>33333: over33 += 1
			if elapsed>50000: over50 += 1
			if prior_job!=job:
				changes += 1
				crossing = "%d->%d"%[prior_job,job]
				crossing_us = elapsed
				after_us = 0
				follow_frames = 12
			elif follow_frames>0:
				after_us = maxi(after_us,elapsed)
				follow_frames -= 1
				if not follow_frames:
					print("Rendered transition role=%d job=%s frame_us=%d next12_max_us=%d"%[my,crossing,crossing_us,after_us])
			if elapsed>longest:
				longest = elapsed
				var stage: int = pilot.phase if pilot and "phase" in pilot else test_phase
				worst = "frame=%d job=%d->%d stage=%d"%[delays.size(),prior_job,job,stage]
		prior_job = job
		previous = now

	func _exit_tree():
		if check_return and not street_released: print("FAIL street material warmup was not released")
		RenderingServer.frame_post_draw.disconnect(drawn)
		if delays.size()>=30:
			delays.sort()
			var count := delays.size()
			var slow := maxi(1,ceili(.01*count))
			var sum := 0
			var tail := 0
			for i in count:
				sum += delays[i]
				if i>=count-slow: tail += delays[i]
			print("Rendered pair initial_wait_us=",ready_frame-initial)
			print("Rendered pair detail role=%d size=%dx%d over33=%d over50=%d transitions=%d worst %s"%[my,get_window().size.x,get_window().size.y,over33,over50,changes,worst])
			print("Rendered pair role=%d cap=%d frames=%d fps=%.2f low1=%.2f median_us=%d p95_us=%d p99_us=%d max_us=%d"%[my,Engine.max_fps,count,count*1e6/sum,slow*1e6/tail,delays[count/2],delays[95*count/100],delays[99*count/100],delays[-1]])
		else:
			print("FAIL too few rendered frames ",delays.size())
		super._exit_tree()

func _initialize():
	if not "--smoke" in OS.get_cmdline_user_args() or not OS.get_environment("CH_TEST_INVITE").is_absolute_path() or DisplayServer.get_name()=="headless":
		printerr("Use tests/two_pcs.py with --caps")
		quit(1)
		return
	var g := DisplayObserver.new()
	var profile := OS.get_cmdline_user_args()
	g.simulate_delay = false
	for arg in profile:
		if arg.begins_with("--rtt="): g.simulate_delay = true
	if g.simulate_delay and not g.configure_delay(profile):
		g.free()
		quit(1)
		return
	RenderingServer.frame_post_draw.connect(g.drawn)
	root.add_child.call_deferred(g)
