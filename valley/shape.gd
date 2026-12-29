extends RefCounted
## Helpers for the local builders. Scenery contains the origin shift.
static func fixed(parent: Node3D,pos:=Vector3.ZERO,layer:=1) -> StaticBody3D:
	var n := StaticBody3D.new()
	n.collision_layer = layer
	n.collision_mask = 0
	n.disable_mode = CollisionObject3D.DISABLE_MODE_REMOVE
	n.position = pos
	parent.add_child(n)
	return n

static func part(g,parent: Node3D,at: Vector3,size: Vector3,paint: String,rad:=.032,rot:=Vector3.ZERO):
	var ob = g.box(parent,at,size,paint,rad)
	ob.rotation = rot
	if parent is CollisionObject3D: g.solid(parent,at,size).rotation = rot
	return ob

static func shape(body: CollisionObject3D,at: Vector3,size: Vector3,angle:=Vector3.ZERO) -> CollisionShape3D:
	var hull := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hull.shape = box
	hull.position = at
	hull.rotation = angle
	body.add_child(hull)
	return hull

static func beam(g,parent: Node3D,a: Vector3,b: Vector3,width: float,color: String,h:=0.):
	var delta := b-a
	if delta.length_squared()<.00001: return
	var rod = g.box(parent,(a+b)*.5,Vector3(width,width if h<=0 else h,delta.length()),color,width*.17)
	rod.basis = Basis(Quaternion(Vector3.BACK,delta.normalized()))
	return rod

static func plaque(s,parent: Node3D,at: Vector3,title: String,w: float,h: float,color: String,angle:=0.) -> Node3D:
	var sign0 = s.group(at,parent)
	sign0.rotation.y = angle
	s.box(sign0,Vector3.ZERO,Vector3(w+.12,h+.12,.1),"e9cd97",.054)
	s.box(sign0,Vector3(0,0,.035),Vector3(w,h,.1),color,.042)
	for side in [-1,1]:
		s.orb(sign0,Vector3(side*(w*.5-.097),0,.088),Vector3(.042,.042,.02),"ebbe6d")
	var t = s.sign_at(sign0,Vector3(0,0,.102),title,color,minf(h/75.,(w-.37)/(maxi(2,title.length())*44.)))
	t.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	t.double_sided = false
	t.visibility_range_end = 64.
	return sign0

static func pad(s,parent: Node3D,mid: Vector3,w: float,d: float,base: String,trim: String,finish:=-1) -> Node3D:
	var n = s.group(mid,parent)
	var slab = s.box(n,Vector3(0,.023,0),Vector3(w,.049,d),base,.01)
	if finish>=0: patina(s.game,slab,base,finish)
	for a in [-1.,1.]:
		s.box(n,Vector3(0,.055,(d-.25)*.5*a),Vector3(w-.18,.016,.074),trim,.002)
		s.box(n,Vector3((w-.25)*.5*a,.055,0),Vector3(.074,.016,d-.18),trim,.002)
	return n

static func drop(n):
	if is_instance_valid(n) and not n.is_queued_for_deletion():
		n.process_mode = Node.PROCESS_MODE_DISABLED
		n.hide()
		n.queue_free()

# Body registration can lag a pair of commands in one physics step.
# Test logical boxes directly along the four horizontal separating axes.
static func overlap(a: Vector3,size: Vector3,yaw: float,b: Vector3,span: Vector3,turn: float,slop:=0.) -> bool:
	if absf(a.y-b.y)>=(size.y+span.y)*.5+slop: return false
	var v := Vector2(b.x-a.x,b.z-a.z)
	var x := Vector2.RIGHT.rotated(-yaw)
	var y := x.orthogonal()
	var s := Vector2.RIGHT.rotated(-turn)
	var t := s.orthogonal()
	for ax: Vector2 in [x,y,s,t]:
		var total := absf(ax.dot(x))*size.x+absf(ax.dot(y))*size.z+absf(ax.dot(s))*span.x+absf(ax.dot(t))*span.z
		if absf(v.dot(ax))>=total*.5+slop: return false
	return true

# New timber, exposed brass and enamel use shared finishes, without
# mutating materials held by the rest of the scene.
static func surface(g,n: MeshInstance3D,tone: String,metal:=.0,rough:=.59):
	var key := tone+"@v%03d-%03d"%[roundi(metal*100),roundi(rough*100)]
	if not g.mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tone)
		mat.metallic = metal
		mat.roughness = rough
		g.mats[key] = mat
	n.material_override = g.mats[key]
	return n

static func light(parent: Node3D,at: Vector3,reach: float,hex: String,power: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	parent.add_child(l)
	l.position = at
	l.omni_range = reach
	l.light_energy = power
	l.light_color = Color(hex)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 19.
	l.distance_fade_length = 10.
	l.shadow_enabled = false
	return l

# Locally projected finishes survive origin changes, individual shop
# rotations and MultiMesh batching. One material per finish and dye.
static func patina(g,n: MeshInstance3D,tone: String,finish:=3,axis:=1):
	if DisplayServer.get_name()=="headless": return n
	var key := tone+"@work%d/%d"%[finish,axis]
	if not g.mats.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://valley/groundwear.gdshader")
		mat.set_shader_parameter("grain",preload("res://village/surfaces.gd").noise_texture())
		mat.set_shader_parameter("pigment",Color(tone))
		mat.set_shader_parameter("material",finish)
		mat.set_shader_parameter("projection",axis)
		g.mats[key] = mat
	n.material_override = g.mats[key]
	return n
