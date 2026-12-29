extends "res://tests/click.gd"
## Measurement only. Run a window, with no --fixed-fps and no video readback.
## Input is scheduled on physics ticks. Wall time is measured post-draw.
const Layout = preload("res://net/practice.gd")
var times := {}
var draws := {}
var section := ""
var last := 0
var prev_job := -1
var transition := 0
var open_frame := 0
var load_ms := 0
var peak := 0
var watch := false
var probe

func post():
	if not watch: return
	var now := Time.get_ticks_usec()
	if last and not section.is_empty():
		var duration := now-last
		times[section].append(duration)
		draws[section].append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		peak = maxi(peak,duration)
		if duration>45000: print("slow us ",duration," during ",section," frame ",Engine.get_physics_frames()," job ",g.job)
		if g.job!=prev_job and prev_job>=0:
			transition = duration
			open_frame = Engine.get_physics_frames()
	last = now
	prev_job = g.job

func record(tag: String):
	if not probe and "--profile-gaps" in OS.get_cmdline_user_args():
		probe = load("res://tests/render_pacing.gd").new()
		root.add_child(probe)
	section = tag
	times[tag] = []
	draws[tag] = []

func ticks(n: int):
	for i in n: await physics_frame

func pedal(code: Key,pressed: bool):
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key):
	key(code)
	await ticks(7)

func stats():
	if probe: probe.report()
	for tag in times:
		var serie: Array = times[tag]
		serie.sort()
		draws[tag].sort()
		var n := serie.size()
		check(n>=2,"sample count "+tag)
		if not n: continue
		var slow := 0
		var elapsed := 0
		for t in serie:
			if t>33334: slow += 1
			elapsed += t
		var bottom := maxi(1,ceili(n*.01))
		var tail := 0
		for i in range(n-bottom,n): tail += serie[i]
		print("low1 ",tag," ","%.1f"%(bottom*1e6/tail))
		print("draw_us ",tag," ",serie[n/2],"/",serie[n*95/100],"/",serie[n*99/100],"/",serie[-1]," n=",n," avg_fps=%.1f"%(n*1e6/elapsed)," calls=",draws[tag][n/2]," over33=",slow)
	print("gate_frame_us ",transition," frame ",open_frame," max_us ",peak," start_ms ",load_ms," res ",root.size)

func start():
	if DisplayServer.get_name()=="headless" or Engine.max_fps>300:
		print("FAIL use a live graphical window with a normal frame cap")
		quit(1)
		return
	set_meta("practice_job",41)
	set_meta("practice_layout",Layout.GATE)
	var t := Time.get_ticks_msec()
	root.add_child(g)
	await RenderingServer.frame_post_draw
	load_ms = Time.get_ticks_msec()-t
	await ticks(95)
	check(g.solo and g.book.memory_only and not g.link.active and not g.cloud,"no external save")
	RenderingServer.frame_post_draw.connect(post)
	watch = true
	record("arrival")
	await ticks(122)
	record("lift")
	for k in [KEY_F,KEY_F2,KEY_F,KEY_F2,KEY_Q]:
		await tap(k)
	pedal(KEY_W,true)
	await ticks(122)
	pedal(KEY_W,false)
	await ticks(12)
	await tap(KEY_Q)
	var s = g.street()
	var car = s.rigs[3]
	var fork = s.rigs[8]
	check(g.seat==[true,true] and car.position.y>1.78,"both passengers and load")
	record("drive")
	pedal(KEY_W,true)
	await ticks(294)
	pedal(KEY_W,false)
	await ticks(79)
	check(g.street_plot and g.job==14 and fork.available and car.dynamics.owner_id==8 and g.seat==[true,true],"entered with load")
	record("inside")
	await ticks(136)
	watch = false
	RenderingServer.frame_post_draw.disconnect(post)
	stats()
	check(transition>0,"measured entry")
	if not errors: print("PASS realtime rendered arrival, lift, both cabs and gate")
	g.close_game()
