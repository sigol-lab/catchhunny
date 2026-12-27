extends "res://tests/showcase.gd"
## Review actual terrain from cockpit distance, across the bay, and from a
## hillside. This never opens a player profile or uses a cloud connection.
const B = preload("res://village/backroads.gd")
const Z := Vector3.BACK
const Y := Vector3.UP
const X := Vector3.RIGHT
var road_scene

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/scenery_%d.json"%OS.get_process_id()
	g.album.enabled = false
	g.online = true
	g.started = true
	g.enter()
	scene(41)
	g.cam.current = true
	road_scene = g.site
	r = road_scene.rigs[2]
	r.pilot = 0
	r.rider = 1
	road_scene.reseat()
	if "--chart" in OS.get_cmdline_user_args():
		await chart()
	elif "--places" in OS.get_cmdline_user_args():
		for i in B.STOPS.size():
			await roadside(i)
	else:
		await picture("bridge",Vector2(-614,-661),Vector2.UP,Vector3(5.18,4.74,9.07))
		await picture("pines",Vector2(-975,-1208),Vector2(.6,.68),Vector3(-3.03,2.94,7.89))
		await picture("ranch",Vector2(1391,889),Vector2.LEFT,Vector3(2.33,3.17,7.51))
		await picture("high",Vector2(-337,-1110),Vector2.LEFT,Vector3(-12,33,65))
		await picture("east",Vector2(1938,193),Vector2.DOWN,Vector3(-4.6,5.12,11.82))
		await picture("gulch",Vector2(-1591,-792),Vector2(1,-.79),Vector3(3.6,3.71,7.83))
		await picture("camp",Vector2(102,-1178),Vector2(1,.98),Vector3(2.51,3.06,7.49))
		await picture("forecourt",Vector2(-1820,-582),Vector2.DOWN,Vector3(2.53,3.82,8.91))
		await picture("backroad",Vector2(-1932,131),Vector2(1,-.75),Vector3(2.71,3.05,7.82))
		await picture("aerial",Vector2(1131,872),Vector2(-1,-1),Vector3(-12.,95.,139.))
	g.sound.stop_all()
	g.online = false
	g.started = false
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS countryside capture" if not errors else "FAIL countryside")
	quit(mini(1,errors))

func picture(tag: String,where: Vector2,forward: Vector2,eye: Vector3):
	r.transform = B.ground_pose(where,atan2(-forward.x,-forward.y))
	r.target_pose = r.transform
	r.force_update_transform()
	r.speed = 0.
	road_scene.reseat()
	await physics_frame
	for i in 5:
		g.animate(1.0/60)
	g.cam.fov = 56.
	var axis := Basis(Y,r.rotation.y)
	view(r.position+Y*1.28-axis.z*1.43,axis*eye)
	await save_view(tag)

func roadside(index: int):
	var p: Vector2 = B.STOPS[index][1]
	var face := preload("res://village/lookouts.gd").new().facing(p)
	if index%2:
		face *= -1
	var along := Vector3(face.x,0,face.y)
	var right := Vector3(face.y,0,-face.x)
	r.transform = B.ground_pose(p+face*4.67+face.orthogonal()*10.54,atan2(-face.x,-face.y))
	r.target_pose = r.transform
	r.force_update_transform()
	road_scene.reseat()
	g.calendar.restore(1768 if index==2 else (1704 if index==4 else 753))
	for frame in 3:
		await physics_frame
		g.tick(1./60)
		g.animate(1./60)
	g.calendar.light(g)
	g.cam.fov = 51.
	var centre := Vector3(p.x,B.elevation(p),p.y)
	view(centre+Y*(4.56 if index==4 else 2.61)+right*13.42,-right*23.1-along*7.22+Y*8.3)
	await save_view("stop%d"%index)
	if index==4:
		view(centre+Y*4.6+right*17.08,-right*18.72+along*5.31+Y*10.02)
		await save_view("bay")

func save_view(tag: String):
	for i in 4:
		await RenderingServer.frame_post_draw
	var screen := root.get_texture().get_image()
	check(screen.save_png("res://.tests/country20_"+tag+".png")==OK,tag)
	print(tag," ",r.position)

func chart():
	var atlas = g.minimap.atlas
	g.hud.show()
	g.minimap.enlarged = true
	g.minimap.update_map()
	await save_view("city")
	atlas.click(atlas.COUNTRY.get_center(),MOUSE_BUTTON_LEFT)
	await save_view("chart")
	check(atlas.rural and atlas.addresses.is_empty(),"rural map")
	for i in B.STOPS.size():
		var anchor: Vector2 = B.STOPS[i][1]
		atlas.click(atlas.at(anchor),MOUSE_BUTTON_LEFT)
		check(road_scene.goal==road_scene.D.point(anchor) and not g.minimap.enlarged,"map pin "+str(i))
		g.minimap.enlarged = true
	r.transform = B.ground_pose(Vector2(-975,-1208),0.)
	road_scene.reseat()
	road_scene.path.update(road_scene,0)
	g.minimap.update_map()
	check(road_scene.path.remaining>800.,"long trip")
	await save_view("route")
	atlas.click(atlas.COUNTRY.get_center(),MOUSE_BUTTON_LEFT)
	await save_view("return")
	check(not atlas.rural and atlas.addresses.size()==preload("res://village/addresses.gd").LOTS.size(),"original city pins")
	atlas.open_for(g)
	check(atlas.rural,"country map opens out of town")
	atlas.click(Vector2(22,584),MOUSE_BUTTON_RIGHT)
	check(not road_scene.goal.is_finite(),"remove waypoint")
