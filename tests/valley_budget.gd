extends "res://tests/road.gd"
## Report CPU work inside Godot's update callbacks. This is not a GPU FPS
## estimate. Compare cold returns separately. Assertions are structural, so
## parallel suites and slow machines do not produce spurious speed failures.
var largest := 0

func check_zone(key: String,seconds: int):
	await frames(72)
	var times := []
	var peak := 0
	var changes := g.life.packed_at
	for j in range(seconds*60):
		await physics_frame
		var start := Time.get_ticks_usec()
		g._physics_process(DT)
		g._process(DT)
		times.append(Time.get_ticks_usec()-start)
		if j%30==0:
			var size: int = g.encode_state().size()
			peak = maxi(peak,size)
			largest = maxi(largest,size)
	times.sort()
	var state_size := JSON.stringify(g.life.snapshot()).to_utf8_buffer().size()
	print("PERF ",key," samples ",times.size()," median_us ",times[times.size()/2]," p95_us ",times[int(times.size()*.95)]," peak_us ",times.back()," nodes ",get_node_count()," frame_bytes ",peak," notebook_bytes ",state_size)
	check(g.life.packed_at==changes and state_size<96000 and peak<=1076,"inactive rooms quiet / bounded payloads")

func start():
	await town()
	await check_zone("yard",3)
	place(0,Vector2(-84.,-32.))
	place(1,Vector2(-222.,20.))
	await check_zone("repair+loft",3)
	g.configure_work(g.Job.HOME,false)
	await check_zone("indoors",2)
	g.configure_work(g.Job.VILLAGE,false)
	await check_zone("return",2)
	check(g.life.bound and g.life.stage_id!=0,"simulation resumed")
	await end("CPU samples, cold and warm indoor passes, largest live frame %d bytes"%largest)
