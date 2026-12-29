extends RefCounted
## The visible mechanism follows distance (including reverse and a stopped
## engine). No extra network stream or rigid constraints on the actual deck.
const S = preload("res://valley/shape.gd")
const B := "d9a057"
const DARK := "273a47"
const IRON := "62656a"
const WAX := "efc779"
const BROWN := "ad5442"
const AXLE := .561
const THROW := .267
const STEP := 1.548
var emit: CPUParticles3D
var beam: SpotLight3D
var sides := []
var last_strike := -1
var last_source := Vector3.INF

func exhaust(n: Node3D):
	var radial := GradientTexture2D.new()
	radial.width = 64
	radial.height = 64
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(.5,.5)
	radial.fill_to = Vector2(.98,.5)
	radial.gradient = Gradient.new()
	radial.gradient.offsets = PackedFloat32Array([.0,.2,.62,1.])
	radial.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.81),Color(1,1,1,.31),Color(1,1,1,0)])
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = radial
	var face := QuadMesh.new()
	face.material = mat
	var p := CPUParticles3D.new()
	p.mesh = face
	p.local_coords = false
	p.amount = 31
	p.lifetime = 2.36
	p.randomness = .32
	p.direction = Vector3.UP
	p.spread = 17.
	p.gravity = Vector3(.39,.512,.05)
	p.initial_velocity_min = 1.14
	p.initial_velocity_max = 2.04
	p.scale_amount_min = 1.7
	p.scale_amount_max = 3.39
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(.0,.16))
	p.scale_amount_curve.add_point(Vector2(.28,.72))
	p.scale_amount_curve.add_point(Vector2(.99,1.))
	p.color_ramp = Gradient.new()
	p.color_ramp.offsets = PackedFloat32Array([.0,.11,.57,1.])
	p.color_ramp.colors = PackedColorArray([Color(.96,.935,.901,.16),Color(.95,.945,.923,.46),Color(.88,.921,.953,.18),Color(.82,.901,.92,0)])
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 106.
	p.position = Vector3(0,3.89,2.60)
	n.add_child(p)
	emit = p
	beam = SpotLight3D.new()
	beam.position = Vector3(0,2.083,3.78)
	beam.rotation = Vector3(-.18,PI,.0)
	beam.spot_range = 28.
	beam.spot_angle = 29.
	beam.light_color = Color("ffdf99")
	beam.shadow_enabled = false
	beam.light_energy = .0
	n.add_child(beam)

func build(g,n: Node3D,art,seq: Dictionary):
	# Boiler inspection door, sealing ring, hinge, seams, hot brass taps.
	for band in [[.975,3.315,B],[.863,3.382,DARK],[.59,3.429,B]]:
		g.cylinder(n,Vector3(0,2.045,band[1]),band[0],.112,band[2]).rotation.x = PI*.5
	for i in 14:
		var a := TAU*i/14.
		art.bar(seq,IRON,Transform3D(Basis(Vector3.BACK,a),Vector3(0,2.045,3.392)),Vector3(0,.914,0),Vector3(.067,.064,.074))
	for i in 11:
		var x := (i-5)*.258
		var v := Vector3(x,.85,3.418)
		var to := Vector3(x*1.09,.217,4.092-.19*absf(x))
		var frame := Transform3D(Basis.looking_at(to-v,Vector3.UP,true),(v+to)*.5)
		art.bar(seq,BROWN,frame,Vector3.ZERO,Vector3(.094,.115,v.distance_to(to)+.13))
	art.bar(seq,IRON,Transform3D.IDENTITY,Vector3(.0,.236,3.99),Vector3(3.01,.117,.245))
	g.cylinder(n,Vector3(0,3.925,2.6),.408,.028,DARK)
	for i in 2:
		var sign0 := -1. if i==0 else 1.
		var tr := Transform3D.IDENTITY
		# Side tank rivets, handrails, sight glass, arched brass eyebrows.
		for k in 11:
			art.bar(seq,WAX,tr,Vector3(1.681*sign0,1.004,-2.87+k*.578),Vector3(.061,.06,.062))
		for k in 5:
			art.bar(seq,IRON,tr,Vector3(sign0*1.274,2.24,-.48+k*.87),Vector3(.436,.055,.071))
		art.bar(seq,B,tr,Vector3(1.49*sign0,2.24,1.259),Vector3(.067,.075,3.752))
		art.bar(seq,WAX,tr,Vector3(1.76*sign0,3.827,-2.12),Vector3(.344,.07,1.969))
		art.bar(seq,B,tr,Vector3(1.72*sign0,2.094,-2.12),Vector3(.177,.091,1.92))
		for k in 2:
			art.bar(seq,WAX,tr,Vector3(1.68*sign0,2.2,-3.284+k*2.254),Vector3(.078,1.86,.06))
		S.plaque(g.street(),n,Vector3(1.715*sign0,1.742,-2.121),"01",.939,.459,DARK,sign0*PI*.5)
		g.cylinder(n,Vector3(.42*sign0,3.27,-.315),.076,.575,WAX)
		g.cylinder(n,Vector3(.42*sign0,3.55,-.315),.132,.098,IRON)
		# Linked crank pins share a single local frame per side.
		var link = g.group(n)
		sides.append(link)
		g.box(link,Vector3(sign0*1.419,.0,.102),Vector3(.094,.109,4.765),WAX,.05)
		for k in 4:
			g.cylinder(link,Vector3(sign0*1.457,0,2.424-k*STEP),.131,.131,IRON).rotation.z = PI*.5
			g.cylinder(link,Vector3(sign0*1.53,0,2.424-k*STEP),.073,.038,WAX).rotation.z = PI*.5
	if DisplayServer.get_name()!="headless": exhaust(n)

func turn(r,axles: Array,n: Node3D):
	var rot := fmod(float(r.meters)/.567,TAU)
	for i in 2:
		var a := rot+i*PI*.5
		sides[i].position = Vector3(0,AXLE+cos(a)*THROW,sin(a)*THROW)
		for j in 4: axles[i*4+j].rotation.x = a
	if not is_instance_valid(emit): return
	var local: bool = r.here(r.game.my).distance_squared_to(r.loc())<112.*112.
	var source := emit.global_position
	if source.distance_squared_to(last_source)>225.:
		emit.restart()
		last_strike = -1
	last_source = source
	if local!=emit.emitting: emit.emitting = local
	if local:
		emit.speed_scale = .61+.058*float(r.speed)
		beam.light_energy = 4.276*r.game.calendar.darkness()
		var stroke := floori(r.meters/(PI*.567))
		if stroke!=last_strike and last_strike>=0 and r.running and r.speed>.68:
			r.game.sound.spatial("valve",-24.,n.global_position)
		last_strike = stroke
	else:
		beam.light_energy = .0
		last_strike = -1
