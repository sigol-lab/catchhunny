extends SceneTree
const Models = preload("res://village/models.gd")
const C = preload("res://village/catalog.gd")
const World = preload("res://town.gd")

func _initialize():
	call_deferred("start")

func start():
	var town := World.new()
	root.add_child(town)
	town.landscape()
	town.training_area.hide()
	var art := Models.new()
	art.init(town)
	var cam := Camera3D.new()
	town.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 15.2
	cam.position = Vector3(0,22,32)
	cam.look_at(Vector3.UP)
	town.box(town,Vector3.DOWN*0.19,Vector3(92,0.37,92),"c0d8a3",0)
	var shapes := 0
	var names := {}
	for i in C.GROUPS.size():
		var cell := Node3D.new()
		town.add_child(cell)
		for j in 8:
			var k := i*8+j
			var model := art.model(k)
			if model.is_empty() or names.has(C.DATA[k][0]):
				printerr("Empty or duplicate model ",k)
				quit(1)
				return
			names[C.DATA[k][0]] = true
			shapes += model.size()
			var scale := 5.6/maxf(2.78,maxf(C.size(k).x,maxf(C.size(k).y,C.DATA[k][4])))
			var where := Transform3D(Basis(Vector3.UP,-0.34).scaled(Vector3.ONE*scale),Vector3((j%4-1.5)*6.7,0,(j/4-0.3)*12))
			art.add(model,where)
			match k:
				43:
					art.base = where.translated_local(Vector3.UP*2.8)
					art.swings()
				47:
					art.base = where
					art.cabriolet(C.color(k,0))
				84,88:
					art.base = where.translated_local(Vector3(0,5.49,2.49) if k==84 else Vector3(0,1.68,0.168))
					art.fan(C.color(k,0),k==84)
			art.base = Transform3D.IDENTITY
		art.compile(cell)
		if DisplayServer.get_name()!="headless":
			for n in 3:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.tests/style%d.png"%i)
		cell.free()
	print("PASS %d outdoor items from %d shapes"%[names.size(),shapes])
	quit()
