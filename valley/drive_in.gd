extends RefCounted
## A single material is projected onto both the main cloth and the sheltered
## side screen. No viewport is redrawn for a still photograph.
const S = preload("res://valley/shape.gd")
const CHAIRS := [Vector3(-3.74,.0,5.98),Vector3(-2.48,.0,5.98),Vector3(8.62,.0,6.33),Vector3(9.89,.0,6.33)]
const LENS := Vector3(0,1.71,8.3)
const HANDLE := Vector3(-5.75,0,-8.)
const SCREEN := Vector3(0,4.35,-8.5)
var root: Node3D
var frames := []
var captions := []
var light: StandardMaterial3D
var wing: Node3D
var lens: Node3D
var lamp: Node3D
var reels := []
var shadow: Node3D
var dim: Node3D
var glow: OmniLight3D
var displayed := -3

func build(g,base: Node3D,at: Vector3):
	root = g.group(base,at)
	frames.clear()
	captions.clear()
	reels.clear()
	displayed = -3
	var b := S.fixed(root)
	var s = g.street()
	light = StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	for x in [-1.,1.]:
		S.part(g,b,Vector3(x*5.66,3.81,-8.67),Vector3(.25,7.62,.29),"3c5360",.048)
		S.beam(g,b,Vector3(5.67*x,5.37,-8.73),Vector3(5.67*x,.031,-11.55),.16,"525e64")
		g.cylinder(b,Vector3(5.66*x,7.62,-8.67),.175,.22,"f4c668")
	S.part(g,b,SCREEN+Vector3(0,0,-.145),Vector3(11.31,6.45,.247),"463938")
	wing = g.group(root,SCREEN)
	screen(g,wing,10.93)
	for j in 11:
		var x := j-5.
		g.box(root,Vector3(x,7.617,-8.36),Vector3(.915,.121,.16),"eda85a" if j%2 else "f9db8c",.041)
	S.part(g,b,HANDLE+Vector3(-.08,.944,0),Vector3(.37,.67,.39),"486e72")
	var drum = g.cylinder(b,HANDLE+Vector3(-.08,1.03,.239),.239,.126,"f3b04d")
	drum.rotation.x = PI*.5
	g.cylinder(b,HANDLE+Vector3(-.21,1.03,.397),.059,.236,"6e3c24").rotation.x = PI*.5
	S.part(g,b,Vector3(0,.57,8.62),Vector3(1.41,1.14,1.09),"a9774c",.05)
	lens = g.group(root,LENS)
	g.box(lens,Vector3(0,-.104,.24),Vector3(.535,.613,.752),"365160",.095)
	for j in 2:
		var spool = g.group(lens,Vector3(0,.404,.013+j*.487))
		reels.append(spool)
		g.cylinder(spool,Vector3.ZERO,.254,.174,"7a8c8e").rotation.z = PI*.5
		for k in 6: g.cylinder(spool,Vector3(0,sin(k*PI/3)*.167,cos(k*PI/3)*.167),.064,.181,"354853").rotation.z = PI*.5
	g.cylinder(lens,Vector3(0,.018,-.102),.17,.331,"be955e").rotation.x = PI*.5
	lamp = g.cylinder(lens,Vector3(0,.018,-.284),.141,.05,"fff6c9")
	lamp.rotation.x = PI*.5
	glow = S.light(lens,Vector3(0,.06,-.5),2.62,"ffd89d",.9)
	dim = cone(lens)
	# Projection booth with side walls, strip windows and an open entrance.
	for x in [-1.,1.]:
		S.part(g,b,Vector3(9.25+2.41*x,1.67,4.49),Vector3(.14,3.34,7.6),"718b84")
		g.box(root,Vector3(9.25+2.39*x,1.018,4.49),Vector3(.22,.13,7.6),"e6b765",.028)
	S.part(g,b,Vector3(9.25,1.67,.689),Vector3(4.98,3.34,.167),"433d37")
	S.part(g,b,Vector3(9.25,3.47,4.49),Vector3(5.46,.23,8.11),"ac6048",.077)
	S.plaque(s,b,Vector3(9.25,3.08,8.33),"빗소리 상영실",3.52,.577,"526d61")
	screen(g,g.group(root,Vector3(9.25,1.88,.842)),4.28)
	for i in CHAIRS.size():
		var chair = g.group(root,CHAIRS[i])
		var dye := "ce8b4c" if i%2 else "487870"
		g.box(chair,Vector3(0,.401,0),Vector3(.858,.121,.713),dye,.051)
		g.box(chair,Vector3(0,.75,.351),Vector3(.84,.618,.109),dye,.049).rotation.x = .183
		for x in [-1.,1.]:
			for z in [-1.,1.]:
				S.beam(g,chair,Vector3(.388*x,.01,.346*z),Vector3(.388*x,.495,-.345*z),.064,"615f56")
	shadow = g.group(wing,Vector3(0,-1.3,.073))
	g.box(shadow,Vector3.ZERO,Vector3(2.065,1.95,.027),"30292f",.959)
	for x in [-1.,1.]: g.box(shadow,Vector3(x*.787,.796,0),Vector3(.624,1.47,.037),"30292f",.309).rotation.z = x*-.318
	shadow.hide()
	if DisplayServer.get_name()!="headless": marquee(g)
	g.detail_ranges(root)

# These fittings sit on the existing screen and rain room. Keep the approach
# and the parking area free. Only two short-range lights illuminate the set.
func marquee(g):
	var trim = g.group(root)
	var gold := "efb068"
	var bulb := "ffdd92"
	var ivory := "fff5c9"
	var patina := "395754"
	var rim := "9f4439"
	g.box(trim,Vector3(0,7.756,-8.615),Vector3(11.92,.362,.64),patina,.086)
	g.box(trim,Vector3(0,7.938,-8.58),Vector3(12.06,.085,.73),gold,.037)
	for j in range(-13,14):
		var tone := bulb if j%2 else ivory
		g.ball(trim,Vector3(.422*j,7.76,-8.274),Vector3.ONE*.117,tone,10).material_override = g.lens(tone,1.44)
	for side in [-1.,1.]:
		g.box(trim,Vector3(side*5.68,4.34,-8.492),Vector3(.367,6.46,.319),rim,.077)
		g.box(trim,Vector3(side*5.54,4.34,-8.296),Vector3(.04,6.46,.069),gold,.018)
		for k in 13:
			g.ball(trim,Vector3(side*5.72,1.41+.483*k,-8.303),Vector3.ONE*.103,bulb,10).material_override = g.lens(bulb,1.05)
		S.light(trim,Vector3(side*5.7,1.82,-7.9),4.6,"ffc279",1.86)
		# Leaded glass on the outside only. The projected image inside stays dark.
		var x: float = 9.25+2.51*side
		for k in 4:
			var z := 1.628+k*1.886
			g.box(trim,Vector3(x,2.21,z),Vector3(.056,1.55,1.577),patina,.024)
			for u in [-1.,1.]:
				g.box(trim,Vector3(x+.042*side,2.21,z+.351*u),Vector3(.053,1.25,.61),gold,.023).material_override = g.lens("f2ae66",.45)
			g.box(trim,Vector3(x+.079*side,2.485,z),Vector3(.052,.061,1.496),patina,.016)
			g.box(trim,Vector3(x+.036*side,1.41,z),Vector3(.162,.109,1.67),gold,.022)
	for i in 12:
		g.ball(trim,Vector3(6.49,3.416,.653+i*.701),Vector3.ONE*.15,bulb,10).material_override = g.lens(bulb,1.06)
	g.batch_props(trim)
	for child in trim.get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 63.
			child.visibility_range_end_margin = 6.
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func cone(n: Node3D) -> MeshInstance3D:
	var sp := CylinderMesh.new()
	sp.top_radius = .122
	sp.bottom_radius = 2.69
	sp.height = 16.28
	sp.radial_segments = 24
	sp.cap_bottom = false
	sp.cap_top = false
	var shader := StandardMaterial3D.new()
	shader.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shader.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shader.albedo_color = Color(1.,.912,.653,.066)
	sp.material = shader
	var v := MeshInstance3D.new()
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.mesh = sp
	n.add_child(v)
	v.position = Vector3(0,0,-8.43)
	v.rotation.x = PI*.5
	return v

func screen(g,n: Node3D,width: float):
	var panel := MeshInstance3D.new()
	var cloth := QuadMesh.new()
	cloth.size = Vector2(width,width*.5625)
	panel.mesh = cloth
	panel.material_override = light
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(panel)
	frames.append(panel)
	var sub = g.street().sign_at(n,Vector3(0,-width*.229,.045),"","fff9d4",width*.00089)
	sub.outline_size = 9
	sub.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sub.double_sided = false
	captions.append(sub)

func adjust(tension: int,yaw: int):
	wing.scale = Vector3(1.,.74+.13*tension,1.)
	lens.rotation = Vector3(.155,(yaw-2)*.149,0)
	frames[0].position.x = (2-yaw)*.57
	frames[0].scale.x = .71 if yaw!=2 else 1.

func display(tex: Texture2D,title: String,index: int):
	if displayed==index: return
	displayed = index
	light.albedo_texture = tex
	light.albedo_color = Color.WHITE if tex else Color("c4bba5")
	for c in captions: c.text = title
	for node in [dim,glow,lamp]: node.visible = tex!=null
	if not tex: shadow.hide()

func animate(g,t: float,playing: bool):
	if not playing: return
	for r in reels: r.rotation.x = -t*4.8
	shadow.hide()
	var s = g.street()
	if not s or not s.pets: return
	for a in s.pets.animals:
		if not is_instance_valid(a.node): continue
		var v := root.to_local(a.node.global_position)
		if v.z<4.35 or v.z>8.62 or absf(v.x)>1.45: continue
		shadow.position.x = clampf(v.x*2.3,-3.,3.)
		shadow.position.y = -1.37+.11*sin(t*4.)
		shadow.show()
		break
