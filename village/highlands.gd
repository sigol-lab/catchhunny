extends RefCounted
## The heightfield and its low-detail map are generated offline. Each terrain
## cell has the same split on the host, guest, map, ground and tyre contacts.
const B = preload("res://village/backroads.gd")
const S = preload("res://village/surfaces.gd")
const CHUNK := 24
static var tiles := []
static var landscape: ShaderMaterial
static var terrain_shape: HeightMapShape3D
var ground: StaticBody3D
var s
var art

static func build_shape():
	if terrain_shape:
		return
	var heights := B.heights.duplicate()
	for j in heights.size():
		heights[j] /= float(B.STEP)
	terrain_shape = HeightMapShape3D.new()
	terrain_shape.map_width = B.NX
	terrain_shape.map_depth = B.NZ
	terrain_shape.map_data = heights

static func chunk(x: int,z: int):
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var w := mini(CHUNK,B.NX-1-x)
	var h := mini(CHUNK,B.NZ-1-z)
	var used := false
	for row in range(z,z+h+1):
		for col in range(x,x+w+1):
			var k := col+row*B.NX
			var height := B.heights[k]
			used = used or height>=0.
			var point := Vector2(col,row)*B.STEP-B.EXTENT
			vertices.append(Vector3(point.x,height-.018,point.y))
			var left := B.heights[k-1] if col else height
			var right := B.heights[k+1] if col<B.NX-1 else height
			var north := B.heights[k-B.NX] if row else height
			var south := B.heights[k+B.NX] if row<B.NZ-1 else height
			normals.append(Vector3(left-right,B.STEP*2,north-south).normalized())
			if row<z+h and col<x+w:
				if height<0 and B.heights[k+1]<0 and B.heights[k+B.NX]<0 and B.heights[k+B.NX+1]<0:
					continue
				var i := vertices.size()-1
				var bottom := i+w+1
				indices.append_array(PackedInt32Array([i,i+1,bottom,i+1,bottom+1,bottom]))
	if not used or indices.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vertices
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	tiles.append(mesh)

func setup(field,source):
	s = field
	art = source
	B.read_data()
	build_shape()
	ground = StaticBody3D.new()
	ground.name = "HighlandSurface"
	ground.collision_mask = 0
	s.ground.add_child(ground)
	var collision := CollisionShape3D.new()
	collision.shape = terrain_shape
	collision.scale = Vector3.ONE*B.STEP
	ground.add_child(collision)
	# Wheels use a four-sample suspension. Only the heightfield is ignored
	# by vehicles. Banks, bridge rails, trunks, riders and cargo stay solid.
	s.game.heightfield = ground
	s.game.truck.add_collision_exception_with(ground)
	for curve in [B.rim,B.lagoon]:
		for j in range(1,curve.size()):
			B.barrier(s,curve[j-1],curve[j],curve==B.rim)
	if DisplayServer.get_name()!="headless":
		if not landscape:
			landscape = ShaderMaterial.new()
			landscape.shader = preload("res://village/highlands.gdshader")
			landscape.set_shader_parameter(&"grain",S.noise_texture())
			landscape.set_shader_parameter(&"tracks",B.road_mask())
			for z in range(0,B.NZ-1,CHUNK):
				for x in range(0,B.NX-1,CHUNK):
					chunk(x,z)
		for mesh in tiles:
			var block := MeshInstance3D.new()
			block.mesh = mesh
			block.material_override = landscape
			# At this range the closest corner is already in the far fog.
			block.visibility_range_end = 1920.
			block.visibility_range_end_margin = 70.
			block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.land.add_child(block)
	for i in B.crossed.size():
		bridge(B.crossed[i],i)
	preload("res://village/woodland.gd").new().build(s)
	art = null

func bridge(link: Array,i: int):
	var a: Vector2 = link[0]
	var travel: Vector2 = link[2]
	var tangent := Vector3(travel.x,0,travel.y)
	var across := Vector3(travel.y,0,-travel.x)
	var base := Vector3(a.x,0,a.y)
	var angle := Vector3.UP*atan2(travel.x,travel.y)
	var start: float = link[3]-6.6
	var end: float = link[4]+7.45
	var length := end-start
	var mid := base+tangent*((start+end)*.5)
	var deck := base+tangent*((4.24+end+13)*.5)
	var accent: String = ["b35644","428f86","cc733e","417891"][i%4]
	art.b(deck-Vector3.UP*.154,13.3,.331,end+8.76,"888984",angle,art.CUBE)
	art.b(mid-Vector3.UP*.531,13.5,.62,length,"8f938e",angle,art.CUBE)
	for j in range(8,int(end)+12,7):
		art.b(base+tangent*j+Vector3.UP*.016,.17,.021,3.33,"ffdc86",angle,art.CUBE)
	for side in [-1,1]:
		var edge: Vector3 = mid+across*(6.47*side)
		s.game.solid(s.ground,edge+Vector3.UP*.86,Vector3(.41,2.1,length+.7)).rotation.y = angle.y
		art.b(edge+Vector3.UP*.23,.47,.47,length,"e3d4ba",angle,art.CUBE)
		art.b(edge+Vector3.UP*1.16,.19,.16,length,accent,angle,art.CUBE)
		art.b(edge+Vector3.UP*.77,.13,.11,length,"ffebc7",angle,art.CUBE)
		art.b(edge-across*(.76*side)+Vector3.UP*.016,.16,.018,length,"fff6da",angle,art.CUBE)
		var n := ceili(length/4.4)
		for j in n+1:
			var p := edge+tangent*length*(float(j)/n-.5)
			art.b(p+Vector3.UP*.71,.223,1.173,.241,accent,angle)
			if j%4==0:
				art.b(p+Vector3.UP*1.37,.28,.32,.284,"ffbf51",angle)
				art.dot(p+Vector3.UP*1.59,.31,"fff0c4",true)
				art.lights.append(p+Vector3.UP*1.71)
			if j%7==0:
				art.b(p-across*(.58*side)-Vector3.UP*1.57,1.73,2.67,2.08,"b2aaa0",angle)
		# Cable-stayed spans alternate with low causeways, letting the
		# overhead camera see the vehicle even inside a tower.
		if i in [0,2,4,6]:
			for fraction in [.245,.755]:
				var support: Vector3 = edge+tangent*length*(fraction-.5)
				art.b(support+Vector3.UP*6.3,1.02,14.,1.21,accent,angle)
				art.b(support+Vector3.UP*12.74,1.09,.61,1.28,"ffedc9",angle)
				for j in [-3,-2,-1,1,2,3]:
					var foot: Vector3 = support+tangent*length*.073*j
					art.bar(foot+Vector3.UP*1.22,support+Vector3.UP*(10.+.74*abs(j)),.094,"ffedcc")
