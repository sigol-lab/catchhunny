extends "res://tests/showcase.gd"
## Cross-check the glTF, the physical furniture and the saved layout.
## Repeat each colour test with the same shared mesh. Painting a home
## chair must never change other pieces, the loose sofa or the cargo.
const Stock = preload("res://furniture.gd")
const Layout = preload("res://home/layout.gd")
const Art = preload("res://home/decor.gd")
const Library = preload("res://village/collection.gd")

func dimensions(mesh: ArrayMesh,box: Vector3,name: String):
	var bounds := mesh.get_aabb()
	check(bounds.get_center().length()<.0001,"centred "+name)
	var gap := box-bounds.size
	check(gap.x>-.0001 and gap.y>-.0001 and gap.z>-.0001 and gap.length()<.046,"collision "+name)

func decor(k: int,mesh: ArrayMesh):
	for shade in Layout.PIGMENT.size():
		var prop := StaticBody3D.new()
		g.add_child(prop)
		Art.decorate(g,prop,k,shade)
		Art.collider(g,prop,k)
		var shape: CollisionShape3D = prop.get_child(1)
		var part: MeshInstance3D = prop.get_child(0).get_child(0)
		check(shape.position.is_equal_approx(part.position+part.get_parent().position),"base "+str(k))
		check(part.mesh==mesh and shape.shape.size==Layout.extent(k),"matching shapes "+str(k))
		var wanted: Material = null if shade==0 else Library.dyed("#"+Layout.PIGMENT[shade])
		check(part.material_override==wanted,"independent palette "+str(k,"/",shade))
		if shade:
			check(wanted.get_shader_parameter("fabric")==1 and wanted.get_shader_parameter("accent")==Color(Layout.PIGMENT[shade]),"accent "+str(shade))
		prop.free()

func start():
	super.start()
	physics_frame.disconnect(step)
	check(g.book.memory_only and not g.link.active and not g.cloud,"isolated")
	check(g.field_art.enabled,"use --inspect-art in headless mode")
	if not g.field_art.enabled:
		quit(1)
		return
	scene(0)
	var base := g.sofa_cover
	check(base and not base.material_override,"original cover")
	var loose: CollisionShape3D = g.sofa.get_child(0)
	dimensions(base.mesh,loose.shape.size,"loose sofa")
	g.book.data.owned.append(1)
	g.decorate()
	check(base.material_override==Library.dyed("%58cbae"),"reward on cushions")
	g.book.data.owned.erase(1)
	g.decorate()
	check(not base.material_override,"return to original")
	var parcels := {}
	for item in g.training_area.get_children():
		if item is MeshInstance3D and item.mesh.resource_name in Stock.PARCELS:
			parcels[item.mesh.resource_name] = true
			var box: AABB = item.transform*item.mesh.get_aabb()
			check(AABB(Vector3(-6.3,-.001,-2.501),Vector3(3.001,2.002,1.002)).encloses(box),"inside stack")
	check(parcels.size()==3,"all three shipping cartons")
	scene(3)
	check(g.loads.size()==Stock.SHAPES.size(),"all cargo")
	var seen := {}
	for k in Stock.DATA.size():
		var key: String = "carry_"+Stock.SHAPES[k]
		var mesh := Library.shape("moving",key)
		check(mesh!=null and not seen.has(mesh),"unique mesh "+key)
		if not mesh: continue
		seen[mesh] = true
		var rigid: RigidBody3D = g.loads[k]
		var block: CollisionShape3D = rigid.get_child(0)
		var visual: MeshInstance3D = g.cargo_draw.roots[k].get_child(0)
		check(visual.mesh==mesh and visual.transform==Transform3D.IDENTITY and rigid.mass==Stock.DATA[k][1],"cargo "+key)
		dimensions(mesh,block.shape.size,key)
		var uv: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var fixed := 0
		var flexible := 0
		var cover := 0
		for v in uv:
			if v.y<-.08:
				flexible += 1
				if v.y<-.104: cover += 1
			else:
				fixed += 1
		check(flexible>0 and fixed>0 and (k!=0 or cover>0 and flexible>cover),"tint masks "+key)
		var before := mesh.surface_get_material(0)
		decor(k,mesh)
		check(mesh.surface_get_material(0)==before and not visual.material_override,"original cargo stays painted "+key)
	check(g.field_art.skipped==0 and seen.size()==20,"complete collection")
	if not errors: print("PASS household 20 moves, 140 home finishes, 3 carton shapes, 1 loose sofa, mint cover and reset")
	g.sound.stop_all()
	g.online = false
	g.started = false
	# Match the normal close path, so the mixer can release its WAV handles.
	if DisplayServer.get_name()!="headless": await create_timer(.2).timeout
	quit(mini(1,errors))
