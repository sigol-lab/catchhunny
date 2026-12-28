extends RefCounted
## Two camera-local batches extend the town's baked contact to furniture,
## shoe soles and light reflected on asphalt. No simulation or network state.
const Contact = preload("res://village/contact.gd")
const Country = preload("res://village/backroads.gd")
const Layout = preload("res://home/layout.gd")
const LAMP = preload("res://village/reflected.gdshader")
const Y := Vector3.UP
const GOLD := Color("ffc763")
const HEAD := Color("fff0be")
const TAIL := Color("ff3423")
var stage: Node3D
var touch: MultiMesh
var lights: MultiMesh
var used := 0
var bright := 0
var sun := 0.
var moisture := 0.
var eye := Vector3.ZERO
var budget := 0
var detail := 1
var windows := 0
var brake := 0
var vehicles := 0
var passers := 0
var home := 0
var objects := 0
var enabled := DisplayServer.get_name()!="headless" or "--inspect-art" in OS.get_cmdline_user_args()

func setup(g):
	stage = Node3D.new()
	stage.name = "GroundLight"
	g.add_child(stage)
	stage.top_level = true
	stage.global_transform = Transform3D.IDENTITY
	var factory := Contact.new()
	touch = factory.layer(stage,224)
	lights = factory.layer(stage,68)
	var node: MultiMeshInstance3D = stage.get_child(1)
	node.name = "ReflectedLight"
	var mat := ShaderMaterial.new()
	mat.shader = LAMP
	mat.render_priority = 1
	node.material_override = mat
	for pair in [touch,lights]: pair.visible_instance_count = 0
	# The instance data is already restricted to a small radius around
	# the player. A long trip should not cull a batch at its old origin.
	for layer in stage.get_children():
		layer.visibility_range_end = 0.

func mark(at: Vector3,yaw: float,width: float,depth: float,alpha: float,square:=false):
	if used>=budget or alpha<.013 or at.distance_squared_to(eye)>1521.: return
	var frame := Basis(Y,yaw).scaled_local(Vector3(width,1.,depth))
	touch.set_instance_transform(used,Transform3D(frame,at))
	touch.set_instance_custom_data(used,Color(alpha,float(square),0.,1.))
	used += 1

func pool(at: Vector3,yaw: float,width: float,depth: float,tint: Color,strength: float,normal:=Y,beam:=false):
	if bright>=lights.instance_count or strength<.009 or at.distance_squared_to(eye)>1849.: return
	var frame := Basis(Quaternion(Y,normal))*Basis(Y,yaw)
	lights.set_instance_transform(bright,Transform3D(frame.scaled_local(Vector3(width,1.,depth)),at))
	# Signed custom data distinguishes a forward cone from a radial pool.
	lights.set_instance_custom_data(bright,Color(tint,minf(1.,strength)*(-1. if beam else 1.)))
	bright += 1

func foot(g,p: int):
	var actor: Node3D = g.players[p]
	if not actor.is_visible_in_tree() or actor.global_position.distance_squared_to(eye)>400.: return
	var h: float = g.floor_at(actor.position)
	var level: float = actor.global_position.y-actor.position.y+h
	var space: float = actor.position.y-h
	if space>2.: return
	var pos := actor.global_position
	pos.y = level+.069
	if not g.street():
		mark(pos,actor.global_rotation.y,1.46,1.26,.412*(1.-smoothstep(.33,1.81,space)))
	for k in 2:
		var boot: Node3D = g.dolls[p].boots[k]
		pos = boot.global_position
		var weight := 1.-smoothstep(.18,.47,absf(pos.y-level))
		pos.y = level+.073
		mark(pos,actor.global_rotation.y,.573,.782,.287*weight)

func freight(g):
	if g.moving_job():
		for i in g.loads.size():
			var item: RigidBody3D = g.loads[i]
			if not is_instance_valid(item) or not item.is_visible_in_tree() or eye.distance_squared_to(item.global_position)>1380.: continue
			var dims: Vector3 = g.joinery.dimensions(i)
			var p := item.global_position
			var ground: float = g.floor_at(item.position)
			var rise := maxf(0.,item.position.y-ground-dims.y*.5)
			if rise>1.96: continue
			p.y += ground-item.position.y+.074
			mark(p,item.global_rotation.y,dims.x+.53+rise*.22,dims.z+.54+rise*.22,.421*(1.-smoothstep(.04,1.92,rise)),true)
			objects += 1
	elif g.job==g.Job.MOVE and g.sofa.is_visible_in_tree():
		var sofa: Node3D = g.sofa
		var p := sofa.global_position
		p.y += .063-sofa.position.y
		mark(p,sofa.global_rotation.y,3.31,1.64,.47*(1.-smoothstep(.54,1.93,sofa.position.y)),true)
		objects += 1

func room(g):
	var space = g.home.space
	if not is_instance_valid(space) or not space.is_visible_in_tree(): return
	for id in space.pieces:
		if used>=budget: break
		var body: Node3D = space.pieces[id]
		if not is_instance_valid(body) or not body.is_visible_in_tree() or body.global_position.distance_squared_to(eye)>1210.: continue
		var kind: int = space.rows[id][Layout.KIND]
		var box := Layout.extent(kind)
		if box.y<.12 or Layout.layer(kind)!=2: continue
		mark(body.global_position+Y*.063,body.global_rotation.y,box.x+.57,box.z+.58,.376,true)
		home += 1
	for lamp in space.light_cache:
		if lamp.is_visible_in_tree() and lamp.light_energy>.1:
			var point: Vector3 = lamp.global_position
			point.y += .073-lamp.position.y
			pool(point,0.,3.91,3.91,lamp.light_color,.235)
	for id in space.lamps:
		var lamp: OmniLight3D = space.lamps[id]
		if lamp.is_visible_in_tree() and lamp.light_energy>.1:
			pool(lamp.global_position-Y*(lamp.position.y-.071),lamp.global_rotation.y,2.86,2.86,lamp.light_color,.203)

func lane(g,body: Node3D):
	if not is_instance_valid(body) or not body.is_visible_in_tree() or body.global_position.distance_squared_to(eye)>1420.: return
	var stock: bool = body==g.truck
	var cab = g.controls_cab if stock else body.controls_cab
	if not cab.motorized: return
	var width: float = 2.43 if stock else body.spec[0]
	var depth: float = 5.1 if stock else body.spec[1]
	var offset: Vector3 = g.road_origin()
	var where := body.global_position
	var local: Vector3 = g.to_local(where)
	var y: float = g.floor_at(local)
	if absf(local.y-y)>1.22: return
	var up := Y
	if offset.is_finite():
		var q := Vector2(local.x+offset.x,local.z+offset.z)
		if not Country.inner(q):
			up = Vector3(Country.elevation(q-Vector2.RIGHT)-Country.elevation(q+Vector2.RIGHT),2.,
				Country.elevation(q-Vector2.DOWN)-Country.elevation(q+Vector2.DOWN)).normalized()
	where.y += y-local.y+.079
	var yaw := body.global_rotation.y
	var ground := Basis(Quaternion(Y,up))*Basis(Y,yaw)
	var front: bool = cab.beam and cab.beam.visible
	var stop: int = cab.tail_signal
	var gloss := (.22+sun*.59+moisture*.19)
	vehicles += 1
	for side in [-1.,1.]:
		if front:
			var aim: Vector3 = -cab.beam.global_basis.z
			var spin := atan2(-aim.x,-aim.z)
			var shine := Basis(Quaternion(Y,up))*Basis(Y,spin)
			var at := where+shine*Vector3(side*width*.303,0,-depth*.5-2.78)
			pool(at,spin,1.94,6.09+moisture*1.37,HEAD,gloss*.587,up)
			if moisture>.14 and detail: pool(at,spin,.53,5.8,HEAD,moisture*.55,up)
		if stop:
			var p := where+ground*Vector3(side*width*.338,0.,depth*.5+.59)
			var gain := .18 if stop==1 else .85
			pool(p,yaw,1.05,2.35+moisture*1.85,HEAD if stop==3 else TAIL,gain*gloss,up)
			if stop==2: brake += 1
	if not g.street(): mark(where,yaw,width*1.17,depth*1.1,.477,true)

# Traffic noses point along +Z, opposite the driveable rigs. Move two
# tapered light footprints with each nearby car inside the existing road
# batch. This avoids compiling a new spotlight pass on every material in
# the middle of a night crossing. Player vehicles still light real objects.
func passing(s):
	if sun<=.025 or not s.traffic: return
	var sim = s.traffic
	for i in mini(sim.CARS,sim.visuals.size()):
		var car = sim.visuals[i]
		if not car or not car.headlights or not car.root.is_visible_in_tree(): continue
		var pose: Transform3D = car.root.global_transform
		if pose.origin.distance_squared_to(eye)>44.*44.: continue
		var up := pose.basis.y.normalized()
		var yaw := atan2(pose.basis.z.x,pose.basis.z.z)
		var fade := 1.-smoothstep(32.,43.,pose.origin.distance_to(eye))
		var power := fade*(.72+.23*moisture)*smoothstep(.33,.68,sun)
		if power<.01 or bright+4>lights.instance_count: continue
		var length := 9.5+moisture
		for side in [-1.,1.]:
			var point := pose*Vector3(.593*side,.057,car.nose+.08+length*.5)
			pool(point,yaw+side*.055,4.64,length,HEAD,power,up,true)
			var tail := pose*Vector3(.635*side,.056,-car.nose-.61)
			pool(tail,yaw,1.28,2.46+1.49*moisture,TAIL,power*(.82 if car.stopping else .21),up)
		passers += 1

func town(s):
	if sun<=.025 or not s.avenue or not is_instance_valid(s.land): return
	var anchor: Transform3D = s.land.global_transform
	for lamp in s.avenue.lamps:
		if lamp.is_visible_in_tree():
			var p: Vector3 = lamp.global_position
			p.y += .063-lamp.position.y
			pool(p,0.,6.32,6.32,lamp.light_color,.43*sun)
	if not detail: return
	var local_eye := anchor.affine_inverse()*eye
	for point in s.art.shade_layers.windows:
		if point.distance_squared_to(local_eye)>1610.: continue
		var at: Vector3 = anchor*(point+Vector3(0.,.062,.97))
		var k: int = s.neighbourhood.window_band.get(point,0)
		var strength: float = sun*s.neighbourhood.intensity[k]
		pool(at,0.,3.76,3.63,GOLD,strength*.36)
		pool(at+Vector3(0.,.001,-.15),0.,1.41,3.31,GOLD,strength*.22)
		windows += 1

func update(g):
	if not enabled or not g.is_inside_tree() or not g.day_env or g.players.size()!=2: return
	if not is_instance_valid(stage): setup(g)
	used = 0
	bright = 0
	home = 0
	objects = 0
	vehicles = 0
	passers = 0
	windows = 0
	brake = 0
	detail = g.life.preferences.effects()
	budget = [63,158,224][detail]
	var me = g.current(g.my)
	eye = me.players[g.my].global_position
	sun = maxf(g.calendar.darkness(),.71 if g.street() and g.village.layout.night else 0.)
	moisture = g.calendar.intensity() if g.calendar.weather()==g.calendar.RAIN else 0.
	for p in 2:
		var unit = g.current(p)
		if not unit.seat[p]: foot(unit,p)
		elif unit.mounted_driver(p): lane(unit,unit.mounted_body(p))
	freight(g)
	if g.roster.second: freight(g.roster.second)
	if g.job==g.Job.HOME: room(g)
	elif g.street():
		passing(g.street())
		town(g.street())
	touch.visible_instance_count = used
	lights.visible_instance_count = bright
