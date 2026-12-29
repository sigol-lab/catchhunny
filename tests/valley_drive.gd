extends "res://tests/contract_play.gd"
## A single uninterrupted road, with the normal traffic, pickups, tyres and
## distant scenery. Set up at one end of the street and send only ordinary
## driver input thereafter. Test both the real viewport and headless checks.
const F = preload("res://valley/finds.gd")
const Pilot = preload("res://tests/live_drive.gd")
var driver := Pilot.new()
var gpu := DisplayServer.get_name()!="headless"
var samples := PackedInt64Array()
var last_usec: int
var r
var load_id := 1
var peak := .0
var high := .0
var extra := .0
var heavy := 0
var spike := 0
var gates := PackedFloat32Array()
var worst_at := Vector3.ZERO
var last_pos := Vector3.ZERO

func take_sample():
	await physics_frame
	driver.go(g,r,Vector2(r.position.x-17.,166.2),18.)
	g.dashboard.advance(DT)
	g.sample_actors(g.current(0))
	g.simulate(DT)
	g._process(DT)
	if gpu: await RenderingServer.frame_post_draw
	var now := Time.get_ticks_usec()
	var usec := now-last_usec
	last_usec = now
	samples.append(usec)
	var h = g.life.haul
	var body = h.body(load_id)
	if not body or r.pilot!=0 or h.units[load_id].rig!=r.machine_id:
		check(false,"driver or strapped cargo disappeared")
		return
	peak = maxf(peak,body.global_position.distance_to(h.hook(r,h.units[load_id]).origin))
	high = maxf(high,r.speed)
	extra = maxf(extra,last_pos.distance_to(r.position))
	last_pos = r.position
	if usec>spike:
		worst_at = r.position
		spike = usec
	if usec>16667: heavy += 1
	if usec>33333:
		print("Drive stall ",samples.size()," at ",r.position," ms ",usec*.001)

func start():
	var opts := OS.get_cmdline_user_args()
	for opt in opts:
		if gpu and opt.begins_with("--frame-size="):
			var size := opt.trim_prefix("--frame-size=").split("x")
			root.size = Vector2i(int(size[0]),int(size[1]))
	await town()
	g.life.preferences.apply([1,1,1,1,0])
	if "--night" in opts: g.calendar.restore(2000.)
	g.solo.assist = false
	s = g.street()
	for car in s.rigs:
		if car.pickup and car.available and car.visible and car.collision_layer:
			r = car
			break
	check(r!=null,"pickup")
	if errors: return await end("")
	r.transform = Transform3D(Basis(Vector3.UP,PI*.5),Vector3(552.,.061,166.2))
	r.force_update_transform()
	r.update_gear()
	here(0,r.to_global(Vector3(1.65,.12,1.18)))
	here(1,Vector3(553.2,.1,179.))
	await frames(24)
	var h = g.life.haul
	var target: Transform3D = h.hook(r,{"size":F.A.SIZE[load_id]})
	h.make(load_id,load_id,32,target.origin+Vector3.UP*.287,target.basis.get_euler())
	await frames(7)
	key(KEY_Q)
	await frames(10)
	check(h.units[load_id].rig==r.machine_id,"secured with Q")
	here(0,r.to_global(Vector3(-r.spec[0]*.5-.63,.14,r.spec[5])))
	await frames(6)
	key(KEY_F)
	await frames(60)
	check(r.pilot==0 and g.seat[0],"ordinary F entry")
	if gpu: check(root.get_texture().get_image().get_size()==root.size,"resolution")
	if errors: return await end("")
	last_pos = r.position
	var start_x: float = last_pos.x
	last_usec = Time.get_ticks_usec()
	while r.position.x>-399. and samples.size()<4350:
		await take_sample()
		if errors: return await end("")
		if r.position.x<450.-gates.size()*100.: gates.append(r.position.x)
	var n := samples.size()
	var dx: float = start_x-r.position.x
	samples.sort()
	print("Cruise ",JSON.stringify({"gpu":gpu,"size":str(root.size),"night":"--night" in opts,"n":n,"dx":dx,"median_us":samples[n/2],
		"p95_us":samples[n*95/100],"p99_us":samples[n*99/100],"max_us":samples[-1],"over16":heavy,
		"at":str(worst_at),"end":str(r.position),"speed":high,"step":extra,"slip":peak}))
	check(dx>=950. and gates.size()>=9 and peak<.016 and high>11. and extra<.55,"full loaded drive")
	await end("3.2 · 3.4 · 4.0 main road, loaded pickup %.2fm across new shops, traffic, anchored load and normal driver inputs"%dx)
