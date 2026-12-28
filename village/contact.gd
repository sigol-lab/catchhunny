extends RefCounted
## Soft contact on the pavement complements the directional sun at low
## angles and in shade. One dynamic batch per town, independent of physics.
const B = preload("res://village/backroads.gd")
const SHADE = preload("res://village/contact.gdshader")
const LIMIT := 154
static var plane: PlaneMesh
var mobile: MultiMesh
var used := 0
var eye := Vector3.ZERO
var remap := Transform3D.IDENTITY
var stationary := {}
var windows := []

func layer(parent: Node3D,amount: int) -> MultiMesh:
	if not plane:
		plane = PlaneMesh.new()
		plane.size = Vector2.ONE
		var material := ShaderMaterial.new()
		material.shader = SHADE
		plane.material = material
	var node := MultiMeshInstance3D.new()
	node.name = "ContactShade"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = plane
	mm.instance_count = amount
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.visibility_range_end = 79.
	node.visibility_range_end_margin = 9.
	parent.add_child(node)
	return mm

func building(pose: Transform3D,w: float,d: float,strength: float,block:=false):
	var p := pose.origin
	if absf(p.y)>.051: return
	var cell := Vector2i(floori(p.x*.023),floori(p.z*.023))
	if not stationary.has(cell): stationary[cell] = []
	p.y = maxf(.016,p.y+.012)
	var stamp := Transform3D(Basis(Vector3.UP,atan2(pose.basis.z.x,pose.basis.z.z)).scaled_local(Vector3(w,1,d)),p)
	stationary[cell].append([stamp,Color(strength,1. if block else 0.,0.,1.)])

func setup(s):
	for cell in stationary:
		var marks: Array = stationary[cell]
		var batch := layer(s.land,marks.size())
		for i in marks.size():
			batch.set_instance_transform(i,marks[i][0])
			batch.set_instance_custom_data(i,marks[i][1])
	stationary.clear()
	mobile = layer(s.scenery,LIMIT)
	mobile.visible_instance_count = 0

func on_ground(body: Node3D,w: float,d: float,strength: float,square:=false,rise:=.0):
	if used>=LIMIT or not is_instance_valid(body) or not body.visible or not body.is_inside_tree(): return
	var draw := remap*body.global_transform
	var p := draw.origin
	if p.distance_squared_to(eye)>44.*44.: return
	if not body.is_visible_in_tree(): return
	var v := Vector2(p.x,p.z)
	var h := B.elevation(v)+rise
	var fade := 1.-smoothstep(.36,2.,absf(p.y-h))
	if fade<=.015: return
	var up := Vector3.UP
	var lift := .019
	if not B.inner(v):
		up = Vector3(B.elevation(v-Vector2.RIGHT)-B.elevation(v+Vector2.RIGHT),2.,
			B.elevation(v-Vector2.DOWN)-B.elevation(v+Vector2.DOWN)).normalized()
		lift = .049
	elif absf(v.x-62.)<9.:
		lift = .037
	elif (absf(v.x-34.)<11.581 and absf(v.y-1.)<9.71) or (absf(v.x+20.)<11.58 and absf(v.y-184.)<10.3) or (absf(v.x+108.)<11. and absf(v.y-115.)<10.):
		lift = .069
	p.y = h+lift
	var orient := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,atan2(draw.basis.z.x,draw.basis.z.z))
	mobile.set_instance_transform(used,Transform3D(orient.scaled_local(Vector3(w,1,d)),p))
	mobile.set_instance_custom_data(used,Color(strength*fade,1. if square else 0.,0.,1.))
	used += 1

func update(s):
	if not mobile or not s.scenery.is_inside_tree(): return
	var g = s.game
	used = 0
	remap = s.scenery.global_transform.affine_inverse()
	eye = remap*g.current(g.my).players[g.my].global_position
	for i in 2:
		var unit = g.current(i)
		if not unit.seat[i]:
			on_ground(unit.players[i],1.538,1.283,.44)
	for r in s.residents: on_ground(r,1.425,1.197,.379)
	on_ground(s.dealer,1.479,1.207,.408)
	for rig in s.rigs:
		if not is_instance_valid(rig) or rig.spec.is_empty(): continue
		on_ground(s.road_body(rig),rig.spec[0]*1.229,rig.spec[1]*1.14,.485,true)
	for i in s.traffic.visuals.size():
		var unit = s.traffic.visuals[i]
		if unit and unit.root.visible:
			if i<s.traffic.CARS: on_ground(unit.root,2.521,unit.nose*2.227,.451,true)
			else: on_ground(unit.root,1.17,1.06,.369)
	if s.pets.ready:
		for i in s.pets.animals.size():
			if i not in s.pets.carried:
				var high: bool = i==1 and s.pets.animals[i].get("rise",.0)>.93
				on_ground(s.pets.animals[i].node,.933,.73 if high else 1.261,.437 if high else .378,false,1.285 if high else .0)
	mobile.visible_instance_count = used
