extends RefCounted
## A dent is a three-bit location, not a mesh in the save or on the wire.
## The GLB in the library remains immutable. Only the nearest enamel panel
## gets a private mesh. Hinges, seats, lights and pickup hooks keep their bind.
const SCRAPE = preload("res://jobs/scrape.gdshader")
var current := 0
var panel: MeshInstance3D
var original: Mesh
var layer: Material
var bent := 0
var depth := 0.

func strike(body: Node3D,rig,point: Vector3,speed: float) -> int:
	if not point.is_finite() or not body.is_inside_tree():
		return 1 if speed>=0 else 4
	var v := body.to_local(point)
	var width: float = 2.4 if not rig else rig.spec[0]
	var length: float = 5.1 if not rig else rig.spec[1]
	if absf(v.z)<length*.303 and absf(v.x)>.27*width:
		return 5 if v.x<0. else 6
	if v.y>2.41: return 7
	return (1 if v.z<=0. else 3)+int(v.x>0.)

func restore():
	if is_instance_valid(panel) and original:
		preload("res://jobs/vehicle_shadows.gd").bent(panel,false)
		panel.mesh = original
		panel.material_overlay = layer
	panel = null
	original = null
	layer = null
	bent = 0
	depth = 0.
	current = 0

func refresh(c):
	restore()
	current = c.dent
	if current==0 or not is_instance_valid(c.vehicle) or not c.vehicle.is_inside_tree(): return
	if DisplayServer.get_name()=="headless" and "--inspect-art" not in OS.get_cmdline_user_args(): return
	var r = c.rig
	var model = (r.pickup if r.pickup else r.fleet_model) if r else c.unit.starter_model
	if not model or model.panels.is_empty(): return
	var ref: Node3D = r.shell if r else c.vehicle
	var width: float = r.spec[0] if r else 2.44
	var length: float = r.spec[1] if r else 5.15
	var direction := -1. if current%2==1 else 1.
	var normal := Vector3(0.,0.,-1. if current<=2 else 1.)
	var target := Vector3(direction*width*.271,.93,normal.z*length*.503)
	if current in [5,6]:
		normal = Vector3(direction,0,0)
		target = Vector3(direction*width*.547,1.17,-length*.135)
	elif current==7:
		normal = Vector3.UP
		target = Vector3(width*.127,2.49,-length*.209)
	var best := INF
	var surface := -1
	var world := ref.to_global(target)
	for entry in model.panels:
		var part: MeshInstance3D = entry[0] if entry is Array else entry
		if not is_instance_valid(part) or not part.is_visible_in_tree() or not part.mesh is ArrayMesh: continue
		var bounds := part.get_aabb()
		var local := part.to_local(world)
		var near := local.clamp(bounds.position,bounds.end)
		var dist := local.distance_squared_to(near)
		if dist<best:
			best = dist
			panel = part
			surface = int(entry[1]) if entry is Array else 0
	if not is_instance_valid(panel): return
	original = panel.mesh
	layer = panel.material_overlay
	var mesh := ArrayMesh.new()
	var axis := (panel.global_basis.inverse()*(ref.global_basis*normal)).normalized()
	var ahead := (panel.global_basis.inverse()*(ref.global_basis*(Vector3.BACK if current==7 else Vector3.UP))).normalized()
	var aim := panel.to_local(world)
	var hit := aim
	var radius := clampf(width*.33,.42,.88)
	var scale := maxf(.01,panel.global_basis.get_scale().abs().x)
	radius /= scale
	for n in original.get_surface_count():
		var data := original.surface_get_arrays(n)
		if n==surface:
			var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			if points.is_empty(): return
			var closest := INF
			for v in points:
				var d := v.distance_squared_to(aim)
				if d<closest:
					closest = d
					hit = v
			for i in points.size():
				var delta := points[i]-hit
				var f := delta.length_squared()/(radius*radius)
				if f>=1.: continue
				var crease := .624+.376*exp(-absf(delta.dot(ahead))*17.*scale)
				var push := (1.-f)*(1.-f)*crease*.104
				points[i] -= axis*(push/scale)
				bent += 1
				depth = maxf(depth,push)
			data[Mesh.ARRAY_VERTEX] = points
		mesh.add_surface_from_arrays(original.surface_get_primitive_type(n),data)
		mesh.surface_set_material(n,original.surface_get_material(n))
		mesh.surface_set_name(n,original.surface_get_name(n))
	if bent==0: return
	panel.mesh = mesh
	preload("res://jobs/vehicle_shadows.gd").bent(panel,true)
	var scuff := ShaderMaterial.new()
	scuff.shader = SCRAPE
	scuff.set_shader_parameter("center",hit)
	scuff.set_shader_parameter("along",axis.cross(ahead).normalized())
	scuff.set_shader_parameter("above",ahead)
	scuff.set_shader_parameter("radius",radius)
	panel.material_overlay = scuff
