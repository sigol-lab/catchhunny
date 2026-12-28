extends RefCounted
## Deform the upholstery skin, never the handles, parcel ID or load shape.
const Traces = preload("res://village/traces.gd")
const PAINT = preload("res://village/track.gdshader")
var shell: MeshInstance3D
var base: Material
var local: ShaderMaterial
var pull := Vector2.ZERO
var elastic := Vector2.ZERO
var old := {}
var marks: MultiMeshInstance3D
var mat: ShaderMaterial
var at := 0
var size := 0
var sum := 0
var clock := 0.
var timer := 0.
var scene := -1
var quiet := 0.
var draw := DisplayServer.get_name()!="headless" or "--inspect-art" in OS.get_cmdline_user_args()

func clean():
	if is_instance_valid(shell) and shell.material_override==local:
		shell.material_override = base
	shell = null
	local = null
	base = null
	pull = Vector2.ZERO
	elastic = Vector2.ZERO
	old.clear()
	size = 0
	at = 0
	clock = 0.
	quiet = 0.
	if is_instance_valid(marks): marks.multimesh.visible_instance_count = 0

func setup(g):
	var template := PlaneMesh.new()
	template.size = Vector2.ONE
	mat = ShaderMaterial.new()
	mat.shader = PAINT
	template.material = mat
	marks = MultiMeshInstance3D.new()
	marks.name = "FurnitureScuffs"
	var ink := MultiMesh.new()
	ink.transform_format = MultiMesh.TRANSFORM_3D
	ink.use_custom_data = true
	ink.mesh = template
	ink.instance_count = 94
	ink.visible_instance_count = 0
	marks.multimesh = ink
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.add_child(marks)

func slide(g,item: RigidBody3D,id: int,dim: Vector3):
	var current := item.position
	var ground: float = g.floor_at(current)
	var axes := item.basis
	var extent := .5*Vector3(absf(axes.x.y),absf(axes.y.y),absf(axes.z.y)).dot(dim)
	if not item.visible or item.freeze or absf(ground+extent-current.y)>.129:
		old.erase(id)
		return
	var before: Vector3 = old.get(id,current)
	var gap := current-before
	if old.has(id) and gap.length_squared()<.034: return
	old[id] = current
	if is_zero_approx(gap.length()) or gap.length_squared()>1.64: return
	if not is_instance_valid(marks): setup(g)
	for side in [-1,1]:
		var center: Vector3 = before.lerp(current,.5)+axes.x*side*dim.x*.355
		center.y = g.floor_at(center)+.061
		var pose := Basis(Vector3.UP,atan2(gap.x,gap.z)).scaled_local(Vector3(.062,1.,gap.length()+.036))
		marks.multimesh.set_instance_transform(at,Transform3D(pose,center))
		marks.multimesh.set_instance_custom_data(at,Color(4.,clock,clampf(.236+item.mass*.007,.24,.62),0.))
		at = (at+1)%94
		size = mini(size+1,94)
		sum += 1
	quiet = 0.

func soften(g,piece: MeshInstance3D,body: RigidBody3D,big: bool,dt: float):
	var force := Vector2.ZERO
	for p in 2:
		var side: int = (g.grip_side[p] if g.grabbing[p]==0 else 0) if big else g.carried[p]
		if not side: continue
		var handle := body.position+body.basis.x*(1.14*side)
		var distance: float = handle.distance_to(g.players[p].position+Vector3.UP*1.07)
		force[0 if side<0 else 1] = clampf(.23+distance*.44+g.stride_gain[p]*.29,.18,1.)
	if force==Vector2.ZERO and pull.length_squared()<.00001 and elastic.length_squared()<.001:
		if local and is_instance_valid(shell) and shell.material_override==local:
			shell.material_override = base
			local = null
		pull = Vector2.ZERO
		return
	var h := minf(.071,dt)
	var n := maxi(1,ceili(h*120.))
	for j in n:
		elastic += ((force-pull)*161.-elastic*14.5)*(h/n)
		pull = (pull+elastic*h/n).clamp(Vector2(-.17,-.17),Vector2(1.17,1.17))
	if not piece or not piece.visible: return
	if not local or shell!=piece or piece.material_override!=local:
		shell = piece
		base = shell.material_override
		var dye: Material = base if base else shell.get_active_material(0)
		if not dye is ShaderMaterial: return
		local = dye.duplicate()
		shell.material_override = local
	local.set_shader_parameter("cushion",pull)

func update(g,dt: float):
	if not draw: return
	if scene!=g.job:
		clean()
		scene = g.job
	var big: bool = g.moving_job()
	if not big and g.job!=g.Job.MOVE: return
	if big and g.loads.is_empty(): return
	var piece: MeshInstance3D = g.sofa_cover
	if big: piece = g.cargo_draw.roots[0].get_child(0) as MeshInstance3D
	soften(g,piece,g.loads[0] if big else g.sofa,big,dt)
	timer += dt
	if timer<.056: return
	clock += timer
	quiet += timer
	timer = 0.
	if clock>7200.: clean()
	if big:
		for i in g.loads.size():
			var b: RigidBody3D = g.loads[i]
			if b.mass>=14. and not b.sleeping: slide(g,b,i,g.joinery.dimensions(i))
			else: old.erase(i)
	else: slide(g,g.sofa,0,Vector3(2.38,1.06,1.08))
	if is_instance_valid(marks):
		mat.set_shader_parameter("seconds",clock)
		marks.multimesh.visible_instance_count = size if quiet<6. else 0
