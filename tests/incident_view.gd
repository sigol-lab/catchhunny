extends "res://tests/road.gd"
## The host keeps a roadside incident alive for a distant guest, but the
## model, rope and animation should only run on the participant's screen.

func start():
	await town()
	g.album.enabled = false
	g.solo.follow = false
	var help = g.life.help
	for p in 2:
		g.calendar.restore(35+320*3)
		var place0: Vector2 = help.PLACES[3]
		var far := Vector2(-101.,485.)
		place(p,place0+Vector2(4.,3.))
		place(1-p,far)
		switch(1-p)
		await frames(6)
		if help.kind!=3 or not is_instance_valid(help.scene):
			check(false,"dog story")
			return await end("missing dog")
		var dog: Node3D = help.objects[0][0]
		var before: Vector2 = help.positions[0]
		var pose := dog.position
		check(not help.scene.visible,"off-screen participant "+str(p))
		await frames(39)
		check(before.distance_to(help.positions[0])>.13 and dog.position==pose,"simulate remote dog, skip render")
		switch(p)
		await frames(1)
		check(help.scene.visible and help.predict[0].distance_to(help.positions[0])<.001,"no visual trail on camera switch")
		var seen := dog.position
		await frames(19)
		check(seen.distance_to(dog.position)>.06,"locally animated")
		place(p,far+Vector2.RIGHT*2.)
		await frames(4)
		var frozen: Vector2 = help.positions[0]
		await frames(25)
		check(not help.scene.visible and frozen.distance_to(help.positions[0])<.00001,"idle when nobody is near")
	check(g.life.help.bits==0 and g.book.data.rows.size()==0,"no false award")
	await end("remote player keeps roadside dog active, local drawing follows either player")
