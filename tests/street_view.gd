extends "res://tests/showcase.gd"
## Review the real town, then sample all six silhouettes on the river road.
const V := Vector3.UP
var sim
func start():
	g.args.append("--tour")
	g.book.memory_only = true
	root.add_child(g)
	if g.cloud or g.book.cloud or g.link.active or not g.book.memory_only:
		printerr("FAIL movie requires an isolated game")
		quit(1)
		return
	g.set_process(false)
	g.set_physics_process(false)
	g.album.enabled = false
	g.online = true
	g.started = true
	g.enter()
	scene(41)
	g.cam.current = true
	sim = g.site.traffic
	await physics_frame
	await street("market",Vector3(-16,1.67,-10),Vector3(3.94,4.63,-10.61))
	await street("fountain",Vector3(0,1.17,-.13),Vector3(-1.63,1.33,5.3))
	place(5,-17.)
	for f in 87:
		g.calendar.advance(1./60)
		g.tick(1./60)
		g.animate(1./60)
	await street("pair",Vector3(6,1.32,-11.5),Vector3(8.63,3.14,2.67))
	await street("busy",Vector3(6,1.24,-12.11),Vector3(-2.83,3.91,-11.13))
	g.calendar.restore(1900)
	await street("midnight",Vector3(6,1.24,-12.11),Vector3(-2.83,3.91,-11.13))
	g.calendar.restore(800)
	g.calendar.light(g)
	place(26,-19)
	var ids := [0,3,1,2,4,6]
	var seen := PackedInt32Array()
	for k in ids.size():
		var id: int = ids[k]
		for j in sim.N:
			if sim.visuals[j]:
				sim.visuals[j].root.hide()
		var at := Vector3(37,.035,-9.76)
		var car: Dictionary = sim.visuals[id]
		if not car:
			car = sim.art.roadster(g,g.site.scenery,id)
			sim.visuals[id] = car
		car.root.visible = true
		car.root.transform = Transform3D(Basis(V,PI*.5),at)
		sim.art.running(g,car,.8,5.84,0.,false,.5,false,true)
		seen.append(sim.Models.style(id))
		g.cam.fov = 43.
		view(at+V*.962,Vector3(4.82,1.19,-3.584))
		await save("car"+str(k))
	seen.sort()
	check(seen==PackedInt32Array([0,1,2,3,4,5]),"vehicle variations")
	g.sound.stop_all()
	g.online = false
	g.started = false
	OS.delay_msec(100)
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS traffic capture" if not errors else "FAIL street capture")
	quit(mini(1,errors))

func street(tag: String,target: Vector3,eye: Vector3):
	for i in 4:
		g.animate(1./60)
	g.cam.fov = 54.
	view(target,eye)
	await save(tag)

func save(tag: String):
	for j in 3:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://.tests/traffic20_"+tag+".png")==OK,"save "+tag)
	print(tag)
