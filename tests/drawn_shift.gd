extends "res://tests/road_pair.gd".Pair
## Same controls and state transport as the headless shift. Sample the
## rendered models after the actual GPU frame, not their wire targets.
## Only the packaged loopback runner enables this in hidden test windows.
var all_frames := PackedInt64Array()
var shared_frames := PackedInt64Array()
var previous_stamp := 0
var both := false
var last_goal := {}
var settled_since := {}
var stable := {}
var largest := 0.
var bad := 0
var poses := 0
var prior_walk := Vector3.INF
var on_slope := 0
var beyond := 0
var crest := 0
var top_stride := 0.
var longest_step := 0.
var walked := 0
var planks := 0
var deck_frames := 0
var rest_height := 0.
var lowest := INF
var lip := INF
var backtrack := 0.

## Separate a large raw update from what either player actually sees.
## Observe both bodies during the full shift. For carried loads compare
## consecutive frames only while the same item stays in both hands.
var sim_at := [Vector3.INF,Vector3.INF]
var sim_hand := [-1,-1]
var sim_top := [0.,0.]
var sim_log := ["",""]
var show_at := [Vector3.INF,Vector3.INF,Vector3.INF]
var show_hand := [-1,-1,-1]
var show_steps := [PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
var show_log := ["","",""]
var show_top := [0.,0.,0.]
var together_steps := [PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]

func _physics_process(dt: float):
	super._physics_process(dt)
	if not online or not restarted or round_stage!=10 or job not in [50,54,58,62] or not site or not extension.launched:
		sim_at.fill(Vector3.INF)
		return
	for p in 2:
		var xyz: Vector3 = players[p].position
		if sim_at[p].is_finite():
			var stride_m: float = sim_at[p].distance_to(xyz)
			if stride_m>sim_top[p]:
				sim_top[p] = stride_m
				sim_log[p] = str([extension.step_index,sim_at[p],xyz,sim_hand[p],site.hand[p]])
		sim_at[p] = xyz
		sim_hand[p] = site.hand[p]

func read_display(k: int,xyz: Vector3,held: int,usec: int,joint: bool):
	if not xyz.is_finite(): bad += 1
	if usec>0 and show_at[k].is_finite() and (k!=2 or held==show_hand[k]):
		var stride_m: float = show_at[k].distance_to(xyz)
		show_steps[k].append(stride_m)
		if joint and held>=0 and held==show_hand[k]: together_steps[k].append(stride_m)
		if stride_m>show_top[k]:
			show_top[k] = stride_m
			show_log[k] = str([extension.step_index,usec,show_at[k],xyz,show_hand[k],held])
	show_at[k] = xyz
	show_hand[k] = held

func report_steps() -> bool:
	for k in 3:
		var steps: PackedFloat32Array = show_steps[k]
		var carry: PackedFloat32Array = together_steps[k]
		if steps.size()<180 or carry.size()<180: return false
		steps.sort()
		carry.sort()
		var over := 0
		for v in steps:
			if v>.5: over += 1
		print("Rendered pace ",my," part ",k," n ",steps.size()," p99 ",steps[99*steps.size()/100]," max ",steps[-1]," over_half ",over," held ",carry.size()," held99 ",carry[99*carry.size()/100]," held_max ",carry[-1]," sample ",show_log[k])
		if k<2: print("Simulated pace ",my," part ",k," peak ",sim_top[k]," sample ",sim_log[k])
	return true

# The optional recording is a separate pass. It changes only the two
# camera orbits and reads their viewports. No desktop or system audio.
var filming := "--capture-shift" in OS.get_cmdline_user_args()
var next_photo := 0

func _process(dt: float):
	if filming and online and restarted and round_stage==10 and job==58 and cam:
		var t := smoothstep(-27.,26.,players[my].position.z)
		cam.yaw = lerpf(PI+.42,PI+.82,t) if my==0 else lerpf(.85,.32,t)
		cam.pitch = lerpf(.33,.48,t) if my==0 else lerpf(.51,.29,t)
		cam.distance = 8.95
	super._process(dt)

func record_load(now: int):
	if job!=58 or site.hand[0]!=0 or now<next_photo: return
	var z: float = players[my].position.z
	if z< -28. or z>26.: return
	if next_photo==0: next_photo = now
	next_photo = maxi(now,next_photo+33333)
	var stamp := roundi(Time.get_unix_time_from_system()*1000.)
	var frame := get_viewport().get_texture().get_image()
	if frame.get_size()!=Vector2i(1280,720) or frame.save_jpg("res://.tests/watch/%d_%d.jpg"%[my,stamp],.95)!=OK:
		fail("could not record the two grips")

# Optional integration replay. Only the returning loopback guest skips a
# presentation. The host, data transport, clock and controls keep running.
const PAUSES_MS := [135,435,165]
const PAUSE_Z := [-46.,-40.,-34.]
var stall_test := "--stall-carry" in OS.get_cmdline_user_args()
var probes := 0
var paused_at := 0
var observed := PackedInt64Array()
var recovering := false
var recovered := 0
var resuming := [0.,0.,0.]
var resumed_frames := 0
var load_origin := Vector3.ZERO

func observe_resume(now: int,carrying: bool):
	if not stall_test: return
	if recovering:
		if not carrying or site.hand[0]!=13:
			fail("lost grip while resuming")
			return
		if observed.size()<probes:
			observed.append(now-paused_at)
			if now-paused_at<PAUSES_MS[probes-1]*1000-3000:
				fail("missing full pause")
				return
		for k in 3:
			if together_steps[k].is_empty():
				fail("no joint display reference")
				return
			resuming[k] = maxf(resuming[k],together_steps[k][-1])
		resumed_frames += 1
		if now-paused_at<PAUSES_MS[probes-1]*1000+760000: return
		if load_origin.distance_to(show_at[2])<.35:
			fail("load not advancing after pause")
			return
		recovering = false
		recovered += 1
	if probes>=PAUSES_MS.size() or not carrying or site.hand[0]!=13: return
	if not show_at[2].is_finite() or site.to_local(show_at[2]).z<PAUSE_Z[probes]: return
	load_origin = show_at[2]
	paused_at = Time.get_ticks_usec()
	recovering = true
	probes += 1
	OS.delay_msec(PAUSES_MS[probes-1])

func watch():
	RenderingServer.frame_post_draw.connect(sample_models)

func sample_models():
	if closing: return
	if not online or not hud.visible or (my and target.is_empty()):
		show_at.fill(Vector3.INF)
		previous_stamp = 0
		both = false
		return
	var now := Time.get_ticks_usec()
	if previous_stamp: all_frames.append(now-previous_stamp)
	var work: bool = restarted and round_stage==10 and job in [50,54,58,62] and site and extension.launched
	var carrying: bool = work and site.hand[0]>=0 and site.hand[0]==site.hand[1]
	if filming and carrying: record_load(now)
	if previous_stamp and both and carrying: shared_frames.append(now-previous_stamp)
	if previous_stamp and now-previous_stamp>100000:
		# Keep the long tail separate from FPS percentiles. A time stamp
		# also shows whether both windows paused at the same time.
		var clock := roundi(Time.get_unix_time_from_system()*1000.)
		var draw := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var physics := roundi(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1e6)
		var idle := roundi(Performance.get_monitor(Performance.TIME_PROCESS)*1e6)
		print("Draw pause ",my," epoch_ms ",clock," us ",now-previous_stamp," job ",job," joint ",both and carrying," hands ",site.hand if work else []," draws ",draw," physics_us ",physics," process_us ",idle)
	var usec := now-previous_stamp
	var same_hold := both and carrying
	previous_stamp = now
	both = carrying
	if not work:
		show_at.fill(Vector3.INF)
		return
	for p in 2:
		var body: Node3D = players[p]
		var point: Vector3 = body.get_global_transform_interpolated().origin if body.is_physics_interpolated_and_enabled() else body.global_position
		read_display(p,point,site.hand[p],usec,same_hold)
	if not carrying: show_at[2] = Vector3.INF
	if job in [58,62]: hillside()
	for j in site.goods.size():
		# A delivered bridge kit is replaced by the assembled panel at
		# its slot. Its physical and visible centres now move with the load.
		var is_panel: bool = job==62 and j<10 and site.seats[j]>=0
		var visual: Node3D = site.boards[site.seats[j]] if is_panel else site.skin[j]
		# Read interpolated poses also on approach so the engine's
		# interpolation history already exists before settlement.
		var displayed: Vector3 = visual.get_global_transform_interpolated().origin if visual.is_physics_interpolated_and_enabled() else visual.global_position
		if carrying and site.hand[0]==j: read_display(2,displayed,j,usec,same_hold)
		if site.state[j]!=site.FIXED: continue
		var goal: Vector3 = visual.global_position if is_panel else site.goods[j].global_position
		if is_panel:
			var slot: int = site.seats[j]
			var point: Vector3 = site.to_local(displayed)
			if absf(point.z-site.joint_z(slot)-1.5)>.02 or absf(point.x)>.02 or point.y<2.5 or point.y>3.8:
				bad += 1
			if slot==4 and site.placements==15:
				var z: float = to_local(players[my].global_position).z
				if z>27. and absf(players[my].position.x)<2.:
					rest_height = point.y
				if rest_height>0. and absf(z)<9.:
					lowest = minf(lowest,point.y)
		if not last_goal.has(j) or goal.distance_to(last_goal[j])>.0001:
			last_goal[j] = goal
			settled_since[j] = now
			stable.erase(j)
			continue
		if now-settled_since[j]<250000: continue
		var error := displayed.distance_to(goal)
		poses += 1
		if not displayed.is_finite() or not visual.is_visible_in_tree() or error>.02:
			bad += 1
			if bad<=2: print("Draw drift ",j," measured ",displayed," target ",goal," gap ",error)
		largest = maxf(largest,error)
		stable[j] = site.to_local(displayed)
	if stall_test: observe_resume(now,same_hold)

func hillside():
	var actor: Node3D = players[my]
	var shown: Vector3 = actor.get_global_transform_interpolated().origin if actor.is_physics_interpolated_and_enabled() else actor.global_position
	shown = to_local(shown)
	# Only the stretches walked with empty hands. Keep the entire frame
	# sequence around the grade change including low FPS and long frames.
	if site.hand[my]>=0 or seat[my]:
		prior_walk = Vector3.INF
		beyond = 0
		return
	if not shown.is_finite():
		bad += 1
		return
	if prior_walk.is_finite():
		var stride_len := prior_walk.distance_to(shown)
		walked += 1
		longest_step = maxf(longest_step,stride_len)
		var hill: bool = job==58 and minf(absf(shown.z-7.),absf(shown.z+10.))<3.7 and shown.y>3.9
		var deck: bool = job==62 and absf(absf(shown.z)-15.)<3.7 and shown.y>2.54
		if hill or deck:
			top_stride = maxf(top_stride,stride_len)
			on_slope += 1
	if job==62:
		if absf(shown.x)<3.7 and absf(shown.z)<15. and shown.y>2.54:
			planks |= 1<<clampi(floori((shown.z+15.)/3.),0,9)
			deck_frames += 1
		if absf(shown.x)<3.7 and absf(shown.z)<19. and shown.y>2.54:
			lip = minf(lip,shown.z)
			backtrack = maxf(backtrack,shown.z-lip)
		if shown.z>18.: beyond = 1
		if shown.z< -14. and beyond==1 and planks==1023:
			crest += 1
			beyond = 0
	else:
		if shown.z>10.: beyond = 1
		if shown.z<4. and beyond==1:
			crest += 1
			beyond = 0
	prior_walk = shown

func verify_display(expected: int) -> bool:
	if not report_steps(): return false
	if stall_test:
		print("Resume replay ",my," pauses_us ",observed," recovered ",recovered," steps ",resumed_frames," largest ",resuming)
		if my!=1 or job!=58 or recovered!=PAUSES_MS.size() or recovering or resumed_frames<20 or resuming.max()>.5: return false
	if job in [58,62]:
		print("Rendered walk ",my," frames ",walked," crest frames ",on_slope," returns ",crest," peak m ",longest_step," crest m ",top_stride)
		if walked<2000 or longest_step>=1. or top_stride<=.01: return false
		if job==58 and (on_slope<300 or crest<8): return false
		if job==62:
			print("Rendered bridge ",my," planks ",planks," frames ",deck_frames," unloaded ",rest_height," loaded ",lowest," flex m ",rest_height-lowest," reverse m ",backtrack)
			if planks!=1023 or crest!=1 or deck_frames<120 or on_slope<40 or not is_finite(lowest) or rest_height-lowest<.012: return false
	if stable.size()!=expected or poses<expected*2 or bad or shared_frames.size()<180: return false
	for j in expected:
		if not stable.has(j): return false
		print("Rendered item ",j," side ",my," at ",stable[j])
	print("Rendered summary ",my," job ",job," count ",expected," confirmations ",poses," peak ",largest," bad ",bad)
	return true

func stats(a: PackedInt64Array,label: String):
	var count := a.size()
	if count<10:
		print("FAIL insufficient graphics frames ",label," ",count)
		return
	var elapsed := 0
	var stalls := 0
	for step in a:
		elapsed += step
		if step>100000: stalls += 1
	a.sort()
	print(label," role=",my," cap=",Engine.max_fps," frames=",count," fps=",snappedf(count*1e6/elapsed,.01)," median_us=",a[count/2]," p95_us=",a[95*count/100]," p99_us=",a[99*count/100]," max_us=",a[-1]," over100ms=",stalls)

func _exit_tree():
	RenderingServer.frame_post_draw.disconnect(sample_models)
	stats(all_frames,"Rendered pair")
	if not my or "--returning" in args: stats(shared_frames,"Joint carry")
	super._exit_tree()
