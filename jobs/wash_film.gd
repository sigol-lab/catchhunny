extends RefCounted
## Project the wash progress onto the GLB's existing surfaces. A separate
## material per truck lets two jobs use different wash states without
## touching the paint, shared GLB meshes, or the save format.
var material := ShaderMaterial.new()
var panes := []
var patches := PackedVector4Array()
var active := false
var previous := Transform3D()
var finished_at := PackedFloat32Array()

func mount(body: Node3D,spots: Array):
	material.shader = preload("res://jobs/wash_film.gdshader")
	material.render_priority = 2
	panes = body.find_children("*","MeshInstance3D",true,false)
	for spot in spots:
		var p: Vector3 = spot.p
		patches.append(Vector4(p.x,p.y,p.z,0.0))
		finished_at.append(-1.0)

func enable(on: bool,full: bool):
	active = on
	for pane in panes:
		pane.material_overlay = material if on else null
	if on:
		material.set_shader_parameter(&"brushing",full)
		finished_at.fill(-1.0)
		material.set_shader_parameter(&"patches",patches)
		previous = Transform3D(Basis.IDENTITY,Vector3.INF)

func update(body: Node3D,spots: Array,clock: float,last: float):
	if not active:
		return
	if previous!=body.global_transform:
		previous = body.global_transform
		material.set_shader_parameter(&"to_truck",previous.affine_inverse())
	var dirty := false
	for j in spots.size():
		var progress: float = spots[j].value
		if progress>=last:
			if finished_at[j]<0:
				finished_at[j] = clock
			progress = last+minf(1.0,(clock-finished_at[j])/7.0)
		else:
			finished_at[j] = -1.0
		if patches[j].w!=progress:
			patches[j].w = progress
			dirty = true
	if dirty:
		material.set_shader_parameter(&"patches",patches)
	material.set_shader_parameter(&"clock",fposmod(clock,600.0))
