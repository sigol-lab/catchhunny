extends SceneTree
## Window timing control for the frame probe. One moving bar, no game scene,
## terrain, actors, world-save, network or shader materials. Keep it out of
## the performance comparison. Used to check isolated renderer stalls.
func _initialize():
	call_deferred("measure")

func measure():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	var base := ColorRect.new()
	base.size = Vector2(1280,720)
	base.color = Color("192e31")
	root.add_child(base)
	var bar := ColorRect.new()
	bar.size = Vector2(100.,6.)
	bar.color = Color("e8bc75")
	root.add_child(bar)
	var probe := preload("res://tests/render_pacing.gd").new()
	root.add_child(probe)
	var limit := 360.
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--seconds="): limit = clampf(float(s.get_slice("=",1)),2.,600.)
	var initial := Time.get_ticks_usec()
	var last := initial
	var longest := 0
	var gaps := 0
	var n := 0
	print("CONTROL start ",Time.get_unix_time_from_system()," seconds ",limit," MSAA ",root.msaa_3d," x4 ",root.msaa_3d==Viewport.MSAA_4X)
	while last-initial<limit*1000000:
		bar.position = Vector2(590.+464.*sin((last-initial)*.000001),357.)
		await RenderingServer.frame_post_draw
		var current := Time.get_ticks_usec()
		longest = maxi(longest,current-last)
		if current-last>33334: gaps += 1
		last = current
		n += 1
	probe.report()
	print("PASS isolated window only. Frames ",n," worst_us ",longest," over33 ",gaps)
	quit()
