extends Node3D
const Space = preload("res://jobs/space.gd")
## A work site owns all its temporary geometry. The town, dolls and sun stay in the room.
const RED := "de624b"
const GOLD := "ffc356"
const SEA := "218982"
const SKY := "50a6cc"
const OAT := "fff1ce"
const PLANK := "bb7c4e"
const INK := "493944"
const IRON := "546974"
const MINT := "9ad598"
const PALETTE := [RED,SKY,GOLD,SEA,"a67dc6","8cb45b"]
var game
var ground := StaticBody3D.new()
var land := Node3D.new()
var letter := SystemFont.new()
var area := Vector2(20,22)
var alt := false
var code := ""
var pins := []
var fade_parts := []
var shade := "efd4a4"
var sea_site := false

# Split only distant previews. Suspend at complete construction steps,
# never inside a physics update, a mesh operation or a transform change.
signal build_more
const SLICE_US := 2400
var slice_until := 0
var assembling := false
var discarded := false

func build_pause() -> bool:
	if slice_until and Time.get_ticks_usec()>=slice_until:
		await build_more
	return discarded

func advance_build(immediate: bool):
	if not assembling: return
	slice_until = 0 if immediate else Time.get_ticks_usec()+SLICE_US
	build_more.emit()

func _exit_tree():
	if assembling:
		discarded = true
		advance_build(true)

func at(x: float,z: float,y:=0.0) -> Vector3:
	return Vector3(x,y,z)

func flat(a: Vector3) -> Vector2:
	return Vector2(a.x,a.z)

func distance(a: Vector3,b: Vector3) -> float:
	return flat(a-b).length()

func group(pos:=Vector3.ZERO, parent: Node3D=null) -> Node3D:
	return game.group(self if not parent else parent,pos)

func box(n: Node3D,pos: Vector3,dims: Vector3,tint: String,r:=0.04) -> MeshInstance3D:
	return game.box(n,pos,dims,tint,r)

func orb(n: Node3D,pos: Vector3,dims: Vector3,tint: String) -> MeshInstance3D:
	if n==land and dims.length_squared()<12:
		return game.ball(n,pos,dims,tint,16 if dims.length_squared()>0.85 else 12)
	return game.ball(n,pos,dims,tint)

func post(n: Node3D,pos: Vector3,r: float,h: float,tint: String) -> MeshInstance3D:
	return game.cylinder(n,pos,r,h,tint)

func sign_at(n: Node3D,pos: Vector3,title: String,tint:=INK,pixels:=0.0072) -> Label3D:
	var t := Label3D.new()
	n.add_child(t)
	t.position = pos
	t.font = letter
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.font_size = 42
	t.pixel_size = pixels
	t.text = title
	t.outline_size = 11
	t.outline_modulate = Color(tint)
	t.modulate = Color("fff9df")
	t.visibility_range_end = 34
	t.double_sided = true
	return t

func marker(pos: Vector3,title: String,tint:=SEA,high:=1.25) -> Node3D:
	var root := group(pos,land)
	box(root,at(0,0,high*0.5),Vector3(0.13,high,0.14),PLANK)
	box(root,at(0,0,high),Vector3(2.03,0.66,0.17),OAT,0.08)
	box(root,at(0,0,high),Vector3(1.93,0.56,0.2),tint,0.08)
	for side in [-1,1]:
		var t := sign_at(root,at(0,0.12*side,high),title,tint,minf(0.007,0.039/maxi(1,title.length())))
		t.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		t.double_sided = false
		t.rotation.y = 0 if side>0 else PI
	pins.append([pos,title,tint])
	return root

func cord(n: Node3D,tint:=INK,width:=0.045) -> MeshInstance3D:
	var m := box(n,Vector3.ZERO,Vector3(width,width,1),tint,0.012)
	m.hide()
	return m

func stretch(n: Node3D,a: Vector3,b: Vector3,width:=1.0) -> void:
	var d := b-a
	n.visible = d.length_squared()>0.00001
	if n.visible:
		n.transform = Transform3D(Basis(Quaternion(Vector3.BACK,d.normalized())).scaled_local(Vector3(width,width,d.length())),(a+b)*0.5)

func pad(pos: Vector3,w: float,d: float,color: String,edge:=OAT) -> Node3D:
	var tile := group(pos,land)
	box(tile,at(0,0,0.013),Vector3(w,0.038,d),color,0.012)
	for k in [-1,1]:
		box(tile,at(0,k*(d-0.18)/2.0,0.039),Vector3(w-0.15,0.016,0.064),edge,0)
		box(tile,at(k*(w-0.18)/2.0,0,0.039),Vector3(0.064,0.016,d-0.15),edge,0)
	return tile

func block(pos: Vector3,dims: Vector3,tint:=PLANK,r:=0.055,yaw:=0.0) -> MeshInstance3D:
	var visual := box(self if dims.y>1.85 else land,pos,dims,tint,r)
	visual.rotation.y = yaw
	game.solid(ground,pos,dims).rotation.y = yaw
	if dims.y>1.85:
		var tinted: StandardMaterial3D = visual.material_override.duplicate()
		tinted.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fade_parts.append([visual,dims.length()*0.41,visual.material_override,tinted])
	return visual

func fence(a: Vector3,b: Vector3,color:=PLANK,solid:=true) -> Node3D:
	var span := distance(a,b)
	var n := group((a+b)*0.5,land)
	n.rotation.y = atan2(a.x-b.x,a.z-b.z)
	if solid:
		game.solid(ground,n.position+Vector3.UP*0.49,Vector3(0.21,1.02,span)).rotation.y = n.rotation.y
	var count := ceili(span/2.3)
	for i in count+1:
		var z := span*(float(i)/maxi(1,count)-0.5)
		box(n,at(0,z,0.55),Vector3(0.21,1.12,0.21),color)
		box(n,at(0,z,1.13),Vector3(0.24,0.09,0.24),OAT)
	for h in [0.34,0.82]:
		box(n,at(0,0,h),Vector3(0.13,0.16,span),color)
	game.batch_props(n)
	return n

func shack(pos: Vector3,angle: float,tone: String,roof: String,win:=true) -> Node3D:
	var n := group(pos,land)
	n.rotation.y = angle
	box(n,at(0,0,1.71),Vector3(6.1,3.48,4.8),tone,0.18)
	for s in [-1,1]:
		for t in [-1,1]:
			box(n,at(2.94*s,2.32*t,1.7),Vector3(0.25,3.4,0.26),PLANK,0.08)
		for tile in 15:
			box(n,at(s*1.63,0.38*(tile-7),4.05),Vector3(3.78,0.32,0.44),roof,0.135).rotation.z = -s*0.43
		if win:
			box(n,at(1.97*s,2.44,1.84),Vector3(1.48,1.43,0.23),OAT,0.12)
			for k in 4:
				box(n,at(1.97*s+(k%2-0.5)*0.626,2.57,1.84+(k/2-0.5)*0.61),Vector3(0.56,0.53,0.05),"56869b")
			box(n,at(1.97*s,2.53,1.01),Vector3(1.58,0.33,0.58),PLANK,0.07)
			for k in 5:
				orb(n,at(s*1.97+(k-2)*0.28,2.58,1.22),Vector3(0.37,0.33,0.4),"62a56c")
				orb(n,at(s*1.97+(k-2)*0.28,2.64,1.4),Vector3.ONE*0.17,GOLD if k%2 else RED)
	box(n,at(0,0,4.9),Vector3(0.4,0.42,5.82),roof,0.16)
	box(n,at(0,2.47,1.19),Vector3(1.58,2.38,0.26),OAT,0.11)
	box(n,at(0,2.58,1.14),Vector3(1.34,2.26,0.15),SEA,0.09)
	orb(n,at(0.45,2.7,1.14),Vector3.ONE*0.18,GOLD)
	game.batch_props(n)
	return n

func build_land(half_x: float,half_z: float,tone: String,edge: String="meadow") -> void:
	area = Vector2(half_x,half_z)
	shade = tone
	letter.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	game.bounds = Rect2(-area,2*area)
	add_child(land)
	add_child(ground)
	ground.collision_layer = 1
	game.solid(ground,Vector3.DOWN*0.51,Vector3(2*half_x+1,1.02,2*half_z+1)).set_meta(&"base_floor",true)
	sea_site = edge=="pier"
	var cold := edge=="snow"
	var yard := edge=="town"
	var grass := "dceef6" if cold else "60bdc4" if sea_site else "95bf71"
	if not game.street_plot:
		box(land,Vector3.DOWN*0.28,Vector3(260,0.28,260),grass,0)
	box(land,Vector3.DOWN*0.094,Vector3(half_x*2+0.28,0.18,half_z*2+0.28),tone,0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 843+game.job
	if not game.street_plot:
		distant_hills(half_x,half_z,cold,rng)
	for side in [-1,1]:
		game.solid(ground,at(side*(half_x+0.23),0,2),Vector3(0.46,4.4,2*half_z+1))
		var entrance: bool = game.street_plot and side>0
		if entrance:
			# A real opening in the south wall. Keep a generous turning radius
			# for two parallel trucks, but no trees across the access road.
			for wing in [-1,1]:
				var width := half_x-9.8
				var x: float = (half_x-width*0.5)*wing
				game.solid(ground,at(x,half_z+0.23,2),Vector3(width,4.4,0.46))
				fence(at(wing*9.8,half_z),at(wing*half_x,half_z),PLANK,false)
		else:
			game.solid(ground,at(0,side*(half_z+0.23),2),Vector3(2*half_x+1,4.4,0.46))
		for axis in 2:
			if entrance and axis==1:
				continue
			var start := at(side*half_x,-half_z) if axis==0 else at(-half_x,side*half_z)
			var end := at(side*half_x,half_z) if axis==0 else at(half_x,side*half_z)
			if not sea_site:
				fence(start,end,"bd8556" if not cold else "859daa",false)
			for j in ceili(distance(start,end)*0.5):
				if slice_until and await build_pause(): return
				var outer := at(side,0) if axis==0 else at(0,side)
				var pos := start+(end-start).normalized()*float(j)*2.0
				if sea_site:
					box(land,pos-outer*0.13+Vector3.DOWN*0.01,Vector3(0.37,0.047,0.37),"d7f4e5",0.018)
					var rock := pos+outer*rng.randf_range(3,9)
					orb(land,rock,Vector3(1.5,1.16,1.64),"838992")
					continue
				if j%3==0 and (not yard or j%6):
					var tree := group(pos+outer*rng.randf_range(1.9,4.1),land)
					game.tree(Vector3.ZERO,tree)
					tree.scale *= rng.randf_range(0.68,1.24)
					if cold:
						orb(tree,Vector3.UP*4.1,Vector3(2.4,1.7,2.29),"effaff")
				if j%3==1:
					for f in 4:
						var p := pos+outer*rng.randf_range(0.28,1.16)+at(rng.randf_range(-0.62,0.62),rng.randf_range(-0.61,0.61))
						orb(land,p,Vector3(0.91,0.95,0.89),"f7ffff" if cold else "659956")
						orb(land,p+Vector3.UP*0.44,Vector3.ONE*0.19,OAT if f%2 else GOLD)
				if yard and j%6==2:
					shack(pos+outer*4.1,atan2(-outer.x,-outer.z),["ffd595","ffbb90","ffe1b1"][(j/6)%3],SEA if j%4 else RED)

func distant_hills(w: float,d: float,cold: bool,rng: RandomNumberGenerator):
	for i in 36:
		var turn := TAU*i/36
		# Expand the rectangle before intersecting. A radial offset puts hills
		# inside long, narrow fields if their sightline grazes the long edge.
		var toward := at((w+27)*cos(turn),(d+27)*sin(turn)).normalized()
		var dx := maxf(0.001,absf(toward.x))
		var dz := maxf(0.001,absf(toward.z))
		var pt := toward*minf((w+27)/dx,(d+27)/dz)
		var sz := Vector3(32,rng.randf_range(18.0,30.0),32)
		orb(land,pt-Vector3.UP*3.54,sz,["8aae90","7ab0a3","7ba294"][i%3] if not cold else "abcbd6")
		if i%4==0:
			for j in range(-2,3):
				orb(land,pt+Vector3.UP*15+at(-sin(turn),cos(turn))*j*1.72,Vector3(5.2,4.7-1.09*abs(j),4.9),"fff6e3")
		if not sea_site:
			var k := i%4
			orb(land,toward*minf((w+14.8)/dx,(d+14.8)/dz),Vector3(13.9,8+k*0.75,14),("75ac66" if k%2 else "8cb968") if not cold else "e0f0f5")

func sightline(cam,dt: float) -> void:
	var eye: Vector3 = cam.position
	var towards: Vector3 = game.players[game.my].global_position+Vector3.UP*1.04
	for row in fade_parts:
		var n: MeshInstance3D = row[0]
		if not n.is_visible_in_tree():
			continue
		var nearest := Geometry3D.get_closest_point_to_segment(n.global_position,eye,towards)
		var block_view := nearest.distance_to(n.global_position)<float(row[1]) and eye.distance_to(n.global_position)<eye.distance_to(towards)
		var translucent: StandardMaterial3D = row[3]
		translucent.albedo_color.a = move_toward(translucent.albedo_color.a,0.19 if block_view else 1.0,dt*6)
		n.material_override = translucent if translucent.albedo_color.a<0.99 else row[2]

# Large changing fields use a shared mesh. Only altered slots are updated.
func instances(mesh: Mesh,tint: String,count: int) -> MultiMesh:
	var batch := MultiMeshInstance3D.new()
	add_child(batch)
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.mesh = mesh
	data.instance_count = count
	batch.multimesh = data
	batch.material_override = game.paint(tint)
	return data

func write_pairs(f: PackedFloat32Array,data: PackedByteArray):
	for start in range(0,data.size(),9):
		var v := 0
		for k in mini(9,data.size()-start):
			v |= (data[start+k]&3)<<(2*k)
		f.append(v)

func read_pairs(f: PackedFloat32Array,start: int,data: PackedByteArray) -> int:
	for i in range(0,data.size(),9):
		var b := int(f[start])
		start += 1
		for k in mini(9,data.size()-i):
			data[i+k] = (b>>(2*k))&3
	return start
