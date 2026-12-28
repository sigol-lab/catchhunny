extends RefCounted
## Deterministic routes and phase offsets. The calendar, not frame count,
## chooses the place, so two cameras can cut away and return independently.
const Library = preload("res://village/collection.gd")
const WATER = preload("res://village/backroads.gd")
const ROUNDS := [Vector2(2.,-4.),Vector2(-124.,43.),Vector2(70.,-48.),Vector2(126.,101.)]
var swifts: MultiMesh
var butterflies: MultiMesh
var lights: MultiMesh
var light_mat: ShaderMaterial
var wait := .0
var season := -1
var centers := PackedVector2Array()

func batch(parent: Node3D,mesh: Mesh,count: int,albedo:=false) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	parent.add_child(node)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = albedo
	mm.instance_count = count
	mm.visible_instance_count = 0
	mm.mesh = mesh
	node.multimesh = mm
	return mm

func build(parent: Node3D):
	swifts = batch(parent,Library.shape("neighbours","sky_dancer_0"),24)
	butterflies = batch(parent,Library.shape("neighbours","sky_dancer_1"),39)
	var quad := QuadMesh.new()
	quad.size = Vector2(.142,.142)
	light_mat = ShaderMaterial.new()
	light_mat.shader = preload("res://village/firefly.gdshader")
	quad.material = light_mat
	lights = batch(parent,quad,92,true)
	for at in [Vector2(3.,.1),Vector2(-7.,-1.),Vector2(4.,9.),Vector2(-10.,10.),Vector2(16.,-4.),Vector2(-37.,37.),Vector2(34.,11.),Vector2(-5.,-35.),Vector2(135.,64.),Vector2(-45.,64.),Vector2(-64.,4.),Vector2(-83.,-93.),Vector2(-146.,26.)]:
		centers.append(at)

func advance(eye: Vector2,cal,quality: int,dt: float):
	wait -= dt
	if wait>0.: return
	wait = [.057,.03,.016][quality]
	var night: bool = cal.night()
	season = cal.season()
	var t := fposmod(cal.seconds,2400.)
	var clear: bool = cal.weather() not in [cal.RAIN,cal.SNOW] or cal.intensity()<.13
	var birds := 0
	var glow := 0
	var bugs := 0
	if not night and clear:
		for k in ROUNDS.size():
			var hub: Vector2 = ROUNDS[k]
			if hub.distance_squared_to(eye)>14900.: continue
			for n in 3+quality:
				var theta := t*.224+k*1.524-.047*n
				var r := 29.+sin(theta*3.)*5.8+cos(n*2.24)*3.4
				var p := Vector3(hub.x+r*cos(theta),12.3+2.04*sin(2.*theta+n*.53)+.87*n,hub.y+r*.762*sin(theta))
				var head := Basis(Vector3.UP,atan2(-sin(theta),.76*cos(theta)))*Basis(Vector3.BACK,.29*sin(theta*3.+.39*n))
				swifts.set_instance_transform(birds,Transform3D(head.scaled_local(Vector3.ONE*(.79+.061*n)),p))
				birds += 1
	# Keep a warm pool of wing lights over the grass. Quantized tile centres
	# in the countryside avoid rebasing the cloud as a player runs through.
	if clear and season!=0:
		var tile := Vector2i((eye/29.).floor())
		for j in centers.size()+9:
			var at: Vector2
			if j<centers.size():
				at = centers[j]
			else:
				var cell := j-centers.size()
				at = (Vector2(tile)+Vector2(cell%3-.5,floori(cell/3.)-.5))*29.
				if at.length_squared()<150.*150. or WATER.level(at)<.01: continue
			var ds := at.distance_squared_to(eye)
			if ds>[196.,484.,1089.][quality]: continue
			var n := 4+quality*5 if night else 1+quality
			var y := WATER.elevation(at)
			for i in n:
				var w := fposmod(at.x*.137+at.y*.51+i*2.05,TAU)
				var phase := t*(1.+.12*(i%3))+w
				var dx := 2.47*cos(w)+1.62*cos(phase)
				var dz := 2.06*sin(w)+1.61*sin(phase*.827)
				var p := Vector3(at.x+dx,y+.689+.273*sin(phase*1.64)+.088*sin(phase*3.57),at.y+dz)
				if night:
					if glow>=lights.instance_count: break
					var f := .36+.639*smoothstep(-.89,.72,sin(t*2.93+w))
					lights.set_instance_transform(glow,Transform3D(Basis.IDENTITY.scaled_local(Vector3.ONE*(f+.81)),p))
					lights.set_instance_color(glow,Color(1.,.98,.42,f))
					glow += 1
				else:
					if bugs>=butterflies.instance_count: break
					var rot := Basis(Vector3.UP,atan2(-sin(phase),cos(phase*.827)))*Basis(Vector3.BACK,sin(phase*1.8)*.418)
					butterflies.set_instance_transform(bugs,Transform3D(rot,p))
					bugs += 1
	lights.visible_instance_count = glow
	swifts.visible_instance_count = birds
	butterflies.visible_instance_count = bugs
