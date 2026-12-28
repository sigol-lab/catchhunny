extends "res://tests/road.gd"
## The host keeps a roadside incident alive for a distant guest, but the
## model, rope and animation should only run on the participant's screen.

func incident_cars(help):
	# Keep the partner beside the drifting boat while the camera is far
	# away. Then approach normally, switch directly and interrupt a build.
	var far := Vector2(-101.,485.)
	for slot in [5,9,11]:
		g.calendar.restore(36.+320.*slot)
		var near: Vector2 = help.PLACES[slot%10]
		switch(0)
		place(0,far)
		place(1,near+Vector2(2.6,1.91))
		await frames(5)
		check(help.slot==slot and help.objects.size()==help.total(),"active remote incident")
		var pt: Vector2 = help.positions[0]
		await frames(12)
		check(help.next_vehicle==0 and not help.scene.visible and help.objects[0][0].get_child_count()==0,"distant model not mounted")
		if slot==5:
			check(help.positions[0].distance_to(pt)>.015,"unseen boat keeps drifting")
			place(0,near-Vector2(109.,0.))
			await frames(6)
			check(help.next_vehicle<0 and not help.scene.visible,"staged before visible")
		elif slot==9:
			place(0,near+Vector2(112.,0.))
			await frames(1)
			check(help.next_vehicle>=0 and not help.scene.visible,"one slice per frame")
		switch(1)
		await frames(1)
		check(help.scene.visible and help.next_vehicle<0 and help.vehicle_source.is_empty(),"instant camera switch sees all vehicles")
		for obj in help.objects:
			check(obj[0].get_child_count()==1,"one mesh per marker")
			var model = obj[0].get_child(0)
			check(model.collision_layer==0 and model.collision_mask==0 and not model.mode_light.visible,"display car has no collision")
		await frames(3)
		check(help.objects[0][0].get_child_count()==1,"no duplicate on later frames")
	place(0,far)
	place(1,far+Vector2.RIGHT*2.)
	g.calendar.restore(36.+320.*15)
	await frames(3)
	check(help.next_vehicle==0,"queued a new boat")
	g.calendar.restore(36.+320.*16)
	await frames(3)
	check(help.kind==6 and help.next_vehicle<0 and help.vehicle_source.is_empty(),"new slot cancels stale model")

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
	await incident_cars(help)
	check(g.book.data.rows.size()==0,"view changes do not pay")
	await end("remote dog and boat, staged traffic incident models, direct camera switch, no payment")
