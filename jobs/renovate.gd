extends "res://jobs/inn.gd"
enum { OLD, OPEN, FIT, NAILED, FINISH }
enum { ABSENT, SCRAP, TIMBER }
const WIRE_SIZE := 12+PLACES*6
const POWER := -2
const MATERIAL := [Vector3.ZERO,Vector3(1.54,0.44,0.61),Vector3(2.62,0.22,1.02)]
var state: Array[int] = []
var damage := []
var stock: Array[int] = []
var color := []
var painted := []
var undercoat := []
var last_roller := [-1,-1]
var valves_fixed := [false,false,false,false]
var hand := [-1,-1]
var side := [-1,1]
var delay := [0.0,0.0]
var stretch := [0.0,0.0]
var roller := [-1,-1]
var spray := [-1,-1]
var machine := 0
var last_latch := 0
var last_actor := 0
var slip := [Vector3.ZERO,Vector3.ZERO]
var cracked := 0
var last_chip := 0
var complete := [0,0,0,0,0]

var roadside := false

func init(g):
	while not build_step(g): pass

func build_step(g) -> bool:
	if not game:
		roadside = g.street_plot
		build_courtyard(g)
		return false
	if racks.is_empty():
		if valves.size()<4:
			room(valves.size())
		else:
			build_supplies(g)
		return false
	build_boards(g,5)
	if planks.size()<PLACES: return false
	for j in PLACES:
		state.append(OLD)
		stock.append(ABSENT)
		damage.append(false)
		color.append(0)
		painted.append(0.0)
		undercoat.append(-1)
	return true

# Four weathered sections per room, including the window. The remaining
# panels are intact from day one. They can be repainted but never add work.
func needs_wall(j: int) -> bool:
	return not game.light_order or j%7 in [0,1,2,5]

func wall_count() -> int:
	return 16 if game.light_order else PLACES

func enter(_repair: bool) -> void:
	visible = true
	ground.collision_layer = 1
	for wall in edges:
		wall.collision_layer = 1
	game.bounds = AREA
	game.training_area.hide()
	game.training_ground.collision_layer = 0
	game.truck.position = Vector3(0,-18,0)
	game.truck.visible = false
	game.truck.collision_layer = 0
	valves_fixed = [false,false,false,false]
	hand = [-1,-1]
	delay = [0.0,0.0]
	roller = [-1,-1]
	last_roller = [-1,-1]
	spray = [-1,-1]
	slip = [Vector3.ZERO,Vector3.ZERO]
	complete = [0,0,0,0,0]
	cracked = 0
	for p in 2:
		game.players[p].position = Vector3(game.SIDES[p]*3.12,0.041,7.24)
		game.players[p].rotation.y = game.SIDES[p]*PI/2
	for j in PLACES:
		var worn := needs_wall(j)
		state[j] = OLD if worn else FINISH
		panel_bodies[j].collision_layer = 1
		damage[j] = false
		color[j] = 0 if worn else j/7
		painted[j] = 0 if worn else 1
		undercoat[j] = -1
		visual_state[j] = -1
		assign(j,ABSENT)
	animate(0)

func leave() -> void:
	for p in 2:
		unhold(p)
	hide()
	game.truck.visible = true
	game.truck.collision_layer = 2
	for body in panel_bodies+edges+planks+[ground]:
		body.collision_layer = 0
	for b in planks:
		b.freeze = true
	for chip in shavings:
		chip[0].queue_free()
	shavings.clear()

func assign(i: int,kind: int,here := Vector3.ZERO) -> void:
	stock[i] = kind
	var b := planks[i]
	b.visible = kind!=ABSENT
	b.freeze = true
	b.collision_layer = 0 if kind==ABSENT else 32
	b.transform = Transform3D(Basis.IDENTITY,here)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	if kind==ABSENT:
		return
	b.mass = 21 if kind==TIMBER else 9
	var box: BoxShape3D = b.get_child(2).shape
	box.size = MATERIAL[kind]
	fresh[i].visible = kind==TIMBER
	debris[i].visible = kind==SCRAP
	b.axis_lock_angular_x = false
	b.axis_lock_angular_z = false
	b.freeze = game.guest_view
	b.sleeping = false

func pause(on: bool) -> void:
	for i in planks.size():
		planks[i].freeze = on or stock[i]==ABSENT
		if not on and stock[i]!=ABSENT:
			planks[i].sleeping = false

func available() -> int:
	return state.count(OPEN)-stock.count(SCRAP)-stock.count(TIMBER)

func near_slot(point: Vector3,eligible: Array,reach: float,span := 0.96) -> int:
	var best := -1
	for j in PLACES:
		if state[j] not in eligible:
			continue
		var off := Space.local(self,panel_bodies[j],point)
		if absf(off.x)>1.46:
			continue
		off.y = 0
		off.x -= clampf(off.x,-span,span)
		if off.length()<reach:
			reach = off.length()
			best = j
	return best

func near_valve(p: int) -> int:
	for j in 4:
		if not valves_fixed[j] and game.players[p].position.distance_to(valves[j].position)<1.48:
			return j
	return -1

func near_rack(p: int) -> int:
	var position3: Vector3 = game.players[p].position
	for k in 2:
		var d: Vector3 = position3-TABLES[k]
		if absf(d.x)<2.47 and absf(d.z)<1.37:
			return k
	return -1

func closest(p: int,reach := 1.96) -> int:
	var best := -1
	var wrist: Vector3 = game.players[p].position+Vector3.UP
	for j in PLACES:
		if stock[j]==ABSENT or (hand.has(j) and stock[j]==SCRAP):
			continue
		var d := planks[j].position-wrist
		d.y *= 0.45
		var distance := d.length()*(0.8 if stock[j]==TIMBER else 1.0)
		if distance>=reach:
			continue
		var ray := Space.ray(self,wrist,planks[j].position,1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			reach = distance
			best = j
	return best

func recover(p: int):
	var j := closest(p,2.7)
	if j<0 or hand.has(j):
		return
	var at: Vector3 = game.players[p].position
	for turn in 8:
		var face := Basis(Vector3.UP,turn*PI/4)
		var point := at+face.z*1.37+Vector3.UP*0.51
		if AREA.grow(-1.28).has_point(Vector2(point.x,point.z)) and game.clear_pose(planks[j],Transform3D(face,point)):
			assign(j,stock[j],point)
			planks[j].basis = face
			return

func take(p: int):
	var i := closest(p)
	var person: CharacterBody3D = game.players[p]
	if i<0 and near_rack(p)>=0 and available()>0:
		i = stock.find(ABSENT)
		if i>=0:
			var point := person.position+person.basis.z*1.21+Vector3.UP
			assign(i,TIMBER,point)
	if i<0:
		return
	hand[p] = i
	var b := planks[i]
	side[p] = -1 if Space.local(self,b,person.position).x<0 else 1
	if hand[1-p]==i:
		side[p] = -side[1-p]
	person.add_collision_exception_with(b)
	var normal := person.position.direction_to(b.position)
	person.rotation.y = atan2(normal.x,normal.z)
	game.pulling = [false,false]
	b.sleeping = false

func unhold(p: int) -> void:
	var i: int = hand[p]
	if i>=0:
		game.players[p].remove_collision_exception_with(planks[i])
		planks[i].axis_lock_angular_x = false
		planks[i].axis_lock_angular_z = false
	hand[p] = -1
	stretch[p] = 0.0

func wall_clear(j: int,exclude: int) -> bool:
	var panel := panel_bodies[j]
	for body in game.players:
		var foot := Space.local(self,panel,body.position)
		if absf(foot.x)<1.64 and absf(foot.z)<0.48:
			return false
	for i in PLACES:
		if i!=exclude and stock[i]!=ABSENT:
			var gap := Space.local(self,panel,planks[i].position)
			if absf(gap.x)<1.68 and absf(gap.z)<0.62:
				return false
	return true

func let_go(p: int,toss: bool):
	var i: int = hand[p]
	var b := planks[i]
	last_actor = p
	unhold(p)
	if stock[i]==TIMBER and not toss:
		var j := near_slot(b.position,[OPEN],1.24,0.25)
		if j>=0 and wall_clear(j,i):
			if hand[1-p]==i:
				unhold(1-p)
				delay[1-p] = 0.43
			assign(i,ABSENT)
			state[j] = FIT
			panel_bodies[j].collision_layer = 1
			last_latch += 1
			return
	if toss and not hand.has(i):
		b.linear_velocity = game.players[p].basis.z*(6.74 if stock[i]==SCRAP else 4.61)+Vector3.UP*3.5
		b.angular_velocity = Vector3(1.26,2.4,2.06)

func strike(p: int,j: int):
	game.punch[p] = 0.49
	last_actor = p
	last_latch += 1
	if state[j]==FIT:
		state[j] = NAILED
		return
	if not damage[j]:
		damage[j] = true
		return
	var idx := stock.find(ABSENT)
	if idx<0:
		return
	var panel := panel_bodies[j]
	state[j] = OPEN
	panel.collision_layer = 0
	damage[j] = false
	cracked += 1
	last_chip = j
	splinter(j)
	var pos := panel.position+Vector3.UP*1.09
	var normal := panel.basis.z*signf(Space.local(self,panel,game.players[p].position).z)
	assign(idx,SCRAP,pos)
	planks[idx].rotation.y = panel.rotation.y
	planks[idx].linear_velocity = normal*0.69
	planks[idx].angular_velocity.y = 0.35

func consume(p: int,key: String) -> bool:
	if game.hit[p]>0.22:
		return key in ["grab","ride","strap","recover"]
	if game.finished and key not in ["strap","ride"]:
		return key in ["grab","recover"]
	if key=="recover":
		recover(p)
		return true
	if key=="strap" and hand[p]<0:
		roller[p] = (roller[p]+2)%5-1
		return true
	if key=="ride":
		if hand[p]>=0:
			let_go(p,true)
		else:
			roller[p] = -1
		return true
	if key=="grab":
		if delay[p]<=0 and roller[p]<0:
			if hand[p]>=0:
				let_go(p,false)
			else:
				take(p)
		return true
	if key=="punch" and game.punch[p]<=0 and hand[p]<0:
		var valve := near_valve(p)
		if valve>=0:
			game.punch[p] = 0.44
			valves_fixed[valve] = true
			last_latch += 1
			last_actor = p
			return true
		var j := near_slot(game.players[p].position,[FIT,OLD],1.68)
		if j>=0:
			strike(p,j)
			return true
	return hand[p]>=0 and key!="jump"

func speed(p: int) -> float:
	if hand[p]>=0:
		return 3.35 if stock[hand[p]]==SCRAP else 2.79 if hand[1-p]==hand[p] else 2.22
	return 3.42 if roller[p]>=0 else 4.7

func hand_point(p: int,k: int) -> Vector3:
	var i: int = hand[p]
	if i<0:
		return rollers[p].position+rollers[p].basis.z*(k*0.19) if roller[p]>=0 else Vector3.INF
	if hand[1-p]==i:
		return Space.point(self,planks[i],Vector3(side[p]*1.17,0,(k*2-1)*0.21))
	return planks[i].position+game.players[p].basis.x*(k*2-1)*0.31

func adjust(p: int,step: Vector3) -> Vector3:
	var body: CharacterBody3D = game.players[p]
	var i: int = hand[p]
	if i>=0:
		var gap := planks[i].position-body.position
		gap.y = 0
		if hand[1-p]==i:
			body.rotation.y = lerp_angle(body.rotation.y,atan2(gap.x,gap.z),0.49)
			if gap.length()>2.13:
				step += gap.normalized()*(gap.length()-2.13)*6.48
		elif gap.length()>1.48 and step.dot(gap)<0:
			step *= 0.49
	for j in 4:
		if not valves_fixed[j] and body.position.distance_to(valves[j].position)<1.91:
			slip[p] = slip[p].lerp(step,0.067)
			return slip[p]
	slip[p] = step
	return step

func carry(i: int,dt: float):
	var b := planks[i]
	var paired: bool = hand==[i,i]
	b.axis_lock_angular_x = true
	b.axis_lock_angular_z = true
	b.rotation = Vector3(0,b.rotation.y,0)
	for p in 2:
		if hand[p]!=i:
			continue
		var body: CharacterBody3D = game.players[p]
		var arm: Vector3 = b.basis.x*side[p]*1.19 if paired else Vector3.ZERO
		var target := body.position+body.basis.z*1.16
		if paired:
			target = body.position-b.basis.x*side[p]*0.75
		else:
			b.angular_velocity.y = clampf(wrapf(body.rotation.y-b.rotation.y,-PI,PI)*7.1,-4.7,4.7)
		target.y += 1.18 if paired else 1.07
		var gap := target-b.position-arm
		var speed_at := b.linear_velocity+b.angular_velocity.cross(arm)
		var force := (gap*49-speed_at*11.7+Vector3.UP*9.8)*b.mass/(2.0 if paired else 1.0)
		b.apply_force(force.limit_length(488),arm)
		stretch[p] = stretch[p]+dt if Vector2(gap.x,gap.z).length()>1.79 else 0
		if stretch[p]>(0.86 if game.fitted(31) else 0.61):
			unhold(p)

func stroke(p: int,dt: float):
	var fresh_press: bool = last_roller[p]!=roller[p]
	last_roller[p] = -1
	spray[p] = -1
	if roller[p]<0 or not game.acting[p] or game.hit[p]>0.2 or game.pulling[p]:
		return
	var actor: CharacterBody3D = game.players[p]
	# A new press or a deliberate roller change can repaint a finished
	# panel. Walking past it while holding the brush cannot erase it.
	var j := near_slot(actor.position,[NAILED,FINISH],1.63)
	if j<0:
		last_roller[p] = roller[p]
		return
	var panel := panel_bodies[j]
	var other := 1-p
	if spray[other]==j and game.acting[other] and roller[other]==color[j] and roller[p]!=color[j]:
		return
	if state[j]==FINISH and painted[j]>=1.0 and color[j]==roller[p]:
		# Keep the panel reserved until the person lets go of the brush.
		spray[p] = j
		last_roller[p] = roller[p]
		return
	if color[j]!=roller[p] or painted[j]<=0:
		if state[j]==FINISH and not fresh_press:
			last_roller[p] = roller[p]
			return
		if state[j]==FINISH and painted[j]>=1.0:
			undercoat[j] = color[j]
		color[j] = roller[p]
		painted[j] = 0.0
	last_roller[p] = roller[p]
	spray[p] = j
	var normal := actor.position.direction_to(panel.position)
	actor.rotation.y = atan2(normal.x,normal.z)
	var along := Vector3(game.motion[p].x,0,game.motion[p].y).dot(panel.basis.x)
	painted[j] = minf(1.0,painted[j]+dt*(0.25+0.57*absf(along)))
	if painted[j]>=1.0:
		undercoat[j] = -1
		state[j] = FINISH
		last_actor = p

func update_score():
	complete = [0,0,0,0,valves_fixed.count(true)]
	for j in PLACES:
		if not needs_wall(j): continue
		complete[0] += int(state[j]>=OPEN)
		complete[1] += int(state[j]>=FIT)
		complete[2] += int(state[j]>=NAILED)
		complete[3] += int(state[j]==FINISH)
	var cleared: int = complete[0]-stock.count(SCRAP)
	game.work_done = cleared+complete[0]+complete[1]+complete[2]+complete[3]+complete[4]

func tick(dt: float):
	for p in 2:
		delay[p] = maxf(0,delay[p]-dt)
		game.walk(p,dt)
		if hand[p]>=0 and (game.hit[p]>0.25 or game.pulling[1-p]):
			unhold(p)
		stroke(p,dt)
	if game.finished:
		return
	for j in PLACES:
		if stock[j]==ABSENT:
			continue
		var b := planks[j]
		if hand.has(j):
			carry(j,dt)
		elif stock[j]==SCRAP and absf(b.position.x)<2.87 and absf(b.position.z)<1.89 and b.position.y<1.55:
			assign(j,ABSENT)
			last_latch += 1
		elif b.position.y< -1.2 or b.position.y>9.4 or not AREA.has_point(Vector2(b.position.x,b.position.z)):
			if stock[j]==TIMBER:
				assign(j,ABSENT)
			else:
				assign(j,SCRAP,Vector3(0,0.54,7.0))
	update_score()
	if complete[3]==wall_count() and complete[4]==4:
		game.pay_work(last_actor)

func update_wall(j: int):
	var phase: int = state[j]
	var step := roundi(painted[j]*16)
	var code: int = phase+int(damage[j])*8+color[j]*16+step*80+(undercoat[j]+1)*2048
	if visual_state[j]==code:
		return
	visual_state[j] = code
	var parts: Array = forms[j]
	parts[0].visible = phase==OLD
	parts[0].rotation.z = 0.08 if damage[j] else 0.0
	parts[1].visible = phase==OPEN
	parts[2].visible = phase>=FIT
	parts[3].visible = phase==FIT
	if phase>=FIT:
		var base := Color(PALETTE[undercoat[j]]) if undercoat[j]>=0 else Color(PATCH)
		var tint := base.lerp(Color(PALETTE[color[j]]),step/16.0)
		for board in parts[4]:
			board.material_override = game.paint(tint.to_html(false))

func animate(dt: float):
	time += dt
	scatter(dt)
	for i in 4:
		pools[i].visible = not valves_fixed[i]
		shades[i].material_override = game.paint("54bb8d" if valves_fixed[i] else "dc5746")
		wheels[i].rotation.y = PI*0.44 if valves_fixed[i] else time*0.32
		if pools[i].visible:
			for j in 10:
				var f := fposmod(time*1.54+j/10.0,1)
				glints[i][j].position = Vector3(1.3*f*sin(j*3.72),1.02+1.3*f-2.16*f*f,1.25*f*cos(j*3.72))
	for j in PLACES:
		update_wall(j)
	for p in 2:
		for k in racks[p].size():
			racks[p][k].visible = k<available()
		var brush: Node3D = rollers[p]
		brush.visible = roller[p]>=0 and not game.on_road(p)
		if brush.visible:
			buckets[p].material_override = game.paint(PALETTE[roller[p]])
			brush.transform = game.players[p].transform
			brush.position += Vector3.UP+brush.basis.z*0.52
			if spray[p]>=0:
				var aim := panel_bodies[spray[p]].position+Vector3.UP*(1.22+0.68*sin(time*9))
				brush.position = brush.position.lerp(aim,0.53)
				if absf(brush.position.x-aim.x)+absf(brush.position.z-aim.z)>0.01:
					brush.look_at(aim+global_position,Vector3.UP,true)
				buckets[p].rotate_y(dt*7)

func info(p: int) -> String:
	var held: int = hand[p]
	var text: String = "별빛 여관   ·   고친 벽 %02d/%d   ·   수도 %d/4"%[complete[3],wall_count(),complete[4]]
	if roller[p]>=0:
		var target := near_slot(game.players[p].position,[NAILED,FINISH],1.63)
		if target>=0:
			var hint: String = "덧칠" if state[target]==FINISH else "도장"
			if painted[target]>0 and color[target]!=roller[p]:
				return text+"   ·   "+PAINTS[color[target]]+" → "+PAINTS[roller[p]]+"   좌클릭 꾹 덧칠"
			return text+"   ·   "+PAINTS[roller[p]]+" "+hint+" %d%%   Q 색 바꾸기"%floori(painted[target]*100)
		return text+"   ·   "+PAINTS[roller[p]]+" 롤러"
	if held>=0:
		return text+"   ·   "+("새 벽판  21 kg" if stock[held]==TIMBER else "폐목재  9 kg")
	var j := near_slot(game.players[p].position,[OLD,FIT,NAILED],1.66)
	if j>=0:
		return text+"   ·   "+["낡은 벽" if j%7 not in [3,5] else "낡은 창틀","","고정 전","도장 전"][state[j]]
	if near_rack(p)>=0:
		return text+"   ·   새 벽판 %d장"%available()
	return text+"   ·   철거 %d   고정 %d"%[complete[0],complete[2]]

# Two signed components quantized per exact 18-bit integer. Combined with
# wall and paint flags the whole site fits one 940-byte position packet.
func pair(a: float,b: float) -> int:
	return (roundi(a*255)+255)*512+roundi(b*255)+255

func pack(f: PackedFloat32Array) -> void:
	var flags := 0
	for i in 4:
		flags |= int(valves_fixed[i])<<i
	f.append_array([flags,hand[0],hand[1],side[0],side[1],roller[0],roller[1],spray[0],spray[1],last_latch,cracked,last_chip])
	for i in PLACES:
		var bits: int = state[i]|(int(damage[i])<<3)|(stock[i]<<4)|(int(color[i])<<6)|(floori(painted[i]*255)<<8)
		bits |= (undercoat[i]+1)<<16
		var p := planks[i].position
		var q := planks[i].quaternion
		f.append_array([bits,p.x,p.y,p.z,pair(q.x,q.y),pair(q.z,q.w)])

func unpack(f: PackedFloat32Array) -> void:
	for j in 4:
		valves_fixed[j] = bool(int(f[55])&(1<<j))
	for p in 2:
		hand[p] = clampi(int(f[56+p]),-1,PLACES-1)
		side[p] = clampi(int(f[58+p]),-1,1)
		roller[p] = clampi(int(f[60+p]),-1,3)
		spray[p] = clampi(int(f[62+p]),-1,PLACES-1)
	last_latch = int(f[64])
	last_chip = clampi(int(f[66]),0,PLACES-1)
	if cracked!=int(f[65]) and not game.target.is_empty():
		splinter(last_chip)
	cracked = int(f[65])
	for i in PLACES:
		var t := 67+i*6
		var bits := int(f[t])
		state[i] = clampi(bits&7,OLD,FINISH)
		damage[i] = bool(bits&8)
		var kind := clampi((bits>>4)&3,ABSENT,TIMBER)
		if stock[i]!=kind:
			assign(i,kind)
		color[i] = (bits>>6)&3
		painted[i] = ((bits>>8)&255)/255.0
		undercoat[i] = clampi((bits>>16)-1,-1,3)
		panel_bodies[i].collision_layer = 0 if state[i]==OPEN else 1
		if kind!=ABSENT:
			var a := int(f[t+4])
			var b := int(f[t+5])
			var q := Quaternion((a>>9)-255,(a&511)-255,(b>>9)-255,(b&511)-255)
			if q.length_squared()>0.01:
				planks[i].transform = Transform3D(Basis(q.normalized()),Vector3(f[t+1],f[t+2],f[t+3]))
	update_score()

func resume():
	for p in 2:
		if hand[p]>=0:
			game.players[p].add_collision_exception_with(planks[hand[p]])
	spray = [-1,-1]
	pause(false)
	update_score()
	animate(0)
