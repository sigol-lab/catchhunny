extends "res://tests/road.gd"
const K = preload("res://valley/build_kit.gd")
const A = preload("res://valley/structure.gd")
const F = preload("res://valley/makers.gd")

func start():
	await town(6)
	var names := {}
	var shapes := {}
	var counts := 0
	var hinged := 0
	var props := {}
	for chapter in K.CHAPTERS.size():
		var base: Node3D = g.group(g,Vector3(31.,32.,32.))
		for j in 10:
			var k := chapter*10+j
			var row := K.row(k,Vector2((j%5-2)*5.79,(floorf(j/5.)-.5)*7.8),0,j%2*18,k+1)
			check(K.placeable(row),"default shape "+str([k,row]))
			var model = (A.new() if k<60 else F.new()).start(g,base,row)
			var name0 := K.model(row)
			if names.has(name0): check(false,"duplicate name "+name0)
			names[name0] = true
			var collision := 0
			var mesh := 0
			var nodes := [model.root]
			var extent0 := AABB()
			var parts := []
			while nodes.size():
				var n = nodes.pop_back()
				nodes.append_array(n.get_children())
				if n is CollisionShape3D:
					collision += 1
					check(n.shape!=null,"no shape "+name0)
				elif n is MultiMeshInstance3D or n is MeshInstance3D:
					mesh += 1
					var tx: Transform3D = model.root.global_transform.affine_inverse()*n.global_transform
					var bounds: AABB = tx*n.get_aabb()
					parts.append(bounds.position.snapped(Vector3.ONE*.018))
					parts.append(bounds.size.snapped(Vector3.ONE*.018))
					extent0 = extent0.merge(bounds)
			if k not in K.MARKS and not K.deck(k): check(collision>0,"missing physics "+name0)
			check(mesh>0 and extent0.size.is_finite() and extent0.size.length()<21.87,"geometry "+name0+str(extent0))
			check(not shapes.has(hash(parts)),"duplicate geometry "+str([k,shapes.get(hash(parts))]))
			shapes[hash(parts)] = k
			if k in K.JOINTS:
				hinged += 1
				check(not model.joints.is_empty(),"missing hinge "+name0)
				for p in model.joints:
					p.node.position = p.pos+p.move
					p.node.rotation = p.angle
					check(p.move.length_squared()+p.angle.length_squared()>.001,"dead hinge "+name0)
			if k in K.MACHINES: check(model.deck!=null or model.hook!=null,"power "+name0)
			counts += collision
		await frames(2)
		await shot("38-shelf-%02d"%chapter,base.global_position+Vector3.UP,base.global_position+Vector3(2.,13.136,20.94))
		base.queue_free()
		await frames(2)
	check(K.KIT.size()==160 and names.size()==160 and shapes.size()==160,"all distinct")
	await end("3.8 %d distinct models + paint, %d collider elements, %d articulated items"%[shapes.size(),counts,hinged])
