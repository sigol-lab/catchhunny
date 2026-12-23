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
static var glass: StandardMaterial3D

func create(target: Node3D,k: int,tint: String):
	root = target
	base = Transform3D.IDENTITY
	fabric = tint if tint else Layout.EXTRAS[k-20][3]
	sculpt(k)
	if pieces:
		compile(root)
	root = null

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
	panel.material_override = glass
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
