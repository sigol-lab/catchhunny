extends RefCounted
## Short-lived neighbourhood marks. Store positions in the scenery frame
## so streaming in a work lot does not move prints across the island.
const B = preload("res://village/backroads.gd")
const PAINT = preload("res://village/track.gdshader")
const Y := Vector3.UP
const MAX := 384
var meadow := preload("res://village/meadow.gd").new()
var mist := preload("res://village/motes.gd").new()
var tracts: MultiMeshInstance3D
var surface: ShaderMaterial
var frame := Transform3D.IDENTITY
var near := Vector3.ZERO
var last := {}
var step := {}
var timer := 0.
var seconds := 0.
var idle := 0.
var at := 0
var count := 0
var limit := 0
var simulated := 0
var tracked := [0,0,0,0,0]
var car := [Vector3.ZERO,Vector3.ZERO]
var tail := [Vector3.ZERO,Vector3.ZERO]
var winter := false
var wisps := 0
var quality := 1
var damp := 0.
var enabled := DisplayServer.get_name()!="headless" or "--inspect-art" in OS.get_cmdline_user_args()
var district := 0

func setup(s):
	var base := PlaneMesh.new()
	base.size = Vector2.ONE
	surface = ShaderMaterial.new()
	surface.shader = PAINT
	base.material = surface
	tracts = MultiMeshInstance3D.new()
	tracts.name = "Travellers"
	var ink := MultiMesh.new()
	ink.transform_format = MultiMesh.TRANSFORM_3D
	ink.use_custom_data = true
	ink.mesh = base
	ink.instance_count = MAX
	ink.visible_instance_count = 0
	tracts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracts.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	tracts.multimesh = ink
	s.scenery.add_child(tracts)
	district = s.scenery.get_instance_id()
	clear()

func clear():
	if is_instance_valid(tracts): tracts.multimesh.visible_instance_count = 0
	last.clear()
	step.clear()
	car.fill(Vector3.ZERO)
	tail.fill(Vector3.ZERO)
	seconds = 0.
	at = 0
	count = 0
	idle = 0.

func stamp(v: Vector3,yaw: float,width: float,depth: float,kind: int,strength: float):
	if not is_instance_valid(tracts) or limit<=0: return
	var p := Vector2(v.x,v.z)
	var h := B.elevation(p)
	if absf(h-v.y)>1.05: return
	var normal := Y
	if not B.inner(p):
		normal = Vector3(B.elevation(p-Vector2.RIGHT)-B.elevation(p+Vector2.RIGHT),2.,
			B.elevation(p-Vector2.DOWN)-B.elevation(p+Vector2.DOWN)).normalized()
	v.y = h+(.054 if B.inner(p) else .024)
	var pose := Basis(Quaternion(Y,normal))*Basis(Y,yaw)
	var batch := tracts.multimesh
	batch.set_instance_transform(at,Transform3D(pose.scaled_local(Vector3(width,1.,depth)),v))
	batch.set_instance_custom_data(at,Color(float(kind),seconds,strength,0.))
	at = (at+1)%limit
	count = mini(limit,count+1)
	tracked[kind] += 1
	idle = 0.

func walk(id: int,v: Vector3,animal:=false):
	var prev: Vector3 = last.get(id,v)
	if not last.has(id): last[id] = v
	var delta := v-prev
	delta.y = 0.
	if delta.length() < (.31 if animal else .515): return
	last[id] = v
	if delta.length_squared()>6.25: return
	var dir := delta.normalized()
	var side: int = -step.get(id,1)
	step[id] = side
	var point := v+dir.cross(Y)*side*(.102 if animal else .165)
	var yaw := atan2(-dir.x,-dir.z)
	if animal:
		stamp(point,yaw,.151,.166,0,.616)
		stamp(point-dir*.158,yaw,.136,.153,0,.57)
	else: stamp(point,yaw+side*.112,.225,.334,1,.539)

func tyre(id: int,v: Vector3,width: float,snow: bool):
	var prev: Vector3 = last.get(id,v)
	if not last.has(id): last[id] = v
	var step_size := v-prev
	var dist := step_size.length()
	if dist<.236: return
	last[id] = v
	if dist>5.1: return
	var heading := atan2(-step_size.x,-step_size.z)
	var n := mini(4,ceili(dist/.75))
	for k in n:
		var point := v.lerp(prev,(k+.5)/n)
		stamp(point,heading,width,dist/n+.001,2 if snow else 3,.412 if snow else .369)

func road(s,g,p: int,body: Node3D,h: float):
	if not is_instance_valid(body) or not body.is_visible_in_tree(): return
	var stock: bool = body==g.truck
	if not stock and (body.spec.is_empty() or body.kind in [body.BOAT,body.SKATE,body.TROLLEY]): return
	var v := frame*body.global_position
	if v.distance_squared_to(near)>45.*45.: return
	var center := Vector2(v.x,v.z)
	if absf(v.y-B.elevation(center))>1.05: return
	var width: float = 2.4 if stock else body.spec[0]
	var depth: float = 5.1 if stock else body.spec[1]
	var speed: float = g.speed if stock else body.speed
	var direction := (frame.basis*body.global_basis.z).normalized()
	var right := (frame.basis*body.global_basis.x).normalized()
	var press := Vector3(body.global_position.x,body.global_position.z,width*.77)
	car[p] = press
	if tail[p].z==0. or tail[p].distance_to(press)>13.: tail[p] = press
	tail[p] = tail[p].lerp(press,1.-exp(-h*3.))
	var snow := winter or v.y>68.
	var gravel := not B.inner(center) and B.gravel(center)>.39
	var dark: bool = not stock and body.hard_stop()
	var paint: bool = snow or gravel or dark or damp>.24
	for lane in 2:
		var side := 2*lane-1
		var base := v+right*side*(width*.389)+direction*depth*.29*signf(speed)
		var key := 60+p*2+lane
		if paint and absf(speed)>.4:
			tyre(key,base,clampf(width*.115,.126,.41),snow)
		else: last.erase(key)
		if quality and absf(speed)>4. and (gravel or damp>.22 or snow):
			var origin: Vector3 = s.scenery.to_global(base)+Y*.139
			var volume := 16+9*quality
			var push := body.global_basis.z*signf(speed)*minf(3.1,absf(speed)*.24)+Y*1.38+body.global_basis.x*side*.688
			if damp>.22:
				mist.emit(s.scenery,"Wake%d"%key,origin,Color(.74,.873,.97,.86),volume,.395,Vector2(.093,.174),Vector3(.112,.044,.136),push*1.48,-Y*11.)
			else:
				var color := Color(.885,.943,1.,.535) if snow else Color(.847,.646,.385,.413)
				mist.emit(s.scenery,"Dust%d"%key,origin,color,volume,.83,Vector2(.79,.52),Vector3(.091,.016,.14),push*.76,-Y*.54)
			wisps += 1

func passers(s):
	if not s.pets.ready or not quality: return
	for i in s.pets.animals.size():
		var pet = s.pets.animals[i]
		var v: Vector3 = pet.node.position
		var key: int = 10+i
		if i in s.pets.carried or not pet.node.is_visible_in_tree() or v.distance_squared_to(near)>324.:
			last.erase(key)
			continue
		walk(key,v,true)

func air(g,s,weather):
	var high := not B.inner(Vector2(near.x,near.z))
	var where: Vector3 = s.scenery.to_global(near)
	if quality>0 and high and (weather.weather()==weather.MIST or near.y>18. or weather.morning>.19):
		mist.emit(s.scenery,"Mist",where+Y*1.4,Color(.799,.872,.899,.103),17,4.7,Vector2(10.,2.1),Vector3(11.,1.1,9.),Vector3(.94,.12,.14),Y*.06)
		wisps += 1
	if quality>0 and weather.weather()==weather.CLEAR and weather.darkness()<.25 and not winter:
		mist.emit(s.scenery,"Pollen",where+Y*1.9,Color(1.,.877,.515,.76),24*quality,3.6,Vector2(.047,.043),Vector3(4.7,1.6,4.7),Vector3(.277,.15,.042),Y*.024)
		wisps += 1

func update(g,dt: float):
	if not enabled or not g.is_inside_tree() or not g.day_env or g.players.size()!=2: return
	timer += dt
	if timer<.047: return
	var h := timer
	timer = 0.
	var s = g.street()
	var actor = g.current(g.my)
	if not s or not is_instance_valid(s.scenery) or not s.scenery.is_inside_tree() or not actor.on_road(g.my):
		if count or not last.is_empty(): clear()
		mist.finish()
		meadow.clear()
		return
	if not is_instance_valid(tracts) or district!=s.scenery.get_instance_id(): setup(s)
	quality = g.life.preferences.effects()
	var weather = g.calendar
	var cold: bool = weather.season()==0 or weather.weather()==weather.SNOW
	var cap: int = [98,245,MAX][quality]
	if winter!=cold or seconds>2700. or limit!=cap: clear()
	winter = cold
	limit = cap
	damp = weather.intensity() if weather.weather()==weather.RAIN else 0.
	frame = s.scenery.global_transform.affine_inverse()
	near = frame*actor.players[g.my].global_position
	wisps = 0
	seconds += h
	idle += h
	car.fill(Vector3.ZERO)
	for p in 2:
		var unit = g.current(p)
		if not unit.on_road(p) or not unit.players[p].is_visible_in_tree():
			last.erase(p)
			continue
		if unit.seat[p]:
			last.erase(p)
			if unit.mounted_driver(p): road(s,unit,p,unit.mounted_body(p),h)
		else:
			last.erase(60+p*2)
			last.erase(61+p*2)
			tail[p] = Vector3.ZERO
			var v: Vector3 = frame*unit.players[p].global_position
			if not unit.air[p] and (winter or v.y>68.): walk(p,v)
			if winter and quality and fposmod(seconds+p*1.24,2.74)<.77 and not g.life.roadtrip.shelter(p):
				var head: Node3D = unit.dolls[p].head
				mist.emit(s.scenery,"Breath%d"%p,head.to_global(Vector3(0.,-.126,.57)),Color(.855,.939,1.,.377),17,.67,Vector2(.37,.258),Vector3(.04,.018,.012),head.global_basis.z*.534,Y*.92)
				wisps += 1
	if winter: passers(s)
	air(g,s,weather)
	mist.finish()
	meadow.update(s,Vector2(near.x,near.z),quality,weather,car[0],car[1],tail[0],tail[1])
	simulated += 1
	surface.set_shader_parameter("seconds",seconds)
	tracts.multimesh.visible_instance_count = count if idle<14. else 0
