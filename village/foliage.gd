extends RefCounted
## Shared near-view meshes. Local coordinates let the painter batch these
## together, and the woodland renderer borrow the same leaves for its LOD.
enum { GRASS = 32, CROWN, NEEDLES }
static var cache := {}
var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var triangles := PackedInt32Array()

func leaf(root: Vector3,tip: Vector3,side: Vector3,bow: Vector3,light: float,facing:=Vector3.ZERO):
	var i := points.size()
	var mid := root.lerp(tip,.48)+bow
	var n := side.cross(tip-root).normalized()
	if n.y<0: n = -n
	if facing!=Vector3.ZERO: n = facing
	var ridge := mid+n*side.length()*.31
	for p in [root,mid-side,ridge,mid+side,tip]:
		points.append(p)
	for v in [n,n-side.normalized()*.34,n+Vector3.UP*.24,n+side.normalized()*.34,n+Vector3.UP*.55]:
		normals.append(v.normalized())
	for tone in ([.74,.89,1.,.84,.97] if facing!=Vector3.ZERO else [.53,.82,.98,.74,1.]):
		colors.append(Color(1.,1.,.94).darkened(1.-light*tone))
	for face in [[0,1,2],[2,1,4],[0,2,3],[3,2,4]]:
		var a: int = i+face[0]
		var b: int = i+face[1]
		var c: int = i+face[2]
		triangles.append_array(PackedInt32Array([a,b,c,a,c,b]))

func grow(kind: int):
	for j in (19 if kind==GRASS else 78):
		var a := j*2.39996
		var out := Vector3(cos(a),0,sin(a))
		var tangent := Vector3.UP.cross(out)
		var wave := sin(j*5.63)
		var light := .89+.11*cos(j*4.33)
		if kind==GRASS:
			var root := out*(.03+.017*j)
			leaf(root,root+Vector3.UP*(.35+.115*wave-.008*j)+out*(.07+.011*j),tangent*(.021+.005*wave),Vector3.UP*.069-out*.041,light)
		else:
			var h := .97-1.82*j/78.
			var r := sqrt(1.-h*h)
			var normal := out*r+Vector3.UP*h
			if kind==CROWN:
				# Grow folded leaf pairs along the curvature of the canopy.
				var down := normal.cross(tangent).normalized()
				var root := normal*(.468+.01*wave)
				for side in [-1.,1.]:
					var axis: Vector3 = (down*(.78+.28*wave)+tangent*side*.58).normalized()
					var across := axis.cross(normal).normalized()
					leaf(root,root+axis*.125+normal*.035,across*.039,normal*.027,light,(normal+Vector3.UP*.47).normalized())
				continue
			var base := normal*.44
			var tip := normal*(.535+.035*wave)+tangent*.048
			if kind==NEEDLES:
				base = Vector3.UP*h*.46+out*(.235-.19*h)
				tip = base+out*(.084+.03*wave)-Vector3.UP*.085
			leaf(base,tip,tangent*(.053+.013*wave),Vector3.UP*.031,light)

static func mesh(kind: int) -> ArrayMesh:
	if not cache.has(kind):
		var f = new()
		f.grow(kind)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = f.points
		data[Mesh.ARRAY_NORMAL] = f.normals
		data[Mesh.ARRAY_COLOR] = f.colors
		data[Mesh.ARRAY_INDEX] = f.triangles
		var model := ArrayMesh.new()
		model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		cache[kind] = model
	return cache[kind]
