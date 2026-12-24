extends "res://tests/click.gd"

func start():
	root.add_child(g)
	g.book.path = "res://.tests/host_motion_%d.json"%OS.get_process_id()
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(g.Job.MOVE,false)
	await physics_frame
	await physics_frame
	var samples := 0
	for i in 60:
		await process_frame
		var t: Transform3D = g.truck.get_global_transform_interpolated()
		var gap := absf(t.origin.x-g.truck.global_position.x)
		if i>4 and gap>0.0001 and gap<0.0199:
			samples += 1
		if i%2==0:
			await physics_frame
			g.truck.position.x += 0.02
	check(g.truck.is_physics_interpolated_and_enabled(),"host truck")
	check(not g.cam.is_physics_interpolated(),"camera is sampled manually")
	check(samples>0,"in-between frames")
	g.online = false
	await physics_frame
	await physics_frame
	check(not g.truck.is_physics_interpolated(),"release interpolation overrides")
	if errors==0:
		print("PASS interpolated host truck and independent camera, intermediate samples ",samples)
	g.queue_free()
	await process_frame
	quit(int(errors>0))
