extends RefCounted
## The rig owns all pivots. These are shared rigid render meshes only.
const SOURCE := "res://assets/vehicles/fittings.glb"
static var parts: Dictionary = {}
static var attempted := false

static func load_once():
	if attempted: return
	attempted = true
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if not FileAccess.file_exists(SOURCE) or doc.append_from_file(SOURCE,state)!=OK:
		return
	var scene := doc.generate_scene(state)
	if not scene: return
	preload("res://jobs/coach_finish.gd").install(scene)
	for part in scene.find_children("*","MeshInstance3D",true,false):
		parts[String(part.name)] = part.mesh
	scene.free()

static func attach(parent: Node3D,key: String,offset:=Vector3.ZERO) -> MeshInstance3D:
	load_once()
	if not parts.has(key): return null
	var obj := MeshInstance3D.new()
	obj.name = key
	obj.mesh = parts[key]
	obj.position = offset
	if key not in ["cylinder","rod","pulley"]:
		obj.visibility_range_end = 42.0
		obj.visibility_range_end_margin = 3.
	parent.add_child(obj)
	return obj
