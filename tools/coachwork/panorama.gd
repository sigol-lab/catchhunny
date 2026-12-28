extends "res://tests/showcase.gd"
## Offline only. A dual exposure of the actual town, not a live reflection camera.
## Keep the 90-degree central square of a landscape viewport.
const SIDES = [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
const W = 1024
const H = 512
const PATH = "res://assets/vehicles/"
func start():
	super.start()
	physics_frame.disconnect(step)
	g.started = true
	scene(41)
	for person in g.players: person.hide()
	for unit in g.site.traffic.visuals:
		if unit: unit.root.hide()
	for car in g.site.rigs:
		if car: car.hide()
	caption.hide()
	g.cam.keep_aspect = Camera3D.KEEP_HEIGHT
	g.cam.fov = 90.0
	g.cam.position = Vector3(18.7,1.52,-6.8)
	g.cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.site.art.shade_layers.update(g.site)
	for night in [false,true]:
		g.calendar.restore(202*2400+(2040 if night else 756))
		g.calendar.light(g)
		g.animate(.1)
		for unit in g.site.traffic.visuals:
			if unit: unit.root.hide()
		for car in g.site.rigs:
			if car: car.hide()
		var faces: Array[Image] = []
		var frames: Array[Basis] = []
		for dir in SIDES:
			g.cam.look_at(g.cam.position+dir,Vector3.UP if dir.y==0 else Vector3.FORWARD)
			frames.append(g.cam.global_basis.transposed())
			for _j in 3: await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var h := img.get_height()
			faces.append(img.get_region(Rect2i((img.get_width()-h)/2,0,h,h)))
		var pano := Image.create(W,H,false,Image.FORMAT_RGB8)
		for y in H:
			var pitch := PI*(.5-(y+.5)/H)
			for x in W:
				var a := TAU*((x+.5)/W-.5)
				var d := Vector3(cos(pitch)*cos(a),sin(pitch),cos(pitch)*sin(a))
				var axis := d.abs().max_axis_index()
				var i := 2*axis+int(d[axis]<0)
				var ray: Vector3 = frames[i]*d
				var size := faces[i].get_width()
				var u := clampi(int((.5-ray.x*.5/ray.z)*size),0,size-1)
				var v := clampi(int((.5+ray.y*.5/ray.z)*size),0,size-1)
				pano.set_pixel(x,y,faces[i].get_pixel(u,v))
		var file := PATH+("night.webp" if night else "day.webp")
		if pano.save_webp(file,true,.9)!=OK:
			quit(1)
			return
		print("Baked ",file)
	g.started = false
	g.online = false
	g.close_game()
