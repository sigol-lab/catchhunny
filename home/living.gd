extends RefCounted
## IDs, sell prices, placement boxes and pivots stay in home/layout.gd.
## Keep the older shapes as the lightweight fallback on a headless server.
const Catalog = preload("res://village/collection.gd")
const Fire = preload("res://jobs/firelight.gd")
const MODELS := ["breeze","veil","peach","mantle","meadow","moon","lagoon","weave","basin","enamel",
	"press","buns","gram","upright","folk","palette","arc","tower","treadle","porch"]
const MOVING := {
	47:["Fish","fish",Vector3(0,1.126,0)],
	53:["Vinyl","vinyl",Vector3(-.304,.951,0)],
	60:["Swing","swing",Vector3(0,2.157,0)]}
static var glaze: ShaderMaterial
static var glass: BoxMesh

static func cabinet() -> ShaderMaterial:
	if not glaze:
		glaze = ShaderMaterial.new()
		glaze.shader = preload("res://village/clearcoat.gdshader")
	return glaze

static func screen(root: Node3D,at: Vector3,dims: Vector3):
	if not glass:
		glass = BoxMesh.new()
		glass.size = Vector3.ONE
	var pane := MeshInstance3D.new()
	pane.mesh = glass
	pane.material_override = cabinet()
	pane.position = at
	pane.scale = dims
	pane.name = "Glass"
	pane.visibility_range_end = 14.
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)

static func furnish(g,root: Node3D,k: int,ink: String) -> bool:
	if not g.field_art.enabled: return false
	var mask := "#"+ink if ink else ""
	if not g.field_art.stamp(root,"living","room_"+MODELS[k-41],Transform3D.IDENTITY,76.,true,false,mask):
		return false
	if MOVING.has(k):
		var row: Array = MOVING[k]
		var pivot := Node3D.new()
		pivot.name = row[0]
		pivot.position = row[2]
		root.add_child(pivot)
		g.field_art.stamp(pivot,"living","room_"+row[1],Transform3D.IDENTITY,53.,true,false,mask if k==60 else "")
	match k:
		44:
			var flame := Fire.new()
			flame.name = "Embers"
			flame.ignite(root,Vector3(0,.397,.171),.869,.731,1.714,true)
		47: screen(root,Vector3(.0,1.117,.0),Vector3(1.773,.737,.604))
		52: screen(root,Vector3(0,1.225,.308),Vector3(1.481,.796,.018))
	return true
