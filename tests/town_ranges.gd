extends "res://tests/road.gd"
## Run with --tour --inspect-art. Check the outer distance gate against
## every original renderer range, even after a camera cut or a moved town.
var street
var district
var samples := []
var hidden := 0
var cuts := 0

func collect():
	var unique := {}
	for batch in district.background:
		for part in batch.parts:
			check(not unique.has(part) and part.get_parent()==street.land and part.get_child_count()==0,"static land leaf")
			check(part.visibility_range_end>0. and part.visibility_range_end<120.,"only close details")
			unique[part] = true
			var box: AABB = part.transform*part.get_aabb()
			var reach: float = part.visibility_range_end+part.visibility_range_end_margin+box.size.length()*.5
			var mid := box.get_center()
			samples.append([part,Vector2(mid.x,mid.z),reach*reach])
	check(samples.size()>2500 and samples.size()==unique.size(),"authored batches")

func audit(at: Vector3):
	var eye := Vector2(at.x,at.z)
	var slept := 0
	for row in samples:
		if row[0].visible: continue
		slept += 1
		if eye.distance_squared_to(row[1])<=row[2]:
			check(false,"in-range object missing at "+str(at)+" center "+str(row[1]))
			return
	hidden = maxi(hidden,slept)
	cuts += 1

func start():
	await town()
	street = g.street()
	district = street.avenue
	collect()
	var cash: int = g.book.data.cash
	# Never gate landmarks or change an interactive object's own controls.
	var exclusion := {}
	for part in street.land.get_children():
		if part is GeometryInstance3D and (part.visibility_range_end>=120. or part.visibility_range_end<=0.):
			exclusion[part] = part.visible
	check(exclusion.size()>500,"landmarks present")
	var focus := [Vector3(0,2,13),Vector3(23,2,-.83),Vector3(-102,2,492),Vector3(1063,2,-198),Vector3(-1191,5,468),Vector3(0,2,13)]
	for point in focus:
		g.cam.global_position = street.land.to_global(point)
		g.cam.reset_physics_interpolation()
		await process_frame
		await process_frame
		check(district.last_eye.distance_to(Vector2(point.x,point.z))<district.STEP+.01,"automatic camera gate")
		audit(point)
	# Both sides of several thresholds, within and beyond the 24m step.
	for x in [-541.,-322.,-89.,-25.,0.,23.99,24.01,118.,371.,872.,1360.]:
		for step in [0.,23.98,24.02,-8.]:
			var pos := Vector3(x+step,20.,x*.29)
			district.show_nearby(pos)
			audit(pos)
	var offset := Vector3(593.,0.,-123.)
	street.rebase(offset)
	var target := Vector3(755.,28.,-451.)
	g.cam.global_position = target-offset
	g.cam.reset_physics_interpolation()
	await process_frame
	await process_frame
	check(district.last_eye.distance_to(Vector2(target.x,target.z))<.1,"rebase keeps camera in map coordinates")
	audit(target)
	street.rebase(Vector3.ZERO)
	for part in exclusion:
		check(part.visible==exclusion[part],"wide range surface unchanged")
	check(hidden>2000 and cash==g.book.data.cash,"background work avoided without gameplay changes")
	await end("scenery ranges, %d meshes, %d views, up to %d asleep"%[samples.size(),cuts,hidden])
