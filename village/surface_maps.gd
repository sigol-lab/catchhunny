extends RefCounted
## Data textures are read once from the portable game. No editor import,
## per-instance image generation or color conversion of packed slope values.
const ROOT := "res://assets/village/"
static var cache := {}

static func tile(key: String) -> Texture2D:
	if not cache.has(key):
		var img := Image.load_from_file(ROOT+key+(".webp" if key=="rooms" else ".png"))
		if img==null or img.is_empty():
			push_error("Missing village material "+key)
			return null
		img.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(img)
	return cache[key]

static func sky(mat: ShaderMaterial):
	const Coating = preload("res://jobs/coach_finish.gd")
	mat.set_shader_parameter("sky_day",Coating.panorama("day"))
	mat.set_shader_parameter("sky_night",Coating.panorama("night"))

static func pavement(mat: ShaderMaterial):
	mat.set_shader_parameter("crushed",tile("macadam"))
	mat.set_shader_parameter("mineral",tile("render"))
