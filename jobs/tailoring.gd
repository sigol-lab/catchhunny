extends RefCounted
## Hand-finished details for the original work suit. One indexed mesh per
## moving part, built once, shared by both dolls and every changing room.
const CREAM := Color("fff1c9")
const BRASS := Color("ed9c3e")
const LEATHER := Color("773f2e")
const SHADE := Color("422e38")
static var parts := {}
static var surface: StandardMaterial3D
var st := SurfaceTool.new()

# Parallel rings share vertices, so tiny cords have smooth silhouettes.
func cord(path: PackedVector3Array,r: float,c: Color,sides:=6):
	var prev := Vector3.ZERO
	var tangent := Vector3.ZERO
	for i in path.size():
		var travel := (path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		var axis := travel.cross(Vector3.UP if absf(travel.y)<.94 else Vector3.RIGHT).normalized()
		if i:
			axis = (tangent-travel*tangent.dot(travel)).normalized()
			for j in sides:
				var a := j*TAU/sides
				var b := (j+1)*TAU/sides
				var x := tangent.rotated(prev,a)
				var y := tangent.rotated(prev,b)
				var z := axis.rotated(travel,b)
				var w := axis.rotated(travel,a)
				var norms := [x,y,z,z,w,x]
				for q in 6:
					var k: Vector3 = norms[q]
					st.set_normal(k)
					st.set_color(c)
					st.add_vertex(path[i-1 if q<2 or q==5 else i]+k*r)
		prev = travel
		tangent = axis

func stitch(a: Vector3,b: Vector3,n: int,r:=.003,c:=CREAM):
	for i in n:
		cord([a.lerp(b,(i+.09)/n),a.lerp(b,(i+.77)/n)],r,c,4)

func hood():
	# A double seam follows the crown down to the nape.
	for s in [-1.,1.]:
		var path := PackedVector3Array()
		for i in 51:
			var a := lerpf(-.9,2.58,i/50.)
			var v := Vector3(.18*s,.985*cos(a),-.985*sin(a))*.501
			path.append(v)
		cord(path,.0028,Color("64575c"),4)
		for i in range(0,50,2):
			cord([path[i]+Vector3(.01*s,0,0),path[i+1]+Vector3(.01*s,0,0)],.0029,CREAM,4)

func pocket():
	var tape := PackedVector3Array()
	for i in 15:
		var a := i*PI/14.
		tape.append(Vector3(cos(a)*.15,.059-.156*sin(a),.0505))
	cord(tape,.006,LEATHER)
	for i in range(1,14,2):
		cord([tape[i]*.91+Vector3.BACK*.005,tape[i+1]*.91+Vector3.BACK*.005],.0038,CREAM,4)
	for s in [-1.,1.]:
		var p := Vector3(s*.131,.035,.049)
		cord([p,p+Vector3.BACK*.009],.012,BRASS,8)
		stitch(Vector3(.148*s,.035,.051),Vector3(.148*s,.091,.051),3)

func satchel():
	for s in [-1.,1.]:
		var a := Vector3(.166*s,-.094,-.079)
		cord([Vector3(.207*s,.11,-.067),a+Vector3(0,.007,-.003),a+Vector3(-s*.019,-.037,.003),Vector3(s*.106,-.154,-.07),Vector3(0,-.154,-.07)],.009,LEATHER)
		stitch(Vector3(.159*s,.045,-.081),Vector3(.159*s,-.117,-.081),7)
		stitch(Vector3(.14*s,-.136,-.079),Vector3(0,-.136,-.079),6)
	var lo := Vector3(-.129,-.054,-.083)
	var hi := Vector3(.129,-.054,-.083)
	cord([lo,hi],.012,SHADE)
	for i in 24:
		var p := lo.lerp(hi,(i+.5)/24.)
		cord([p+Vector3(0,-.008,-.01),p+Vector3(0,.008,-.01)],.0036,BRASS,4)
	var grab := Vector3(.097,-.053,-.1)
	cord([grab,grab+Vector3(-.013,-.041,-.006),grab+Vector3(.008,-.044,-.006),grab],.006,CREAM)

func shoe():
	var rim := PackedVector3Array()
	for i in 41:
		var t := i*TAU/40.
		rim.append(Vector3(.157*cos(t),-.091,.228*sin(t)))
	cord(rim,.012,CREAM)
	for i in range(0,40,2):
		cord([rim[i]+Vector3.DOWN*.002,rim[i+1]+Vector3.DOWN*.002],.0132,LEATHER)
	for s in [-1.,1.]:
		for k in 3:
			var v := Vector3(s*.081,.038+k*.035,.217-k*k*.004)
			cord([v-Vector3.BACK*.025,v+Vector3.BACK*.008],.014,BRASS,8)
			cord([v,Vector3(.016*s,v.y+.013,v.z+.017),Vector3(-.081*s,v.y+.022,v.z)],.008,CREAM)
		for i in 5:
			var p := Vector3(0,-.163,-.153+.068*i)
			cord([p,p+Vector3(.102*s,.011,.025)],.013,SHADE,5)

func add(parent: Node3D,kind: String):
	if not parts.has(kind):
		if not surface:
			surface = StandardMaterial3D.new()
			surface.vertex_color_use_as_albedo = true
			surface.vertex_color_is_srgb = true
			surface.roughness = .66
			surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			"crown": hood()
			"pocket": pocket()
			"bag": satchel()
			"shoe": shoe()
		st.index()
		st.set_material(surface)
		parts[kind] = st.commit()
		st.clear()
	var m := MeshInstance3D.new()
	m.mesh = parts[kind]
	m.name = "Stitches_"+kind
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 10.0
	parent.add_child(m)

func sew(d: Dictionary):
	add(d.hood[0],"crown")
	add(d.pocket,"pocket")
	add(d.bag[2],"bag")
	for boot in d.boots: add(boot,"shoe")
