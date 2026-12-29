extends RefCounted
## Height, tyre bite, contact geometry, colour and late-join state share a
## bounded 0.5 m grid. Old tracks remain for the session after streaming out.
const T = preload("res://valley/range_map.gd")
const S = preload("res://valley/shape.gd")
const WALK = preload("res://jobs/footing.gd").DECK
const CENTRE := Vector2(-770,920)
const BASE := 3.78
const HALF := Vector2(24.,8.)
const STEP := .50
const W := 97
const H := 33
const COUNT := W*H
const LIMIT := 169
var depth := PackedByteArray()
var bed := PackedFloat32Array()
var buffer := PackedFloat32Array()
var indexes := PackedInt32Array()
var graphics: MeshInstance3D
var hull: HeightMapShape3D
var material: ShaderMaterial
var alive := false
var dirty := false
var countdown := .0
var sync_at := .0
var diffs := {}
var sent := 0
var age := 0
var seen := -1
var time := .0
var travel := {}
var lowest := .0
var rebuilds := 0

func _init():
	depth.resize(COUNT)
	bed.resize(COUNT)
	buffer.resize(COUNT)
	for z in H:
		for x in W:
			var i := z*W+x
			var off := Vector2(x,z)*STEP-HALF
			var crown := 1.-smoothstep(.763,1.,maxf(absf(off.x/HALF.x),absf(off.y/HALF.y)))
			bed[i] = crown*(.419+.027*sin(.75*x+z*.461)+.013*cos(float(i)*.745))
			if x and z: indexes.append_array(PackedInt32Array([i-W-1,i-W,i-1,i-W,i,i-1]))

func reset():
	close()
	depth.fill(0)
	diffs.clear()
	travel.clear()
	age = 0
	sent = 0
	time = 0.
	seen = -1
	lowest = 0.
	rebuilds = 0

func close():
	alive = false
	hull = null
	graphics = null
	countdown = 0.

func open(parent: Node3D):
	close()
	var body := S.fixed(parent,Vector3.ZERO,WALK)
	var shape := CollisionShape3D.new()
	hull = HeightMapShape3D.new()
	hull.map_width = W
	hull.map_depth = H
	shape.shape = hull
	shape.scale = Vector3.ONE*STEP
	body.add_child(shape)
	if DisplayServer.get_name()!="headless":
		graphics = MeshInstance3D.new()
		parent.add_child(graphics)
		if not material:
			material = ShaderMaterial.new()
			material.shader = preload("res://valley/ruts.gdshader")
			material.set_shader_parameter("grain",preload("res://village/surfaces.gd").noise_texture())
		graphics.material_override = material
	alive = true
	dirty = true
	rebuild()

func rebuild():
	if not alive or not dirty or not hull: return
	dirty = false
	countdown = .162
	rebuilds += 1
	for i in COUNT:
		buffer[i] = (bed[i]-minf(bed[i]*.92,depth[i]*.002))/STEP
	hull.map_data = buffer
	if not is_instance_valid(graphics): return
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(COUNT)
	normals.resize(COUNT)
	colors.resize(COUNT)
	for z in H:
		for x in W:
			var i := z*W+x
			verts[i] = Vector3(x*STEP-HALF.x,buffer[i]*STEP,z*STEP-HALF.y)
			var dx := buffer[maxi(0,i-1)]-buffer[mini(COUNT-1,i+1)] if x>0 and x<W-1 else .0
			var dz := buffer[i-W]-buffer[i+W] if z>0 and z<H-1 else .0
			normals[i] = Vector3(dx,2.,dz).normalized()
			colors[i] = Color(depth[i]/float(LIMIT),0,0)
	var attr := []
	attr.resize(Mesh.ARRAY_MAX)
	attr[Mesh.ARRAY_VERTEX] = verts
	attr[Mesh.ARRAY_COLOR] = colors
	attr[Mesh.ARRAY_NORMAL] = normals
	attr[Mesh.ARRAY_INDEX] = indexes
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attr)
	graphics.mesh = mesh

func proximity(p: Vector2) -> bool:
	var d := (p-CENTRE).abs()
	return d.x<HALF.x and d.y<HALF.y

func sample(pos: Vector2,tracks:=false) -> float:
	var grid := (pos-CENTRE+HALF)/STEP
	var x := floori(grid.x)
	var z := floori(grid.y)
	if x<0 or z<0 or x>=W-1 or z>=H-1: return 0.
	var idx := z*W+x
	var a := grid.x-x
	var b := grid.y-z
	if a+b>1.:
		a = 1.-a
		b = 1.-b
		idx += W+1
		if tracks: return (depth[idx]*(1.-a-b)+depth[idx-1]*a+depth[idx-W]*b)*.002
		return (buffer[idx]*(1.-a-b)+buffer[idx-1]*a+buffer[idx-W]*b)*STEP
	if tracks: return (depth[idx]*(1.-a-b)+depth[idx+1]*a+depth[idx+W]*b)*.002
	return (buffer[idx]*(1.-a-b)+buffer[idx+1]*a+buffer[idx+W]*b)*STEP

func mud(pos: Vector2) -> float:
	if not alive or not proximity(pos): return 0.
	var d := (pos-CENTRE).abs()/HALF
	var firm := 1.-smoothstep(.619,1.,maxf(d.x,d.y))
	return clampf((.612+sample(pos,true)*1.627)*firm,0.,1.)

func cut(at: Vector2,strength: float):
	var grid := (at-CENTRE+HALF)/STEP
	var x := roundi(grid.x)
	var y := roundi(grid.y)
	if x<1 or x>=W-1 or y<1 or y>=H-1: return
	for j in range(-1,2):
		for i in range(-1,2):
			var r := grid.distance_squared_to(Vector2(x+i,y+j))
			if r>1.412: continue
			var k := (y+j)*W+x+i
			var add := roundi(strength*(1.-r*.667))
			var limit := mini(LIMIT,floori(bed[k]*454.))
			var change := clampi(add,0,limit-int(depth[k]))
			if change<=0: continue
			depth[k] += change
			diffs[k] = depth[k]
			lowest = maxf(lowest,depth[k]*.002)
			dirty = true

func print_wheel(at: Vector2,r,i: int):
	if not alive or not proximity(at) or (r.axles.missing&(1<<i)): return
	var key: int = r.machine_id*8+i
	var old: Array = travel.get(key,[])
	var prior: Vector2 = at if old.is_empty() else old[0]
	var dt: float = 1. if old.is_empty() else time-old[1]
	var dist := at.distance_to(prior)
	if not old.is_empty() and (dt<.068 or (dist<.123 and (dt<.41 or r.pilot<0 or r.axles.need<.12))): return
	travel[key] = [at,time]
	if dist>2.91 or dt>.43:
		prior = at
		dist = .0
	var load := clampf(r.axles.wheel_load[i]/392.,.41,2.04)
	var tire := clampf(r.axles.kpa[i]/230.,.7,1.42)
	var steps := clampi(ceili(dist/.342),1,9)
	var amount := clampf((7.+load*4.9)*tire,6.,24.)
	if r.axles.need>.31: amount *= 1.724
	for n in steps:
		cut(prior.lerp(at,(n+1.)/steps),amount)

func tick(dt: float,host: bool,send: Callable):
	time += dt
	if alive and dirty:
		countdown -= dt
		if countdown<=0.: rebuild()
	if not host or diffs.is_empty(): return
	sync_at -= dt
	if sync_at<=0.:
		sync_at = .239
		age += 1
		var rows := []
		for k in diffs: rows.append([k,diffs[k]])
		diffs.clear()
		send.call({"mud":age,"rows":rows})
		sent += 1

func snapshot() -> Dictionary:
	return {"mud":age,"map":Marshalls.raw_to_base64(depth)}

func restore(d: Dictionary):
	if not d.has("mud") or d.mud<seen: return
	if d.get("map") is String and d.map.length()<=COUNT*2:
		var raw := Marshalls.base64_to_raw(d.map)
		if raw.size()!=COUNT: return
		for i in COUNT:
			if int(raw[i])>LIMIT: return
		depth = raw
	elif d.get("rows") is Array:
		for row in d.rows: depth[int(row[0])] = int(row[1])
	else: return
	seen = int(d.mud)
	dirty = true
