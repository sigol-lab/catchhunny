extends "res://tests/road.gd"
## Drop the local graphics budget twice and recover it. Count real joints
## and moving shadow mounts and compare each carrier with its visible part.
func start():
	await town()
	var s = g.site
	var opt = g.life.preferences
	DirAccess.make_dir_recursive_absolute("res://.tests/road20")
	opt.storage = "res://.tests/road20/display30_"+str(OS.get_process_id())+".cfg"
	var balance: int = g.book.data.cash
	var actor = s.residents[1]
	var full: bool = g.field_art.enabled
	var batches := 0
	var before := 0
	var after := 0
	if full:
		for person in s.residents:
			check(person.skins.parts>12 and person.skins.layers.size()>=6,"articulated groups "+str(person.num))
			batches += person.skins.layers.size()
		actor.skins.range_for(45.,actor.feet)
		actor.skins.range_for(33.,actor.feet)
		check(actor.skins.tier==2,"far hysteresis")
		actor.skins.range_for(5.,actor.feet)
		check(actor.skins.tier==0,"close detail")
		check(s.neighbourhood.market[0].multimesh.instance_count==11,"one lantern batch")
		for rig in s.rigs:
			for node in rig.find_children("SunShell","MeshInstance3D",true,false):
				var owner0: MeshInstance3D = node.get_parent()
				var surface: ArrayMesh = owner0.mesh
				var src := 0
				for n in surface.get_surface_count():
					var mat: Material = surface.surface_get_material(n)
					if mat is BaseMaterial3D and (mat.resource_name=="glass" or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED): continue
					src += surface.surface_get_array_index_len(n) if surface.surface_get_array_index_len(n) else surface.surface_get_array_len(n)
					before += 1
				check(node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and owner0.cast_shadow==0 and node.transform==Transform3D.IDENTITY,"single shadow follows engine joint")
				check(node.mesh.get_surface_count()==1 and node.mesh.surface_get_array_index_len(0)==src,"depth retains solid triangle count")
				after += 1
		check(before>=after*2 and after>12,"shared shadow meshes "+str([before,after]))
		var car = s.rigs[2]
		var cab = car.controls_cab
		cab.dent = 1
		car.animate(DT)
		if cab.finish.panel:
			var mask = cab.finish.panel.get_node_or_null("SunShell")
			if mask:
				check(not mask.visible and cab.finish.panel.cast_shadow==1,"damaged silhouette")
				cab.dent = 0
				car.animate(DT)
				check(mask.visible and mask.get_parent().cast_shadow==0,"repaired silhouette")
			else: check(cab.finish.panel.cast_shadow!=0,"unmerged part casts")
		place(0,Vector2(actor.position.x+1.82,actor.position.z+1.58))
		place(1,Vector2(actor.position.x+2.78,actor.position.z+1.3))
		await frames(5)
		g.ui.hide()
		var focus: Vector3 = actor.global_position+Vector3.UP*1.1
		await shot("30-crowd",focus,focus+Vector3(-.68,.7,4.14))
		g.ui.show()
	var tick := Engine.physics_ticks_per_second
	var rate := Engine.max_fps
	var budget: Array = opt.values().duplicate()
	var shadow: float = opt.depth(58.)
	var nocost: int = g.life.packed_at
	opt.sample_frame(2.)
	for j in 100: opt.sample_frame(.035)
	check(opt.relief==0 and not opt.adaptive,"default is fixed")
	key(KEY_N)
	g.life.journal.select(7)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_1)
	check(opt.adaptive,"enabled via notebook")
	for k in 3:
		for i in 20: opt.sample_frame(.039)
		opt.sample_frame(.48)
	check(opt.relief==0,"screen/scene stalls ignored")
	for k in 161: opt.sample_frame(.0251)
	check(opt.relief==2 and opt.depth(58.)<shadow*.6 and opt.effects()==0,"slow windows")
	check(opt.values()==budget and Engine.physics_ticks_per_second==tick and Engine.max_fps==rate,"quality never touches input or physics")
	g.life.journal.refresh()
	await shot("30-display")
	for i in 62*8: opt.sample_frame(.016)
	check(opt.relief==2,"not too quick")
	for i in 62*23: opt.sample_frame(.016)
	check(opt.relief==0 and opt.effects()==1 and opt.depth(58.)==shadow,"both stages restored")
	opt.adaptive = false
	opt.restore()
	check(opt.adaptive and opt.values()==budget and g.life.packed_at==nocost and g.book.data.cash==balance,"disk, not wallet")
	opt.change(-1)
	check(not opt.adaptive and opt.relief==0,"restore local defaults")
	key(KEY_ESCAPE)
	await end("local frame budget, slow/recovery, light-only batches %d to %d, %d moving groups and practice isolation"%[before,after,batches])
