extends RefCounted
## One draw per joint, not per cheek, button and pupil. The feet and elbows
## have independent poses. Keep their pivots in the original skeleton.
static var spheres: Array[SphereMesh] = []
static var paint: StandardMaterial3D
var layers := []
var tier := -1
var parts := 0

static func prepare():
	if paint: return
	paint = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = .79
	for geometry in [Vector2i(28,16),Vector2i(18,9),Vector2i(12,6)]:
		var ball := SphereMesh.new()
		ball.radial_segments = geometry.x
		ball.rings = geometry.y
		spheres.append(ball)

func fit(person):
	prepare()
	for joint in [person.body,person.face]+person.ears+person.eyes+person.hands:
		var list := []
		for obj in joint.get_children():
			if obj is MeshInstance3D and obj.mesh is SphereMesh and obj.material_override is StandardMaterial3D and obj.get_child_count()==0:
				list.append(obj)
		if list.size()<2: continue
		var node := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = spheres[0]
		mm.instance_count = list.size()
		node.multimesh = mm
		node.name = "RoundForms"
		node.material_override = paint
		if joint in person.eyes: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		joint.add_child(node)
		for i in list.size():
			mm.set_instance_transform(i,list[i].transform)
			mm.set_instance_color(i,list[i].material_override.albedo_color)
			list[i].free()
		layers.append(mm)
		parts += list.size()
	tier = 0

func range_for(dist: float,feet: Array):
	if tier<0: return
	# Two metres of hysteresis keeps a pedestrian on the edge of a shot
	# from switching to another silhouette every step.
	var next := 0 if dist<(15. if tier==0 else 13.) else 1 if dist<(34. if tier!=2 else 32.) else 2
	if next==tier: return
	tier = next
	for mm in layers: mm.mesh = spheres[tier]
	for item in feet: item.mesh = spheres[tier]
