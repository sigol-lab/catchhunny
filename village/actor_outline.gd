extends RefCounted
## The two simplified articulated silhouettes have one draw each. The depth
## copy is requested only while a short visibility ray actually hits a wall.
const OUTLINE = preload("res://village/outline.gdshader")
var forms := [null,null]
var blocked := [false,false]
var timer := 0.
var visible_count := 0

func build(g,k: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = "ThroughWall%d"%k
	preload("res://village/viewfinder.gd").guide(node)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material := ShaderMaterial.new()
	material.shader = OUTLINE
	material.set_shader_parameter("mark",Color("62c3ff") if k==0 else Color("ffe076"))
	var orb := SphereMesh.new()
	orb.radial_segments = 16
	orb.rings = 9
	orb.material = material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = orb
	batch.instance_count = 10
	node.multimesh = batch
	node.top_level = true
	g.add_child(node)
	return node

func hide():
	for k in 2:
		if is_instance_valid(forms[k]): forms[k].hide()
		blocked[k] = false
	visible_count = 0
	timer = 0.

func update(g,cam: Camera3D,dt: float):
	if DisplayServer.get_name()=="headless" or not g.get("life") or not g.online:
		hide()
		return
	var host = g.hub if g.hub else g
	if host.get("album") and (host.album.busy or (host.album.finder and host.album.finder.active)):
		hide()
		return
	timer -= dt
	visible_count = 0
	for i in 2:
		var unit = host.current(i)
		var person: Node3D = unit.players[i]
		var head: Vector3 = person.global_position+Vector3.UP*1.07
		var can: bool = person.is_visible_in_tree() and not unit.seat[i] and cam.global_position.distance_squared_to(head)<441. and not cam.is_position_behind(head)
		if not can:
			blocked[i] = false
		elif timer<=0.:
			var ray := PhysicsRayQueryParameters3D.create(cam.global_position,head,7)
			ray.hit_from_inside = true
			blocked[i] = not cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		if not blocked[i]:
			if is_instance_valid(forms[i]): forms[i].hide()
			continue
		if not is_instance_valid(forms[i]): forms[i] = build(host,i)
		var proxy: MultiMeshInstance3D = forms[i]
		proxy.show()
		visible_count += 1
		var d = unit.dolls[i]
		var ink := proxy.multimesh
		proxy.global_position = person.global_position
		var local := proxy.global_transform.affine_inverse()
		ink.set_instance_transform(0,local*d.hood[0].global_transform)
		ink.set_instance_transform(1,local*d.suit.global_transform)
		for side in 2:
			var ear: MeshInstance3D = d.hood[side+1]
			var boot: MeshInstance3D = d.boots[side]
			var hand: Node3D = d.rig.attachments[11+side*11]
			var j := 2+side*4
			ink.set_instance_transform(j,local*ear.global_transform)
			ink.set_instance_transform(j+1,(local*boot.global_transform).scaled_local(Vector3(.331,.35,.468)))
			ink.set_instance_transform(j+2,(local*hand.global_transform).scaled_local(Vector3.ONE*.264))
			var source: Vector3 = d.root.to_global(Vector3((side*2-1)*.33,.752,.015))
			var v := hand.global_position-source
			var along := Basis(Quaternion(Vector3.UP,v.normalized())) if v.length_squared()>.0001 else Basis.IDENTITY
			ink.set_instance_transform(j+3,Transform3D(along.scaled_local(Vector3(.236,maxf(.087,v.length()),.229)),local*(source+.5*v)))
	if timer<=0.: timer = .084
