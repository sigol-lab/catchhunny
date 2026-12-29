extends SceneTree
## Decode the mesh back out of the renderer. Check every indexed triangle
## against the original cube projection, including tiny radii and seam
## normals. This also guards different levels of detail sharing one cache.
var count := 0
var issues := 0

func inspect(g,size: Vector3,radius: float,lod: int):
	var mesh = g.rounded(size,radius,lod)
	var sides := (lod+1)*2
	var arrays = mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if vertices.size()!=sides**3-(sides-2)**3 or indices.size()!=36*(sides-1)**2 or vertices.size()!=normals.size() or mesh!=g.rounded(size,radius,lod):
		issues += 1
		print("FAIL fillet layout ",lod," ",vertices.size()," ",indices.size())
		return
	var at := 0
	var half := size*.5
	var fillet := minf(radius,half[half.min_axis_index()]*.98)
	var plain := half-Vector3.ONE*fillet
	var mid := lod+.5
	for face in 3:
		var u := (face+1)%3
		var v := (face+2)%3
		for direction in [-1.,1.]:
			for a in sides-1:
				for b in sides-1:
					for pair in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
						var i: float = a+pair.x-mid
						var j: float = b+pair.y-mid
						var p := Vector3.ZERO
						p[face] = half[face]*direction
						p[u] = (plain[u]+(absf(i)-.5)*fillet/lod)*signf(i)*direction
						p[v] = (plain[v]+(absf(j)-.5)*fillet/lod)*signf(j)
						var base := p.clamp(-plain,plain)
						var normal := (p-base).normalized()
						var idx := indices[at]
						var old := base+normal*fillet
						if old.distance_to(vertices[idx])>.000004 or normal.dot(normals[idx])<.99999:
							issues += 1
							if issues<4: print("FAIL projected at ",p," ",old," ",vertices[idx]," normal ",normal," ",normals[idx])
						at += 1
	count += at

func _initialize():
	var g = preload("res://art.gd").new()
	for lod in [1,2,3]:
		for dim in [Vector3.ONE,Vector3(.058,.008,.195),Vector3(34.611,.029,29.461),Vector3(5.65,4.8,.21),Vector3(.413,2.31,1.742)]:
			for r in [.08,.021,.013,.205]:
				inspect(g,dim,r,lod)
	if g.rounded(Vector3.ONE,.0).get_aabb().size!=Vector3.ONE: issues += 1
	g.free()
	if issues==0: print("PASS 60 rounded assets, 3 detail levels, ",count," original triangle corners, winding, normals and cached variants")
	quit(int(issues>0))
