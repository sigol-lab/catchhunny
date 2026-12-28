extends RefCounted
## All puffs share one radial shader. Sources are reused across actors,
## gear changes and jumps in the floating origin.
const SHADER = preload("res://village/soft_air.gdshader")
static var material: ShaderMaterial
static var sampler := {}
var clouds := {}
var seen := {}
var rendered := DisplayServer.get_name()!="headless"

static func tuft() -> QuadMesh:
	if not material:
		material = ShaderMaterial.new()
		material.shader = SHADER
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	mesh.material = material
	return mesh

static func drift_tree(weight: float) -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.,.17))
	curve.add_point(Vector2(.41,.75))
	curve.add_point(Vector2(1.,weight))
	return curve

func emit(parent: Node3D,id: String,position: Vector3,color: Color,volume: int,duration: float,size: Vector2,spread: Vector3,speed: Vector3,gravity: Vector3,restart:=false):
	seen[id] = true
	if not rendered: return
	# A layout change can free the old scenery before our next update.
	# Check the Variant before assigning the typed particle node.
	var cached = clouds.get(id)
	var node: CPUParticles3D
	if is_instance_valid(cached) and not cached.is_queued_for_deletion():
		if cached.get_parent()==parent:
			node = cached
		else:
			cached.queue_free()
	if not node:
		node = CPUParticles3D.new()
		node.name = id
		node.amount = volume
		node.lifetime = duration
		node.local_coords = false
		node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		node.emission_box_extents = spread
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.mesh = tuft()
		node.mesh.size = size
		node.color_ramp = Gradient.new()
		node.color_ramp.offsets = PackedFloat32Array([0.,.156,1.])
		node.color_ramp.colors = PackedColorArray([Color(1,1,1,0),Color.WHITE,Color(1,1,1,0)])
		node.scale_amount_curve = drift_tree(1.)
		node.spread = 21. if size.x<.1 else 39.
		node.emitting = false
		parent.add_child(node)
		clouds[id] = node
	restart = restart or position.distance_squared_to(node.global_position)>144.
	node.global_position = position
	node.gravity = gravity
	node.direction = speed.normalized() if speed.length_squared()>.001 else Vector3.UP
	node.initial_velocity_min = speed.length()*.43
	node.initial_velocity_max = speed.length()*1.17
	node.color = color
	if restart: node.restart()
	node.emitting = true

func finish():
	for name in clouds.keys():
		var puff = clouds[name]
		if not is_instance_valid(puff) or puff.is_queued_for_deletion():
			clouds.erase(name)
			continue
		if not seen.has(name) and puff.emitting: puff.emitting = false
	seen.clear()

# A gently folded leaf rather than the previous square chip in the sky.
static func leaf(quarter: int) -> ArrayMesh:
	if sampler.has(quarter): return sampler[quarter]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spring := quarter==1
	var c := Color(["ccab69","ffb8d1","8bbb58","da6c27"][quarter])
	var rim := PackedVector3Array()
	for i in 18:
		var a := i*TAU/18.
		var r := .051*(1.+.17*cos(5*a)) if not spring else .042*(1.-.19*cos(a))
		rim.append(Vector3(sin(a)*r*.69,cos(a)*r*1.26,.006+.013*pow(sin(a),2)))
	for i in 18:
		for v in [Vector3.ZERO,rim[i],rim[(i+1)%18]]:
			st.set_normal(Vector3.BACK)
			st.set_color(c.lightened(.38 if v==Vector3.ZERO else .1+.07*cos(float(i)*.46)))
			st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .83
	st.set_material(mat)
	st.index()
	sampler[quarter] = st.commit()
	return sampler[quarter]
