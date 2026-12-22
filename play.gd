extends "res://town.gd"

const Wallet = preload("res://wallet.gd")
const START := Vector3(0,0,-3)
const SIDES := [-1,1]
var book := Wallet.new()
var equipment := 0
var players: Array[CharacterBody3D] = []
var dolls := []
var truck := CharacterBody3D.new()
var sofa := RigidBody3D.new()
var tires := []
var straps := []
var handles := []
var hats := []
var carried := [0,0]
var seat := [false,false]
var driver := -1
var motion := [Vector2.ZERO,Vector2.ZERO]
var hit := [0.0,0.0]
var punch := [0.0,0.0]
var pulling := [false,false]
var impulses := [Vector3.ZERO,Vector3.ZERO]
var bounds := Rect2(-8,-30,16,40)
var speed := 0.0
var horn := 0.0
var belted := false
var finished := false
var parked := false
var collector := -1
const RUG := Vector3(0,0,-14.5)
var unloading_mat: Node3D
var unload_wings := []
var hold_time := 0.0
var dock_time := 0.0
var rest_time := 0.0
var saved_pose := Transform3D.IDENTITY
var truck_parts := []
var sofa_parts := []
var save_error := false
var lean := [Vector2.ZERO,Vector2.ZERO]
var lean_rate := [Vector2.ZERO,Vector2.ZERO]
var land := [0.0,0.0]
var air := [false,false]

func create_game(host: bool) -> void:
	landscape()
	unloading_mat = group(self,RUG)
	box(unloading_mat,Vector3(0,0.035,0),Vector3(4.5,0.05,2.85),"b35244",0.025)
	box(unloading_mat,Vector3(0,0.06,0),Vector3(4.31,0.04,2.68),MILK,0.02)
	box(unloading_mat,Vector3(0,0.08,0),Vector3(4.19,0.03,2.57),"e78252",0.01)
	for side in SIDES:
		for j in 12:
			box(unloading_mat,Vector3(2.28*side,0.07,0.206*j-1.14),Vector3(0.23,0.06,0.09),MILK)
		var wing := group(unloading_mat,Vector3(1.62*side,0.36,0))
		for k in SIDES:
			box(wing,Vector3(k*0.105,0,0),Vector3(0.37,0.115,0.13),MILK,0.05).rotation.z = k*0.69
		unload_wings.append(wing)
	unloading_mat.hide()
	add_child(truck)
	truck.collision_layer = 2
	truck.collision_mask = 1
	truck.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	solid(truck,Vector3(0,0.51,0),Vector3(2.84,0.86,5.22))
	solid(truck,Vector3(0,1.6,-1.48),Vector3(2.8,1.33,2.14))
	tires = truck_model(truck)
	for part in truck.get_children():
		if part is MeshInstance3D and part.material_override == paint(TEAL):
			truck_parts.append(part)
	add_child(sofa)
	sofa.mass = 42
	sofa.freeze = not host
	sofa.collision_layer = 4
	sofa.collision_mask = 3
	sofa.angular_damp = 4.5
	sofa.continuous_cd = true
	solid(sofa,Vector3.ZERO,Vector3(2.38,1.06,1.08))
	couch_model(sofa)
	for part in sofa.get_children():
		if part is MeshInstance3D and part.material_override in [paint("fa7953"),paint("ff9462")]:
			sofa_parts.append(part)
	for s in SIDES:
		solid(truck,Vector3(1.37*s,1.08,1.05),Vector3(0.1,0.3,3))
		var strap := group(sofa,Vector3(s*0.49,0,0))
		straps.append(strap)
		box(strap,Vector3(0,0.65,0.01),Vector3(0.11,0.04,1.22),DARK)
		for z in [-0.58,0.61]:
			box(strap,Vector3(0,0.05,z),Vector3(0.11,1.2,0.04),DARK)
		handles.append(ball(sofa,Vector3(1.2*s,0.2,0),Vector3.ONE*0.21,"fff099"))
		var p := CharacterBody3D.new()
		add_child(p)
		p.collision_layer = 8
		p.collision_mask = 15
		solid(p,Vector3(0,0.78,0),Vector3(0.64,1.52,0.64))
		players.append(p)
		var doll := doll(p,players.size()-1)
		dolls.append(doll)
		var hat := group(doll.head,Vector3(0,0.445,0))
		ball(hat,Vector3.ZERO,Vector3(0.94,0.31,0.88),RED)
		ball(hat,Vector3(0,0.17,0),Vector3(0.14,0.13,0.14),RED)
		hats.append(hat)
	reset_yard()
	decorate()

func decorate() -> void:
	for m in truck_parts:
		m.material_override = paint("f78c61" if 0 in book.data.owned else TEAL)
	for m in sofa_parts:
		m.material_override = paint("58cbae" if 1 in book.data.owned else ("ff9462" if m.position.y < 0 else "fa7953"))
	for h in hats:
		h.visible = 2 in book.data.owned

func reset_yard() -> void:
	truck.transform = Transform3D(Basis.IDENTITY,START)
	driver = -1
	horn = 0
	belted = false
	finished = false
	parked = false
	collector = -1
	hold_time = 0
	speed = 0
	rest_time = 0
	dock_time = 0
	sofa.freeze = not multiplayer.is_server()
	sofa.transform = Transform3D(Basis.IDENTITY,Vector3(0,0.56,3))
	sofa.linear_velocity = Vector3.ZERO
	sofa.angular_velocity = Vector3.ZERO
	sofa.sleeping = false
	for i in 2:
		players[i].position = Vector3(1.95*SIDES[i],0.03,3)
		players[i].rotation.y = 0
		players[i].velocity = Vector3.ZERO
		players[i].collision_layer = 8
		seat[i] = false
		carried[i] = 0
		pulling[i] = false
		impulses[i] = Vector3.ZERO
		hit[i] = 0
		punch[i] = 0

func handle_at(s: int) -> Vector3:
	return sofa.to_global(Vector3(1.16*s,0,0))

func near_truck(i: int) -> bool:
	var pos := truck.to_local(players[i].position)
	return absf(pos.x) < 3.8 and absf(pos.z) < 4.4

func act(i: int, key: String) -> void:
	var j := 1-i
	var p := players[i]
	if key == "reset":
		reset_yard()
		return
	if hit[i] > 0.22:
		return
	if key == "ride" and not carried[i]:
		if seat[i] and absf(speed) < 0.45:
			seat[i] = false
			p.collision_layer = 8
			var side: int = SIDES[i]
			var exit := truck.to_global(Vector3(2.08*side,0.02,1.05))
			if not bounds.grow(-0.55).has_point(Vector2(exit.x,exit.z)):
				exit = truck.to_global(Vector3(-2.08*side,0.02,1.05))
			p.position = exit
			if driver == i:
				driver = j if seat[j] else -1
				speed = 0
		elif not seat[i] and (not parked or finished) and near_truck(i) and absf(speed)<0.45:
			seat[i] = true
			p.collision_layer = 0
			pulling = [false,false]
			if driver < 0:
				driver = i
		return
	if seat[i]:
		if key=="jump" and horn<=0.0:
			horn = 0.56
		return
	var delta := players[j].position - p.position
	if key == "grab":
		if carried[i]:
			carried[i] = 0
			return
		if belted or finished:
			return
		var best := 1.65
		for s in SIDES:
			var dist := (p.position+Vector3.UP*1.07).distance_to(handle_at(s))
			if s != carried[j] and dist < best:
				carried[i] = s
				best = dist
				pulling[i] = false
	elif key == "punch" and punch[i] <= 0 and not carried[i]:
		punch[i] = 0.55
		if not seat[j] and delta.length()<2.1:
			carried[j] = 0
			pulling = [false,false]
			hit[j] = 0.72
			impulses[j] = delta.normalized()*6 + Vector3.UP*3.3
	elif key == "pull" and not carried[i]:
		if pulling[j]:
			pulling[j] = false
		elif not seat[j] and delta.length()<2.2:
			pulling[i] = not pulling[i]
			carried[j] = 0
	elif key == "jump" and p.position.y < 0.08:
		impulses[i].y = 4.8
		pulling[j] = false

func adjust_step(_i: int, step: Vector3) -> Vector3:
	return step

func walk_speed(i: int) -> float:
	return 2.45 if carried[i] or pulling[i] else 4.7

func walk(i: int, dt: float) -> void:
	var p := players[i]
	var j := 1-i
	hit[i] = maxf(0,hit[i]-dt)
	punch[i] = maxf(0,punch[i]-dt)
	if seat[i]:
		p.position = truck.to_global(Vector3(0.62*SIDES[i],1.1,-1.16))
		return
	var dir := Vector3(motion[i].x,0,motion[i].y)
	var pace := walk_speed(i)
	var desired := dir*pace
	if hit[i] > 0.25:
		desired = Vector3.ZERO
	if pulling[j]:
		var gap := players[j].position-p.position
		if gap.length()>3.3:
			pulling[j] = false
		else:
			desired = desired*0.2 + gap.normalized()*maxf(0,gap.length()-1)*6
	if carried[i]:
		var gap := handle_at(carried[i])-p.position
		gap.y = 0
		if gap.length() > 1.85:
			carried[i] = 0
		elif gap.length() > 0.94:
			desired += gap.normalized()*(gap.length()-0.94)*8
		elif gap.length()<0.64:
			desired -= gap.normalized()*(0.64-gap.length())*9
		dir = gap
	if pulling[i] or punch[i]>0.35:
		dir = players[j].position-p.position
	if dir.length()>0.01:
		p.rotation.y = lerp_angle(p.rotation.y,atan2(dir.x,dir.z),minf(1,dt*15))
	impulses[i].y -= 13*dt
	p.velocity = adjust_step(i,desired) + impulses[i]
	p.collision_mask = (11 if carried[i] else 15) | 32
	p.move_and_slide()
	impulses[i] = Vector3(impulses[i].x*0.88,p.velocity.y,impulses[i].z*0.88)
	if p.is_on_floor():
		impulses[i].y = 0
	p.position.x = clampf(p.position.x,bounds.position.x+0.42,bounds.end.x-0.42)
	p.position.z = clampf(p.position.z,bounds.position.y+0.42,bounds.end.y-0.42)

func lift(dt: float) -> void:
	if belted:
		sofa.transform = truck.transform*saved_pose
		return
	var pair: bool = carried[0] != 0 and carried[1] != 0
	sofa.axis_lock_angular_x = pair
	sofa.axis_lock_angular_z = pair
	if pair:
		sofa.rotation = Vector3(0,sofa.rotation.y,0)
	for i in 2:
		if not carried[i]:
			continue
		var anchor := handle_at(carried[i])
		var arm := anchor-sofa.position
		var target: Vector3 = players[i].position - sofa.basis.x*carried[i]*0.77 + Vector3.UP*1.73
		var vel := sofa.linear_velocity + sofa.angular_velocity.cross(arm)
		var force := (target-anchor)*740 - vel*146
		force.y = clampf(force.y+206,-180,292)
		sofa.apply_force(force.limit_length(490),arm)
	if parked:
		return
	if pair or carried[0] or carried[1]:
		rest_time = 0
		return
	var at := truck.to_local(sofa.position)
	if absf(at.x)<0.29 and absf(at.z-1.05)<1.03 and absf(at.y-1.47)<0.19 and sofa.linear_velocity.length()<0.73 and absf(sofa.basis.x.dot(truck.basis.x))>0.95:
		rest_time += dt
		if rest_time>0.28:
			belted = true
			sofa.freeze = true
			saved_pose = truck.transform.affine_inverse()*sofa.transform
	else:
		rest_time = 0

func job_uses_tires() -> bool:
	return false

func fitted(k: int) -> bool:
	return (equipment & (1<<(k-28)))!=0

func steer_truck(dt: float) -> void:
	horn = maxf(0,horn-dt)
	var control: Vector2 = motion[driver] if driver>=0 and (not parked or finished) else Vector2.ZERO
	var braking := 14.75 if fitted(29) and job_uses_tires() else 12.0
	speed = move_toward(speed,-control.y*8,dt*(braking if absf(control.y)<0.05 else 5))
	var angle := -control.x*clampf(speed*0.45,-1.45,1.45)*dt
	truck.rotate_y(angle)
	if truck.test_move(truck.transform,Vector3.ZERO,null,0.001,true):
		truck.rotate_y(-angle)
	var collision := truck.move_and_collide(-truck.basis.z*speed*dt)
	if collision:
		speed = 0

func drive(dt: float) -> void:
	steer_truck(dt)
	if belted and not parked and driver>=0 and absf(truck.position.x)<2.1 and absf(truck.position.z+21)<1.95 and absf(speed)<0.3:
		dock_time += dt
		if dock_time > 0.5:
			parked = true
			collector = driver
			speed = 0
			dock_time = 0
	else:
		dock_time = 0
	if parked and not finished:
		if not seat[0] and not seat[1] and belted:
			belted = false
			sofa.freeze = false
			sofa.linear_velocity = Vector3.ZERO
			sofa.angular_velocity = Vector3.ZERO
			sofa.sleeping = false
		var dist := sofa.position-RUG
		if not belted and not carried[0] and not carried[1] and absf(dist.x)<1.24 and absf(dist.z)<1.03 and absf(dist.y)<0.76 and sofa.linear_velocity.length()<0.4 and sofa.basis.y.y>0.7:
			hold_time += dt
			if hold_time>0.55:
				finished = book.record(collector,-1)
				save_error = not finished
				hold_time = -3
				if finished:
					sofa.freeze = true
					sync_book()
		else:
			hold_time = 0

func sync_book() -> void:
	decorate()

func tick(dt: float) -> void:
	drive(dt)
	for i in 2:
		walk(i,dt)
	lift(dt)

func carrying_heavy(i: int) -> bool:
	return carried[i]!=0

func hand_task(_i: int,_k: int) -> Vector3:
	return Vector3.INF

func animate(dt: float) -> void:
	unloading_mat.visible = parked
	for i in 2:
		unload_wings[i].visible = not finished
		unload_wings[i].position.y = 0.57+sin(Time.get_ticks_msec()*0.005)*0.15
	for t in tires:
		t.rotate_x(-speed*dt*2.1)
	for i in 2:
		var d: Dictionary = dolls[i]
		d.root.visible = not seat[i]
		straps[i].visible = belted
		handles[i].visible = not belted and not finished and SIDES[i] not in carried
		var cycle := Time.get_ticks_msec()*0.012 + i*1.24
		var stride: float = motion[i].length()
		var step := minf(0.035,dt)
		var local_move: Vector3 = players[i].basis.inverse()*Vector3(motion[i].x,0,motion[i].y)
		var balance := Vector2(local_move.z*0.15,-local_move.x*0.12+sin(cycle)*stride*0.107)
		if carrying_heavy(i):
			balance.x = -0.24
		if hit[i]>0.1:
			balance.y += sin(hit[i]*4.0)*1.27
		lean_rate[i] += ((balance-lean[i])*119.0-lean_rate[i]*10.0)*step
		lean[i] += lean_rate[i]*step
		var up: bool = players[i].position.y>0.1 and not seat[i]
		if air[i] and not up:
			land[i] = 0.34
		air[i] = up
		land[i] = maxf(0,land[i]-step)
		var squash: float = 0.18*sin(land[i]*18.4)*land[i]*2.94
		d.root.position.y = absf(sin(cycle))*stride*0.074 + absf(lean[i].y)*0.074
		d.root.rotation.z = lean[i].y
		d.root.rotation.x = lean[i].x
		d.root.scale = Vector3(1-squash*0.45,1+squash,1-squash*0.45)
		d.head.rotation.z = clampf(-lean_rate[i].y*0.048,-0.37,0.37)
		d.head.rotation.x = -lean[i].x*0.63
		d.head.position.y = 1.23+0.014*sin(cycle*0.23)
		d.head.scale.y = 1.24 if pulling[1-i] else 1.0
		for k in 2:
			var blink := fposmod(cycle*0.084,3.95)
			d.eyes[k].scale.y = 0.019 if hit[i]>0.3 or blink>3.84 else 0.113
			d.ears[k].rotation.z = -SIDES[k]*(0.13+0.1*stride*sin(cycle+1.3))-d.head.rotation.z
			d.boots[k].position.z = cos(cycle)*stride*SIDES[k]*0.21
			d.boots[k].position.y = 0.17+maxf(0,sin(cycle)*SIDES[k])*stride*0.14
			var hand: Node3D = d.hands[k]
			var point := hand.global_position
			if carried[i]:
				point = handle_at(carried[i])+sofa.basis.z*SIDES[k]*0.22
			elif hand_task(i,k)!=Vector3.INF:
				point = hand_task(i,k)
			elif pulling[i]:
				point = players[1-i].position + Vector3.UP*1.7
			elif punch[i]>0.31 and k == 0:
				point += players[i].basis.z*1.25 + Vector3.UP*0.24
			else:
				point += Vector3.DOWN*0.35 + players[i].basis.z*sin(cycle)*stride*SIDES[k]*0.13
			var diff := hand.global_position.direction_to(point)
			hand.global_basis = Basis(Quaternion(Vector3.DOWN,diff)) if diff.length()>0.01 else Basis.IDENTITY
			hand.scale.y = clampf(hand.global_position.distance_to(point)/0.34,1,5)
