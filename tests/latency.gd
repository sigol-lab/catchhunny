extends SceneTree
# Two isolated physics worlds and a deterministic, delayed link for testing.
# The guest acts only on the delayed snapshots which would reach its screen.
const Game = preload("res://net/session.gd")
const Pilot = preload("res://tests/pilot.gd")
var host := Game.new()
var guest := Game.new()
var pilots := [Pilot.new(),Pilot.new()]
var screen := SubViewport.new()
var moves := []
var pictures := []
var actions := []
var frames := 0
var lost := 0
var host_finished := false
var guest_finished := false
var lag := 5
var loss := 0
var stamped := "--intent" in OS.get_cmdline_user_args()
var slow := "--careful" in OS.get_cmdline_user_args()
var both := "--both-doors" in OS.get_cmdline_user_args()
var duplicate := "--repeat-intent" in OS.get_cmdline_user_args()
var series := 0
var last_input := -1
var last_picture := -1
var seen_break := false
var actual_driver := -1
var worst_drift := 0.0
var camera_distance := 0.0
var samples := 0

func _initialize():
	call_deferred("start")

func start():
	screen.own_world_3d = true
	root.add_child(screen)
	root.add_child(host)
	screen.add_child(guest)
	guest.my = 1
	var job := 11 if "--hill" in OS.get_cmdline_user_args() else 10 if "--ivy" in OS.get_cmdline_user_args() else 3
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--loss="): loss = clampi(int(arg.get_slice("=",1)),0,10)
		if arg.begins_with("--frames="):
			lag = clampi(int(arg.get_slice("=",1)),1,30)
	if job==11:
		for pilot in pilots:
			pilot.test_shoulder = true
	if "--guest-driver" in OS.get_cmdline_user_args():
		for pilot in pilots:
			pilot.first_driver = 1
	for g in [host,guest]:
		g.create_game(g==host)
		g.setup_work()
		g.online = true
		g.book.path = "res://.tests/latency_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	host.configure_work(job,false)
	guest.configure_work(0,true)
	host.round_id = 1
	physics_frame.connect(step)

func guest_key(key: String):
	# Commands use the ordered stream. Only transient state reports can drop.
	var wire: String = guest.intent(key) if stamped else key
	actions.append([frames+lag,wire])
	if duplicate and wire.begins_with("intent/"):
		actions.append([frames+lag+1,wire])

func host_key(key: String):
	host.decide(0,key)

func step():
	frames += 1
	var dt := 1.0/60
	while not actions.is_empty() and actions[0][0]<=frames:
		host.decide(1,actions.pop_front()[1])
	for line in moves.duplicate():
		if line[1]>frames:
			continue
		moves.erase(line)
		if line[0]>last_input:
			last_input = line[0]
			host.on_packet("M",line[2])
	for line in pictures.duplicate():
		if line[1]>frames:
			continue
		pictures.erase(line)
		if line[0]>last_picture:
			last_picture = line[0]
			guest.on_packet("F",line[2])
	if not guest.target.is_empty():
		guest.view.render(guest,dt)
		var view = guest.view
		if view.history.size()>view.MAX_STEPS or view.offset.length()>view.MAX_LEAD+0.0001:
			print("FAIL unbounded replay")
			quit(1)
			return
		if guest.bay[0]>=0 and guest.speed>1.5:
			var relative: Transform3D = guest.truck.transform.affine_inverse()*guest.loads[0].transform
			worst_drift = maxf(worst_drift,relative.origin.distance_to(view.cargo[0].origin))
			samples += 1
		elif not guest.seat[1] and guest.grabbing[1]<0 and guest.hit[1]<=0:
			camera_distance = maxf(camera_distance,view.offset.length())
		guest_finished = pilots[1].step(guest,1,dt,guest_key)
	host_finished = pilots[0].step(host,0,dt,host_key)
	if slow or both:
		for p in 2:
			var phase: int = pilots[p].phase
			if phase in [11,12,13,17,18] or (both and phase in [2,3,4]):
				var unit = host if p==0 else guest
				unit.motion[p] *= .55
	host.tick(dt)
	if host.seat[0] and host.seat[1] and host.speed>1.0:
		actual_driver = host.driver
	var packet := guest.view.motion_frame(guest,dt)
	# 37 and 73 are coprime to 100. Reproduce the exact number of
	# transient drops over every complete block, with different offsets.
	var keep_input: bool = (frames*37+11)%100>=loss if loss else frames%17!=0
	if keep_input:
		moves.append([frames,frames+lag+(2 if frames%7==0 else 0),packet])
	else:
		lost += 1
	if frames%2==0:
		series += 1
		var keep_frame: bool = (series*73+7)%100>=loss if loss else series%19!=0
		if keep_frame and frames not in range(1290,1308):
			pictures.append([frames,frames+lag+(3 if series%11==0 else 0),host.live_frame()])
		else:
			lost += 1
			if frames>=1290 and frames<1308:
				seen_break = true
	if frames>5500:
		print("FAIL phases ",pilots[0].phase," ",pilots[1].phase," hands ",host.grabbing," positions ",host.players[0].position," ",host.players[1].position)
		quit(1)
	elif host_finished and guest_finished:
		if samples<120 or worst_drift>0.001 or not seen_break or actual_driver!=pilots[0].first_driver or host.work_done!=1 or guest.work_done!=1 or host.bay!=guest.bay or host.route.shattered!=guest.route.shattered:
			print("FAIL postconditions, samples ",samples," drift ",worst_drift," driver ",actual_driver," expected ",pilots[0].first_driver," progress ",host.work_done,"/",guest.work_done)
			quit(1)
			return
		print("Rendered cargo error (m) ",worst_drift,", peak local lead on foot (m) ",camera_distance)
		print("PASS delayed two-player delivery, driver ",actual_driver+1,", ",roundi(lag*2000.0/60)," ms base RTT, ",lost," intentionally dropped reports, 300 ms state gap")
		quit(0)
