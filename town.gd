extends "res://art.gd"

func landscape() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ade2ee")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fffbef")
	env.ambient_light_energy = 0.36
	var sky := WorldEnvironment.new()
	add_child(sky)
	sky.environment = env
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-52,-32,0)
	sun.shadow_enabled = true
	sun.light_energy = 0.37
	sun.directional_shadow_max_distance = 52
	var ground := StaticBody3D.new()
	add_child(ground)
	solid(ground,Vector3(0,-0.5,-10),Vector3(100,1,100))
	box(self,Vector3(0,-0.105,-10),Vector3(100,0.2,100),"96c66e",0)
	box(self,Vector3(0,-0.06,-9),Vector3(9,0.13,65),"daba87",0)
	for z in [1,-21]:
		box(self,Vector3(0,-0.075,z),Vector3(16,0.18,13),"edcf99",0.08)
	for i in range(-28,10,2):
		for s in [-1,1]:
			box(self,Vector3(4.14*s,0.02,i),Vector3(0.1,0.025,1.22),MILK,0)
	for s in [-1,1]:
		solid(ground,Vector3(s*8.25,1,-10),Vector3(0.5,5,43))
		solid(ground,Vector3(0,1,-10+s*20),Vector3(18,5,0.5))
		for z in range(-30,11,2):
			box(self,Vector3(s*8,0.55,z),Vector3(0.24,1.2,0.24),MILK)
			box(self,Vector3(s*8,0.67,z),Vector3(0.16,0.22,2.04),"ffe0ab")
			if z%4 == 0:
				tree(Vector3(s*9.55,0,z))
		for z in [9.7,-29.7]:
			box(self,Vector3(4*s,0.53,z),Vector3(8,0.23,0.2),MILK)
			for i in 4:
				box(self,Vector3((i*2+1)*s,0.51,z),Vector3(0.23,1.07,0.23),MILK)
	for z in [-22,0]:
		var h := group(self,Vector3(0,0,z))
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
			box(self,Vector3(x,0.023,z),Vector3(0.34,0.012,0.11),"e3bd86",0)
		else:
			ball(self,Vector3(x,0.09,z),Vector3(0.26,0.3,0.27),MILK if i%3 else "ffbc35")
	for z in [-8,-11,-14]:
		for s in [-1,1]:
			box(self,Vector3(s*0.4,0.035,z),Vector3(1.04,0.02,0.19),MILK,0).rotation.y = -s*0.5
	for s in [-1,1]:
		box(self,Vector3(3.3*s,0.04,-21),Vector3(0.16,0.04,7),TEAL)
		box(self,Vector3(0,0.04,-21+s*3.5),Vector3(6.7,0.04,0.16),TEAL)
		for z in [-24.5,-17.5]:
			box(self,Vector3(3.5*s,0.9,z),Vector3(0.09,1.8,0.09),WOOD)
			box(self,Vector3(3.5*s+0.37,1.62,z),Vector3(0.74,0.45,0.08),TEAL)
	for i in 6:
		box(self,Vector3(-5.8+i%3,0.53+floori(i/3.0),-2),Vector3(0.97,0.96,0.96),"be814e")
		box(self,Vector3(-5.8+i%3,0.54+floori(i/3.0),-2),Vector3(0.17,0.98,0.98),MILK)
	solid(ground,Vector3(-4.8,1,-2),Vector3(3,2,1))

func tree(pos: Vector3) -> void:
	var n := group(self,pos)
	box(n,Vector3(0,1,0),Vector3(0.52,2.2,0.52),WOOD,0.18)
	ball(n,Vector3(0,2.56,0),Vector3(3.23,3.6,3.1),"539965")
	ball(n,Vector3(0.4,3.52,0),Vector3(2.38,2.78,2.4),"75b449")
	for s in [-1,1]:
		ball(n,Vector3(1.32*s,2.7,0.66),Vector3.ONE*0.33,"ff9844")
