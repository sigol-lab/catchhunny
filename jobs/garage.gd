extends "res://jobs/motor_yard.gd"
# Loose parts are authoritative rigid bodies. FIXED and READY are distinct
# to let the two players unbolt, lift, fit and tighten in different orders.
enum { FIXED, READY, LOOSE, BANKED }
var CARS := 3
const GROUP := 32
const WIRE_SIZE := 16+8*12
const PAINT_POS := [Vector3(-1.36,1.14,0),Vector3(1.36,1.14,0),Vector3(0,1.02,-2.56),Vector3(0,1.19,2.52)]
var state: Array[int] = []
var hand := [-1,-1]
var side := [-1,1]
var snag := [0.0,0.0]
var grip_delay := [0.0,0.0]
var pressure := [0.0,0.0]
var tool := [false,false]
var spray := [-1,-1]
var machine := 0
var last_actor := 0
var channel := 0.0
var turn := 0.0
var marks := []
var return_time := 0.0
var stain_step := [-1,-1,-1,-1]
var last_latch := 0
var press_blocked := false
var stacks: Node3D
var stack_panels := []
var roadside := false

func init(g) -> void:
	while not build_step(g): pass

func build_step(g) -> bool:
	if not game:
		roadside = g.street_plot
		build_yard(g)
		return false
	if not paint_rig:
		build_stations(g)
		return false
	if not press:
		build_press(g)
		return false
	if not chassis:
		build_tools(g)
		return false
	build_parts(g,3)
	if ware.size()<SPEC.size(): return false
	for i in SPEC.size():
		state.append(FIXED)
	for k in 4:
		var patch: Node3D = g.group(chassis,PAINT_POS[k])
		marks.append(patch)
		patch.rotation.y = [-PI/2,PI/2,PI,0][k]
		for j in 5:
			g.ball(patch,Vector3(cos(j*2.93)*0.25,0.09*sin(j*2.34),0.13),Vector3(0.26,0.29,0.055),"874534" if j%2==0 else "9b5b35")
	stacks = g.group(self)
	for j in 6:
		var stack: Node3D = g.group(stacks,Vector3(-7.06,0.32+j*0.54,-4.55))
		stack_panels.append(g.box(stack,Vector3.ZERO,Vector3(2.7,0.49,3.25),FLEET[car_style(j)],0.19))
		for s in [-1,1]:
			g.box(stack,Vector3(0.75*s,0,0),Vector3(0.114,0.55,3.31),IRON)
			g.box(stack,Vector3(0.39*s,0,1.58),Vector3(0.33,0.15,0.16),CREAM)
	return true

func enter(repair: bool) -> void:
	CARS = 2 if game.light_order else 3
	for i in stack_panels.size():
		stack_panels[i].material_override = game.paint(FLEET[car_style(i)])
	restoring = repair
	visible = true
	ground.collision_layer = 1
	game.bounds = AREA
	game.training_area.hide()
	game.training_ground.collision_layer = 0
	game.truck.visible = false
	press.visible = not restoring
	paint_rig.visible = restoring
	for i in 3:
		signs[i].text = RACK_NAMES[i]+(" 창고" if restoring else "")
	for p in 2:
		game.players[p].position = Vector3(2.34*game.SIDES[p],0.03,3.24)
		game.players[p].rotation.y = PI
	spawn_car(0)

func leave() -> void:
	for p in 2:
		unhold(p)
	hide()
	ground.collision_layer = 0
	for b in ware:
		b.freeze = true
		b.collision_layer = 0
	game.truck.visible = true

func spawn_car(index: int) -> void:
	stage = index
	pressed = 0
	machine = 0
	press_blocked = false
	turn = 0
	return_time = 0
	tool = [false,false]
	spray = [-1,-1]
	coats = [0.0,0.0,0.0,0.0]
	stain_step = [-1,-1,-1,-1]
	game.driver = -1
	game.speed = 0.0
	game.truck.transform = Transform3D.IDENTITY
	chassis.transform = Transform3D.IDENTITY
	for p in 2:
		unhold(p)
		grip_delay[p] = 0
		if game.parked_town and game.parked_town.vehicle(p):
			continue
		game.seat[p] = false
		game.players[p].collision_layer = 8
		var body: Node3D = game.players[p]
		if absf(body.position.x)<1.98 and absf(body.position.z)<3.12:
			body.position.x = game.SIDES[p]*2.21
	for i in SPEC.size():
		state[i] = LOOSE if restoring else FIXED
		if restoring:
			restock(i)
		else:
			anchor(i)
	appearance()
	paint_rig.visible = restoring

func anchor(i: int):
	var b := ware[i]
	b.freeze = true
	b.collision_layer = 0
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.transform = game.truck.transform*Transform3D(Basis.IDENTITY,SPEC[i][1])

func loose(i: int):
	var b := ware[i]
	b.axis_lock_angular_x = false
	b.axis_lock_angular_z = false
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.freeze = game.guest_view
	b.collision_layer = GROUP
	b.sleeping = false
	state[i] = LOOSE

func restock(i: int):
	var b := ware[i]
	b.freeze = true
	var where: Vector3 = STOCK[i]
	if not restoring:
		where = SPEC[i][1]
		where.y = 0
		where.z = -4.0 if where.z<0 else 4.0
		where.x *= 1.52
	b.transform = Transform3D(Basis.IDENTITY,where+Vector3.UP*(SPEC[i][2].y*0.5+0.14))
	loose(i)

func pause(on: bool):
	for i in ware.size():
		ware[i].freeze = on or state[i]!=LOOSE
		ware[i].collision_layer = GROUP if state[i]==LOOSE else 0
		if not on:
			ware[i].sleeping = false

func ready_count() -> int:
	return state.count(FIXED if restoring else BANKED)

func finished_paint() -> bool:
	return ready_count()==SPEC.size() and coats.min()>=1.0

func can_reach(i: int) -> bool:
	if state[i]==BANKED or (restoring and state[i]==FIXED):
		return false
	if state[i]==LOOSE:
		return true
	if i in [CELL,POWER] and state[LID] in [FIXED,READY]:
		return false
	if i==POWER and not restoring and state[CELL] in [FIXED,READY]:
		return false
	return true

func seat_ready(i: int) -> bool:
	return i!=LID or (state[CELL]==FIXED and state[POWER]==FIXED)

func anchor_point(i: int,k: int) -> Vector3:
	if i==POWER:
		return Space.point(self,ware[i],Vector3(0.62*k,0.0,0))
	return ware[i].position

func nearest(p: int,reach := 1.94, hit_only := false) -> int:
	var at: Vector3 = game.players[p].position+Vector3.UP*0.86
	var best := -1
	for j in ware.size():
		if not can_reach(j) or (j==hand[1-p] and j!=POWER):
			continue
		if hit_only and state[j]!=(READY if restoring else FIXED):
			continue
		var gap: Vector3 = ware[j].position-at
		gap.y *= 0.36
		if j==POWER:
			gap.x -= clampf(gap.x,-0.6,0.6)
		var dist := gap.length()
		if j==hand[1-p]:
			dist *= 0.64
		if state[j]==LOOSE:
			dist *= 0.88
		if j==CELL or j==POWER:
			dist *= 0.72
		if dist>=reach:
			continue
		var ray := Space.ray(self,at,ware[j].position,1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		best = j
		reach = dist
	return best

func unhold(p: int) -> void:
	if hand[p]>=0:
		game.players[p].remove_collision_exception_with(ware[hand[p]])
	hand[p] = -1
	snag[p] = 0
	pressure[p] = 0

func lift(p: int,i: int) -> void:
	var body: CharacterBody3D = game.players[p]
	hand[p] = i
	side[p] = -1 if body.position.x<ware[i].position.x else 1
	if hand[1-p]==i:
		side[p] = -side[1-p]
	body.add_collision_exception_with(ware[i])
	game.pulling = [false,false]
	var d := body.position.direction_to(ware[i].position)
	body.rotation.y = atan2(d.x,d.z)
	last_actor = p
	if state[i]==READY:
		loose(i)
	else:
		ware[i].sleeping = false

func point_fits(i: int) -> bool:
	if not seat_ready(i):
		return false
	var delta: Vector3 = ware[i].position-SPEC[i][1]
	return Vector2(delta.x,delta.z).length()< (1.31 if i==POWER else 1.18) and absf(delta.y)<1.21

func drop(p: int,throwing := false) -> void:
	var i: int = hand[p]
	if i<0:
		return
	unhold(p)
	last_actor = p
	if state[i]!=LOOSE:
		return
	var b := ware[i]
	if restoring and point_fits(i):
		if hand[1-p]==i:
			unhold(1-p)
			grip_delay[1-p] = 0.4
		state[i] = READY
		anchor(i)
		last_latch += 1
	elif throwing and i!=POWER:
		b.linear_velocity = game.players[p].basis.z*(7.85-SPEC[i][3]*0.13)+Vector3.UP*4.1
		b.angular_velocity += Vector3(3.6,0.27,1.34)
	if not hand.has(i):
		b.axis_lock_angular_x = false
		b.axis_lock_angular_z = false

func on_pad(i: int,pt: Vector3) -> bool:
	var delta: Vector3 = pt-TARGETS[i]
	return absf(delta.x)<3.82 and absf(delta.z)<3.28

func in_press() -> bool:
	for actor in game.players:
		var q: Vector3 = actor.position
		if absf(q.x)<2.31 and absf(q.z)<3.44:
			return true
	return false

func consume(p: int,key: String) -> bool:
	if game.seat[p]:
		return false
	if game.hit[p]>0.22 or game.finished:
		return key in ["grab","ride","strap","recover"]
	var player: CharacterBody3D = game.players[p]
	if key=="strap":
		if restoring:
			if hand[p]<0:
				tool[p] = not tool[p]
		elif player.position.distance_to(SWITCH)<1.88 and ready_count()==SPEC.size():
			press_blocked = in_press()
			if machine>0:
				machine = -1
			elif not press_blocked:
				last_actor = p
				machine = 1
		return true
	if key=="recover":
		var i: int = nearest(p,2.5)
		if i>=0 and state[i]==LOOSE and not hand.has(i):
			var b := ware[i]
			var pose := Transform3D(Basis.IDENTITY,b.position)
			pose.origin.y = SPEC[i][2].y*0.5+0.19
			if game.clear_pose(b,pose):
				b.transform = pose
				loose(i)
		return true
	if key=="ride":
		if hand[p]>=0:
			drop(p,true)
			return true
		if restoring and finished_paint():
			tool[p] = false
			return false
		return true
	if key=="grab":
		if grip_delay[p]>0 or tool[p]:
			return true
		if hand[p]>=0:
			drop(p)
		else:
			var i := nearest(p)
			if i>=0:
				lift(p,i)
		return true
	if key=="punch" and game.punch[p]<=0:
		var i: int = hand[p] if hand[p]>=0 else nearest(p,2.05,true)
		if i>=0 and ((restoring and state[i]==READY) or (not restoring and state[i]==FIXED)):
			state[i] = FIXED if restoring else READY
			game.punch[p] = 0.47
			last_actor = p
			last_latch += 1
			if hand.has(i):
				loose(i)
			return true
	return hand[p]>=0 and key!="jump"

func speed(p: int) -> float:
	var i: int = hand[p]
	if i<0:
		return 3.72 if tool[p] else 4.7
	if i==POWER:
		return 2.37 if hand[1-p]==POWER else 0.93
	return 3.69-SPEC[i][3]*0.046

func hand_point(p: int,k: int) -> Vector3:
	var i: int = hand[p]
	if i>=0:
		if i==POWER:
			return anchor_point(i,side[p])+ware[i].basis.z*(k*2-1)*0.2
		return ware[i].position+game.players[p].basis.x*(k*2-1)*0.23
	if tool[p]:
		return repair_tools[p].position+repair_tools[p].basis.z*k*0.24+Vector3.UP*0.13
	return Vector3.INF

func adjust(p: int,step: Vector3) -> Vector3:
	var i: int = hand[p]
	if i<0:
		return step
	var b: CharacterBody3D = game.players[p]
	var gap := anchor_point(i,side[p])-b.position
	gap.y = 0
	if i==POWER or state[i]!=LOOSE:
		b.rotation.y = lerp_angle(b.rotation.y,atan2(gap.x,gap.z),0.53)
		var slack := 1.17 if state[i]==LOOSE else 1.93
		if gap.length()>slack:
			step += gap.normalized()*minf(5.0,(gap.length()-slack)*7.3)
		if gap.length()<0.66 and i==POWER:
			step -= gap.normalized()*(0.66-gap.length())*6.9
	elif gap.length()>1.52 and step.dot(gap)<0:
		step *= 0.47
	return step

func carry(i: int,dt: float) -> void:
	var b := ware[i]
	var heavy := i==POWER
	var both: bool = hand[0]==i and hand[1]==i
	var high: bool = both or not heavy
	if state[i]==LOOSE:
		b.axis_lock_angular_x = high
		b.axis_lock_angular_z = high
		if high:
			b.rotation = Vector3(0,b.rotation.y,0)
			b.angular_velocity.y = -clampf(wrapf(b.rotation.y,-PI,PI)*5.8,-4.1,4.1)
	for p in 2:
		if hand[p]!=i:
			continue
		var body: CharacterBody3D = game.players[p]
		var grip := anchor_point(i,side[p])
		var arm := grip-b.position
		if state[i]==FIXED:
			var strain := grip-body.position
			strain.y = 0
			var intent := Vector3(game.motion[p].x,0,game.motion[p].y)
			pressure[p] = pressure[p]+dt if strain.length()>1.6 and intent.dot(strain)< -0.16 else 0.0
			if pressure[p]>0.26:
				last_latch += 1
				loose(i)
				b.linear_velocity = intent*1.79+Vector3.UP*1.66
			continue
		var target := body.position
		if heavy:
			target -= b.basis.x*side[p]*0.73
		else:
			target += body.basis.z*1.13
		target.y = body.position.y+maxf(1.13,SPEC[i][2].y*0.5+0.58)
		if heavy and not both:
			target.y = body.position.y+0.98
		var vel := b.linear_velocity+b.angular_velocity.cross(arm)
		var force := ((target-grip)*47.0-vel*11.68+Vector3.UP*9.8)*b.mass/(2 if both else 1)
		force.y = clampf(force.y,-272,335.0 if high else b.mass*6.68)
		b.apply_force(force.limit_length(578.0),arm)
		var off := Vector2(target.x-grip.x,target.z-grip.z).length()
		snag[p] = snag[p]+dt if off>1.77 else 0.0
		if snag[p]> (0.93 if game.fitted(31) else 0.69):
			unhold(p)

func sort(i: int) -> void:
	var b := ware[i]
	var where: int = SPEC[i][4]
	if b.position.y>2.75:
		return
	if on_pad(where,b.position):
		b.freeze = true
		b.collision_layer = 0
		state[i] = BANKED
		last_latch += 1
		return
	for j in TARGETS.size():
		if j!=where and on_pad(j,b.position) and b.position.y<0.9 and b.linear_velocity.y<=0.15:
			var out: Vector3 = -TARGETS[j].normalized()
			b.linear_velocity = out*7.5+Vector3.UP*4.29
			b.angular_velocity = Vector3(4.27,2.1,1.39)
			b.sleeping = false

func coat_target(p: int) -> int:
	var position3: Vector3 = game.players[p].position
	var best := -1
	var reach := 4.35
	for j in 4:
		if coats[j]>=1.0:
			continue
		var point: Vector3 = PAINT_POS[j]
		var normal := Vector3(point.x,0,point.z).normalized()
		if normal.dot(position3-point)<0.13:
			continue
		var dist := (position3+Vector3.UP-point).length()
		if dist<reach:
			best = j
			reach = dist
	return best

func paint_car(p: int,dt: float):
	spray[p] = -1
	if (not tool[p] and not game.sprinting[p]) or hand[p]>=0 or not game.acting[p] or game.hit[p]>0 or ready_count()!=SPEC.size():
		return
	var index := coat_target(p)
	if index<0:
		return
	spray[p] = index
	var body: CharacterBody3D = game.players[p]
	var dir := body.position.direction_to(PAINT_POS[index])
	body.rotation.y = atan2(dir.x,dir.z)
	var parallel := absf(game.motion[p].y if index<2 else game.motion[p].x)
	var pace := (0.17+0.33*parallel)*(1.24 if game.fitted(30) else 1.0)
	coats[index] = minf(1.0,coats[index]+dt*pace)
	game.impulses[p] -= body.basis.z*dt*2.1
	last_actor = p

func advance() -> void:
	last_latch += 1
	if stage+1>=CARS:
		machine = 0
		game.work_done = (stage+1)*(SPEC.size()+1)
		game.pay_work(last_actor)
		return
	spawn_car(stage+1)

func tick(dt: float) -> void:
	if restoring and finished_paint():
		game.steer_truck(dt)
		if not game.finished:
			var delta: Vector3 = game.truck.position-EXIT
			if absf(delta.x)<2.58 and absf(delta.z)<1.94 and absf(game.speed)<0.42:
				return_time += dt
				if return_time>0.43:
					last_actor = maxi(last_actor,0) if game.driver<0 else game.driver
					if stage+1<CARS:
						for p in 2:
							if game.in_cab(p):
								game.players[p].position = Vector3(2.43*game.SIDES[p],0.07,-19.4)
					advance()
			else:
				return_time = 0.0
	for p in 2:
		grip_delay[p] = maxf(0,grip_delay[p]-dt)
		game.walk(p,dt)
		if hand[p]>=0 and (game.pulling[1-p] or game.hit[p]>0.28):
			unhold(p)
		if restoring:
			paint_car(p,dt)
	if game.finished:
		return
	for i in ware.size():
		if hand.has(i):
			carry(i,dt)
		elif state[i]==LOOSE:
			var b := ware[i]
			if b.position.y< -1 or b.position.y>12 or not AREA.has_point(Vector2(b.position.x,b.position.z)):
				restock(i)
			elif not restoring:
				sort(i)
			else:
				b.axis_lock_angular_x = false
				b.axis_lock_angular_z = false
	if not restoring:
		press_blocked = in_press()
		if machine>0 and press_blocked:
			machine = -1
		if machine==0 and not press_blocked and ready_count()==SPEC.size():
			for p in 2:
				if game.sprinting[p] and game.acting[p] and not game.on_road(p) and game.players[p].position.distance_to(SWITCH)<1.88:
					pressed = minf(1,pressed+dt*0.21)
					last_actor = p
					if pressed>=1:
						machine = 1
						break
		pressed = clampf(pressed+machine*dt*0.64,0.0,1.0)
		if pressed>=1.0 and machine>0:
			advance()
			if game.finished:
				return
		if pressed<=0.0 and machine<0:
			machine = 0
	game.work_done = stage*(SPEC.size()+1)+ready_count()

func service_pose(i: int) -> void:
	var b := ware[i]
	b.visible = state[i]!=BANKED
	if state[i] in [FIXED,READY]:
		b.transform = game.truck.transform*Transform3D(Basis.IDENTITY,SPEC[i][1])
		if state[i]==READY:
			b.position.y += 0.029*sin(channel*7.2+i)
		if i<4:
			wheels[i].rotation.x = turn
	elif i<4:
		wheels[i].rotation.x = 0
	fasteners[i].visible = state[i]==(READY if restoring else FIXED)
	belts[i].visible = not hand.has(i) and (state[i]==LOOSE or state[i]==READY)
	sockets[i].visible = restoring and state[i]==LOOSE and seat_ready(i)

func animate(dt: float) -> void:
	channel += dt
	turn -= game.speed*dt*2
	chassis.transform = game.truck.transform
	chassis.scale.y = 1.0-smoothstep(0.36,0.99,pressed)*0.81
	press_head.visible = pressed>0.001
	press_head.position.y = 4.56-pressed*3.9
	crank.rotation.x = lerpf(crank.rotation.x,-0.62 if machine>0 else 0.49,1-exp(-11*dt))
	var safe := ready_count()==SPEC.size() and not press_blocked
	light.material_override = game.paint("55ea7f" if safe else "ec5139")
	for j in stacks.get_child_count():
		stacks.get_child(j).visible = not restoring and j<stage+int(game.finished)
	for i in SPEC.size():
		service_pose(i)
	var changed := false
	for i in 4:
		var step := int(coats[i]*16)
		marks[i].visible = restoring and coats[i]<1.0
		marks[i].scale = Vector3.ONE*maxf(0.05,1.0-coats[i])
		if step!=stain_step[i]:
			stain_step[i] = step
			changed = true
	if changed:
		appearance()
	for p in 2:
		var gun: Node3D = repair_tools[p]
		var idx: int = spray[p]
		gun.visible = tool[p] and not game.seat[p] and not game.on_road(p)
		if gun.visible:
			gun.transform = game.players[p].transform
			gun.position += gun.basis.z*0.59+Vector3.UP*0.85
			if idx>=0 and gun.position.distance_to(PAINT_POS[idx])>0.02:
				gun.look_at(PAINT_POS[idx]+global_position,Vector3.UP,true)
		for k in chips[p].size():
			var chip: MeshInstance3D = chips[p][k]
			chip.visible = idx>=0 and gun.visible
			if chip.visible:
				var fraction := fposmod(channel*2.23+k/11.0,1.0)
				chip.material_override = game.paint(FLEET[car_style(stage)])
				chip.position = (gun.position+gun.basis.z*0.44+Vector3.UP*0.18).lerp(PAINT_POS[idx],fraction)
				chip.position += Vector3(sin(k*2.2),cos(k*2.07),sin(k*4.35))*fraction*0.31

func info(p: int) -> String:
	var section: String = NAMES[car_style(stage)]+"호   %d/%d   •   "%[stage+1,maxi(CARS,stage+1)]
	var j: int = hand[p] if hand[p]>=0 else nearest(p)
	if ready_count()==SPEC.size():
		if restoring:
			var total := 0.0
			for part in coats:
				total += part*0.25
			if total>=1.0:
				return section+"시운전   ·   출고"
			return section+"도장  %d%%"%int(total*100)+("    분사기" if tool[p] else "")
		return section+("압축기 멈춤" if press_blocked else "압축기 작동 중" if machine else "빈 차체")
	section += ("조립 " if restoring else "회수 ")+"%02d / 12"%ready_count()
	if tool[p]:
		return section+"   ·   분사기"
	if j>=0:
		var bolt := ""
		if state[j]==FIXED:
			bolt = "  ·  고정"
		if state[j]==READY:
			bolt = "  ·  볼트 풀림"
		return section+"   ·   %02d  %s   %d kg"%[j+1,SPEC[j][0],SPEC[j][3]]+bolt
	return section

func pack(f: PackedFloat32Array) -> void:
	f.append_array([stage,hand[0],hand[1],side[0],side[1],int(tool[0]),int(tool[1]),spray[0],spray[1],pressed,machine,last_latch])
	f.append_array(coats)
	for j in ware.size():
		var b := ware[j]
		var q := b.quaternion
		f.append_array([state[j],b.position.x,b.position.y,b.position.z,q.x,q.y,q.z,q.w])

func unpack(f: PackedFloat32Array) -> void:
	var at := 55
	var idx := clampi(int(f[at]),0,FLEET.size()-1)
	if idx!=stage:
		spawn_car(idx)
		game.target.clear()
	for p in 2:
		hand[p] = clampi(int(f[at+1+p]),-1,ware.size()-1)
		side[p] = clampi(int(f[at+3+p]),-1,1)
		tool[p] = bool(f[at+5+p])
		spray[p] = clampi(int(f[at+7+p]),-1,3)
	pressed = clampf(f[at+9],0,1)
	machine = clampi(int(f[at+10]),-1,1)
	last_latch = int(f[at+11])
	for j in 4:
		coats[j] = clampf(f[at+12+j],0,1)
	for j in ware.size():
		var t := at+16+j*8
		state[j] = clampi(int(f[t]),FIXED,BANKED)
		var q := Quaternion(f[t+4],f[t+5],f[t+6],f[t+7])
		if is_equal_approx(q.length_squared(),1.0):
			ware[j].transform = Transform3D(Basis(q.normalized()),Vector3(f[t+1],f[t+2],f[t+3]))
	press_blocked = in_press()

func resume() -> void:
	for p in 2:
		if hand[p]>=0:
			game.players[p].add_collision_exception_with(ware[hand[p]])
	game.work_done = stage*(SPEC.size()+1)+ready_count()
	spray = [-1,-1]
	pause(false)
	animate(0)
