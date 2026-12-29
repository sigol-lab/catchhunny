extends "res://tests/road.gd"
const K = preload("res://valley/build_kit.gd")

func start():
	await town()
	var s = g.life.studio
	var doc := {"v":0,"next":241,"rows":[],"plans":[[],[],[]]}
	for n in 4:
		var set0 := []
		for j in K.MAX:
			var p := Vector2(j%20-10,int(j/20)-6)
			var k: int = [63,121,124,125,103,65][(j+n*3)%6] if n==0 else 63
			var a := K.row(k,p,-1,36*((j+n)%2),j+1)
			a[K.TONE] = posmod(j*3+n,11)
			set0.append(a)
		if not n: doc.rows = set0
		else: doc.plans[n-1] = set0
	check(s.save(0,doc),"large plot save")
	var raw := JSON.stringify(g.life.snapshot()).to_utf8_buffer()
	var z: PackedByteArray = g.life.pack_state(raw)
	check(raw.size()>29000 and z.size()*3<raw.size() and raw==g.life.expand_state(z),"lossless compression")
	var a: Dictionary = JSON.parse_string(raw.get_string_from_utf8())
	check(g.life.valid(a.life),"json float validation")
	g.life.restore_numbers(a.life)
	check(a.life.studio==doc,"restore all")
	var bad := doc.duplicate(true)
	bad.plans[2][109][K.ID] = 1
	check(not K.valid(bad),"duplicate on stored card")
	bad = doc.duplicate(true)
	bad.rows[2][K.H] += 1
	check(not K.valid(bad),"fixed lamp size")
	bad = doc.duplicate(true)
	bad.rows[7][K.MODEL] = 160
	check(not K.valid(bad),"out of catalogue")
	for value in [0,1,10000,196609,4194304]:
		var forged := z.duplicate()
		forged.encode_u32(4,value)
		check(g.life.expand_state(forged).is_empty(),"bounded length")
	var ready_ms := []
	var samples := []
	var peak_batch := 0
	for cycle in 3:
		var before: int = s.assembled
		var entry := Time.get_ticks_usec()
		g.configure_work(6,false)
		var built := 0
		for j in 260:
			await physics_frame
			var t := Time.get_ticks_usec()
			before = s.assembled
			g._physics_process(DT)
			g._process(DT)
			var cost := Time.get_ticks_usec()-t
			if before!=s.assembled: peak_batch = maxi(cost,peak_batch)
			if s.todo.is_empty() and s.pieces.size()==240:
				built = j+1
				break
		ready_ms.append([built,(Time.get_ticks_usec()-entry)*.001])
		check(built>0 and (cycle==0 or built==1) and s.assembled==K.MAX,"reuse home "+str(ready_ms))
		place(0,Vector2(-.51,-.53),-4.14)
		for j in 90:
			await physics_frame
			var t := Time.get_ticks_usec()
			g._physics_process(DT)
			g._process(DT)
			samples.append(Time.get_ticks_usec()-t)
		var lights := 0
		for rec in s.nearby_lights:
			for source in rec.lamps:
				if source.is_visible_in_tree(): lights += 1
		check(s.cut and lights>0 and lights<=12,"area lights budget "+str(lights))
		check(s.burst<=8 and g.live_frame().size()<=1076,"bounded work")
		g.configure_work(41,false)
		await frames(17)
		check(not s.indoors.visible and not s.indoors.is_processing() and s.seated==[0,0],"street parking + clean input")
	samples.sort()
	print("PERF 38 plan ",raw.size()," to ",z.size()," bytes, plot first / warm [frames, wall_ms] ",ready_ms," max_batch ",s.burst," max_build_frame_us ",peak_batch," active med/p95 us ",[samples[samples.size()/2],samples[int(samples.size()*.95)]])
	await end("3.8 four large blueprints, normalized JSON, compressed state bounds, parked indoor 240 objects, light limits, 2 warm reentries")
