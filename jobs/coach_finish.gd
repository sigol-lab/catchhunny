extends RefCounted
## Paint keeps its StandardMaterial3D, original UVs and dealer tint. The
## small view-dependent layer is shared even between different vehicle types.
const FILM = preload("res://jobs/coach_finish.gdshader")
static var layers: Array[ShaderMaterial] = []
static var dark := 0.
static var wet := 0.
static var ready := false
static var skies := {}

static func panorama(file: String) -> Texture2D:
	if skies.has(file): return skies[file]
	var img := Image.load_from_file("res://assets/vehicles/"+file+".webp")
	if img==null or img.is_empty(): return null
	img.generate_mipmaps()
	skies[file] = ImageTexture.create_from_image(img)
	return skies[file]

static func init():
	if ready: return
	ready = true
	var day := panorama("day")
	var evening := panorama("night")
	if not day or not evening: return
	for i in 3:
		var layer := ShaderMaterial.new()
		layer.shader = FILM
		layer.render_priority = -2 if i!=1 else 0
		layer.set_shader_parameter("kind",i)
		layer.set_shader_parameter("sky_day",day)
		layer.set_shader_parameter("sky_night",evening)
		layer.set_shader_parameter("darkness",dark)
		layer.set_shader_parameter("rain",wet)
		layers.append(layer)

static func weather(light: float,rain: float):
	if is_equal_approx(dark,light) and is_equal_approx(wet,rain): return
	dark = light
	wet = rain
	for layer in layers:
		layer.set_shader_parameter("darkness",light)
		layer.set_shader_parameter("rain",rain)

static func install(scene: Node):
	if DisplayServer.get_name()!="headless" or "--inspect-art" in OS.get_cmdline_user_args():
		preload("res://jobs/vehicle_shadows.gd").install(scene)
	if DisplayServer.get_name()=="headless": return
	init()
	if layers.is_empty(): return
	for obj in scene.find_children("*","MeshInstance3D",true,false):
		var mesh: Mesh = obj.mesh
		if not mesh: continue
		for i in mesh.get_surface_count():
			var mat = mesh.surface_get_material(i)
			if not (mat is BaseMaterial3D): continue
			match mat.resource_name:
				"enamel","paint_teal":
					if not mat.next_pass: mat.next_pass = layers[0]
				"glass":
					if not mat.albedo_texture: obj.set_surface_override_material(i,layers[1])
				"machined","chrome":
					if not mat.next_pass and mesh.get_aabb().get_longest_axis_size()>=.72:
						mat.next_pass = layers[2]
