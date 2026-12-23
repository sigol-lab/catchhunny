extends Node3D
## Keep a visual copy of the crew's work as they drive away. No copy of
## game logic, physics, players, departing cars, prompts or sun is retained.
const Street = preload("res://village/street_view.gd")
const R = preload("res://village/addresses.gd")
var number := -1

func capture(g,pairs: Array):
	number = g.job
	var skip := {}
	if g.roster.second:
		skip[g.roster.second] = true
	for node in [g.parked_town,g.players[0],g.players[1]]:
		skip[node] = true
	for pair in pairs:
		var vehicle = pair[1]
		skip[vehicle] = true
		if vehicle!=g.truck:
			for part in g.site.vehicle_parts.get(vehicle.machine_id,[]):
				skip[part] = true
	var batches := {}
	scan(g,Transform3D.IDENTITY,skip,batches)
	for group in batches.values():
		var node: MeshInstance3D = group[0]
		var dots: Array = group[1]
		if dots.size()==1:
			var lone := MeshInstance3D.new()
			add_child(lone)
			lone.mesh = node.mesh
			lone.material_override = node.material_override
			lone.transform = dots[0]
			lone.cast_shadow = node.cast_shadow
		else:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = node.mesh
			mm.instance_count = dots.size()
			for i in dots.size():
				mm.set_instance_transform(i,dots[i])
			place(mm,Transform3D.IDENTITY,node)
	g.detail_ranges(self)
	Street.barrier(g,self,R.LOTS[number][2])
	position = R.origin(number)

func place(data: MultiMesh,pose: Transform3D,original: GeometryInstance3D):
	var node := MultiMeshInstance3D.new()
	add_child(node)
	node.multimesh = data
	node.material_override = original.material_override
	node.cast_shadow = original.cast_shadow
	node.transform = pose

func scan(parent: Node3D,pose: Transform3D,skip: Dictionary,batches: Dictionary):
	for n in parent.get_children():
		if not n is Node3D or not n.visible or skip.has(n):
			continue
		var tr: Transform3D = pose*n.transform
		if n is MeshInstance3D and n.mesh:
			var key := [n.mesh,n.material_override,n.cast_shadow]
			if not batches.has(key):
				batches[key] = [n,[]]
			batches[key][1].append(tr)
		elif n is MultiMeshInstance3D and n.multimesh:
			place(n.multimesh,tr,n)
		if n.get_child_count()>0:
			scan(n,tr,skip,batches)
