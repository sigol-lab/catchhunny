extends MeshInstance3D
## One local effect, one draw, no physics objects or networked particles.
## x/y store per-streak seeds and z the layer. The shader projects a ribbon
## along the actual trajectory, then fans fine droplets away from it.
const WATER = preload("res://jobs/water_jet.gdshader")
const STEPS := 42
static var shape: ArrayMesh
var flow: ShaderMaterial
var end_point := Vector3.ZERO
var arch := 0.0
var previous_beam := Vector3.INF
var previous_normal := Vector3.INF
var pressure := -1.
var froth := -1
var section := Vector2.INF

static func pattern() -> ArrayMesh:
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var triangles := PackedInt32Array()
	# Base sheet, narrow flowing filaments, atomised mist, spray off the
	# surface, and a soft cloud around the point of contact.
	var counts := [1,10,98,92,21]
	for layer in counts.size():
		var steps := STEPS if layer<2 else 1
		for j in counts[layer]:
			var origin := pos.size()
			var seed := Vector3(fposmod(0.37+0.75487766*j,1),fposmod(0.85+0.56984029*j,1),layer)
			for k in steps+1:
				for side in 2:
					pos.append(seed)
					uv.append(Vector2(side,float(k)/steps))
				if k<steps:
					var offset := origin+2*k
					triangles.append_array(PackedInt32Array([offset,offset+1,offset+2,offset+1,offset+3,offset+2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = triangles
	var data := ArrayMesh.new()
	data.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return data

func _init():
	hide()
	if not shape:
		shape = pattern()
	mesh = shape
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flow = ShaderMaterial.new()
	flow.shader = WATER
	flow.render_priority = 4
	material_override = flow

func arc_point(fraction: float) -> Vector3:
	return position.lerp(end_point,fraction)+Vector3.UP*(4.0*arch*fraction*(1.0-fraction))

func direct(a: Vector3,b: Vector3,normal: Vector3,bend: float,clock: float,soap:=false,power:=1.0,start:=0.0,finish:=1.0):
	var beam := b-a
	var length_m := beam.length()
	visible = length_m>0.02 and finish>start
	if not visible:
		return
	position = a
	end_point = b
	# Translation alone does not change the curve in nozzle space.
	if beam!=previous_beam or bend!=arch or power!=pressure:
		arch = bend
		previous_beam = beam
		pressure = power
		custom_aabb = AABB(Vector3.ZERO,Vector3.ZERO).expand(beam).expand(beam*.5+Vector3.UP*bend).grow(1.4*power+absf(bend)*.5)
		flow.set_shader_parameter(&"path_vector",beam)
		flow.set_shader_parameter(&"bend",bend)
		flow.set_shader_parameter(&"volume",power)
	if previous_normal!=normal:
		previous_normal = normal
		flow.set_shader_parameter(&"outward",normal)
	if froth!=int(soap):
		froth = int(soap)
		flow.set_shader_parameter(&"foam",float(froth))
	if section!=Vector2(start,finish):
		section = Vector2(start,finish)
		flow.set_shader_parameter(&"limits",section)
	flow.set_shader_parameter(&"clock",fposmod(clock,600.0))
