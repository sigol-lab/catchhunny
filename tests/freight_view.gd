extends "res://tests/bed_freight.gd"
## Synthetic constant velocity for a stable numeric comparison; then play
## a recording of an actual two-person unload without altering the poses.

func visible_point(s,j: int) -> Vector3:
	return s.skin[j].global_position-s.global_position

func coast(hz: int,clip: Array):
	var scene = peer.site
	scene.snap = true
	var prev := 0.
	var error := 0.
	var peak := 0.
	var stalled := 0
	var read := -1
	for tick in hz*3:
		var k := floori(tick*30./hz)
		if read!=k:
			read = k
			scene.unpack(clip[k])
		scene.animate(1./hz)
		var coord := visible_point(scene,0).x
		if tick>=hz:
			error += pow((coord-prev)*hz-4.,2.)
			peak = maxf(peak,absf(coord-scene.goods[0].position.x))
			if absf(coord-prev)<.00005: stalled += 1
		prev = coord
	var rms := sqrt(error/(2*hz))
	print(hz," Hz 4 m/s constant, RMS ",rms," peak ",peak," stopped ",stalled,"/",hz*2)
	check(rms<.38 and peak<.23 and stalled==0,"interpolate "+str(hz))
	var still: Transform3D = scene.goods[0].transform
	for step in hz:
		scene.animate(1./hz)
		check(scene.goods[0].transform==still,"authoritative pose unchanged")
	check(visible_point(scene,0).distance_to(still.origin)<.0002,"no extrapolation at stop")
	scene.unpack(clip[0])
	scene.animate(1./hz)
	check(visible_point(scene,0).is_equal_approx(scene.goods[0].position),"large jumps snap")
	scene.snap = true
	scene.unpack(clip[5])
	scene.animate(1./hz)
	check(visible_point(scene,0).is_equal_approx(scene.goods[0].position),"reset on resume")

func record_release() -> Array:
	await setup_load(2)
	lever("loosen",1)
	g.decide(0,"strap")
	await advance(43)
	var clip := []
	for i in 208:
		g.motion[0] = Vector2.UP if i<87 else Vector2.ZERO
		await advance(1)
		if not i%2: clip.append(g.encode_state().to_float32_array())
	check(yard.state[1]==yard.LOOSE and yard.goods[1].position.y<.58,"actual drop")
	return clip

func release_playback(hz: int,clip: Array):
	var scene = peer.site
	scene.snap = true
	var previous := Vector3.ZERO
	var peak := 0.
	var step := 0.
	var seen := 0
	var stopped := 0
	var read := -1
	var final: Vector3 = yard.goods[1].position
	for tick in floori(hz*clip.size()/30.):
		var k := floori(tick*30./hz)
		if read!=k:
			read = k
			# Remove two updates, including one just before landing.
			if k not in [43,47]: scene.unpack(clip[k])
		scene.animate(1./hz)
		var point := visible_point(scene,1)
		if scene.state[1]==scene.LOOSE:
			var offset: float = point.distance_to(scene.goods[1].position)
			peak = maxf(peak,offset)
			if scene.goods[1].position.y>.62:
				seen += 1
				step = maxf(step,point.distance_to(previous))
				if point.distance_to(previous)<.0001: stopped += 1
		previous = point
	print("drop ",hz," Hz max step ",step," visual distance ",peak," frozen ",stopped,"/",seen)
	check(seen>=12 and stopped<2 and step<.21 and peak<=.43,"flight "+str(hz))
	check(scene.state[1]==scene.LOOSE and final.distance_to(previous)<.012 and scene.owner_id[1]==-1,"land at exact destination")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await stage_site(g.Job.VILLAGE)
	yard.loose(0)
	var clip := []
	for k in 90:
		yard.goods[0].position = Vector3(-6.+4.*k/30.,2.2,4.)
		clip.append(g.encode_state().to_float32_array())
	for hz in [60,120,144,165]: coast(hz,clip)
	var release := await record_release()
	for hz in [60,120,144,165]: release_playback(hz,release)
	if not errors: print("PASS guest freight over 30 Hz snapshots, 4 refresh rates, no drift, actual spill and loss")
	quit(int(errors>0))
