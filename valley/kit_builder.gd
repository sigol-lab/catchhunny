extends RefCounted
## One independent collision object per installed piece. Joints carry real
## collision geometry so a moving sash, shutter or drawer opens the same way
## on both machines. Geometry is expressed in the local frame of the plan.
const K = preload("res://valley/build_kit.gd")
const S = preload("res://valley/shape.gd")
const WALK = preload("res://jobs/footing.gd").DECK
const SALT := "f3e6ca"
const CREAM := "e3d3a8"
const BRASS := "d2a65a"
const GOLD := "efa43d"
const MOSS := "658650"
const VINE := "456348"
const TEA := "407a74"
const TURQ := "409793"
const SKY := "a5c7cf"
const COPPER := "ba6e46"
const PETAL := "dd8b7c"
const RED := "ad4c3f"
const WOOD := "b27a4e"
const NUT := "774734"
const SLATE := "485965"
const STEEL := "849599"
const DARK := "343944"
const BLACK := "262934"
const LAMP := "ffe4a0"
const COLD := "b3e0ed"
const STEPS := 14
var g
var root: Node3D
var node: Node3D
var body: StaticBody3D
var rec: Dictionary
var row: Array
var id: int
var k: int
var ink: String
var lvl: int
var w: float
var d: float
var h: float
var preview := false
var rand0 := RandomNumberGenerator.new()
static var panes := {}

func start(game,where: Node3D,data: Array,ghost:=false) -> Dictionary:
	g = game
	row = data
	id = row[K.ID]
	k = row[K.MODEL]
	lvl = row[K.FLOOR]
	preview = ghost
	var size := K.span(row)
	w = size.x
	d = size.z
	h = size.y
	ink = K.paint(row)
	rand0.seed = 18309+k
	root = game.group(where)
	root.transform = K.transform(row)
	root.name = "WorkshopPreview" if ghost else "Design_%d"%id
	body = S.fixed(root,Vector3.ZERO,0 if ghost else 1)
	body.set_meta("studio",id)
	node = root
	rec = {"root":root,"static":body,"row":row,"id":id,"kind":k,"level":lvl,"joints":[],"lamps":[],"moving":[],"deck":null,"cart":null,"cable":null,"hook":null,"bathe":0.,"bulb":null,"target":0.,"pose":.0,"tone":ink}
	build()
	if not ghost:
		g.batch_props(root)
		for arm in rec.joints: g.batch_props(arm.node)
		for a in rec.moving: g.batch_props(a)
		g.detail_ranges(root)
	return rec

func build():
	pass

func box(v: Vector3,size: Vector3,c: String,rad:=.021,angle:=Vector3.ZERO):
	var n = g.box(node,v,size.max(Vector3.ONE*.006),c,minf(rad,minf(size.x,minf(size.y,size.z))*.48))
	n.rotation = angle
	return n

func ball(v: Vector3,size: Vector3,c: String,segments:=14):
	return g.ball(node,v,size,c,segments)

func cylinder(v: Vector3,r: float,length: float,c: String,axis:=1):
	var part = g.cylinder(node,v,r,length,c)
	if axis==0: part.rotation.z = PI*.5
	if axis==2: part.rotation.x = PI*.5
	return part

func metal(v: Vector3,size: Vector3,c:=STEEL,rad:=.021,angle:=Vector3.ZERO):
	var n = box(v,size,c,rad,angle)
	return S.surface(g,n,c,.5,.39) if not preview else n

func pane(v: Vector3,size: Vector3,c:=SKY):
	var n = box(v,size,c,.016)
	if preview: return n
	if not panes.has(c):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(c,.305)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.metallic = .36
		mat.roughness = .109
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		panes[c] = mat
	n.material_override = panes[c]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func plank(a: Vector3,b: Vector3,width: float,c: String,thick:=.0):
	return S.beam(g,node,a,b,width,c,thick)

func bulk(v: Vector3,size: Vector3,t: String,r:=.022,rot:=Vector3.ZERO):
	var plank0 = box(v,size,t,r,rot)
	if not preview: S.shape(node if node is CollisionObject3D else body,v,size.max(Vector3.ONE*.017),rot)
	return plank0

func collide(v: Vector3,size: Vector3,rot:=Vector3.ZERO):
	if preview: return
	S.shape(node if node is CollisionObject3D else body,v,size,rot)

func light(v: Vector3,reach:=4.66,tint:=LAMP,energy:=1.247):
	if preview: return
	var l := S.light(node,v,reach,tint,energy)
	l.distance_fade_begin = 9.684
	l.distance_fade_length = 6.87
	rec.lamps.append(l)

func hinge(v: Vector3,slide:=Vector3.ZERO,rotation0:=Vector3.ZERO):
	node = S.fixed(root,v,0 if preview else 1)
	node.set_meta("studio",id)
	rec.joints.append({"node":node,"pos":v,"move":slide,"angle":rotation0})
	return node

func pivot(v: Vector3):
	node = g.group(root,v)
	rec.moving.append(node)
	return node

func leaves(v: Vector3,r: float,count:=9,bloom:=false):
	for i in count:
		var a := i*2.3996
		var leaf := v+Vector3(sin(a)*.351,.21*sin(i*1.27)+.17,cos(a)*.332)*r
		var petal = ball(leaf,Vector3(.493,.94,.461)*r,VINE if i%3==0 else MOSS,11)
		petal.rotation = Vector3(.695*cos(a),a,.611*sin(a))
		if bloom and i%2==1:
			ball(leaf+Vector3.UP*(r*.37),Vector3(.47,.376,.47)*r,PETAL if i%3 else GOLD,11)

func knob(v: Vector3,r:=.052):
	cylinder(v,r,.083,BRASS,2)
	ball(v+Vector3.BACK*.056,Vector3.ONE*r*1.618,BRASS,10)

func frame(v: Vector3,sx: float,sy: float,sz: float,col: String,thick:=.061):
	for a in [-1.,1.]:
		box(v+Vector3.RIGHT*(sx-thick)*.5*a,Vector3(thick,sy,sz),col)
		box(v+Vector3.UP*(sy-thick)*.5*a,Vector3(sx-.8*thick,thick,sz),col)

func feet(width: float,height: float,depth: float,c: String,thick:=.087,splay:=.0,at:=Vector3.ZERO):
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var v := at+Vector3(x*(width-thick)*.5,height*.5,z*(depth-thick)*.5)
			box(v,Vector3(thick,height,thick),c,.027,Vector3(-splay*z,.0,splay*x))

func trunk(center: Vector3,size: Vector3,c: String,partitions:=0):
	var bg := NUT if c!=NUT else SLATE
	box(center-Vector3.BACK*size.z*.455,Vector3(size.x-.063,size.y-.032,size.z*.08),bg,.016)
	for a in [-1.,1.]:
		box(center+Vector3.UP*(size.y-.058)*.5*a,Vector3(size.x,.069,size.z),c)
		box(center+Vector3.RIGHT*(size.x-.05)*.5*a,Vector3(.064,size.y-.044,size.z),c)
	for j in partitions: box(center+Vector3.UP*size.y*((j+1.)/(partitions+1.)-.5),Vector3(size.x-.06,.042,size.z-.037),CREAM,.011)

func stand(width: float,height: float,depth: float,c: String,legs:=NUT,pad:=.093):
	feet(width*.863,height-.034,depth*.842,legs,.087)
	box(Vector3.UP*(height-pad*.5),Vector3(width,pad,depth),c,.037)
	box(Vector3.UP*(height-pad-.068),Vector3(width*.849,.142,depth*.824),legs,.028)

func ring(v: Vector3,r: float,c: String,axis:=1,band:=.043):
	var ob := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(.011,r-band)
	mesh.outer_radius = r
	mesh.rings = 24
	mesh.ring_segments = 8
	ob.mesh = mesh
	node.add_child(ob)
	ob.position = v
	S.surface(g,ob,c,.335,.435)
	if axis==0: ob.rotation.z = PI*.5
	elif axis==2: ob.rotation.x = PI*.5
	return ob
