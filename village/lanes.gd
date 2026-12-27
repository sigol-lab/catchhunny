extends RefCounted
## Two real, isolated ten-pin lanes. Pins go to sleep between rolls.
## No invisible pin bodies enter the ordinary truck/cargo broad phase.
const LAYER := 1<<18
const WHITE := "fff5d8"
const PINK := "d64a52"
const BALL := ["347296","f89638"]
var bases := [null,null]
var bodies := [[],[]]
var rolling := [false,false]

func clear():
	for p in 2: release(p)

func release(p: int):
	if is_instance_valid(bases[p]): bases[p].queue_free()
	bases[p] = null
	rolling[p] = false
	bodies[p].clear()

func setup(d,p: int):
	release(p)
	var scene = d.game.street()
	var origin: Vector2 = d.sites[d.BOWL]+Vector2((p*2-1)*2.55,0)
	var base: Node3D = scene.group(d.point(origin,.13),d.area)
	bases[p] = base
	var floor0 := StaticBody3D.new()
	base.add_child(floor0)
	floor0.collision_layer = LAYER
	floor0.collision_mask = LAYER
	d.game.solid(floor0,Vector3(0,-.16,0),Vector3(4.52,.32,24.1))
	for i in [-1,1]:
		d.game.solid(floor0,Vector3(i*2.22,.38,0),Vector3(.13,.8,24.1))
		d.game.solid(floor0,Vector3(0,.74,i*11.89),Vector3(4.6,1.54,.16))
	for j in 11:
		var b := RigidBody3D.new()
		base.add_child(b)
		bodies[p].append(b)
		b.freeze = true
		b.collision_layer = LAYER
		b.collision_mask = LAYER
		b.linear_damp = .05
		b.angular_damp = .22
		b.mass = 6.3 if j==0 else 1.246
		b.physics_material_override = PhysicsMaterial.new()
		b.physics_material_override.bounce = .36 if j else .126
		b.physics_material_override.friction = .186
		b.continuous_cd = true
		var c := CollisionShape3D.new()
		b.add_child(c)
		if j==0:
			var sphere := SphereShape3D.new()
			sphere.radius = .242
			c.shape = sphere
			scene.orb(b,Vector3.ZERO,Vector3.ONE*.487,BALL[p])
			for l in [Vector3(-.056,.217,.079),Vector3(.056,.217,.079),Vector3(.025,.199,.13)]:
				scene.orb(b,l,Vector3.ONE*.054,"282d47")
			b.position = Vector3(0,.253,8.7)
		else:
			var shape := CylinderShape3D.new()
			shape.radius = .139
			shape.height = .532
			c.shape = shape
			b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
			b.center_of_mass = Vector3.DOWN*.063
			scene.post(b,Vector3(0,-.18,0),.117,.169,WHITE)
			scene.orb(b,Vector3(0,-.073,0),Vector3(.303,.36,.303),WHITE)
			scene.post(b,Vector3.UP*.132,.083,.209,WHITE)
			scene.post(b,Vector3.UP*.127,.087,.048,PINK)
			scene.orb(b,Vector3.UP*.224,Vector3(.178,.181,.178),WHITE)
			b.position = initial(j)

static func initial(j: int) -> Vector3:
	var row := 0
	var col := j-1
	while col>row:
		col -= row+1
		row += 1
	return Vector3((col-.5*row)*.435,.272,-7.84-row*.391)

func ready(p: int) -> bool:
	return is_instance_valid(bases[p]) and not bodies[p].is_empty()

func launch(p: int,aim: float,power: float):
	if not ready(p) or rolling[p]: return
	rolling[p] = true
	for b in bodies[p]: b.freeze = false
	var ball: RigidBody3D = bodies[p][0]
	ball.linear_velocity = Vector3(aim,.032,-1.).normalized()*(9.4+power*7.5)
	ball.angular_velocity = Vector3(-38.,0.,-aim*34.)

func score(p: int) -> int:
	if not ready(p): return 0
	rolling[p] = false
	var count := 0
	for j in 11:
		var b: RigidBody3D = bodies[p][j]
		b.freeze = true
		if j>0 and (b.basis.y.y<.67 or b.position.y<.205 or b.position.distance_to(initial(j))>.85):
			count += 1
	return count

func pack(p: int) -> Array:
	var rows := []
	if not ready(p): return rows
	for b in bodies[p]:
		var v: Vector3 = b.position
		var r: Vector3 = b.rotation
		for n in [v.x,v.y,v.z,r.x,r.y,r.z]: rows.append(clampi(roundi(n*100.),-31000,31000))
	return rows

func apply(d,p: int,rows: Array):
	if not d.ints(rows,66,-31000,31000) or not is_instance_valid(d.area): return
	if not ready(p): setup(d,p)
	for j in 11:
		var k := j*6
		var b: RigidBody3D = bodies[p][j]
		b.position = Vector3(rows[k],rows[k+1],rows[k+2])*.01
		b.rotation = Vector3(rows[k+3],rows[k+4],rows[k+5])*.01
