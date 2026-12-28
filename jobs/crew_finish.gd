extends RefCounted
## Only visual state lives here. Hands, collision, work and wardrobe packets
## never depend on how many frames the camera rendered.
const Country = preload("res://village/backroads.gd")
const Cloth = preload("res://jobs/cloth.gdshader")
var pull := 0.
var tremor := 0.
var eyes := Vector2.ZERO
var lag := Vector3.ZERO
var rate := Vector3.ZERO
var straps := []
var brows := []
var wet := 0.
var soil := 0.
var exposure := 0.
var layers := {}
var dress := true
var applied := Vector2(-1.,-1.)

func bind(g,d: Dictionary):
	preload("res://jobs/tailoring.gd").new().sew(d)
	for side in [-1,1]:
		var arc: Node3D = g.ball(d.head,Vector3(.17*side,.102,.48),Vector3(.079,.016,.018),"5e3733")
		brows.append(arc)
	for node in [d.bag[2],d.flap[0],d.flap[1]]:
		straps.append([node,node.transform])

func costume(d: Dictionary):
	for line in straps: line[0].transform = line[1]
	if d.pieces.has(4): d.pieces[4][0].transform = Transform3D.IDENTITY
	lag = Vector3.ZERO
	rate = Vector3.ZERO
	layers.clear()
	dress = true
	applied = Vector2(-1.,-1.)

func textile(node: MeshInstance3D,cut: int,hem: float):
	var dye: Color
	var source := node.material_override
	var plain := source is StandardMaterial3D
	if plain: dye = source.albedo_color
	elif source is ShaderMaterial: dye = source.get_shader_parameter("dye")
	else: return
	var id := Vector3i(dye.to_rgba32()>>1,cut*2+int(plain),roundi(hem*1000.))
	if not layers.has(id):
		var mat := ShaderMaterial.new()
		mat.shader = Cloth
		mat.set_shader_parameter("dye",dye)
		mat.set_shader_parameter("cut",cut)
		mat.set_shader_parameter("plain",plain)
		layers[id] = mat
	node.material_override = layers[id]

func apply(d: Dictionary):
	# A wet blue coat on player one must never stain player two's identical
	# garment, the fitting-room mannequin or the next outfit in the list.
	if dress:
		dress = false
		if d.look.is_empty(): return
		var spec: Array = d.look
		var coat: int = spec[0]
		var boot: int = spec[1]
		textile(d.hood[0],1,-.65)
		if not coat:
			textile(d.suit,0,-.44)
			textile(d.pocket,2,-.25)
		if not boot:
			for item in d.boots: textile(item,3,-.105)
		if not spec[4]:
			textile(d.bag[2],3,-.175)
		for slot in d.pieces:
			if slot==3: continue
			var cut := 0
			var hem := -.38
			match int(slot):
				0:
					cut = 1 if coat==1 else 2 if coat==2 else 4 if coat in [3,11] else 0
					hem = -.30
				1:
					cut = 3 if boot in [2,4,7] else 4 if boot==3 else 0
					hem = -.11
				2:
					cut = 1
					hem = -1.
				4:
					cut = 3 if spec[4] in [6,7] else 0
					hem = -.29
			for node in d.pieces[slot]:
				if node.visible: textile(node,cut,hem)
	var now := (Vector2(wet,soil)*48.).round()/48.
	if applied==now: return
	applied = now
	for key in layers:
		layers[key].set_shader_parameter("weathering",Vector3(now.x,now.y,key.z*.001))

func weather(g,d: Dictionary,p: int,dt: float):
	exposure += dt
	if not dress and exposure<.16: return
	var host = g.hub if g.hub else g
	var outside: bool = g.on_road(p) and not g.seat[p]
	var sky = host.calendar
	var rain: float = sky.intensity() if outside and sky.weather()==sky.RAIN else 0.
	var water: bool = g.water_gun_visible(p) and g.acting[p]
	var dirt := false
	if outside and g.stride_gain[p]>.21 and not g.air[p]:
		var world: Vector3 = g.road_origin()+g.players[p].position
		if world.is_finite():
			var pos := Vector2(world.x,world.z)
			dirt = Country.in_country(pos) and Country.gravel(pos)<.27
	var h := minf(.33,exposure)
	exposure = 0.
	wet = move_toward(wet,1. if water else rain,h*(.62 if water else .16 if rain>wet else .031))
	soil = move_toward(soil,1. if dirt and not water else 0.,h*(.96 if water else (.076+rain*.17) if dirt else .009+rain*.071))
	apply(d)

func body(g,d: Dictionary,p: int,dt: float,free: bool):
	var pose := 0.
	if free:
		pose = 1. if g.carrying_heavy(p) else .54 if g.pulling[p] else 0.
	pull = lerpf(pull,pose,1.-exp(-11.*dt))
	tremor = pull*(.6*sin(25.*g.clock_time+p)+.4*sin(36.*g.clock_time+p*2.))
	var buddy: Node3D = g.players[1-p]
	var interest := Vector2.ZERO
	if free and buddy.visible and not g.acting[p] and not g.hit[p] and not g.air[p]:
		var delta: Vector3 = d.root.to_local(buddy.global_position)
		if delta.z>.06 and delta.length_squared()<24.:
			interest = Vector2(atan2(delta.x,delta.z)-d.head.rotation.y,atan2(delta.y,Vector2(delta.x,delta.z).length()))
			interest = interest.clamp(Vector2(-.53,-.4),Vector2(.53,.4))*(1.-.56*g.stride_gain[p])
	eyes = eyes.lerp(interest,1.-exp(-12.*dt))
	d.head.rotation.x += pull*.113-eyes.y*.61
	d.head.rotation.y += eyes.x*.13
	d.head.rotation.z -= eyes.x*.085

func face(g,d: Dictionary,p: int,joy: float,startled: bool):
	var t: float = fposmod(g.clock_time+1.64*p,3.95)
	var lid := smoothstep(3.73,3.82,t)*(1.-smoothstep(3.84,3.95,t))
	var openness := .15 if g.hit[p]>.3 else (1.-.87*lid)*(1.+.15*float(startled)-.29*pull)
	for k in 2:
		var side := k*2-1
		var x := .17*side+.048*eyes.x
		var y := .015+.053*eyes.y-.007*pull
		var eye: Node3D = d.eyes[k]
		eye.position = Vector3(x,y,.215+.325*sqrt(maxf(0.,1.-pow(x/.455,2)-pow((y+.06)/.375,2))))
		eye.scale.y = .113*openness
		var brow: Node3D = brows[k]
		var by := .105+.026*float(startled)-.029*pull+.012*joy
		brow.position = Vector3(x,by,.215+.325*sqrt(maxf(0.,1.-pow(x/.455,2)-pow((by+.06)/.375,2))))
		brow.rotation = Vector3(0.,.27*side,side*(.083+pull*.42-.37*float(startled)-joy*.29))
		brow.visible = joy>.18 or startled or pull>.12

func satchel(g,d: Dictionary,p: int,dt: float,flex: Vector3):
	var custom: bool = d.pieces.has(4) and d.pieces[4][0].visible
	if not custom and not d.bag[2].visible: return
	var stride: float = g.stride_gain[p] if not g.seat[p] else 0.
	var phase: float = g.step_phase[p]
	var goal := Vector3(.117*flex.z+.026*stride*sin(phase),.028*stride*sin(phase*2.)+.038*flex.y,-.14*flex.x-.026*stride)
	if g.hit[p]>.14: goal += Vector3(.015,.056,-.073)
	var h := minf(dt,.072)
	var count := maxi(1,ceili(h*100.))
	for i in count:
		rate += ((goal-lag)*122.-rate*11.7)*(h/count)
		lag = (lag+rate*(h/count)).limit_length(.116)
	var pivot := Vector3(0,.12,-.27)
	var basis := Basis.from_euler(Vector3(1.41*lag.z,-2.*lag.x,2.7*lag.x))
	var follow := Transform3D(basis,pivot-basis*pivot+lag)
	if custom:
		d.pieces[4][0].transform = follow
	else:
		for line in straps: line[0].transform = follow*line[1]
