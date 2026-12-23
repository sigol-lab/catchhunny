extends "res://tests/showcase.gd"

func start():
	super.start()
	g.started = true
	scene(41)
	caption.hide()
	place(0,5.8)


func step():
	if out:
		return
	var pets = g.site.pets
	if frame==420:
		var cat: Dictionary = pets.animals[1]
		cat.pos = Vector2(-2,6)
		cat.dir = Vector2(0.26,0.96).normalized()
		cat.yaw = 0.26
		cat.left = 2.13
	var dt := 1.0/60
	g.motion[0] = Vector2(0,0.63) if frame<110 else Vector2.ZERO
	g.motion[1] = Vector2(0,0.73) if frame<85 else Vector2.ZERO
	if frame==52:
		g.act(0,"jump")
	g.tick(dt)
	g.animate(dt)
	var center: Vector3 = (g.players[0].position+g.players[1].position)*0.5
	if frame<240:
		view(center+Vector3.UP*0.82,Vector3(2.8*sin(frame*0.014),1.18,4.6))
	else:
		var k := (frame-240)/180
		var pet: Node3D = pets.animals[k].node
		var face := Vector3(sin(pet.rotation.y),0,cos(pet.rotation.y))
		if frame%180==60:
			here = face
		here = here.slerp(face,0.033) if here.length()>0.5 else face
		view(pet.position+Vector3.UP*0.47,here*2.45+Vector3(0.78,0.65,0))
	g.sound.hear(g)
	frame += 1
	if frame>=780:
		out = true
		g.sound.stop_all()
		print("PASS companions")
		quit()
