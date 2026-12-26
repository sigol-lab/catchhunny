extends Node3D
## A bounded plume, a thin pool of light, and a single mesh of rising cinders.
## Fuel and water are derived entirely from the existing host simulation.
const FLAME = preload("res://jobs/flame_volume.gdshader")
const SPARKS = preload("res://jobs/cinders.gdshader")
const GROUND = preload("res://jobs/ember_light.gdshader")
const DISSIPATE := 1.65
static var cells: ImageTexture
static var cube: BoxMesh
static var halo: QuadMesh
static var traces: ArrayMesh
var body: MeshInstance3D
var embers: MeshInstance3D
var patch: MeshInstance3D
var lamp: OmniLight3D
var brightness := 0.
var fuel := 1.
var vapour := 0.
var wet_at := -100.
var clock := -100.
var wind := Vector2.ZERO
var phase := 0.

static func prepare():
	if cells:
		return
	var local := RandomNumberGenerator.new()
	local.seed = 370292
	var field := PackedByteArray()
	var pair := PackedByteArray()
	field.resize(128*128)
	pair.resize(128*128*2)
	for i in field.size():
		field[i] = local.randi()&255
	for j in 128:
		for i in 128:
			var slot := (j*128+i)*2
			pair[slot] = field[j*128+i]
			pair[slot+1] = field[((j+17)&127)*128+((i+37)&127)]
	cells = ImageTexture.create_from_image(Image.create_from_data(128,128,false,Image.FORMAT_RG8,pair))
	cube = BoxMesh.new()
	halo = QuadMesh.new()
	halo.orientation = PlaneMesh.FACE_Y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
	for i in 54:
		var seed_uv := Vector2(local.randf(),local.randf())
		st.set_color(Color.WHITE if i<22 else Color.BLACK)
		for j in [0,1,2,0,2,3]:
			var q: Vector2 = uv[j]
			st.set_uv(q)
			st.set_uv2(seed_uv)
			st.add_vertex(Vector3(q.x*2.-1.,q.y*2.-1.,0.))
	traces = st.commit()
	traces.custom_aabb = AABB(Vector3(-.6,0,-.6),Vector3(1.2,1.78,1.2))

func component(shape: Mesh,effect: Shader,limit: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = limit
	node.visibility_range_end_margin = 2.
	var mat := ShaderMaterial.new()
	mat.shader = effect
	mat.set_shader_parameter("phase",phase)
	node.material_override = mat
	add_child(node)
	return node

func ignite(parent: Node3D,base: Vector3,width: float,height: float,offset: float,enclosed:=false,steam_only:=false):
	prepare()
	parent.add_child(self)
	position = base
	phase = fposmod(offset*3.143,62.8)
	if width>.42 or steam_only:
		add_to_group(&"hearth_audio")
	var cap := height*(1.25 if enclosed else 1.91)
	body = component(cube,FLAME,62. if steam_only else 104.)
	body.scale = Vector3(width*1.49,cap,width*(.423 if enclosed else 1.49))
	body.position.y = cap*.5
	body.material_override.set_shader_parameter("cells",cells)
	body.material_override.set_shader_parameter("indoors",float(enclosed))
	if steam_only:
		fuel = 0.
		body.material_override.set_shader_parameter("fuel",0.)
		hide()
		return
	embers = component(traces,SPARKS,32.)
	embers.scale = Vector3(width*1.49,height,width*(.423 if enclosed else 1.49))
	embers.material_override.set_shader_parameter("indoors",float(enclosed))
	embers.material_override.render_priority = 1
	if not enclosed:
		patch = component(halo,GROUND,49.)
		patch.position.y = .012
		patch.scale = Vector3(width*1.65,1,width*1.65)

func illuminate(radius: float,energy: float):
	lamp = OmniLight3D.new()
	lamp.position.y = body.scale.y*.18
	lamp.omni_range = radius
	brightness = energy
	lamp.light_energy = energy
	lamp.light_color = Color("ff9739")
	lamp.omni_attenuation = 1.67
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 13.
	lamp.distance_fade_length = 5.
	lamp.shadow_enabled = false
	add_child(lamp)

# Only a real change or a cooling plume updates the materials. A newly
# received, already cold save does not replay the extinguishing animation.
func flow(left: float,contact: bool,seconds: float,direction:=Vector2.ZERO):
	left = clampf(left,0.,1.)
	if seconds<clock-.28:
		wet_at = -100.
	clock = seconds
	# Untouched fires animate in the shader. A light or a cooling plume
	# still needs updates until the final frame of its fade.
	if not contact and not lamp and vapour==0. and fuel==left:
		return
	if contact:
		wet_at = seconds
		if direction.distance_squared_to(wind)>.001:
			wind = direction.limit_length()
			body.material_override.set_shader_parameter("stream",wind)
	var wet := 1.-smoothstep(.0,DISSIPATE,seconds-wet_at)
	if not is_equal_approx(wet,vapour):
		vapour = wet
		body.material_override.set_shader_parameter("steam",wet)
	if not is_equal_approx(left,fuel):
		fuel = left
		body.material_override.set_shader_parameter("fuel",fuel)
		if embers:
			embers.material_override.set_shader_parameter("fuel",fuel)
			embers.visible = fuel>.001
		if patch:
			patch.material_override.set_shader_parameter("fuel",fuel)
			patch.visible = fuel>.001
	if lamp and (fuel>0. or lamp.light_energy>0.):
		lamp.light_energy = fuel*brightness*(1.+.12*sin(12.3*seconds+phase)+.098*sin(18.91*seconds+phase))
	if visible != (fuel>.001 or vapour>.001):
		visible = fuel>.001 or vapour>.001
