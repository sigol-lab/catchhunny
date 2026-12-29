extends Node3D
const Space = preload("res://jobs/space.gd")


# Indexed by network seat. Painting the suit never changes the player identity.
const CREW := ["따치","뭉치"]
const COATS := ["398fdd","ffcb32"]
const TRIMS := ["255586","cf7723"]
const SOLES := ["24406b","99512a"]
const MILK := "fff1d0"
const DARK := "42303a"
const TEAL := "238e88"
const RED := "df5542"
const WOOD := "b97949"
var mats := {}
var meshes := {}

func group(parent: Node, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n

func paint(hex: String) -> StandardMaterial3D:
	if not mats.has(hex):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.79
		mats[hex] = m
	return mats[hex]

# Do not mutate the shared paint material when a vehicle toggles its lights.
func lens(hex: String,energy: float) -> StandardMaterial3D:
	var key := hex+"@"+str(energy)
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = energy
		mats[key] = m
	return mats[key]

func piece(parent: Node, mesh: Mesh, pos: Vector3, color: String) -> MeshInstance3D:
	var a := MeshInstance3D.new()
	a.mesh = mesh
	a.material_override = paint(color)
	parent.add_child(a)
	a.position = pos
	return a

func ball(parent: Node, pos: Vector3, size: Vector3, color: String,segments:=28) -> MeshInstance3D:
	var key := "orb%d"%segments
	if not meshes.has(key):
		var orb := SphereMesh.new()
		orb.radial_segments = segments
		orb.rings = 16 if segments==28 else segments/2
		meshes[key] = orb
	var n := piece(parent, meshes[key], pos, color)
	n.scale = size
	# Buttons, eyelights and tiny stitches receive light but do not need
	# their own draw in each of the directional shadow cascades.
	if size.length_squared()<.0729:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

# Range-limit tiny street details and individual machine parts. Physics,
# interaction points, labels and the large spatial batches are unaffected.
func detail_ranges(root: Node3D):
	for n in root.get_children():
		if not n is Node3D:
			continue
		if n is MeshInstance3D and n.mesh and not n.visibility_range_end and not n.visibility_range_begin:
			var extent: float = (n.get_aabb().size*n.scale).length()
			if extent<=12:
				n.visibility_range_end = clampf(36.0+extent*35.0,45.0,159.0)
				n.visibility_range_end_margin = 5
				if extent<0.15:
					n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n.get_child_count():
			detail_ranges(n)

# Each LOD has the same fillet topology regardless of the box dimensions.
# Keep the signed corner, unit normal and triangle indices once per LOD.
# Only positions change when a new shelf, street sign or cabin appears.
var fillets := {}

func fillet_topology(steps: int) -> Array:
	if fillets.has(steps): return fillets[steps]
	var span := (steps+1)*2
	var grid := PackedInt32Array()
	for k in range(-steps-1,steps+2):
		if k: grid.append(k)
	var vertices := {}
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()
	var triangles := PackedInt32Array()
	var face := PackedInt32Array()
	face.resize(span*span)
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		for side in [-1,1]:
			for i in span:
				for j in span:
					# ±1 is the flat part of a corner, ±(steps+1) its
					# rounded tip. Edges on two faces share one vertex.
					var key := Vector3i.ZERO
					key[axis] = (steps+1)*side
					key[u] = grid[i]*side
					key[v] = grid[j]
					if not vertices.has(key):
						vertices[key] = corners.size()
						var sign0 := Vector3(key.sign())
						corners.append(sign0)
						normals.append((Vector3(key)-sign0).normalized())
					face[span*i+j] = vertices[key]
			for i in span-1:
				for j in span-1:
					var start := span*i+j
					for t in [0,1,span,span,1,span+1]:
						triangles.append(face[start+t])
	fillets[steps] = [corners,normals,triangles]
	return fillets[steps]

func rounded(size: Vector3, r: float, steps:=2) -> Mesh:
	var key := str(size, r, "/", steps)
	if meshes.has(key):
		return meshes[key]
	if r==0:
		var cube := BoxMesh.new()
		cube.size = size
		meshes[key] = cube
		return cube
	var half := size*.5
	r = minf(r,half[half.min_axis_index()]*.98)
	var inner := half-Vector3.ONE*r
	var template := fillet_topology(steps)
	var corners: PackedVector3Array = template[0]
	var normals: PackedVector3Array = template[1]
	var points := PackedVector3Array()
	points.resize(corners.size())
	for i in points.size():
		points[i] = inner*corners[i]+normals[i]*r
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_INDEX] = template[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	meshes[key] = mesh
	return mesh

func box(parent: Node, pos: Vector3, size: Vector3, color: String, r := 0.04) -> MeshInstance3D:
	return piece(parent, rounded(size,r), pos, color)

func solid(parent: CollisionObject3D, pos: Vector3, size: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	parent.add_child(c)
	c.position = pos
	return c

# The original small resting arm is also used when seated. While lifting,
# a curved sleeve can extend to an individual grip without scaling the mitten.
func sleeve(body: Node3D, color: String) -> Node3D:
	if not meshes.has("sleeve"):
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.106
		mesh.bottom_radius = 0.106
		mesh.height = 1.0
		mesh.radial_segments = 20
		meshes.sleeve = mesh
	var rig := group(body)
	for i in 4:
		ball(rig,Vector3.ZERO,Vector3.ONE*0.216,color)
		piece(rig,meshes.sleeve,Vector3.ZERO,color)
	ball(rig,Vector3.ZERO,Vector3.ONE*0.269,MILK)
	rig.hide()
	return rig

func curve_sleeve(rig: Node3D, shoulder: Vector3, target: Vector3, side: int, wobble: float) -> void:
	var wrist := shoulder+(target-shoulder).limit_length(2.53)
	var reach := wrist-shoulder
	var lifted := smoothstep(0.14,1.1,reach.y)
	var bend := shoulder.lerp(wrist,0.48)
	bend.y -= 0.23+0.05*wobble
	bend.x += side*(0.19+lifted*0.29)
	# Leave enough room at cheek height for the face to stay visible.
	bend.x = side*maxf(side*bend.x,0.47+lifted*0.35)
	bend.z += 0.08*lifted
	var a := shoulder
	for j in 4:
		var t := float(j+1)*0.25
		var b := shoulder.lerp(bend,t).lerp(bend.lerp(wrist,t),t)
		var segment: Node3D = rig.get_child(j*2+1)
		rig.get_child(j*2).position = a
		segment.position = (a+b)*0.5
		var arm := b-a
		segment.visible = arm.length_squared()>0.000001
		if segment.visible:
			segment.quaternion = Quaternion(Vector3.UP,arm.normalized())
			segment.scale = Vector3(1,arm.length(),1)
		a = b
	rig.get_child(8).position = wrist

func doll(body: Node3D, index: int) -> Dictionary:
	var root := group(body)
	var color := String(COATS[index])
	var trim := String(TRIMS[index])
	var face := "ffdab0"
	# Hold the original parts so reverting a look restores the same rig.
	var suit := ball(root,Vector3(0,0.64,0),Vector3(0.85,0.87,0.72),color)
	var pocket := box(root,Vector3(0,0.62,0.32),Vector3(0.36,0.27,0.1),trim,0.05)
	var shirt := [suit,pocket]
	var bag := []
	var flap := []
	var head := group(root,Vector3(0,1.23,0))
	var hood := [ball(head,Vector3.ZERO,Vector3(1.06,0.95,0.93),color,48)]
	var pads := []
	var skin := ball(head,Vector3(0,-0.06,0.21),Vector3(0.91,0.75,0.65),face,64)
	if not mats.has("plush_face"):
		var plush := ShaderMaterial.new()
		plush.shader = preload("res://jobs/porcelain.gdshader")
		mats["plush_face"] = plush
	skin.material_override = mats["plush_face"]
	var hands := []
	var sleeves := []
	var boots := []
	var eyes := []
	var ears := []
	var cheeks := []
	var smile := []
	for s in [-1,1]:
		var eye := ball(head,Vector3(0.17*s,0.015,0.51),Vector3(0.075,0.113,0.057),DARK)
		eyes.append(eye)
		ball(eye,Vector3(0.052,0.20,0.44),Vector3(0.24,0.17,0.2),MILK)
		cheeks.append(ball(head,Vector3(0.28*s,-0.065,0.46),Vector3(0.134,0.068,0.046),"ff8c75"))
		var ear := group(head,Vector3(0.32*s,0.32,0))
		ears.append(ear)
		hood.append(ball(ear,Vector3(0,0.05,0),Vector3(0.24,0.25 if index == 0 else 0.48,0.23),color))
		pads.append(ball(ear,Vector3(0,0.08,0.075),Vector3(0.13,0.13 if index == 0 else 0.29,0.12),trim))
		var hand := group(root,Vector3(0.4*s,0.78,0))
		ball(hand,Vector3(0,-0.149,0),Vector3(0.24,0.405,0.26),color)
		ball(hand,Vector3(0,-0.31,0),Vector3(0.255,0.26,0.27),MILK)
		hands.append(hand)
		sleeves.append(sleeve(root,color))
		boots.append(box(root,Vector3(0.2*s,0.17,0.035),Vector3(0.32,0.34,0.46),trim,0.14))
	ball(head,Vector3(0,-0.065,0.538),Vector3(0.079,0.052,0.03),DARK)
	for s in [-1,1]:
		smile.append(ball(head, Vector3(0.025*s,-0.122,0.533),Vector3(0.07,0.014,0.014),DARK))
		smile.back().rotation.z = 0.33*s
		shirt.append(ball(root,Vector3(s*0.25,0.78,0.255),Vector3.ONE*0.083,MILK))
		bag.append(box(root,Vector3(s*0.152,0.6,-0.284),Vector3(0.078,0.39,0.15),trim))
	bag.append(box(root,Vector3(0,0.59,-0.308),Vector3(0.48,0.38,0.16),trim,0.074))
	flap.append(box(root,Vector3(0,0.66,-0.39),Vector3(0.409,0.17,0.075),MILK,0.035))
	flap.append(ball(root,Vector3(0,0.6,-0.438),Vector3.ONE*0.08,"e6a12d"))
	shirt.append(box(root,Vector3(0,0.64,0.38),Vector3(0.24,0.085,0.022),MILK,0.01))
	var cap := group(head,Vector3(0,0.445,0))
	ball(cap,Vector3.ZERO,Vector3(0.94,0.31,0.88),RED)
	ball(cap,Vector3(0,0.17,0),Vector3(0.14,0.13,0.14),RED)
	cap.hide()
	return {"root":root,"head":head,"hands":hands,"sleeves":sleeves,"boots":boots,"eyes":eyes,
		"ears":ears,"smile":smile,"cheeks":cheeks,"cap":cap,"hood":hood,"pads":pads,
		"suit":suit,"pocket":pocket,"shirt":shirt,"bag":bag,"flap":flap,"pieces":{},"look":[]}

var panes := []
var helm: Node3D
var stop_lights := []
var controls_cab := preload("res://jobs/cabin.gd").new()
var lamps := []
var glass_fx := []

func cab(n: Node3D) -> void:
	# Open the cab. Occupants stay attached to the moving truck on both PCs.
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color("5798a733")
	glass.roughness = 0.19
	for i in 4:
		var side := -1 if i%2==0 else 1
		var panel: Node3D
		if i<2:
			var door := controls_cab.door(self,n,side,2.764,1.34,-1.18,0.80,TEAL,true)
			panel = group(door,Vector3(-side*0.142,0.997,0.67))
			panel.rotation.y = -side*PI/2
			controls_cab.windows.append(panel)
		else:
			panel = group(n,Vector3(0,1.79,-1.19+side*0.69))
		var width := 1.27 if i<2 else 2.4
		var pane := box(panel,Vector3.ZERO,Vector3(width,0.84,0.036),MILK,0.018)
		pane.material_override = glass
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in 2:
			var gleam := box(panel,Vector3(-width*0.34+k*0.12,0.13,0),Vector3(0.046,0.45-0.13*k,0.044),MILK,0.012)
			gleam.rotation.z = -0.46
			gleam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panes.append(panel)
	for side in [-1,1]:
		box(n,Vector3(0.61*side,1.39,-0.75),Vector3(0.85,0.57,0.2),"98553e",0.097)
		box(n,Vector3(0.61*side,1.56,-0.71),Vector3(0.56,0.25,0.22),"c76c44",0.1)
		box(n,Vector3(side*1.307,1.7,-1.65),Vector3(0.29,0.05,0.065),DARK)
		var arm := group(n,Vector3(side*0.54,1.43,-1.921))
		controls_cab.wipers.append(arm)
		box(arm,Vector3(-0.17,0.046,0),Vector3(0.74,0.045,0.037),DARK).rotation.z = -0.2
		lamps.append(box(n,Vector3(side*1.03,1.08,-2.59),Vector3(0.48,0.28,0.14),MILK,0.06))
	helm = group(n,Vector3(-0.59,1.44,-1.63))
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.21
	wheel.outer_radius = 0.254
	wheel.rings = 22
	wheel.ring_segments = 10
	piece(helm,wheel,Vector3.ZERO,DARK).rotation.x = PI/2
	for j in 3:
		var spoke := group(helm)
		spoke.rotation.z = j*TAU/3
		box(spoke,Vector3(0,0.1,0),Vector3(0.048,0.23,0.045),DARK)
	ball(helm,Vector3.ZERO,Vector3(0.14,0.14,0.086),RED)
	box(n,Vector3(0,1.38,-1.77),Vector3(2.31,0.14,0.25),DARK,0.065)
	box(n,Vector3(0,0.93,-2.58),Vector3(1.05,0.32,0.089),DARK)
	for y in [0.85,0.94,1.03]:
		box(n,Vector3(0,y,-2.63),Vector3(0.9,0.03,0.03),"acbfb6")
	for z in [-2.69,2.7]:
		box(n,Vector3(0,0.57,z),Vector3(0.72,0.22,0.05),"fec95b")
		for x in [-0.28,0.28]:
			ball(n,Vector3(x,0.6,z+0.023*signf(z)),Vector3.ONE*0.041,DARK)

var starter_model

func truck_model(n: Node3D) -> Array:
	starter_model = preload("res://jobs/fleet_model.gd").new()
	if starter_model.load_model(25,n):
		starter_model.bind_cab(controls_cab,panes,lamps,stop_lights)
		helm = starter_model.part("steering")
		controls_cab.fit(self,n,null,n,2.76,5.2,0.82,TEAL)
		return starter_model.wheels
	starter_model = null
	var wheels := []
	box(n,Vector3(0,0.58,0),Vector3(2.82,0.45,5.18),TEAL,0.14)
	box(n,Vector3(0,0.83,1.04),Vector3(2.76,0.14,2.99),"885639")
	for i in 9:
		box(n,Vector3((i-4)*0.3,0.916,1.04),Vector3(0.283,0.045,2.95), "dda66c" if i%2 else "d3975c",0.01)
	box(n,Vector3(0,1.07,-1.48),Vector3(2.76,0.72,2.19),TEAL,0.16)
	cab(n)
	controls_cab.fit(self,n,null,n,2.76,5.2,0.82,TEAL)
	box(n,Vector3(0,2.29,-1.18),Vector3(2.73,0.24,1.8),MILK,0.11)
	box(n,Vector3(0,0.53,2.61),Vector3(2.86,0.21,0.14),MILK)
	for s in [-1,1]:
		box(n,Vector3(s*1.36,1.035,1),Vector3(0.11,0.35,3.04),TEAL)
		box(n,Vector3(s*1.36,1.22,1),Vector3(0.14,0.055,3.04),MILK)
		stop_lights.append(box(n,Vector3(s*1.14,0.7,2.59),Vector3(0.36,0.15,0.09),RED))
		box(n,Vector3(s*1.43,1.65,-1.72),Vector3(0.22,0.35,0.18),TEAL)
		for z in [-1.86,-0.54]:
			box(n,Vector3(s*1.19,1.77,z),Vector3(0.14,0.98,0.16),TEAL)
		for z in [-1.68,1.73]:
			var w := group(n,Vector3(s*1.32,0.46,z))
			wheels.append(w)
			ball(w,Vector3.ZERO,Vector3(0.54,0.96,0.96),DARK)
			ball(w,Vector3(s*0.23,0,0),Vector3(0.15,0.54,0.54),MILK)
			ball(w,Vector3(s*0.3,0.1,0),Vector3(0.06,0.11,0.11),TEAL)
	return wheels
