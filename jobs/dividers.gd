extends Node3D
# Rolling wooden dividers. Their wheel track constrains five of the six
# degrees of freedom. Doors have mass, no binary "open" interaction.
const COUNT := 6
const STOP := 2.56
const SLATS := ["8b5139","aa6844","cd8454","ab6947"]
const IVY := ["35875e","8cbe56","447954","619a48"]
var leaves: Array[RigidBody3D] = []
var starts: Array[Vector3] = []
var signs: Array[float] = []
var faces: Array[Node3D] = []
var game

func make(g, at: Vector3, side: int, sign_z: int, tint: String) -> void:
	game = g
	var start := at-Vector3(side*0.38,0,0)
	starts.append(start)
	signs.append(float(sign_z))
	var rail := start+Vector3(0,0,sign_z*STOP*0.5)
	for y in [0.076,2.28]:
		g.box(self,rail+Vector3.UP*y,Vector3(0.19,0.057,STOP+2.52),"56423f")
	for index in 2:
		var limit := start+Vector3(0,0,sign_z*(STOP*index+1.19*(2*index-1)))
		g.box(self,limit+Vector3.UP*0.12,Vector3(0.25,0.115,0.16),"e1bf78")
	var b := RigidBody3D.new()
	add_child(b)
	b.name = "Divider%d"%leaves.size()
	leaves.append(b)
	b.position = start
	b.gravity_scale = 0
	b.mass = 28.0
	b.axis_lock_linear_x = true
	b.axis_lock_linear_y = true
	b.axis_lock_angular_x = true
	b.axis_lock_angular_y = true
	b.axis_lock_angular_z = true
	b.linear_damp = 2.6
	b.continuous_cd = true
	b.collision_mask = 2|8|32
	b.collision_layer = 0
	b.freeze = true
	var contact := PhysicsMaterial.new()
	contact.friction = 0.28
	b.physics_material_override = contact
	g.solid(b,Vector3(0,1.12,0),Vector3(0.216,2.0,2.14))
	var art: Node3D = g.group(b)
	faces.append(art)
	for k in 9:
		g.box(art,Vector3(0,1.12,(k-4)*0.235),Vector3(0.15,1.98,0.231),SLATS[k%4],0.026)
	for y in [0.26,1.9]:
		g.box(art,Vector3(0,y,0),Vector3(0.206,0.19,2.14),tint)
	for s in [-1,1]:
		g.box(art,Vector3(0,1.16,s*1.02),Vector3(0.21,2.02,0.13),"67453c")
		for y in [0.15,2.19]:
			g.ball(art,Vector3(0,y,s*0.77),Vector3(0.26,0.2,0.2),"393540")
		g.box(art,Vector3(s*0.108,1.11,0),Vector3(0.1,0.68,0.68),tint,0.07).rotation.x = PI*0.25
		for i in 5:
			var angle := i*TAU/5
			g.ball(art,Vector3(s*0.158,1.11+sin(angle)*0.138,cos(angle)*0.138),Vector3(0.072,0.19,0.19),"fff0c9")
		g.ball(art,Vector3(s*0.181,1.11,0),Vector3(0.091,0.16,0.16),"faae3f")
		for corner in [-1,1]:
			g.box(art,Vector3(0.147*s,1.11,corner*0.79),Vector3(0.106,0.42,0.09),"f1bc60",0.035)
	for i in 18:
		var z := sign_z*(i*0.251-0.84)
		var y := 2.28-0.074*sin(i*0.84)
		g.ball(self,start+Vector3(-side*0.12,y,z),Vector3(0.32,0.23,0.4),IVY[i%4])
		if i%5==0:
			g.ball(self,start+Vector3(-side*0.27,y-0.055,z),Vector3(0.15,0.16,0.15),"ffe7ec")
	g.batch_props(art)

func reset(active: bool, watching: bool):
	for i in leaves.size():
		var b := leaves[i]
		b.freeze = true
		b.visible = true
		b.collision_layer = 1 if active else 0
		b.position = starts[i]
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		faces[i].show()
	pause(not active or watching)

func pause(value: bool):
	for b in leaves:
		b.freeze = value or not b.visible

func shift(i: int) -> float:
	return (leaves[i].position.z-starts[i].z)*signs[i]

func shove(here: Vector3, direction: Vector2) -> bool:
	for i in leaves.size():
		var b := leaves[i]
		if not b.visible: continue
		var gap := here-b.position
		if absf(gap.x)>1.36 or absf(gap.z)>1.48 or gap.y>2.2:
			continue
		var axis := signs[i]
		var distance := shift(i)
		if absf(direction.y)>0.33:
			axis = signf(direction.y)
		elif absf(gap.z)>0.44:
			axis = -signf(gap.z)
		elif distance>STOP*0.74:
			axis = -axis
		b.sleeping = false
		b.apply_central_impulse(Vector3(0,0,axis*158.0))
		return true
	return false

func shoulder(body: CharacterBody3D, walking: Vector2) -> void:
	if walking.length_squared()<0.08:
		return
	for i in body.get_slide_collision_count():
		var impact := body.get_slide_collision(i)
		var panel := impact.get_collider()
		if not panel is RigidBody3D or panel not in leaves:
			continue
		var normal := impact.get_normal()
		var against := maxf(0,-Vector2(normal.x,normal.z).dot(walking))
		var push := -normal.z*against+walking.y*absf(normal.x)*0.56
		if absf(push)>0.06:
			panel.apply_central_force(Vector3(0,0,clampf(push,-1,1)*248.0))
		return

func tick() -> void:
	for i in leaves.size():
		var b := leaves[i]
		var amount := shift(i)
		var rate := b.linear_velocity.z*signs[i]
		if amount<0 or amount>STOP:
			b.position = starts[i]+Vector3(0,0,clampf(amount,0,STOP)*signs[i])
			if (amount<0 and rate<0) or (amount>STOP and rate>0):
				b.linear_velocity = Vector3.ZERO
		elif absf(rate)>6:
			b.linear_velocity = Vector3(0,0,signf(rate)*6*signs[i])

func sightline(cam: Camera3D, points: Array[Vector3]) -> void:
	for i in leaves.size():
		var block := AABB(leaves[i].position-Vector3(0.19,0.0,1.3),Vector3(0.38,2.32,2.6))
		var show_art := true
		for v in points:
			if block.intersects_segment(cam.position-global_position,v)!=null:
				show_art = false
				break
		faces[i].visible = show_art

func pack(data: PackedFloat32Array):
	for i in leaves.size():
		data.append(clampf(shift(i),0,STOP))

func unpack(data: PackedFloat32Array, index: int):
	for i in leaves.size():
		leaves[i].position = starts[i]+Vector3(0,0,signs[i]*clampf(data[index+i],0,STOP))
