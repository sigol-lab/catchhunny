extends "res://home/collection.gd"
## Small objects share the rounded furniture meshes, glass and pigments.
## All coordinates are local metres, with the bottom at y=0 and front at +Z.
const Layout = preload("res://home/layout.gd")
const Clock = preload("res://village/calendar.gd")
const Fire = preload("res://jobs/firelight.gd")
const ROSE := "ec827d"
const OLIVE := "65905b"
const FROST := "d8eef3"
const NAVY := "2c5069"
const PURPLE := "a395c7"
const MAPLE := "dc9a53"
const LATTE := "ce9669"
const SEAFOAM := "88c6b4"
const COCOA := "63402e"
const ORANGE := "f39739"
const PEAR := "add06a"
const PINK := "f7cfc4"
const GRAPE := "6d6296"
const Living = preload("res://home/living.gd")
const Surfaces = preload("res://village/surfaces.gd")
static var finish: ShaderMaterial
var packed := false
var current_id := -1

func init(game):
	super.init(game)
	packed = game.field_art.enabled
	if packed and not finish:
		finish = ShaderMaterial.new()
		finish.shader = preload("res://village/keepsake.gdshader")
		finish.set_shader_parameter("grain",Surfaces.noise_texture())
		finish.set_shader_parameter("wood",Surfaces.Maps.tile("timber"))

# Opaque per-instance colour has a spare component. Reuse it to shade
# different parts inside a single draw without splitting the batch.
func tone(hex: String) -> Color:
	var ink := super.tone(hex)
	if not packed: return ink
	if hex in [WOOD,"734535",DARK,MAPLE,LATTE,COCOA,BEAM,CLAY]: ink.a = .09
	elif hex in [BRASS,IRON,"b8cfd2","b2bdb7","44585d"]: ink.a = .52
	elif current_id in [81,82,83,84,85,86,87,88,89,90] and hex!=fabric: ink.a = .7
	elif current_id in [74,76,78,91,92,93,96,97,98,102,103,106,107,108,110] or hex in [LINEN,BLUSH]: ink.a = .31
	else: ink.a = .94
	return ink

func compile(parent: Node3D,chunk:=false,override: Material=null,span:=TILE,small:=false) -> int:
	var first := parent.get_child_count()
	var total := super.compile(parent,chunk,override,span,small)
	if packed:
		for j in range(first,parent.get_child_count()):
			var piece := parent.get_child(j) as MultiMeshInstance3D
			if piece and piece.material_override==plain: piece.material_override = finish
	return total

static var glass: StandardMaterial3D

# A room may contain hundreds of copies of the same souvenir. Only
# share the immutable draw data of static, painted shapes. Each copy
# still has its own body. Lights, motion, glass and labels are built
# normally whenever the artist added any non-batch node.
var still_shapes := {}

func create(target: Node3D,k: int,tint: String):
	var key := str(k,"/",tint)
	if still_shapes.has(key):
		for part in still_shapes[key]:
			var draw := MultiMeshInstance3D.new()
			draw.multimesh = part[0]
			draw.material_override = part[1]
			draw.cast_shadow = part[2]
			target.add_child(draw)
		return
	var first := target.get_child_count()
	root = target
	current_id = k
	base = Transform3D.IDENTITY
	fabric = tint if tint else Layout.EXTRAS[k-20][3]
	sculpt(k)
	if pieces:
		compile(root)
	root = null
	if not packed: return
	var batches := []
	for i in range(first,target.get_child_count()):
		var draw := target.get_child(i) as MultiMeshInstance3D
		if not draw or draw.get_child_count() or draw.transform!=Transform3D.IDENTITY or draw.visibility_range_end>0.: return
		batches.append([draw.multimesh,draw.material_override,draw.cast_shadow])
	if not batches.is_empty(): still_shapes[key] = batches

func sculpt(_kind: int):
	pass

func rod(a: Vector3,b0: Vector3,width: float,tint: String):
	var d := b0-a
	pieces.append([DRUM,base*Transform3D(Basis(Quaternion(Y,d.normalized())).scaled_local(Vector3(width,d.length(),width)),(a+b0)*.5),tone(tint)])

func hoop(pos: Vector3,w: float,h: float,d: float,tint: String,angles:=Vector3.ZERO):
	part(RING,pos,Vector3(w,h,d),tint,angles)

func glassware(pos: Vector3,dims: Vector3,sphere:=true,tilt:=0.):
	if not glass:
		glass = StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color("b1ecf52d")
		glass.roughness = .16
		glass.metallic = .11
		glass.rim_enabled = true
		glass.rim = .69
		glass.rim_tint = .24
	var panel := MeshInstance3D.new()
	panel.mesh = shapes[BALL if sphere else ROUND]
	panel.material_override = Living.cabinet() if packed else glass
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(panel)
	panel.position = pos
	panel.rotation.z = tilt
	panel.scale = dims

func heart(at: Vector3,size: float,t: String):
	for side in [-1.,1.]:
		o(at+X*(side*size*.172),size*.523,size*.883,size*.249,t,Z*(-side*.607))

func grin(at: Vector3,size: float):
	for side in [-1.,1.]:
		dot(at+X*side*size*.259,size*.117,BLACK)
		dot(at+X*side*size*.271+Y*size*.019+Z*size*.048,size*.033,CREAM)
		o(at+X*side*size*.361-Y*size*.115,size*.195,size*.087,size*.038,ROSE)
		o(at+X*side*size*.044-Y*size*.136,size*.113,size*.027,size*.037,INK,Z*(side*.37))

func blossom(p: Vector3,r: float,hue: String,mid:=HONEY,face:=0.,petals:=6):
	for i in petals:
		var a := TAU*i/petals
		o(p+Vector3(cos(a),sin(a),0).rotated(X,face)*r*.587,r*.917,r*.589,r*.412,hue,Vector3(face,0,a))
	dot(p+Z.rotated(X,face)*r*.213,.801*r,mid)

func saucer(p: Vector3,w: float,hue: String):
	c(p+Y*.019,w*.691,.038,hue)
	c(p+Y*.043,w*.991,.052,hue,Vector3.ZERO,WEDGE)
	c(p+Y*.068,w*.93,.012,LINEN)
	c(p+Y*.07,w*.75,.014,CREAM)

func mini_mug(p: Vector3,d: float,hue: String,side:=1.,drink:=true):
	c(p+Y*d*.471,d*.954,d*.923,hue)
	hoop(p+X*d*.52*side+Y*d*.508,d*.608,d*.458,d*.623,hue,X*PI*.5)
	c(p+Y*d*.928,d,.077*d,CREAM)
	c(p+Y*d*.974,d*.829,d*.019,COCOA if drink else "c9ada0")

func pot(at: Vector3,w: float,h: float,hue: String):
	c(at+Y*h*.46,w*.95,h*.916,hue,Vector3.ZERO,WEDGE)
	c(at+Y*h*.889,w,h*.208,hue)
	c(at+Y*h*.816,w*1.01,h*.054,LINEN)
	c(at+Y*h*.974,w*.839,h*.052,COCOA)

func leaf(a: Vector3,b0: Vector3,w: float,hue: String):
	var diff := b0-a
	pieces.append([BALL,base*Transform3D(Basis(Quaternion(Y,diff.normalized())).scaled_local(Vector3(w,diff.length(),w*.39)),(a+b0)*.5),tone(hue)])

static func pose_prop(node: Node3D,k: int,clock):
	var t: float = clock.seconds
	match k:
		72:
			var h: float = 6.+12.*(clock.offset()/Clock.DAY if not clock.night() else 1.+(clock.offset()-Clock.DAY)/Clock.NIGHT)
			node.rotation.z = -TAU*fposmod(h,1.)
			node.get_parent().get_node("Hour").rotation.z = -TAU*h/12.
		75: node.rotation.y = fposmod(.231*t,TAU)
		79:
			var day: int = floori(t/Clock.PERIOD)
			if not node.has_meta("day") or node.get_meta("day")!=day:
				node.set_meta("day",day)
				var label: Label3D = node as Label3D
				label.text = clock.date_text().get_slice("  ",1) if day>=365 else clock.date_text()
		94:
			node.position.y = .386+.041*sin(1.77*t)
			node.rotation.y = fposmod(.751*t,TAU)
		95: node.rotation.y = fposmod(.634*t,TAU)
