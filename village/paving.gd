extends RefCounted
## Markings, drains and concrete are evaluated on the same triangles.
## All UVs are local to a forecourt, keeping the paint stable across rebases.
const Surfaces = preload("res://village/surfaces.gd")
const FINISH = preload("res://village/paving.gdshader")
enum { SITE, GARAGE, DEPOT, FUEL }
static var shared: ShaderMaterial
static var wet := 0.
static var night := 0.
var tiles := SurfaceTool.new()
var areas := [0,0,0,0]
var strips := 0

static func weather(rain: float,dark: float):
	if is_equal_approx(wet,rain) and is_equal_approx(night,dark): return
	wet = rain
	night = dark
	if shared:
		shared.set_shader_parameter("wet",wet)
		shared.set_shader_parameter("night",night)

func _init():
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	tiles.set_normal(Vector3.UP)

func bed(mode: int,origin: Vector3,tint: String,spacing: float,curb:=0,drive:=false):
	areas[mode] += 1
	tiles.set_color(Color(tint).srgb_to_linear())
	tiles.set_uv2(Vector2(mode,spacing))
	match mode:
		SITE:
			strip(origin,-13.8,-.835,13.8,20.835)
			strip(origin,-11.1205,20.835,11.1205,23.115)
		GARAGE:
			strip(origin,-10.875,-9.85,10.875,9.85)
		DEPOT:
			strip(origin,-11.36,-9.36,11.36,9.36)
		FUEL:
			strip(origin,-9.41,-14.2,9.41,14.2)
			for side in [-1.,1.]:
				var a := 9.41*curb
				var b := 13.795*curb
				strip(origin,minf(a,b),side*9.95-3.675,maxf(a,b),side*9.95+3.675)
			if drive: strip(origin,-6.49,14.2,6.49,21.625)

func strip(origin: Vector3,l: float,n: float,r: float,s: float):
	var pts := [Vector2(l,n),Vector2(r,n),Vector2(r,s),Vector2(l,s)]
	for i in [0,1,2,0,2,3]:
		var uv: Vector2 = pts[i]
		tiles.set_uv(uv)
		tiles.add_vertex(origin+Vector3(uv.x,0.,uv.y))
	strips += 1

func finish(parent: Node3D):
	if not shared:
		shared = ShaderMaterial.new()
		shared.shader = FINISH
		shared.set_shader_parameter("grain",Surfaces.noise_texture())
		Surfaces.Maps.pavement(shared)
		Surfaces.Maps.sky(shared)
		shared.set_shader_parameter("night",night)
		shared.set_shader_parameter("wet",wet)
	var node := MeshInstance3D.new()
	node.name = "Forecourt"
	node.mesh = tiles.commit()
	node.material_override = shared
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	tiles = null
