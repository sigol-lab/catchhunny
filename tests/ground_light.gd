extends "res://tests/road.gd"

# The dummy renderer does not retain instance transforms or custom data.
# Observe accepted submissions in headless runs, and the actual batch
# plus post-draw pixels when a graphics context is present.
class Capture:
	extends "res://village/light_stage.gd"
	var beams := []
	func pool(at: Vector3,yaw: float,width: float,depth: float,tint: Color,strength: float,normal:=Y,beam:=false):
		var index := bright
		super.pool(at,yaw,width,depth,tint,strength,normal,beam)
		if beam and bright>index:
			beams.append(at)

func time_at(t: float):
	g.calendar.seconds = t
	g.calendar.needs_render = true
	g.animate(.04)

func blue_hat() -> int:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var centre := Vector2(img.get_size())*.5
	var step := img.get_height()/240.
	var count := 0
	for x in range(-26,27):
		for y in range(-28,29):
			var c := img.get_pixelv(Vector2i(centre+Vector2(x,y)*step))
			if c.b-c.r>.22 and c.b-c.g>.074 and c.g>.21: count += 1
	return count

func check_traffic(s,layer):
	var sim = s.traffic
	var centre: Vector2 = sim.centre[0]
	place(0,centre+Vector2(5.,4.))
	place(1,centre+Vector2(3.,4.))
	if layer is Capture: layer.beams.clear()
	time_at(1917.)
	var car: Dictionary = sim.visuals[0]
	var actor: Node3D = car.root
	var frame := actor.global_transform
	check(car.headlights and actor.find_children("*","SpotLight3D",true,false).is_empty(),"street lamps stay batched")
	var count := 0
	var points: Array = []
	if DisplayServer.get_name()=="headless":
		points = layer.beams
	else:
		for j in layer.bright:
			var pose: Transform3D = layer.lights.get_instance_transform(j)
			var custom: Color = layer.lights.get_instance_custom_data(j)
			if custom.a<0: points.append(pose.origin)
	for point: Vector3 in points:
		var local := frame.affine_inverse()*point
		if absf(absf(local.x)-.593)<.03 and absf(local.z-car.nose-4.83-layer.moisture*.5)<.05:
			count += 1
	check(count==2 and layer.passers>0 and layer.bright<=layer.lights.instance_count,"both beams anchored in front of the moving bumper")
	var count0: int = actor.get_child_count()
	var before: MultiMesh = layer.lights
	for k in 4:
		time_at(610.)
		check(not car.headlights and layer.passers==0,"traffic headlights off at noon")
		time_at(1917.)
		check(car.headlights and actor.get_child_count()==count0 and layer.lights==before,"reuse projected headlamps")
	var focus := frame*Vector3(0.,.54,2.67)
	await shot("24-traffic",focus,frame*Vector3(-4.24,3.5,10.8))
	if DisplayServer.get_name()!="headless" and "--inspect-art" in g.args:
		var screen: Vector2i = Vector2i(g.cam.unproject_position(frame*Vector3(.81,.082,car.nose+2.15)))
		var lit: Image = root.get_texture().get_image()
		car.headlights = false
		layer.update(g)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var off: Image = root.get_texture().get_image()
		var warm := 0
		for x in range(-21,22):
			for y in range(-18,19):
				var pixel := screen+Vector2i(x,y)
				if not Rect2i(Vector2i.ZERO,lit.get_size()).has_point(pixel): continue
				var diff := lit.get_pixelv(pixel)-off.get_pixelv(pixel)
				if diff.r>.028 and diff.g>.015: warm += 1
		print("Headlamp road pixels ",warm," near ",screen," count ",count)
		check(warm>220,"real pixels on the road light up")
		time_at(1917.)
	place(0,centre+Vector2(0.,-81.))
	time_at(1917.)
	check(not car.headlights or not actor.visible,"distant car illumination culled")

func start():
	if DisplayServer.get_name()=="headless": g.ground_light = Capture.new()
	await town()
	g.ui.hide()
	var s = g.site
	var layer = g.ground_light
	layer.enabled = true
	var has_art: bool = DisplayServer.get_name()!="headless" or "--inspect-art" in g.args
	var location := Vector3(-20.,0.,-12.)
	if has_art:
		check(s.art.shade_layers.windows.size()>=6,"lit windows registered")
		if not s.art.shade_layers.windows.is_empty(): location = s.art.shade_layers.windows[0]
	if has_art:
		check(s.neighbourhood.close_eave(location+Vector3.UP*2.5)>.98,"camera can detect an eave")
		check(s.neighbourhood.close_eave(location+Vector3.UP*8.)==.0 and s.neighbourhood.close_eave(Vector3(-1567,2,1220))==.0,"no false camera rise above a building or in the fields")
	await check_traffic(s,layer)
	var pos := Vector2(location.x,location.z)
	place(0,pos+Vector2(-.8,2.))
	place(1,pos+Vector2(.8,2.))
	g.players[0].rotation.y = .38
	g.players[1].rotation.y = -.44
	await frames(3)
	g.ui.hide()
	var aim: Vector3 = s.land.to_global(location+Vector3(0.,1.74,1.43))
	time_at(12.)
	check(g.calendar.morning>.96 and layer.used>=2,"morning, feet")
	if DisplayServer.get_name()!="headless":
		for i in 10:
			g.cam.center()
			g.cam.obstruction = 0.
			g.cam.fresh = true
			g.cam.yaw = TAU*i/10.
			g.cam.follow(g,1.)
			g.cam.reset_physics_interpolation()
			await shot("cam_a%d"%i)
			if i in [0,3,4,5,6,9]:
				var visible := await blue_hat()
				preload("res://village/collection.gd").sightline(Vector3.ZERO,Vector3.ZERO)
				var plain := await blue_hat()
				check(visible>290 and visible+36>=plain,"hood visible beside shop %d"%i)
				if i==0: check(visible>plain+290,"see the player through a canopy")
				if i==3: check(g.cam.obstruction>.31,"lens clears the hanging basket")
				print("Sightline ",i," plain ",plain," visible ",visible," raise ",g.cam.obstruction)
				preload("res://village/collection.gd").sightline(g.cam.global_position,g.cam.focus)
		g.cam.center()
		g.cam.fresh = true
		g.cam.obstruction = 0.
		g.cam.follow(g,1.)
	var mist: float = g.day_env.fog_density
	await shot("24-dawn",aim,aim+Vector3(-1.76,1.05,4.66))
	time_at(453.)
	var high: float = g.day_sun.rotation.x
	check(g.calendar.morning==0. and mist>g.day_env.fog_density,"clears by day")
	time_at(1776.)
	check(g.calendar.amber>.95 and g.day_sun.rotation.x>high+.34,"long sunset")
	await shot("24-sunset",aim,aim+Vector3(-1.76,1.05,4.66))
	time_at(1870.)
	if has_art: check(layer.windows>=1 and layer.bright>=2,"warm front stoop")
	await shot("24-window",aim,aim+Vector3(-1.76,1.05,4.66))
	var car = s.rigs[0]
	g.players[0].position = car.to_global(Vector3(car.spec[0]*.5+.5,.08,0))
	g.act(0,"ride")
	await frames(5)
	g.ui.hide()
	check(g.seat[0] and layer.vehicles==1,"real driver")
	car.controls_cab.brake = true
	time_at(1871.)
	check(layer.brake==2 and layer.bright>=2,"brake pair")
	var target: Vector3 = car.global_position+Vector3.UP
	await shot("24-brake",target,car.to_global(Vector3(3.,2.2,6.8)))
	car.controls_cab.brake = false
	car.controls_cab.lights = false
	time_at(683.)
	check(layer.brake==0 and layer.bright==0,"no phantom brake, no sunlight pools")
	g.configure_work(g.Job.BIG_MOVE,false)
	time_at(893.)
	check(layer.objects>=12 and layer.used>=12,"contact under moveable items")
	g.configure_work(g.Job.HOME,false)
	time_at(1850.)
	check(g.home.space.light_cache[0].visible and layer.vehicles==0 and layer.bright>0,"indoor lamps")
	check(layer.bright<=layer.lights.instance_count and layer.used<=layer.budget,"bound batches")
	time_at(2406.)
	check(not g.home.space.light_cache[0].visible and layer.windows==0,"no spill after switching rooms")
	await end("soft shoes, furniture, dawn, amber, windows, traffic beams, brake reflections, home and dawn reset")
