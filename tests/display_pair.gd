extends SceneTree
## Measure post-draw cadence while the room is live. The same game and
## smoke pilot run under independently capped host and guest render loops.
class Observer:
	extends "res://yard.gd"
	var previous := 0
	var initial := 0
	var ready_frame := 0
	var delays := PackedInt64Array()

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
		if previous>0: delays.append(now-previous)
		previous = now

	func _exit_tree():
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
			print("Rendered pair role=%d cap=%d frames=%d fps=%.2f low1=%.2f median_us=%d p95_us=%d p99_us=%d max_us=%d"%[my,Engine.max_fps,count,count*1e6/sum,slow*1e6/tail,delays[count/2],delays[95*count/100],delays[99*count/100],delays[-1]])
		else:
			print("FAIL too few rendered frames ",delays.size())
		super._exit_tree()

func _initialize():
	if not "--smoke" in OS.get_cmdline_user_args() or not OS.get_environment("CH_TEST_INVITE").is_absolute_path() or DisplayServer.get_name()=="headless":
		printerr("Use tests/two_pcs.py with --caps")
		quit(1)
		return
	var g := Observer.new()
	RenderingServer.frame_post_draw.connect(g.drawn)
	root.add_child.call_deferred(g)
