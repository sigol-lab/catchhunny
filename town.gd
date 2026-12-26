extends "res://art.gd"

# True while the active address is joined to the main road network.
var street_plot := false
var rehearsal := false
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
	air.sky_top_color = Color("559bc6")
	air.sky_horizon_color = Color("ffeecc")
	air.sky_curve = 0.38
	air.ground_horizon_color = air.sky_horizon_color
	air.ground_bottom_color = Color("9ec5bf")
	air.sun_angle_max = 8
	env.sky = Sky.new()
	env.sky.sky_material = air
	env.fog_enabled = true
	env.fog_light_color = Color("ffefdf")
	env.fog_density = 0.003
	env.fog_sky_affect = 0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fffbff")
	env.ambient_light_energy = 0.46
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
	sun.light_energy = 0.30
	sun.directional_shadow_max_distance = 52
	sun.light_angular_distance = 2.0
	training_area = group(self)
	training_horizon = group(training_area)
	training_gate = group(training_area)
	if not rehearsal:
		scenic_hills()
	var ground := StaticBody3D.new()
	training_area.add_child(ground)
	training_ground = ground
	solid(ground,Vector3(0,-0.5,-10),Vector3(16,1,40)).set_meta(&"base_floor",true)
	box(training_horizon,Vector3(0,-0.105,-10),Vector3(128,0.2,128),"81b368",0)
	box(training_area,Vector3(0,-0.06,-9),Vector3(9,0.13,41),"bf9668",0)
	for z in [1,-21]:
		box(training_area,Vector3(0,-0.075,z),Vector3(16,0.18,13),"dcb48b",0.08)
	for i in range(-28,10,2):
		for s in [-1,1]:
			box(training_area,Vector3(4.14*s,0.02,i),Vector3(0.1,0.025,1.22),MILK,0)
	for s in [-1,1]:
		solid(ground,Vector3(s*8.25,1,-10),Vector3(0.5,5,43))
		var stop := solid(ground,Vector3(0,1,-10+s*20),Vector3(18,5,0.5))
		if s>0:
			training_stop = stop
		for z in range(-30,11,2):
			box(training_area,Vector3(s*8,0.55,z),Vector3(0.24,1.2,0.24),MILK)
			box(training_area,Vector3(s*8,0.67,z),Vector3(0.16,0.22,2.04),"ffe0ab")
			if z%4 == 0 and not ((s<0 and abs(z)<5) or (s>0 and abs(z+22)<5)):
				tree(Vector3(s*10.3,0,z))
		for z in [9.7,-29.7]:
			box(training_gate if z>0 else training_area,Vector3(4*s,0.53,z),Vector3(8,0.23,0.2),MILK)
			for i in 4:
				box(training_gate if z>0 else training_area,Vector3((i*2+1)*s,0.51,z),Vector3(0.23,1.07,0.23),MILK)
	for z in [-22,0]:
		var h := group(training_area,Vector3(0,0,z))
		h.position.x = -12.3 if z == 0 else 12.3
		box(h,Vector3(0,1.75,0),Vector3(6.4,3.5,6),"d86449" if z == 0 else "f3b855",0.13)
		for s in [-1,1]:
			box(h,Vector3(s*1.76,4,0),Vector3(4,0.34,6.82),"40586b",0.11).rotation.z = -s*0.38
			box(h,Vector3(s*3.21,1.69,0),Vector3(0.15,2.99,2.5),WOOD)
			for side in [-1,1]:
				box(h,Vector3(s*3.23,1.94,2.1*side),Vector3(0.18,1.16,1.12),MILK)
				box(h,Vector3(s*3.34,1.94,2.1*side),Vector3(0.12,0.94,0.9),"537887")
	var rng := RandomNumberGenerator.new()
	rng.seed = 651
	for i in 94:
		var z := rng.randf_range(-29,9)
		var x := rng.randf_range(5,7.7) * (-1 if i%2 else 1)
		if z > -6 or z < -14:
			box(training_area,Vector3(x,0.023,z),Vector3(0.34,0.012,0.11),"e3bd86",0)
		else:
			ball(training_area,Vector3(x,0.09,z),Vector3(0.26,0.3,0.27),MILK if i%3 else "ffbc35")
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
		box(training_area,Vector3(-5.8+i%3,0.53+floori(i/3.0),-2),Vector3(0.97,0.96,0.96),"be814e")
		box(training_area,Vector3(-5.8+i%3,0.54+floori(i/3.0),-2),Vector3(0.17,0.98,0.98),MILK)
	solid(ground,Vector3(-4.8,1,-2),Vector3(3,2,1))
	village_details()

func tree(pos: Vector3, parent: Node3D=null) -> void:
	var n := group(parent if parent else training_area,pos)
	box(n,Vector3(0,1,0),Vector3(0.52,2.2,0.52),WOOD,0.18)
	ball(n,Vector3(0,2.56,0),Vector3(3.23,3.6,3.1),"539965",16)
	ball(n,Vector3(0.4,3.52,0),Vector3(2.38,2.78,2.4),"75b449",16)
	for s in [-1,1]:
		ball(n,Vector3(1.32*s,2.7,0.66),Vector3.ONE*0.33,"ff9844",12)

func scenic_hills() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 194
	var props := group(training_horizon)
	for i in 24:
		var a := TAU*i/24
		var ray := Vector3(cos(a),0,sin(a))
		var hill := Vector3(0,-3,-10)+ray*rng.randf_range(43,52)
		ball(props,hill,Vector3(35,rng.randf_range(15,28),36),["87ac96","7ea99a","91af8d"][i%3])
		var cloud := Vector3(0,rng.randf_range(12,19),-10)+ray*52
		for j in 4:
			var drift := Vector3(-sin(a),0,cos(a)) * (j-1.5)*2.1
			ball(props,cloud+drift,Vector3(5.5,2.0+sin(j*1.05)*3.9,3.2),"fff8e9")
	for i in 11:
		for s in [-1,1]:
			var at := Vector3((i-5)*3.6,-1,-10+s*27)
			ball(props,at,Vector3(5,3.2+rng.randf_range(0,1.2),5),"6eab65" if i%2 else "8cba53")
	for i in 19:
		var at := Vector3(rng.randf_range(-26,26),0,rng.randf_range(-33,13))
		if absf(at.x)<14:
			continue
		var roof: String = ["d47c4c","c1504f","457480","bd7747"][i%4]
		box(props,at+Vector3.UP*1.55,Vector3(4.2,3.1,4.1),MILK,0.13)
		for s in [-1,1]:
			box(props,at+Vector3(1.18*s,3.35,0),Vector3(2.65,0.31,4.66),roof,0.13).rotation.z=-s*0.48
			box(props,at+Vector3(2.11*s,1.55,0),Vector3(0.15,1.3,1.15),"51707a")
		box(props,at+Vector3(0,1.32,2.05),Vector3(1.4,2.6,0.2),WOOD)
	for x in [-10,10]:
		var mill := group(props,Vector3(x,0,-36))
		box(mill,Vector3(0,3,0),Vector3(3.8,6,3.8),MILK,0.5)
		ball(mill,Vector3(0,6.1,0),Vector3(4.4,3.65,4.4),"b85a43")
		var vanes := group(mill,Vector3(0,5.6,2.6))
		for j in 4:
			var spoke := group(vanes)
			spoke.rotation.z = TAU*j/4
			box(spoke,Vector3(0,1.97,0),Vector3(0.16,4.5,0.16),WOOD)
			box(spoke,Vector3(0.36,2.9,0),Vector3(0.68,2.66,0.10),MILK)
			box(spoke,Vector3(0.36,4.03,0),Vector3(0.69,0.24,0.135),"ec9650")
		ball(vanes,Vector3.ZERO,Vector3.ONE*0.8,"9a4c34")
		create_tween().set_loops().tween_property(vanes,"rotation:z",-TAU,27.0).from(0.0)
	batch_props(props)

func village_details() -> void:
	var props := group(training_area)
	for signum in [-1,1]:
		var z := 0 if signum<0 else -22
		var house := group(props,Vector3(signum*9,0,z))
		house.rotation.y = -signum*PI/2
		box(house,Vector3(0,3.75,0.14),Vector3(4.5,0.94,0.22),"71412f",0.1)
		var label := Label3D.new()
		house.add_child(label)
		label.position = Vector3(0,3.78,0.29)
		label.font_size = 80
		label.pixel_size = 0.008
		label.text = "HUNNY & CO." if signum<0 else "HONEY LOAF"
		label.modulate = Color(MILK)
		label.outline_size = 0
		for j in 13:
			var fabric := MILK if j%2 else ("ef7650" if signum>0 else "379383")
			box(house,Vector3((j-6)*0.45,3.05,0.56),Vector3(0.46,0.16,1.38),fabric).rotation.x = 0.30
			box(house,Vector3((j-6)*0.45,2.86,1.18),Vector3(0.46,0.42,0.2),fabric,0.09)
		for dx in [-1,1]:
			box(house,Vector3(dx*2.08,1.24,0.18),Vector3(1.2,0.13,0.4),WOOD)
			for k in 4:
				ball(house,Vector3(dx*2.08+(k-1.5)*0.26,1.42,0.24),Vector3.ONE*0.3,"e86567" if k%2 else "ffd653")
			box(house,Vector3(dx*0.64,1.43,0.033),Vector3(0.975,2.45,0.13),"a56d40")
			ball(house,Vector3(dx*0.32,1.19,0.10),Vector3.ONE*0.14,"ffb839")
		box(house,Vector3(0,0.14,0.57),Vector3(3.3,0.28,1.8),"d9b38a")
	# Two rows of festival lights span the arrival and the start.
	for z in [-26,-7,7]:
		for s in [-1,1]:
			box(props,Vector3(s*7.66,2.65,z),Vector3(0.16,5.3,0.16),WOOD,0.035)
			ball(props,Vector3(s*7.66,5.33,z),Vector3.ONE*0.32,MILK)
		for i in range(-10,11):
			var y := 4.3+0.009*i*i
			box(props,Vector3(i*0.75,y,z),Vector3(0.81,0.04,0.04),"62432c",0.01).rotation.z = i*0.024
			box(props,Vector3(i*0.75,y-0.21,z),Vector3(0.37,0.45,0.055),[MILK,"e46854","f5bb35",TEAL][(i+10)%4],0.025).rotation.z = i*0.024
	var rng := RandomNumberGenerator.new()
	rng.seed = 2123
	for s in [-1,1]:
		for i in 46:
			var z := rng.randf_range(-28,9.3)
			var x: float = s*rng.randf_range(7.8,8.6)
			if absf(z+22)<3.5 and s==1:
				continue
			var pos := Vector3(x,0,z)
			ball(props,pos,Vector3(1.27,0.82,1.63),"669f4d" if i%2 else "77af4e")
			for j in 4:
				var spot := pos + Vector3(-0.38*s,rng.randf_range(0.29,0.61),rng.randf_range(-0.46,0.46))
				ball(props,spot,Vector3(0.21,0.18,0.21),["ffb431","f67664",MILK,"ffdc85"][i%4])
	for z in [-12,-4,5]:
		var mailbox := group(props,Vector3(6.75,0,z))
		box(mailbox,Vector3(0,0.6,0),Vector3(0.16,1.2,0.16),WOOD)
		box(mailbox,Vector3(0,1.25,0),Vector3(0.67,0.62,0.88),RED,0.18)
		box(mailbox,Vector3(0,1.36,0.455),Vector3(0.45,0.086,0.03),DARK)
		box(mailbox,Vector3(-0.35,1.51,0),Vector3(0.06,0.57,0.08),MILK)
		box(mailbox,Vector3(-0.35,1.75,0.08),Vector3(0.08,0.22,0.25),"ffca43")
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
		container.add_child(batch)
		for i in nodes.size():
			mm.set_instance_transform(i,nodes[i].transform)
			nodes[i].free()
