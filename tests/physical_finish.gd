extends "res://tests/road.gd"
const Cable = preload("res://jobs/tow_line.gd")
const Chip = preload("res://jobs/impact_fx.gd")
const Rig = preload("res://jobs/rig.gd")

func start():
	await town()
	g.ui.hide()
	var s = g.site
	var car = s.rigs[2]
	var cab = car.controls_cab
	var old_fuel: float = cab.fuel
	var source: Transform3D = car.transform
	car.position = Vector3(-21.,0.,-12.)
	car.rotation = Vector3.ZERO
	car.reset_physics_interpolation()
	place(0,Vector2(-18.,-12.))
	place(1,Vector2(-17.,-12.))
	var art := DisplayServer.get_name()!="headless" or "--inspect-art" in g.args
	var buffer := PackedFloat32Array()
	for k in range(1,8):
		cab.dent = k
		for short in [false,true]:
			buffer.clear()
			car.pack(buffer,short)
			cab.dent = 0
			car.unpack(buffer,0,true,short)
			check(cab.dent==k and absf(cab.fuel-old_fuel)<.11,"panel survives exact packet "+str(k))
	cab.impact(9.,car.to_global(Vector3(-1.,1.,-2.15)))
	check(cab.dent==1,"left front")
	car.animate(DT)
	if art:
		check(cab.finish.bent>1 and cab.finish.depth>.04,"private dent geometry")
		var panel: MeshInstance3D = cab.finish.panel
		var original: Mesh = cab.finish.original
		check(is_instance_valid(panel) and panel.mesh!=original and panel.material_overlay!=null,"scratch only on hit")
		var target: Vector3 = car.to_global(Vector3(-.64,1.04,-1.69))
		await shot("26-ding",target,car.to_global(Vector3(-2.44,1.54,-4.52)))
		cab.dent = 0
		car.animate(DT)
		check(panel.mesh==original and not panel.material_overlay,"factory enamel restored")
	var dyn = car.dynamics
	dyn.clear_payload()
	dyn.add_mass(car,483.,car.transform*Vector3(.57,1.,1.49))
	for i in 45: car.body_response(DT)
	check(dyn.compression>.042 and dyn.trim>.014 and dyn.list<0.,"loaded rear-right")
	car.surge = -19.
	for i in 11: car.body_response(DT)
	check(car.brake_pitch<-.043,"brake dip")
	car.surge = 0.
	dyn.clear_payload()
	for i in 114: car.body_response(DT)
	check(absf(car.brake_pitch)+absf(dyn.compression)<.001,"chassis settles")
	var unique := {}
	for k in 14:
		var part := Chip.splinter(car,Vector3.ZERO,k,k>=7)
		unique[part.mesh.get_aabb().size] = true
		part.free()
	check(unique.size()>=12,"irregular glass")
	if art:
		car.debris.last_glass = 0
		car.broken = 4
		car.animate(DT)
		check(not car.debris.pieces.is_empty(),"glass release")
		for i in 90: car.animate(DT)
		check(car.debris.pieces.is_empty(),"no orphan glass")
	car.transform = source
	g.configure_work(g.Job.TEST_YARD,false)
	s = g.site
	var tow
	var digger
	for r in s.rigs:
		if r.kind==Rig.TOW and not tow: tow = r
		if r.kind==Rig.DIGGER and not digger: digger = r
	check(tow!=null and digger!=null,"test machines")
	if tow:
		var cable := Cable.new()
		cable.setup(tow)
		var a: Vector3 = tow.position+Vector3.UP
		var b := a+Vector3(0.,0.,4.)
		cable.shape(tow,a,b,.5)
		var loose := cable.middle
		tow.dynamics.tow_id = 0
		tow.dynamics.strain = .96
		cable.shape(tow,a,b,0.)
		var taut := cable.middle
		check(cable.wave>.025 and taut.y-loose.y>.53,"line sag, tension, vibration")
		tow.dynamics.tow_id = -1
		cable.free()
	if digger:
		digger.operating = true
		digger.height = .353
		digger.tilt = .03
		digger.reach = 2.29
		for i in 52:
			digger.reach += .023
			digger.update_gear()
			digger.debris.sand(digger,1,DT)
		check(digger.debris.stone_count>0,"stones when raking")
		digger.operating = false
	g.configure_work(g.Job.MOVE,false)
	g.upholstery.draw = true
	for i in 2: g.decide(i,"grab")
	for i in 35: g.animate(DT)
	check(g.upholstery.pull.x>.19 and g.upholstery.pull.y>.19,"both ends compress")
	if art: check(g.sofa_cover.material_override==g.upholstery.local and g.upholstery.local!=null,"private fabric")
	for i in 2: g.decide(i,"grab")
	g.sofa.position = Vector3(0.,.54,2.4)
	for i in 11:
		g.sofa.position.z += .24
		g.upholstery.update(g,.064)
	check(g.upholstery.sum>=4,"drag marks")
	for i in 88: g.upholstery.update(g,.05)
	check(g.upholstery.pull==Vector2.ZERO and not g.upholstery.local,"cloth rebounds")
	await end("seven dents, full and compact snapshots, restored enamel, spring, shards, soil, rope, sofa and floor")
