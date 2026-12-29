extends RefCounted
## Seven-by-seven rolling grid. Only cells newly entering the ring are
## re-seeded. The shader bends blades in place with no extra colliders.
const Country = preload("res://village/backroads.gd")
const Library = preload("res://village/collection.gd")
const GRASS = preload("res://village/meadow.gdshader")
const STEP := 6.
const N := 7
const COUNT := 18
var patch: MultiMeshInstance3D
var material: ShaderMaterial
var center := Vector2i(9999,9999)
var slots := {}
var tufts := 0
var seeds := RandomNumberGenerator.new()
var dirty := false
static var shape: ArrayMesh

static func blade() -> ArrayMesh:
	if shape: return shape
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var turn := 2.399*i
		var out := Vector3(cos(turn),0.,sin(turn))
		var side := out.cross(Vector3.UP)*(.019+.004*cos(i*.97))
		var root := out*(.036+(i%5)*.047)-Vector3.UP*.026
		var pivot := root+Vector3.UP*(.15+.05*cos(i*1.88))+out*.051
		var tip := pivot+Vector3.UP*(.088+.04*cos(i*1.17))+out*(.066+.076*sin(i*2.1))
		for pair in [[root-side,0.],[pivot-side*.61,.58],[pivot+side*.61,.58],
			[root-side,0.],[pivot+side*.61,.58],[root+side,0.],
			[pivot-side*.61,.58],[tip,1.],[pivot+side*.61,.58]]:
			mesh.set_normal((Vector3.UP+out*.42).normalized())
			mesh.set_uv(Vector2(0.,pair[1]))
			mesh.add_vertex(pair[0])
	mesh.index()
	shape = mesh.commit()
	return shape

func plant(s):
	patch = MultiMeshInstance3D.new()
	patch.name = "GrassShoulders"
	material = ShaderMaterial.new()
	material.shader = GRASS
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plants := MultiMesh.new()
	plants.transform_format = MultiMesh.TRANSFORM_3D
	plants.use_custom_data = true
	plants.mesh = blade()
	plants.instance_count = N*N*COUNT
	patch.multimesh = plants
	s.scenery.add_child(patch)
	center = Vector2i(9999,9999)
	slots.clear()
	tufts = 0

func cell(key: Vector2i):
	var slot := posmod(key.x,N)+N*posmod(key.y,N)
	if slots.has(slot):
		if slots[slot][0]==key: return
		tufts -= slots[slot][1]
	var amount := 0
	seeds.seed = key.x*14361+key.y*746321+212571
	var batch := patch.multimesh
	for j in COUNT:
		var p := (Vector2(key)+Vector2(seeds.randf(),seeds.randf()))*STEP
		var h := Country.level(p)
		var k := slot*COUNT+j
		if h<.38 or h>74. or Country.gravel(p)>.55 or preload("res://valley/range_map.gd").clearing(p):
			batch.set_instance_transform(k,Transform3D(Basis.IDENTITY,Vector3(p.x,h-1.47,p.y)))
			batch.set_instance_custom_data(k,Color(0,0,0,0))
			continue
		var scale := seeds.randf_range(.57,1.33)
		var basis := Basis(Vector3.UP,seeds.randf()*TAU).scaled(Vector3.ONE*scale)
		batch.set_instance_transform(k,Transform3D(basis,Vector3(p.x,h-.031,p.y)))
		batch.set_instance_custom_data(k,Color(1.,seeds.randf(),0.,0.))
		amount += 1
	slots[slot] = [key,amount]
	tufts += amount

func update(s,where: Vector2,quality: int,weather,car_a: Vector3,car_b: Vector3,tail_a: Vector3,tail_b: Vector3):
	var country := quality>0 and not Country.inner(where)
	if country and not is_instance_valid(patch): plant(s)
	var wind: float = .47+(.92 if weather.weather()==weather.WIND else .35 if weather.weather()==weather.RAIN else .08)*weather.intensity()
	if is_instance_valid(patch):
		patch.visible = country
	if country:
		var point := Vector2i((where/STEP).floor())
		if point!=center:
			for z in range(-3,4):
				for x in range(-3,4): cell(point+Vector2i(x,z))
			center = point
		material.set_shader_parameter("quarter",weather.season())
		material.set_shader_parameter("rain",weather.intensity() if weather.weather()==weather.RAIN else 0.)
		material.set_shader_parameter("trail_a",tail_a)
		material.set_shader_parameter("trail_b",tail_b)
		set_breeze(material,wind,car_a,car_b)
	if Library.finish:
		set_breeze(Library.finish,wind,car_a,car_b)
		set_breeze(Library.shelter(),wind,car_a,car_b)
		dirty = true

func set_breeze(mat: ShaderMaterial,wind: float,a: Vector3,b: Vector3):
	mat.set_shader_parameter("wind",wind)
	mat.set_shader_parameter("car_a",a)
	mat.set_shader_parameter("car_b",b)

func clear():
	if is_instance_valid(patch): patch.hide()
	if dirty and Library.finish:
		set_breeze(Library.finish,.45,Vector3.ZERO,Vector3.ZERO)
		set_breeze(Library.shelter(),.45,Vector3.ZERO,Vector3.ZERO)
	dirty = false
