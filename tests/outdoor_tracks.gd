extends "res://tests/road.gd"
const B = preload("res://village/backroads.gd")
const Air = preload("res://village/motes.gd")

func puff(air,parent: Node3D,id: String):
	air.emit(parent,id,Vector3.UP,Color.WHITE,5,.6,Vector2.ONE,Vector3.ONE,Vector3.UP,Vector3.ZERO)

func replaced_scenery():
	# Exercise both orderings. A rebuilt district can arrive before or
	# after the old scenery is freed and the particle ids are reused.
	var air := Air.new()
	air.rendered = true
	var old := Node3D.new()
	var fresh := Node3D.new()
	g.add_child(old)
	g.add_child(fresh)
	for id in ["Breath0","Mist","Dust0"]: puff(air,old,id)
	air.finish()
	var before: int = air.clouds.Breath0.get_instance_id()
	puff(air,old,"Breath0")
	check(air.clouds.Breath0.get_instance_id()==before,"reuse live breath")
	var dust = air.clouds.Dust0
	puff(air,fresh,"Dust0")
	check(air.clouds.Dust0.get_parent()==fresh and dust.is_queued_for_deletion(),"pending district change")
	old.free()
	puff(air,fresh,"Breath0")
	air.finish()
	check(air.clouds.size()==2 and not air.clouds.has("Mist") and air.seen.is_empty(),"expired emitter cleanup")
	var updated = air.clouds.get("Breath0")
	check(is_instance_valid(updated) and updated.get_parent()==fresh and updated.get_instance_id()!=before,"new district breath")
	fresh.free()
	air.finish()
	check(air.clouds.is_empty(),"no dead particle sources")

func start():
	await town()
	replaced_scenery()
	var t = g.footprints
	var s = g.site
	t.enabled = true
	g.ui.hide()
	g.calendar.seconds = 25.
	var center := Vector2(-20,-12)
	for j in 12:
		place(0,center+Vector2(0.,-.674*j))
		var pet = s.pets.animals[0].node
		pet.show()
		pet.position = Vector3(-19.,.05,-12.-j*.41)
		s.pets.ready = true
		t.update(g,.051)
	check(t.tracked[0]>=4 and t.tracked[1]>=8,"shoes and paws")
	var prior: int = t.count
	var position: Transform3D = t.tracts.multimesh.get_instance_transform(0)
	s.rebase(Vector3(68.,0.,125.))
	check(t.count==prior and t.tracts.multimesh.get_instance_transform(0)==position,"rebased print remains at same map point")
	s.rebase(Vector3.ZERO)
	var r = s.rigs[2]
	var road := Vector2(-1820.,-560.)
	r.transform = B.ground_pose(road,.0)
	r.target_pose = r.transform
	r.force_update_transform()
	r.pilot = 0
	r.rider = 1
	s.reseat()
	check(g.seat==[true,true],"two seated")
	g.calendar.seconds = 533.
	for i in 75:
		var loc := road+Vector2(.85*sin(i*.087),-i*.353)
		r.transform = B.ground_pose(loc,0.)
		r.target_pose = r.transform
		r.speed = 9.2
		r.force_update_transform()
		g.animate(.051)
	check(t.tracked[2]>65 and t.car[0].z>0. and t.wisps>0,"snow tyres and spray")
	check(t.meadow.tufts>0 and t.meadow.tufts<=882 and t.meadow.patch.visible,"rolling meadow budget")
	var pos: Vector3 = r.global_position
	await shot("25-tyres",pos+Vector3.UP*.67,pos+Vector3(3.3,2.96,6.7))
	g.calendar.seconds = 100.*g.calendar.PERIOD+39.
	for i in 12:
		if g.calendar.weather()!=g.calendar.RAIN: g.calendar.seconds += g.calendar.INTERVAL
	g.calendar.needs_render = true
	for i in 16:
		r.transform = B.ground_pose(Vector2(r.position.x,r.position.z-.41),0.,r.spec[1]*.342)
		r.target_pose = r.transform
		r.speed = 10.
		g.animate(.051)
		await physics_frame
	check(t.damp>.5 and t.tracked[3]>=12 and t.wisps>=2,"rain tracks and wheel wake")
	pos = r.global_position
	await shot("25-rain",pos+Vector3.UP*.61,pos+Vector3(-3.,1.64,5.1))
	g.calendar.seconds = 100.*g.calendar.PERIOD+31.
	for i in 12:
		if g.calendar.weather()!=g.calendar.CLEAR: g.calendar.seconds += g.calendar.INTERVAL
	g.calendar.needs_render = true
	g.animate(.051)
	if DisplayServer.get_name()!="headless":
		check(g.calendar.flakes.mesh==Air.leaf(1),"spring folded petals")
	r.transform = B.ground_pose(Vector2(-1810.,-593.),0.,r.spec[1]*.342)
	r.target_pose = r.transform
	r.reset_physics_interpolation()
	for i in 45:
		g.motion[0] = Vector2.UP
		g.tick(DT)
		g.animate(DT)
		await physics_frame
	pos = r.global_position
	check(absf(pos.y-g.floor_at(r.position))<.23 and absf(r.speed)>1.,"both stay on surface in real off-road drive")
	await shot("25-field",pos+Vector3.UP*.76,pos+Vector3(-5.2,1.63,4.4))
	for j in 500: t.stamp(Vector3.ZERO,0.,.18,.21,0,.25)
	t.update(g,.057)
	check(t.count==t.limit and t.at<t.limit,"ring saturates")
	g.life.preferences.detail = 0
	t.update(g,.057)
	check(t.count<=98 and not t.meadow.patch.visible,"low-end density")
	g.configure_work(g.Job.HOME,false)
	t.update(g,.051)
	check(t.count==0 and not t.meadow.dirty,"indoor clean")
	await end("two riders, paws, boots, snowy and wet trails, wind, spray, rebase, capacity and home")
