extends RefCounted
## Original rounded tree, rock and wildflower silhouettes. Geometry is shared
## per species. A grove has a single collision mesh, no scripts, no packets
## and no per-tree nodes. Shrubs and grass do not stop a car.
const Collection = preload("res://village/collection.gd")
const B = preload("res://village/backroads.gd")
const TILE := 217.
enum { PINE, MAPLE, BIRCH, ROCK, MESA, BUSH, BLOOM, REEDS, TOADSTOOL }
const ROUND := [[.0,-1.],[.61,-.84],[.917,-.47],[1.,0.],[.894,.51],[.565,.87],[.0,1.]]
const STONE := [[.0,-1.],[.91,-.7],[1.,.17],[.788,.72],[.421,.925],[.0,1.]]
const CONE := [[.0,-.21],[.77,-.143],[.95,-.031],[1.,.13],[.896,.381],[.533,.84],[.273,1.273],[.15,1.421],[.0,1.5]]
const TRUNK := [[.0,-.86],[1.35,-.71],[1.0,.13],[.61,1.],[.0,1.12]]
const SUN := Vector3.UP
static var groves := {}
static var batches := {}
static var barriers := {}
static var shapes := {}
static var soil: StandardMaterial3D
static var occupied := {}
static var forest_cells := {}
var draw_models := DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args().has("--inspect-art")
var rng := RandomNumberGenerator.new()
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indexes := PackedInt32Array()
var distant := PackedInt32Array()

func form(profile: Array,at: Vector3,w: float,h: float,d: float,color: String,n:=8,lean:=Vector2.ZERO,lumpy:=.07):
	var first := vertices.size()
	for row in profile.size():
		var ring: Array = profile[row]
		var lo: Array = profile[maxi(0,row-1)]
		var hi: Array = profile[mini(row+1,profile.size()-1)]
		var incline: float = (lo[0]-hi[0])/maxf(.02,hi[1]-lo[1])
		var hue := Color(color).darkened(clampf(.137-.155*ring[1],0.,.33))
		for k in n:
			var a := TAU*k/n
			var bump := (sin(a*3.+.77)+cos(a*2.+1.186)*.62)*lumpy
			var rho: float = (1.0+bump)*ring[0]
			vertices.append(at+Vector3(w*rho*sin(a)+lean.x*ring[1],h*(ring[1]+bump*ring[0]*.47),d*rho*cos(a)+lean.y*ring[1]))
			var normal := Vector3(sin(a)/w,incline/h,cos(a)/d).normalized()
			if row==0 or row==profile.size()-1:
				normal = -SUN if row==0 else SUN
			normals.append(normal)
			colors.append(hue)
			if row>0:
				var last := first+(row-1)*n
				var i := last+k
				var j := last+(k+1)%n
				if row>1:
					indexes.append_array(PackedInt32Array([i,i+n,j]))
				if row<profile.size()-1:
					indexes.append_array(PackedInt32Array([j,i+n,j+n]))

	# Reuse every other vertex for distant groves. Both levels share rims,
	# normals and per-vertex tint, as well as all instance transforms.
	var sides := maxi(4,(n+1)/2)
	var last_ring := profile.size()-1
	var row0 := 0
	for row1 in range(1,last_ring+1):
		if row1>1 and row1<last_ring and row1%2==1:
			continue
		var base := first+row0*n
		var rise := (row1-row0)*n
		for k in sides:
			var a := base+k*n/sides
			var b := base+((k+1)%sides)*n/sides
			if row0>0:
				distant.append_array(PackedInt32Array([a,a+rise,b]))
			if row1<last_ring:
				distant.append_array(PackedInt32Array([b,a+rise,b+rise]))
		row0 = row1

# Append near-only foliage. The distant index buffer intentionally keeps
# just the rounded crowns so a whole hillside is cheap to draw.
const Foliage = preload("res://village/foliage.gd")
func sprigs(kind: int,center: Vector3,scale: Vector3,tint: String):
	var data := Foliage.mesh(kind).surface_get_arrays(0)
	var first := vertices.size()
	for p in data[Mesh.ARRAY_VERTEX]:
		vertices.append(center+scale*p)
	for n in data[Mesh.ARRAY_NORMAL]:
		normals.append((n/scale).normalized())
	for c in data[Mesh.ARRAY_COLOR]:
		colors.append(c*Color(tint))
	for i in data[Mesh.ARRAY_INDEX]:
		indexes.append(first+i)

func floret(tip: Vector3,seed: int):
	# Folded petals and an ochre centre share the existing scatter batch.
	# Only the centres survive at distance.
	var dye := Color(["ffd777","fff8e7","ffc8b0","ff8469"][seed])
	for petal in 8:
		var a := seed+petal*PI*.25
		var forward := Vector3(cos(a),0.,sin(a))
		var side := forward.cross(SUN)
		var start := vertices.size()
		for k in 4:
			var t := k/3.
			var size: float = [.009,.042,.051,.028][k]
			for j in [-1,0,1]:
				vertices.append(tip+forward*(.019+t*.132)+side*size*j+SUN*(.024+.023*t*t+.011*absf(j)+t*.014*sin(a*2.)))
				normals.append((SUN-side*j*.227-forward*t*.28).normalized())
				colors.append(dye.darkened((1.-t)*.145).lightened(.213*t))
			if k>0:
				var n := start+(k-1)*3
				for offset in 2:
					var r := n+offset
					indexes.append_array([r,r+1,r+3,r+1,r+4,r+3])

func species(kind: int) -> ArrayMesh:
	vertices.clear()
	normals.clear()
	colors.clear()
	indexes.clear()
	distant.clear()
	match kind:
		PINE:
			form(TRUNK,SUN*1.94,.249,3.47,.231,"94634b",8)
			for k in 4:
				var half := 2.17-k*.308
				sprigs(Foliage.NEEDLES,SUN*(2.87+1.46*k),Vector3(half*2.,3.12,half*2.),"76af68")
				form(CONE,SUN*(1.93+1.46*k),half,2.12-k*.082,half*.973,["337762","408665","599764","73a858"][k],11,Vector2(.1*k,-.07*k))
		MAPLE,BIRCH:
			var autumn := kind==MAPLE
			form(TRUNK,SUN*1.74,.32,3.39,.271,"865339" if autumn else "d9b385",9,Vector2(.21,.08))
			for k in 4:
				var off := Vector2.from_angle(k*2.29)*1.27
				form(TRUNK,SUN*2.91,.158,1.5,.163,"955835" if autumn else "c89c62",6,off)
				var leafy: String = (["ec692c","ff9734","c7472a","ffa83a"] if autumn else ["83b443","a9c93f","6eab56","9bc64f"])[k]
				form(ROUND,Vector3(off.x,4.21+k*.36,off.y),1.93,1.693,1.86,leafy,9,Vector2(.17,-.01))
				sprigs(Foliage.CROWN,Vector3(off.x,4.21+k*.36,off.y),Vector3(3.88,3.49,3.8),leafy)
			sprigs(Foliage.CROWN,SUN*6.36,Vector3(4.5,3.66,4.28),"ffb346" if autumn else "b6dd67")
			form(ROUND,SUN*6.36,2.24,1.81,2.113,"f58328" if autumn else "a5c94a",10)
		ROCK:
			form(STONE,SUN*.29,1.18,.97,1.086,"98968b",8,Vector2(.071,.39),.19)
			form(STONE,Vector3(-.58,.25,-.387),.95,.73,.67,"999785",7)
		MESA:
			var layers := [[0.,-1.],[1.,-.77],[1.03,-.55],[.94,-.24],[.97,-.16],[.87,-.08],
				[.83,.26],[.76,.33],[.8,.65],[.81,.72],[.75,.75],[.67,.938],[.542,1.],[.0,1.04]]
			form(layers,SUN*1.417,1.613,2.22,1.337,"b87653",24,Vector2(.33,.108),.119)
			form(STONE,SUN*3.471,1.268,.361,1.023,"dd9c6b",20,Vector2(.115,.02),.145)
			form(STONE,Vector3(-.778,.391,.435),.86,1.23,.788,"b46443",14,Vector2(.041,-.12),.146)
		BUSH:
			sprigs(Foliage.CROWN,SUN*.36,Vector3(2.18,1.52,1.31),"a9ce58")
			for j in 3:
				form(ROUND,Vector3((j-1)*.56,.24 if j!=1 else .37,sin(j*3.89)*.17),.61,.53 if j!=1 else .771,.603,["66954c","81ac4d","9aba4e"][j],6)
		BLOOM,REEDS:
			sprigs(Foliage.GRASS,Vector3.ZERO,Vector3(1.31,1.18,1.31),"adc854")
			for j in (6 if kind==REEDS else 4):
				var v := Vector2.from_angle(j*2.399)*.166*sqrt(j+1)
				var pos := Vector3(v.x,0.,v.y)
				var height := .29+.073*sin(j*4.62)
				form(TRUNK,pos+SUN*height*.54,.042,height*.81,.037,"9ca448" if kind==REEDS else "6e9734",4,v*.34)
				var tip := pos+Vector3(v.x*.34,height*1.411,v.y*.34)
				form(STONE,tip,.041 if kind==REEDS else .053,.162 if kind==REEDS else .056,.039 if kind==REEDS else .053,"e2b969" if kind==REEDS else "e99430",7,v*.056)
				if kind==BLOOM: floret(tip,j)
		TOADSTOOL:
			form(TRUNK,SUN*.45,.26,.638,.239,"ffdcab",7)
			form(ROUND,SUN*1.1,.885,.497,.81,"df5841",10)
			for j in 6:
				form(STONE,Vector3(sin(j*1.05)*.56,1.462,cos(j*1.05)*.48),.113,.058,.085,"ffe9c8",6)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	if kind in [ROCK,MESA,BLOOM,REEDS,BUSH]:
		var uv := PackedVector2Array()
		for i in vertices.size():
			var stone := kind in [ROCK,MESA]
			var kind_id := 9. if stone else 21. if kind==BUSH else 11.
			var weight := 0. if stone else .082*clampf(vertices[i].y,0.,1.)
			uv.append(Vector2(kind_id,weight))
			if kind==MESA:
				var p := vertices[i]
				var strata := sin(p.y*22.+.79*sin(p.x*2.73)+p.z*.74)
				colors[i] = colors[i].lightened(.173*smoothstep(-.33,.935,strata))
			colors[i] = colors[i].srgb_to_linear()
		data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indexes
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.176 if kind<=MESA else .087:distant})
	if data[Mesh.ARRAY_TEX_UV]!=null:
		result.surface_set_material(0,Collection.material())
	return result

static func obstructs(p: Vector2,width: float) -> bool:
	var cell := Vector2i((p/24.).floor())
	for x in range(cell.x-1,cell.x+2):
		for y in range(cell.y-1,cell.y+2):
			for obstacle in occupied.get(Vector2i(x,y),[]):
				if p.distance_squared_to(obstacle[0])<(width+obstacle[1])**2:
					return true
	return false

func block(p: Vector3,r: float,h: float,tile: Vector2i):
	var v := Vector2(p.x,p.z)
	var key := Vector2i((v/24.).floor())
	if not occupied.has(key):
		occupied[key] = []
	occupied[key].append([v,r])
	if not groves.has(tile):
		groves[tile] = []
	# Six-sided trunk, narrower than the canopy. Keep a cap on rocks
	# for jumping players, extend the base into a tilted hillside.
	var tris: Array = groves[tile]
	var step := TAU/6
	var top := p+SUN*h
	for k in 6:
		var a := Vector3(sin(k*step),0,cos(k*step))*r
		var b := Vector3(sin((k+1)*step),0,cos((k+1)*step))*r
		var low := p-SUN*(.3+r)
		tris.append_array([low+a,top+a,low+b,low+b,top+a,top+b,top,top+a,top+b])

func plant(v: Vector2,kind: int,scale: float):
	var h := B.level(v)
	if h<.12:
		return
	var big := kind<=MESA
	if preload("res://valley/range_map.gd").clearing(v,scale if big else .61): return
	var distance_to_road := B.gravel(v)
	if distance_to_road>(.058 if big else .39):
		return
	if big and (kind==ROCK or kind==MESA):
		for j in 6:
			var p := v+Vector2.from_angle(j*TAU/6)*scale*1.39
			if B.gravel(p)>.13:
				return
	for place in B.STATIONS:
		if (place[0]-v).length_squared()<32.*32.:
			return
	for spot in B.STOPS:
		if (spot[1]-v).length_squared()<27.*27.:
			return
	var location := Vector3(v.x,h-.043,v.y)
	var key := Vector2i((v/TILE).floor())
	if big:
		var radius := [.236,.295,.263,.97,1.35][kind] as float
		if obstructs(v,maxf(radius*scale,1.82)):
			return
		var height := [3.54,3.79,3.78,.883,3.45][kind] as float
		block(location,radius*scale,height*scale,key)
	if not draw_models:
		return
	var batch := Vector3i(key.x,key.y,kind)
	if not batches.has(batch):
		batches[batch] = []
	# Do not consume the physics seed in this graphical-only branch.
	var phase := v.dot(Vector2(3.893,6.153))
	var pose := Transform3D(Basis(SUN,phase).scaled_local(Vector3(scale,scale*(.989+.186*cos(phase)),scale)),location)
	var tint := Color(.91+.089*sin(phase),.94+.06*sin(phase+.688),.87+.12*cos(phase),1)
	if kind==BIRCH and v.y>300.:
		tint = Color(1.,.984,.7)
	if kind==PINE and v.x>699.0:
		tint = Color(.782,.966,.986)
	batches[batch].append([pose,tint])

func tree(p: Vector2) -> int:
	if p.x< -1200 and p.y< -140:
		return MAPLE if rng.randf()>.27 else MESA
	if p.x< -1640 and p.y> -200 and p.y<499 and rng.randf()<.26:
		return TOADSTOOL
	if p.y< -694 or (p.x>1320 and p.y<374):
		return PINE if rng.randf()<.882 else BIRCH
	return BIRCH if rng.randf()>.254 else MAPLE

func cluster(v: Vector2,n: int,reach: float):
	var kind := tree(v)
	for j in n:
		var p := v+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.,reach)
		var type := kind if j%5!=4 else ROCK
		var size := rng.randf_range(.69,1.518)
		if type==MESA:
			size *= rng.randf_range(1.63,3.55)
		if type==TOADSTOOL:
			size *= 1.67
		plant(p,type,size)
		if j%3==0:
			plant(p+Vector2.from_angle(rng.randf()*TAU)*1.89,BUSH,rng.randf_range(.85,2.39))

func grow():
	rng.seed = 741872
	for k in 1184:
		var p := Vector2(rng.randf_range(-2195,2195),rng.randf_range(-1410,1410))
		if B.level(p)<.35:
			continue
		# The south has broad open fields between the windbreaks.
		if p.y>688. and k%3==0:
			continue
		cluster(p,rng.randi_range(4,13),59.)
	for r in B.roads.size():
		var path: PackedVector2Array = B.roads[r]
		var wild := r>B.SPOKES.size()
		for j in range(1,path.size()):
			var a := path[j-1]
			var b := path[j]
			var side := a.direction_to(b).orthogonal()
			if B.level(a)<=.1:
				continue
			var open := a.y>763 or (a.x>1300 and a.y>0)
			if rng.randf()<(0.33 if open else .66):
				var start := a+side*rng.randf_range(14.,36.)*(-1 if j%2 else 1)
				cluster(start,rng.randi_range(2,6),14.)
			if draw_models:
				# A deterministic scatter keeps all collider centres
				# identical in headless and rendered sessions.
				for m in 10:
					var dir := -1 if m%2 else 1
					var place := a.lerp(b,fposmod(m*.71+j*.361,1.))+side*dir*((5.15 if wild else 7.51)+fposmod(7.4*m+j*.843,6.7))
					var type := BUSH if m==0 else (REEDS if open else BLOOM)
					if m==1 and j%2:
						type = BLOOM
					plant(place,type,1.03+.53*sin(10.31*j+m))
	for key in groves:
		var collision := ConcavePolygonShape3D.new()
		collision.backface_collision = true
		collision.set_faces(PackedVector3Array(groves[key]))
		barriers[key] = collision
	groves.clear()
	for key in batches:
		if not shapes.has(key.z):
			var asset: ArrayMesh
			if key.z<=BIRCH: asset = Collection.shape("trees",["cedar","maple","aspen"][key.z])
			shapes[key.z] = asset if asset else species(key.z)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shapes[key.z]
		var trees: Array = batches[key]
		mm.instance_count = trees.size()
		for i in trees.size():
			mm.set_instance_transform(i,trees[i][0])
			mm.set_instance_color(i,trees[i][1])
		forest_cells[key] = mm
	batches.clear()

func build(s):
	if barriers.is_empty():
		grow()
		soil = StandardMaterial3D.new()
		soil.vertex_color_use_as_albedo = true
		soil.vertex_color_is_srgb = true
		soil.roughness = .922
	for key in barriers:
		var collision := CollisionShape3D.new()
		collision.shape = barriers[key]
		s.ground.add_child(collision)
	for key in forest_cells:
		var grove := MultiMeshInstance3D.new()
		grove.multimesh = forest_cells[key]
		if not grove.multimesh.mesh.surface_get_material(0):
			grove.material_override = soil
		grove.visibility_range_end = 570. if key.z<=MESA else 218.
		grove.visibility_range_end_margin = 31.
		if key.z>=BUSH:
			grove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.land.add_child(grove)
