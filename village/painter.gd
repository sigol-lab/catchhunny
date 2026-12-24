extends RefCounted
## Author shapes in metres. Compile them into small spatial batches, not thousands
## of independent Nodes. Only the tile touched by a decoration edit is rebuilt.
const Foliage = preload("res://village/foliage.gd")
const C = preload("res://village/catalog.gd")
const CREAM := "fff1ce"
const INK := "474153"
const IRON := "536675"
const WOOD := "b9784b"
const DARK := "895039"
const LEAF := "579855"
const HONEY := "ffbd46"
const SKY := "56a2c4"
const RED := "dd634f"
const MINT := "429488"
const GLOW := "fff1a3"
const TILE := 32.0
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
enum { CUBE, ROUND, SOFT, BALL, DRUM, CONE, WEDGE, RING }
var shapes := []
var flower_mesh := SphereMesh.new()
var palette := {}
var pieces := []
var base := Transform3D.IDENTITY
var lit := false
var plain := StandardMaterial3D.new()
var lamp := StandardMaterial3D.new()
var models := {}

func init(game):
	shapes = [game.rounded(Vector3.ONE,0),game.rounded(Vector3.ONE,0.065,1),game.rounded(Vector3.ONE,0.205,1)]
	var ball := SphereMesh.new()
	ball.radial_segments = 12
	ball.rings = 6
	shapes.append(ball)
	flower_mesh.radial_segments = 8
	flower_mesh.rings = 4
	for n in 3:
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 14
		cylinder.rings = 1
		cylinder.height = 1.0
		cylinder.bottom_radius = 0.5
		cylinder.top_radius = [0.5,0.04,0.321][n]
		shapes.append(cylinder)
	var ring := TorusMesh.new()
	ring.outer_radius = 0.5
	ring.inner_radius = 0.343
	ring.rings = 22
	ring.ring_segments = 8
	shapes.append(ring)
	for surface in [plain,lamp]:
		surface.vertex_color_use_as_albedo = true
		surface.vertex_color_is_srgb = true
		surface.roughness = 0.86
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func tone(hex: String) -> Color:
	if not palette.has(hex):
		palette[hex] = Color(hex).darkened(0.095)
	return palette[hex]

func part(shape: int,p: Vector3,d: Vector3,tint: String,r:=Vector3.ZERO,shine:=false):
	pieces.append([shape+(8 if shine else 0),base*Transform3D(Basis.from_euler(r).scaled_local(d),p),tone(tint)])

func b(p: Vector3,w: float,h: float,d: float,t: String,r:=Vector3.ZERO,kind:=ROUND):
	part(kind,p,Vector3(w,h,d),t,r)

func o(p: Vector3,w: float,h: float,d: float,t: String,r:=Vector3.ZERO,shine:=false):
	part(BALL,p,Vector3(w,h,d),t,r,shine)

func dot(p: Vector3,s: float,t: String,shine:=false):
	o(p,s,s,s,t,Vector3.ZERO,shine)

func c(p: Vector3,w: float,h: float,t: String,r:=Vector3.ZERO,kind:=DRUM,shine:=false):
	part(kind,p,Vector3(w,h,w),t,r,shine)

func bar(a: Vector3,end: Vector3,width: float,t: String,kind:=ROUND):
	var span := end-a
	pieces.append([kind,base*Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())).scaled_local(Vector3(width,span.length(),width)),(a+end)*0.5),tone(t)])

func add(source: Array,pose:=Transform3D.IDENTITY):
	for p in source:
		pieces.append([p[0],pose*p[1],p[2]])

func shift(x: float,y: float,z: float,yaw:=0.0) -> Transform3D:
	return Transform3D(Basis(Y,yaw),Vector3(x,y,z))

func model(k: int,dye: int=0) -> Array:
	var id := 10*k+dye
	if not models.has(id):
		var cache := pieces
		var origin := base
		base = Transform3D.IDENTITY
		pieces = []
		decor(k,C.color(k,dye))
		models[id] = pieces
		pieces = cache
		base = origin
	return models[id]

func decor(_k: int,_tint: String):
	pass

func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/TILE),floori(p.z/TILE))

func compile(parent: Node3D,chunk:=false,override: Material=null,span:=TILE,small:=false) -> int:
	var groups := {}
	for row in pieces:
		var bin: int = row[0]
		var pose: Transform3D = row[1]
		var bucket := Vector3i(0,0,bin)
		if chunk:
			var tile := Vector2i(floori(pose.origin.x/span),floori(pose.origin.z/span))
			bucket.x = tile.x
			bucket.y = tile.y
			if bin<Foliage.GRASS and pose.basis.get_scale().length_squared()<1.04:
				bucket.z += 16
		elif small and bin<Foliage.GRASS:
			bucket.z += 16
		if not groups.has(bucket):
			groups[bucket] = []
		groups[bucket].append(row)
	for key in groups:
		var batch := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		if key.z>=Foliage.GRASS:
			mm.mesh = Foliage.mesh(key.z)
		else:
			mm.mesh = flower_mesh if key.z>=16 and key.z%8==BALL else shapes[key.z%8]
		var group: Array = groups[key]
		mm.instance_count = group.size()
		for i in group.size():
			mm.set_instance_transform(i,group[i][1])
			mm.set_instance_color(i,group[i][2])
		batch.multimesh = mm
		batch.material_override = override if override else (lamp if key.z&8 else plain)
		if key.z>=16 or key.z&8:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key.z>=16:
			batch.visibility_range_end = 62.0
			batch.visibility_range_end_margin = 6
		elif chunk and span>TILE:
			# Centre-based culling must keep long bridge decks and the ground
			# visible. Group lane paint with street furniture, not the skyline.
			var box: bool = key.z%8==CUBE
			var distance_limit := 312.0 if box else 156.0
			for p in group:
				var dims: Vector3 = p[1].basis.get_scale()
				if dims.length_squared()>440:
					distance_limit = 0.0 if box else 1200.0
					break
			batch.visibility_range_end = distance_limit
			batch.visibility_range_end_margin = 13.0
		parent.add_child(batch)
	pieces = []
	base = Transform3D.IDENTITY
	return groups.size()
