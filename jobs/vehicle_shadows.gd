extends RefCounted
## Compile a single opaque depth surface per moving part. The visual mesh,
## the collision body and every motor, hinge and individual wheel are kept.
## The shadow is cached with the GLB, with no per-frame transform copies.
const NODE := &"SunShell"

static func install(scene: Node):
	for part in scene.find_children("*","MeshInstance3D",true,false):
		if not part.mesh or not part.mesh is ArrayMesh or part.skin or part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON: continue
		var mesh: ArrayMesh = part.mesh
		var count := mesh.get_surface_count()
		if mesh.get_blend_shape_count() or count<2: continue
		var opaque := []
		for n in count:
			var mat: Material = mesh.surface_get_material(n)
			if mat is BaseMaterial3D and (mat.resource_name=="glass" or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED): continue
			if mesh.surface_get_primitive_type(n)==Mesh.PRIMITIVE_TRIANGLES: opaque.append(n)
		if opaque.size()<2: continue
		var vertices := PackedVector3Array()
		var triangles := PackedInt32Array()
		for n in opaque:
			var data := mesh.surface_get_arrays(n)
			var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var offset := vertices.size()
			vertices.append_array(pts)
			if data[Mesh.ARRAY_INDEX]==null:
				for j in pts.size(): triangles.append(offset+j)
			else:
				var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
				if offset:
					for j in indices.size(): indices[j] += offset
				triangles.append_array(indices)
		if vertices.size()<3 or triangles.size()<3: continue
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = vertices
		data[Mesh.ARRAY_INDEX] = triangles
		var depth := ArrayMesh.new()
		depth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var shadow := MeshInstance3D.new()
		shadow.mesh = depth
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shadow.name = NODE
		shadow.visibility_range_end = part.visibility_range_end
		shadow.layers = part.layers
		part.add_child(shadow)
		shadow.owner = scene
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func bent(part: MeshInstance3D,damaged: bool):
	# For one uniquely dented panel use its deformed silhouette directly.
	var intact := part.get_node_or_null(NodePath(NODE)) as MeshInstance3D
	if intact:
		intact.visible = not damaged
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if damaged else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
