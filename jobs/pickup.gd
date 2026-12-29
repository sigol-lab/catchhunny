extends RefCounted
## Runtime import also works in portable builds without an editor import cache.
const SIDE_CENTER := Vector3(1.029,1.77,1.544)
const SIDE_SIZE := Vector3(.17,.692,1.77)
const SOURCE := "res://assets/vehicles/pickup.glb"
static var prefab: PackedScene
var model: Node3D
var panels := []
var sockets := []
var chairs := []
var gate: CollisionShape3D
var door_shapes := []
var hood_shape: CollisionShape3D

func part(id: String) -> Node3D:
	return model.get_node(NodePath(id))

func paint(color: Color):
	for panel in panels:
		var source: BaseMaterial3D = panel.mesh.surface_get_material(0)
		var finish := preload("res://jobs/fleet_model.gd").coating(source,color) if color.a>0. else null
		if panel.get_surface_override_material(0)!=finish:
			panel.set_surface_override_material(0,finish)

func build(r):
	if not prefab:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_file(SOURCE,state)
		if err!=OK:
			push_error("Pickup GLB unavailable: "+str(err))
			return false
		var scene := doc.generate_scene(state)
		preload("res://jobs/coach_finish.gd").install(scene)
		var packed := PackedScene.new()
		err = packed.pack(scene)
		scene.free()
		if err!=OK:
			return false
		prefab = packed
	model = prefab.instantiate()
	r.shell.add_child(model)
	var g = r.site.game
	for id in ["body","door_L","door_R","hood","tailgate","pillar_L","pillar_R","post_L","post_R"]:
		panels.append(part(id))
	for k in 4:
		var tire := part("wheel_"+str(k))
		var outer: Node3D = g.group(r.under,tire.position)
		tire.reparent(outer,false)
		tire.position = Vector3.ZERO
		r.wheels.append([outer,tire,0.636,k<2])
		sockets.append(part("cargo_"+str(k)))
	for suffix in ["_L","_R"]:
		var door := part("door"+suffix)
		r.controls_cab.doors.append(door)
		var pane := door.get_node("window"+suffix)
		r.controls_cab.windows.append(pane)
		r.glass.append(pane)
		r.lights.append(part("headlamp"+suffix))
		r.blinkers.append(part("taillamp"+suffix))
		chairs.append(part("seat"+suffix))
		door_shapes.append(g.solid(r,Vector3.ZERO,Vector3(0.111,0.797,1.255)))
		var arm: Node3D = g.group(r.shell,Vector3(-0.41 if suffix=="_L" else 0.41,1.904,-1.112))
		arm.rotation.x = .232
		g.box(arm,Vector3(-.101,.074,-.026),Vector3(.258,.023,.026),"343942",.008).rotation.z = -.486
		g.box(arm,Vector3(-.17,.128,-.019),Vector3(.56,.032,.033),"1b262e",.012).rotation.z = -.094
		g.box(arm,Vector3(-.17,.128,-.039),Vector3(.29,.016,.017),"586469",.007).rotation.z = -.094
		r.controls_cab.wipers.append(arm)
	r.glass.append(part("glass"))
	r.controls_cab.hood = part("hood")
	r.steering = part("steering")
	r.tail = part("tailgate")
	r.plate = part("bed")
	# Separate low chassis, cab and open-topped bed. No concave moving collider.
	g.solid(r,Vector3(0,0.926,0),Vector3(2.225,1.0,4.85))
	r.cab_floor = g.solid(r,Vector3(0,1.954,-0.206),Vector3(2.04,1.05,1.722))
	g.solid(r,Vector3(0,1.492,-1.736),Vector3(2.16,0.28,1.38))
	g.solid(r,Vector3(0,1.467,1.522),Vector3(1.892,0.086,1.578))
	for side in [-1,1]:
		g.solid(r,SIDE_CENTER*Vector3(side,1,1),SIDE_SIZE)
		g.solid(r,Vector3(0,1.15,2.5*side),Vector3(1.85,0.21,0.19))
		for axle in [-1,1]:
			# A tyre can roll over an edge. Square wheel proxies trapped
			# the truck on the back of a boom as if the tyre were a hook.
			var wheel := CollisionShape3D.new()
			var tread := CylinderShape3D.new()
			tread.radius = .531
			tread.height = .47
			wheel.shape = tread
			wheel.rotation.z = PI*.5
			wheel.position = Vector3(.916*side,.556,1.554*axle)
			r.add_child(wheel)
	gate = g.solid(r,Vector3.ZERO,Vector3(1.88,0.684,0.109))
	hood_shape = g.solid(r,Vector3.ZERO,Vector3(1.72,0.087,1.06))
	sync(r)
	return true

func rail_top(r) -> float:
	var v := SIDE_CENTER+SIDE_SIZE*.5
	return maxf(r.to_global(v).y,r.to_global(Vector3(-v.x,v.y,v.z)).y)

func sync(r):
	gate.transform = r.shell.transform*r.tail.transform.translated_local(Vector3.UP*0.342)
	hood_shape.transform = r.shell.transform*r.controls_cab.hood.transform.translated_local(Vector3.FORWARD*0.53)
	for k in 2:
		door_shapes[k].transform = r.shell.transform*r.controls_cab.doors[k].transform.translated_local(Vector3(0,0.397,0.629))

func slot_at(r,idx: int,size: Vector3) -> Transform3D:
	var center: Vector3 = sockets[idx].position
	if size.x>0.83:
		center.x = 0
	if size.z>0.75:
		center.z = r.plate.position.z
	return r.transform*r.shell.transform*Transform3D(Basis.IDENTITY,center+Vector3.UP*size.y*0.5)

func fit(r,j: int) -> int:
	var site = r.site
	var size: Vector3 = site.dims[j]
	if size.x>1.86 or size.z>1.52:
		return -1
	var occupied := 0
	for i in site.goods.size():
		if site.owner_id[i]==r.machine_id and site.state[i]==site.CARGO and site.slot[i] in [0,1,2,3]:
			occupied |= footprint(site.dims[i])<<site.slot[i]
	var mask := footprint(size)
	for i in 4:
		if (size.x>0.83 and i%2==1) or (size.z>0.75 and i>=2):
			continue
		if (occupied&(mask<<i))==0:
			return i
	return -1

func footprint(size: Vector3) -> int:
	var bits := 3 if size.x>0.83 else 1
	return bits|(bits<<2) if size.z>0.75 else bits
