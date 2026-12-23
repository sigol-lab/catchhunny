extends "res://tests/showcase.gd"
## Render the real dealer selector. Click through the UI in an isolated town.
const Inputs = preload("res://tests/live_village.gd")
var pilot = Inputs.new()

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/dealer_%d.json"%OS.get_process_id()
	g.album.folder = "res://.tests/dealer_album"
	g.album.enabled = false
	g.online = true
	g.started = true
	g.enter()
	g.configure_work(41,false)
	g.book.record(0,-1,3)
	g.sync_book()
	place(-108.68,105.8,1.61)
	g.cam.center()
	g.cam.fresh = true
	await run_frames(8)
	check(g.talk_here() and g.motor_desk.menu.visible,"dealer")
	var desk = g.motor_desk
	await run_frames(2)
	await click_button(desk.catalog[4])
	await click_button(desk.swatches[6])
	check(desk.preview_car.finish_id==6 and g.village.color_for(4)==0,"preview before purchase")
	await capture("dealer")
	await click_button(desk.price)
	check(g.book.data.cash==700 and g.village.color_for(4)==6 and g.site.rigs[8].finish_id==6,"buy paint")
	await capture("sale")
	await click_button(desk.catalog[10])
	await click_button(desk.swatches[8])
	await capture("cart")
	await click_button(desk.bays[1])
	await click_button(desk.price)
	check(g.site.rigs[9].kind==10 and g.site.rigs[9].finish_id==8,"cart purchase")
	await click_button(desk.catalog[1])
	await click_button(desk.swatches[5])
	await capture("pickup")
	desk.close()
	await run_frames(8)
	g.cam.position = Vector3(-109.95,5.36,127.5)
	g.cam.fov = 48
	g.cam.look_at(Vector3(-109.77,1.35,114.73))
	await capture("pads")
	var car = g.site.rigs[9]
	g.cam.position = car.to_global(Vector3(1.56,1.67,2.66))
	g.cam.fov = 41
	g.cam.look_at(car.to_global(Vector3(0,0.89,0.33)))
	await capture("handle")
	g.sound.stop_all()
	g.started = false
	g.online = false
	print("PASS showroom, real clicks, two colors and the two delivery bays" if not errors else "FAIL dealer")
	g.queue_free()
	await process_frame
	await process_frame
	quit(mini(1,errors))

func click_button(button: Button):
	pilot.click(g,button.get_global_rect().get_center())
	await run_frames(5)

func run_frames(n: int):
	for i in n:
		await physics_frame
		g.tick(1.0/60)
		g._process(1.0/60)

func capture(which: String):
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tests/view20_"+which+".png")
