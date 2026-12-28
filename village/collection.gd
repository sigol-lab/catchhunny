extends RefCounted
## Original art in ordinary glTF 2 files. The baker writes unstrided float
## views and 32-bit triangle indices in coarse-to-fine order. Read them in
## bulk to avoid spawning or parsing a scene for each roadside object.
const Surfaces = preload("res://village/surfaces.gd")
const ROOT := "res://assets/village/"
const SHADER = preload("res://village/finish.gdshader")
const SHELTER = preload("res://village/shelter.gdshader")
static var cache := {}
static var source := {}
static var finish: ShaderMaterial
static var dyes := {}
const FROSTED := "~snow"
static var night := 0.
static var wet := 0.
static var snow := 0.
static var quarter := 2

static func calendar(n: int):
	if quarter==n: return
	quarter = n
	if finish: finish.set_shader_parameter("quarter",n)
	for mat in dyes.values(): mat.set_shader_parameter("quarter",n)

static func weather(light: float,rain: float,frost: float):
	if is_equal_approx(light,night) and is_equal_approx(rain,wet) and is_equal_approx(frost,snow): return
	preload("res://jobs/coach_finish.gd").weather(light,rain)
	night = light
	wet = rain
	snow = frost
	if finish:
		finish.set_shader_parameter("night",light)
		finish.set_shader_parameter("wet",rain)
		finish.set_shader_parameter("snow",frost)
	for mat in dyes.values():
		mat.set_shader_parameter("night",light)
		mat.set_shader_parameter("wet",rain)
		mat.set_shader_parameter("snow",frost)

static func sightline(eye: Vector3,target: Vector3):
	if DisplayServer.get_name()=="headless": return
	RenderingServer.global_shader_parameter_set(&"hunny_sight",Vector4(eye.x,eye.y,eye.z,eye.distance_to(target)))

# Cut only foreground scenery. Furniture, people, cars and cargo should
# remain solid even if they come between the player and the camera.
static func tall(category: String,key: String) -> bool:
	return category in ["trees","houses"] or key in [
		"trailing_ivy","topiary","privet","ribbon_wreath","porch_bracket",
		"hanging_board","yard_linen_0","yard_linen_1","yard_linen_2",
		"wind_house","sunshade","post_light","twin_light","lantern","paper_lantern"
	]

static func shelter() -> ShaderMaterial:
	if not dyes.has("~shelter"): dyes["~shelter"] = coating(SHELTER)
	return dyes["~shelter"]

static func front(index: int) -> ShaderMaterial:
	var key := "~front"+str(index)
	if not dyes.has(key): dyes[key] = shelter().duplicate()
	return dyes[key]

static func dyed(color: String,high:=false) -> ShaderMaterial:
	var key := "~high"+color if high else color
	if not dyes.has(key):
		var mat: ShaderMaterial = (shelter() if high else material()).duplicate()
		if color==FROSTED:
			# Snow on the mountain sets stays through a change of season.
			# Other uniforms continue to follow the same light and weather.
			mat.set_shader_parameter("alpine",true)
		else:
			# @ is coachwork, # is a furniture finish, % is an earned seat cover.
			var pigment := color.substr(1) if color.left(1) in ["@","#","%"] else color
			mat.set_shader_parameter("accent",Color(pigment))
			mat.set_shader_parameter("fabric",2 if color.begins_with("%") else 1 if color.begins_with("#") else 0)
			mat.set_shader_parameter("coach",color.begins_with("@"))
		dyes[key] = mat
	return dyes[key]

static var seen := {}
var placed := {}
var groups := {}
var skipped := 0
var enabled := DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("--inspect-art")

static func material() -> ShaderMaterial:
	if not finish: finish = coating(SHADER)
	return finish

static func coating(program: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = program
	mat.set_shader_parameter("night",night)
	mat.set_shader_parameter("wet",wet)
	mat.set_shader_parameter("snow",snow)
	mat.set_shader_parameter("quarter",quarter)
	mat.set_shader_parameter("grain",Surfaces.noise_texture())
	for key in ["timber","trunk","crown","render"]:
		mat.set_shader_parameter("tile_"+key,Surfaces.Maps.tile(key))
	mat.set_shader_parameter("rooms",Surfaces.Maps.tile("rooms"))
	Surfaces.Maps.sky(mat)
	return mat

static func view(doc: Dictionary,bytes: PackedByteArray,id: int) -> PackedByteArray:
	var info: Dictionary = doc.bufferViews[int(doc.accessors[id].bufferView)]
	var base := int(info.byteOffset)
	return bytes.slice(base,base+int(info.byteLength))

static func read_group(category: String) -> bool:
	if seen.has(category): return seen[category]
	seen[category] = false
	var root := ("res://assets/"+category+"/") if category in ["moving","homestead","outfits","neighbours","living"] else ROOT
	var f := FileAccess.open(root+category+".glb",FileAccess.READ)
	if not f or f.get_32()!=0x46546c67 or f.get_32()!=2 or f.get_32()!=f.get_length():
		return false
	var length := f.get_32()
	if f.get_32()!=0x4e4f534a or length>f.get_length()-28: return false
	var doc = JSON.parse_string(f.get_buffer(length).get_string_from_utf8())
	if not doc is Dictionary or not doc.has("asset") or doc.asset.get("generator")!="Catch hunny / mainstreet 1":
		return false
	length = f.get_32()
	if f.get_32()!=0x004e4942 or length!=f.get_length()-f.get_position(): return false
	var bytes := f.get_buffer(length)
	f.close()
	var pending := {}
	for obj in doc.meshes:
		var spec: Dictionary = obj.primitives[0]
		var a: Dictionary = spec.attributes
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = view(doc,bytes,int(a.POSITION)).to_vector3_array()
		data[Mesh.ARRAY_NORMAL] = view(doc,bytes,int(a.NORMAL)).to_vector3_array()
		data[Mesh.ARRAY_TEX_UV] = view(doc,bytes,int(a.TEXCOORD_0)).to_vector2_array()
		if a.has("TEXCOORD_1"):
			data[Mesh.ARRAY_TEX_UV2] = view(doc,bytes,int(a.TEXCOORD_1)).to_vector2_array()
		data[Mesh.ARRAY_COLOR] = view(doc,bytes,int(a.COLOR_0)).to_color_array()
		var faces := view(doc,bytes,int(spec.indices)).to_int32_array()
		# glTF is CCW, Godot is CW. Reverse once and take suffixes for LOD.
		faces.reverse()
		data[Mesh.ARRAY_INDEX] = faces
		var mesh := ArrayMesh.new()
		var lods := {}
		var middle := int(obj.extras.middle)
		var far := int(obj.extras.distant)
		var scale := 1. if category in ["houses","trees","public","lanes","traffic"] else .59
		if middle>0 and middle<faces.size(): lods[.029*scale] = faces.slice(faces.size()-middle)
		if far>0 and far<middle: lods[.086*scale] = faces.slice(faces.size()-far)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
		if category!="outfits": mesh.surface_set_material(0,shelter() if tall(category,obj.name) else material())
		mesh.resource_name = obj.name
		pending[obj.name] = mesh
		source[obj.name] = category
	cache.merge(pending)
	seen[category] = true
	return true

static func shape(category: String,key: String) -> ArrayMesh:
	if not read_group(category) or not cache.has(key) or source[key]!=category: return null
	return cache[key]

func stamp(parent: Node3D,category: String,key: String,pose: Transform3D,end: float,shadow:=true,batch:=false,dye:="") -> bool:
	if not enabled: return false
	var mesh := shape(category,key)
	if not mesh:
		skipped += 1
		return false
	placed[key] = int(placed.get(key,0))+1
	if batch:
		var cell := Vector2i(floori(pose.origin.x/38.),floori(pose.origin.z/38.))
		var tag := [key,cell,parent.get_instance_id(),end,shadow,dye]
		if not groups.has(tag): groups[tag] = [parent,[]]
		groups[tag][1].append(pose)
		return true
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.transform = pose
	if dye!="": instance.material_override = dyed(dye,tall(category,key))
	add(parent,instance,end,shadow,key)
	return true

func add(parent: Node3D,instance: GeometryInstance3D,end: float,shadow: bool,key: String):
	instance.name = "Village_"+key
	instance.visibility_range_end = end
	instance.visibility_range_end_margin = minf(9.,end*.082)
	if not shadow: instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func flush():
	for tag in groups:
		var group: Array = groups[tag]
		var poses: Array = group[1]
		var instance := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cache[tag[0]]
		mm.instance_count = poses.size()
		for i in poses.size(): mm.set_instance_transform(i,poses[i])
		instance.multimesh = mm
		if tag[5]!="": instance.material_override = dyed(tag[5],tall(source[tag[0]],tag[0]))
		add(group[0],instance,tag[3]+15.,tag[4],tag[0])
	groups.clear()
