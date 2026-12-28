extends "res://tests/coast_drive.gd"
## On a real GPU, check the lit asphalt rather than just the visibility flag.
func photo(suffix: String) -> float:
	g._process(0.15)
	g.cam.position = r.to_global(Vector3(4.4,5.7,4.6))
	g.cam.look_at(r.to_global(Vector3(0,0.2,-7.2)))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://.tests/lights_"+suffix+".png")
	var total_lum := 0.0
	var samples := 0
	for x in range(-4,5):
		for z in range(6,15):
			var p := Vector2i(g.cam.unproject_position(r.to_global(Vector3(0.5*x,0,-z))))
			if Rect2i(Vector2i.ZERO,image.get_size()).has_point(p):
				total_lum += image.get_pixelv(p).get_luminance()
				samples += 1
	check(samples>60,"beam sample area")
	return total_lum/maxf(samples,1)

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.started = true
	g.online = true
	g.album.enabled = false
	g.album.folder = "res://.tests/headlamp_album"
	g.book.path = "res://.tests/drive_light_%d.json"%OS.get_process_id()
	g.enter()
	g.configure_work(41,false)
	route = Coast.roads[0]
	r = g.site.rigs[2]
	place(route.find(Coast.STOPS[4][1])-2)
	await physics_frame
	g.calendar.restore(1900.0)
	g.field_ui(6.0)
	r.controls_cab.lights = false
	g._process(0.15)
	if gpu:
		var low := await photo("off")
		r.controls_cab.lights = true
		var high := await photo("on")
		print("Road luminance off %.3f, on %.3f"%[low,high])
		check(high-low>0.07 and high<0.92,"road lighting")
		g.cam.position = r.to_global(Vector3(-5.6,2.2,-9.5))
		g.cam.look_at(r.position+Vector3.UP*1.1)
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.tests/lights_front.png")
	else:
		check(not r.controls_cab.beam.visible,"switch off")
		r.controls_cab.lights = true
		g._process(0.15)
	check(r.controls_cab.beam.visible,"switch on")
	# The in-game close path drains the mixer before exit. Abruptly
	# quitting here retained WAV streams on fast GPU test runs.
	g.started = false
	g.online = false
	g.sound.stop_all()
	g.queue_free()
	await create_timer(.16).timeout
	await process_frame
	if not errors:
		print("PASS headlights, night driving GPU=",gpu)
	quit(mini(errors,1))
