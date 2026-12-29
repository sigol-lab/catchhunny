extends "res://art.gd"

# True while the active address is joined to the main road network.
var street_plot := false
var rehearsal := false
const FieldArt = preload("res://village/field_art.gd")
var field_art := FieldArt.new()
var training_horizon: Node3D
var training_gate: Node3D
var training_stop: CollisionShape3D
var training_area: Node3D
var training_ground: StaticBody3D
var day_sun: DirectionalLight3D
var day_env: Environment
var daylight: ProceduralSkyMaterial

func landscape() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var air := ProceduralSkyMaterial.new()
	daylight = air
	day_env = env
	air.sky_top_color = Color("3998c8")
	air.sky_horizon_color = Color("d6eced")
	air.sky_curve = 0.252
	air.ground_horizon_color = air.sky_horizon_color
	air.ground_bottom_color = Color("9ec5bf")
	air.sun_angle_max = 8
	env.sky = Sky.new()
	env.sky.sky_material = air
	env.fog_enabled = true
	env.fog_light_color = Color("cde3ea")
	env.fog_density = 0.003
	env.fog_sky_affect = 0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e9f1ff")
	env.ambient_light_energy = 0.427
	if not rehearsal:
		var sky := WorldEnvironment.new()
		add_child(sky)
		sky.environment = env
	var sun := DirectionalLight3D.new()
	day_sun = sun
	add_child(sun)
	sun.rotation_degrees = Vector3(-52,-32,0)
	sun.visible = not rehearsal
	sun.shadow_enabled = true
	sun.light_energy = 0.269
	sun.directional_shadow_max_distance = 52
	sun.light_angular_distance = 2.0
	training_area = group(self)
	training_horizon = group(training_area)
	training_gate = group(training_area)
	if not rehearsal and field_art.enabled:
		field_art.valley(self,training_horizon)
	var ground := StaticBody3D.new()
	training_area.add_child(ground)
	training_ground = ground
	solid(ground,Vector3(0,-0.5,-10),Vector3(16,1,40)).set_meta(&"base_floor",true)
	field_art.pave(box(training_horizon,Vector3(0,-0.105,-10),Vector3(128,0.2,128),"81b368",0),FieldArt.MEADOW,"76a660")
	field_art.pave(box(training_area,Vector3(0,-0.06,-9),Vector3(9,0.13,41),"bf9668",0),FieldArt.DIRT,"bc9164")
	for z in [1,-21]:
		field_art.pave(box(training_area,Vector3(0,-0.075,z),Vector3(16,0.18,13),"dcb48b",0.08),FieldArt.BRICK,"ceaa86")
	for i in range(-28,10,2):
		for s in [-1,1]:
			box(training_area,Vector3(4.14*s,0.02,i),Vector3(0.1,0.025,1.22),MILK,0)
	for s in [-1,1]:
		solid(ground,Vector3(s*8.25,1,-10),Vector3(0.5,5,43))
		var stop := solid(ground,Vector3(0,1,-10+s*20),Vector3(18,5,0.5))
		if s>0:
			training_stop = stop
		for z in range(-30,11,2):
			if z%4 == 0 and not ((s<0 and abs(z)<5) or (s>0 and abs(z+22)<5)):
				tree(Vector3(s*10.3,0,z))
		for z in [9.7,-29.7]:
			box(training_gate if z>0 else training_area,Vector3(4*s,0.53,z),Vector3(8,0.23,0.2),MILK)
			for i in 4:
				box(training_gate if z>0 else training_area,Vector3((i*2+1)*s,0.51,z),Vector3(0.23,1.07,0.23),MILK)
	for z in [-22,0]:
		var h := group(training_area,Vector3(0,0,z))
		h.position.x = -12.3 if z == 0 else 12.3
		field_art.storefront(self,h,z==0)
	if field_art.enabled: field_art.rails(training_area)
	for z in [-8,-11,-14]:
		for s in [-1,1]:
			box(training_area,Vector3(s*0.4,0.035,z),Vector3(1.04,0.02,0.19),MILK,0).rotation.y = -s*0.5
	for s in [-1,1]:
		box(training_area,Vector3(3.3*s,0.04,-21),Vector3(0.16,0.04,7),TEAL)
		box(training_area,Vector3(0,0.04,-21+s*3.5),Vector3(6.7,0.04,0.16),TEAL)
		for z in [-24.5,-17.5]:
			box(training_area,Vector3(3.5*s,0.9,z),Vector3(0.09,1.8,0.09),WOOD)
			box(training_area,Vector3(3.5*s+0.37,1.62,z),Vector3(0.74,0.45,0.08),TEAL)
	for i in 6:
		var location := Vector3(-5.8+i%3,.504+.971*floori(i/3.),-2)
		var key: String = preload("res://furniture.gd").PARCELS[(i+i/3)%3]
		field_art.stamp(training_area,"moving",key,FieldArt.pose(location),92.)
	solid(ground,Vector3(-4.8,1,-2),Vector3(3,2,1))
	village_details()

func tree(pos: Vector3,parent: Node3D=null,variety:="") -> void:
	field_art.plant(parent if parent else training_area,pos,variety)

func village_details() -> void:
	var props := group(training_area)
	# Festival pennants span the arrival and the start.
	for z in [-26,-7,7]:
		for s in [-1,1]:
			box(props,Vector3(s*7.66,2.65,z),Vector3(0.16,5.3,0.16),WOOD,0.035)
			ball(props,Vector3(s*7.66,5.33,z),Vector3.ONE*0.32,MILK)
		for i in range(-10,11):
			var y := 4.3+0.009*i*i
			box(props,Vector3(i*0.75,y,z),Vector3(0.81,0.04,0.04),"62432c",0.01).rotation.z = i*0.024
			box(props,Vector3(i*0.75,y-0.21,z),Vector3(0.37,0.45,0.055),[MILK,"e46854","f5bb35",TEAL][(i+10)%4],0.025).rotation.z = i*0.024
	batch_props(props)

func batch_props(container: Node3D) -> void:
	# Batch identical, stationary details. Moving pieces stay separate.
	var batches := {}
	for n in container.get_children():
		# Catalog scenes have embedded materials and an explicit draw range.
		# Leave their spatial batches intact, including shadow/LOD settings.
		if n is MeshInstance3D and n.mesh and n.material_override and n.visibility_range_end==0:
			var key := str(n.mesh.get_instance_id(),"/",n.material_override.get_instance_id())
			if not batches.has(key):
				batches[key] = []
			batches[key].append(n)
	for nodes in batches.values():
		if nodes.size()<4:
			continue
		var batch := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = nodes[0].mesh
		mm.instance_count = nodes.size()
		batch.multimesh = mm
		batch.material_override = nodes[0].material_override
		# Build static instance transforms before registration. A preview may
		# be requested between physics ticks, with no motion to interpolate.
		for i in nodes.size():
			mm.set_instance_transform(i,nodes[i].transform)
			nodes[i].free()
		container.add_child(batch)
