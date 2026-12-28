extends "res://tests/road.gd"
const O = preload("res://home/outfit.gd")

func start():
	await town()
	var left: Dictionary = g.dolls[0]
	var right: Dictionary = g.dolls[1]
	var tail = left.rig.finish
	var other = right.rig.finish
	var origin := Vector2(-20,-12)
	place(0,origin)
	place(1,origin+Vector2(1.68,.73))
	for i in 2:
		g.players[i].rotation.y = -.46 if i else .45
	await frames(40)
	g.ui.hide()
	var aim: Vector3 = g.players[0].global_position+Vector3(.84,.92,.24)
	check(tail.eyes.x>.012 and left.head.rotation.y>.1,"partner gaze")
	check(left.hood[0].has_node("Stitches_crown") and left.boots[0].has_node("Stitches_shoe"),"stock tailoring")
	await shot("23-crew",aim,aim+Vector3(-.41,.26,2.18))
	await shot("23-satchel",aim,aim+Vector3(.2,.32,-2.11))
	var look := [2,2,0,0,7, 7,11,0,0,0,0]
	for p in 2: O.fit(g,g.dolls[p],p,look)
	g.calendar.seconds = 100.*g.calendar.PERIOD+36.
	for i in 14:
		if g.calendar.weather()!=g.calendar.RAIN: g.calendar.seconds += g.calendar.INTERVAL
	g.seat[1] = true
	for i in 22:
		tail.weather(g,left,0,.32)
		other.weather(g,right,1,.32)
	check(tail.wet>.96 and other.wet==0.,"sheltered rider dry")
	var mat: ShaderMaterial = left.pieces[0][0].material_override
	check(mat.get_shader_parameter("cut")==2 and mat!=right.pieces[0][0].material_override,"denim isolated dye")
	check(mat.get_shader_parameter("weathering").x>.95 and right.pieces[0][0].material_override.get_shader_parameter("weathering").x==0.,"wet actor only")
	g.seat[1] = false
	await shot("23-denim",aim,aim+Vector3(.28,.22,2.05))
	var old: Vector3 = g.players[0].position
	place(0,Vector2(-1022,663),1.)
	g.air[0] = false
	g.stride_gain[0] = 1.
	for i in 16:
		tail.weather(g,left,0,.3)
		tail.satchel(g,left,0,.016,Vector3(.14,0.,.27))
	check(tail.soil>.2 and other.soil==0.,"country boots")
	check(tail.lag.length()>.014 and left.pieces[4][0].transform!=Transform3D.IDENTITY,"bag inertia")
	g.players[0].position = old
	g.stride_gain[0] = 0.
	g.calendar.seconds = 20.
	for i in 140:
		tail.weather(g,left,0,.26)
		tail.satchel(g,left,0,.016,Vector3.ZERO)
	check(tail.lag.length()<.0002 and tail.wet<.01,"settled dry")
	O.fit(g,left,0,O.PLAIN)
	check(not left.pieces[4][0].visible and left.bag[2].visible and tail.lag==Vector3.ZERO,"stock bag reset")
	switch(1)
	check(g.book.memory_only and not g.link.active,"no saves or endpoint")
	await end("gaze, seams, wet and dry twins, grime, spring bag, stock outfit restore")
