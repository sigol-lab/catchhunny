extends "res://tests/photo_field.gd"
## Two camera views of the same paused world. Fixtures only for the photos.
const D = preload("res://tests/drive_steps.gd")
func view(p: int,yaw: float,pitch: float,dist: float,compact:=true):
	g.my = p
	g.cam.yaw = yaw
	g.cam.pitch = pitch
	g.cam.distance = dist
	g.cam.fresh = true
	g.panel_hold = 0.0 if compact else 3.0
	g.cam.follow(g,1.0)
	g.field_ui(0.01)

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.book.path = "res://.tests/split_%s.json"%Time.get_ticks_usec()
	g.online = true
	g.started = true
	g.enter()
	g.album.folder = "res://.tests/album"
	g.album.enabled = false
	g.configure_work(41,false)
	await physics_frame
	var s = g.street()
	D.ask(g,0)
	D.stand(g,0,s.counter()-Vector3.BACK*0.77)
	D.stand(g,1,s.check_in())
	s.travel_tick(0.55)
	g.visit.advance(g,0.016)
	D.stand(g,1,Vector3(1.924,0,3.098))
	g.decide(1,"grab")
	g.decide(0,"grab")
	D.stand(g,0,s.case_spot(0)-Vector3.BACK*0.83)
	g.decide(0,"grab")
	for k in 40:
		g.tick(1.0/60)
		await physics_frame
	view(0,0.31,0.431,8.237)
	await shot("freight_side")
	view(1,-0.46,0.33,5.5)
	g.last_frame = Time.get_ticks_msec()+50000
	await shot("sofa_side")
	g.toggle_map(true)
	await shot("sofa_map")
	g.toggle_map()
	g.my = 0
	var r = s.rigs[10]
	D.stand(g,0,r.position+Vector3(2.12,0,1.43))
	g.decide(0,"grab")
	g.decide(0,"ride")
	g.motion[0] = Vector2.UP
	for k in 45:
		g.tick(1./60)
		await physics_frame
	view(0,0,0.43,6.55)
	await shot("split_ride")
	g.motion[0] = Vector2.ZERO
	r.position = s.gate()+Vector3(-4.62,0,10)
	r.speed = 0.0
	r.force_update_transform()
	s.reseat()
	s.follow_cargo()
	s.amount[5] = 128
	await physics_frame
	g.decide(0,"ride")
	g.decide(1,"grab")
	var pos: Vector3 = s.goods[5].position
	D.stand(g,0,Vector3(pos.x+0.8,0,pos.z))
	g.decide(0,"grab")
	D.stand(g,0,s.check_in()-Vector3.RIGHT*0.84)
	g.decide(0,"grab")
	g.tick(1.0/60)
	view(0,-0.3,0.42,8.1,false)
	await shot("second_arrived")
	D.stand(g,0,Vector3(-1.93,0,3.15))
	D.stand(g,1,s.counter()-Vector3.BACK*0.71)
	g.decide(1,"grab")
	view(0,0.32,0.45,6.26,true)
	await shot("paid_delivery")
	view(1,0.4,0.42,9.24,false)
	await shot("order_second")
	g.my = 0
	g.online = false
	g.started = false
	g.set_process(false)
	g.configure_work(0,true)
	await process_frame
	g.free()
	for i in 4:
		await RenderingServer.frame_post_draw
	quit()
