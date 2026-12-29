extends "res://depot.gd"

const SCRAPS := 60
const STAINS := 24
const SWEEP_SIZE := SCRAPS*12+STAINS
const WASTE := ["종이","캔","유리"]
const CRATES := [Vector3(-4.42,0,-1.96),Vector3(0,0,-1.96),Vector3(4.42,0,-1.96)]
const COLORS := ["419568","3c81c1","ce644d"]
const RESIDUE := ["935938","e07838","6e72a6"]
const SPILLS := [Vector2(-2.77,-2.48),Vector2(0.83,-3.36),Vector2(3.38,0.49),
	Vector2(-1.61,1.13),Vector2(-3.10,3.08),Vector2(1.41,2.33)]
var litter: Array[RigidBody3D] = []
var litter_start := []
var clean_yard: Node3D
var receptacles: StaticBody3D
var mess := []
var erased := []
var gone := []
var thrower := []
var pickup_delay := [0.0,0.0]
var mops := []
var swept := 0
var binned := 0
var mopping := [false,false]

# Each of the four rooms keeps all three sorting categories. Reuse the
# same 984-byte frame and the old room-local numbering on both peers.
func need_scrap(i: int) -> bool:
	return not light_order or i%15 in [0,1,3,5,7,9,11,12,14]

func need_spill(i: int) -> bool:
	return not light_order or i%2==0

func scrap_count() -> int:
	return 36 if light_order else SCRAPS

func spill_count() -> int:
	return 12 if light_order else STAINS

func build_cleanup() -> void:
	build_bins()
	build_debris(SCRAPS)
	build_spills(STAINS)
	batch_props(clean_yard)

func build_bins() -> void:
	# The movable litter belongs to the crew. A route can be replaced
	# when its entrance opens to the village or returned to practice.
	clean_yard = group(self)
	receptacles = StaticBody3D.new()
	clean_yard.add_child(receptacles)
	for j in CRATES.size():
		var p: Vector3 = CRATES[j]
		var box_node := group(clean_yard,p)
		solid(receptacles,p+Vector3.UP*0.5,Vector3(1.61,1,1.61))
		box(box_node,Vector3(0,0.6,0),Vector3(1.58,0.94,1.58),COLORS[j],0.125)
		box(box_node,Vector3(0,1.04,0),Vector3(1.69,0.14,1.69),MILK,0.055)
		box(box_node,Vector3(0,1.104,0),Vector3(1.44,0.062,1.44),DARK,0.025)
		for side in SIDES:
			for k in SIDES:
				ball(box_node,Vector3(0.61*side,0.17,0.62*k),Vector3(0.17,0.34,0.34),DARK)
				box(box_node,Vector3(0.43*k,0.65,0.79*side),Vector3(0.09,0.59,0.07),MILK)
		route.sign_text(box_node,Vector3(0,1.65,-0.38),WASTE[j],COLORS[j],0.0071)
	for i in 2:
		var mop := group(clean_yard)
		mops.append(mop)
		box(mop,Vector3(0,0.66,0),Vector3(0.09,1.13,0.09),WOOD)
		box(mop,Vector3(0,0.18,0),Vector3(0.69,0.12,0.29),TEAL)
		for k in 6:
			ball(mop,Vector3(0.12*(k-2.5),0.14,0.04),Vector3(0.21,0.14,0.37),MILK)
		for k in 5:
			var at := Vector3((k*3.2+0.6)*SIDES[i],0.52,-8.56)
			box(clean_yard,at,Vector3(3.24,1.07,0.88),"6aa354",0.29)
			solid(receptacles,at,Vector3(3.22,1.06,0.86))

func build_debris(count: int) -> void:
	for i in range(litter.size(),mini(litter.size()+count,SCRAPS)):
		var obj := RigidBody3D.new()
		clean_yard.add_child(obj)
		obj.freeze = true
		obj.collision_layer = 0
		obj.mass = [1.4,0.63,2.32][i%3]
		obj.continuous_cd = true
		obj.angular_damp = 1.6
		obj.linear_damp = 0.26
		obj.collision_mask = 1|2|16
		var mat := PhysicsMaterial.new()
		mat.bounce = [0.13,0.36,0.07][i%3]
		mat.friction = [0.7,0.24,0.58][i%3]
		obj.physics_material_override = mat
		solid(obj,Vector3.ZERO,[Vector3(0.52,0.55,0.55),Vector3(0.38,0.55,0.38),Vector3(0.37,0.69,0.37)][i%3])
		match i%3:
			0:
				box(obj,Vector3.ZERO,Vector3(0.57,0.56,0.53),"dca35c",0.058)
				box(obj,Vector3.ZERO,Vector3(0.16,0.58,0.55),COLORS[0])
				box(obj,Vector3(0,0.08,0.285),Vector3(0.42,0.15,0.02),MILK)
			1:
				cylinder(obj,Vector3.ZERO,0.202,0.54,COLORS[1])
				cylinder(obj,Vector3.ZERO,0.21,0.12,MILK)
				for s in SIDES:
					cylinder(obj,Vector3.UP*0.257*s,0.211,0.052,"d7e1e4")
			2:
				cylinder(obj,Vector3.DOWN*0.09,0.196,0.48,"82bd9a")
				ball(obj,Vector3.UP*0.11,Vector3(0.39,0.28,0.39),"82bd9a")
				cylinder(obj,Vector3.UP*0.23,0.095,0.24,"82bd9a")
				cylinder(obj,Vector3.UP*0.32,0.11,0.079,COLORS[2])
				cylinder(obj,Vector3.DOWN*0.08,0.201,0.2,COLORS[2])
		litter.append(obj)
		gone.append(false)
		thrower.append(0)
		litter_start.append(Vector3.ZERO)

func build_spills(count: int) -> void:
	for j in range(mess.size(),mini(mess.size()+count,STAINS)):
		var v: Vector2 = SPILLS[j%6]
		var gate: Vector3 = route.room_fronts[j/6]
		var stain := group(clean_yard,Vector3(signf(gate.x)*(11.06+v.x),0.067,gate.z+v.y))
		for k in 8:
			var a := k*TAU/8
			var offset := Vector3(sin(a),0,cos(a))*(0.3+0.12*(k%3))
			ball(stain,offset,Vector3(0.95,0.035,0.89),RESIDUE[j%3])
			ball(stain,offset*1.88,Vector3(0.21,0.02,0.23),RESIDUE[j%3])
		mess.append(stain)
		erased.append(0.0)

func configure_work(next: int, view_only: bool) -> void:
	super.configure_work(next,view_only)
	var on := job==Job.BIG_CLEAN
	if on and not clean_yard:
		build_cleanup()
	if not clean_yard:
		return
	clean_yard.visible = on
	receptacles.collision_layer = 1 if on else 0
	if not on:
		for obj in litter:
			obj.freeze = true
			obj.collision_layer = 0
		return
	bounds = Rect2(-16,-8.18,32,28.18)
	truck.position = Vector3(0,0,-5.51)
	pickup_delay = [0.0,0.0]
	mopping = [false,false]
	binned = 0
	swept = 0
	for p in 2:
		players[p].position = Vector3(SIDES[p]*1.17,0.03,7.48)
	for j in STAINS:
		erased[j] = 0.0 if need_spill(j) else 1.0
		mess[j].visible = need_spill(j)
	var rng := RandomNumberGenerator.new()
	rng.seed = 871+round_id*31
	for i in SCRAPS:
		var gate: Vector3 = route.room_fronts[i/15]
		var col := [7.61,9.41,10.78,12.78,14.49]
		var xx: float = col[i%5]
		if i%5==2:
			xx = 11.04 if (i%15)/5==1 else 10.29
		var zz := ((i%15)/5-1)*3.1
		litter_start[i] = Vector3(signf(gate.x)*(xx+rng.randf_range(-0.25,0.22)),0.77,gate.z+zz+rng.randf_range(-0.6,0.6))
		gone[i] = not need_scrap(i)
		thrower[i] = 0
		if gone[i]:
			litter[i].hide()
			litter[i].freeze = true
			litter[i].collision_layer = 0
			litter[i].position = Vector3.DOWN*24.
		else:
			restore_litter(i)

func restore_litter(i: int) -> void:
	var b := litter[i]
	b.freeze = true
	b.collision_layer = 16
	b.position = litter_start[i]
	b.rotation = Vector3(0,i*1.73,PI*0.5 if i%4==1 else 0.0)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.visible = true
	b.freeze = guest_view
	b.sleeping = false

func physics_pause(paused: bool) -> void:
	super.physics_pause(paused)
	if job==Job.BIG_CLEAN:
		guest_view = false
		for j in SCRAPS:
			litter[j].freeze = paused or gone[j] or held.has(j)

func walk_speed(p: int) -> float:
	if job==Job.BIG_CLEAN:
		if held[p]>=0:
			return [3.33,3.74,3.08][int(held[p])%3]
		if acting[p]:
			return 2.64
	return super.walk_speed(p)

func hand_task(p: int,k: int) -> Vector3:
	if job==Job.BIG_CLEAN:
		if held[p]>=0:
			return litter[held[p]].position+players[p].basis.x*SIDES[k]*0.24
		if mopping[p]:
			return mops[p].position+Vector3.UP*(0.79+0.25*SIDES[k])
	return super.hand_task(p,k)

func accessible_scrap(p: int) -> int:
	var best := -1
	var dist := 1.4
	var point := players[p].position+Vector3.UP*0.79
	for j in SCRAPS:
		if gone[j] or held.has(j):
			continue
		var pos := litter[j].position
		var d := point.distance_to(pos)
		if d<dist:
			var ray := Space.ray(self,point,pos,1|2)
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				dist = d
				best = j
	return best

func release_scrap(p: int, throwing: bool) -> void:
	var j: int = held[p]
	if j<0:
		return
	var b := litter[j]
	var player := players[p]
	held[p] = -1
	pickup_delay[p] = 0.2
	thrower[j] = p
	b.freeze = false
	b.collision_layer = 16
	b.sleeping = false
	var forward := player.basis.z
	var momentum := player.velocity*Vector3(1,0,1)
	if throwing:
		b.linear_velocity = forward*(6.03-b.mass*0.46)+momentum*0.54+Vector3.UP*(4.13-b.mass*0.26)
		b.angular_velocity = player.basis.x*4.38+Vector3.UP*1.65
	else:
		b.linear_velocity = forward*0.71+momentum*0.43
		b.angular_velocity = Vector3.ZERO

func act(p: int,key: String) -> void:
	if job!=Job.BIG_CLEAN:
		super.act(p,key)
		return
	if key=="reset":
		vote(p,job)
		return
	if hit[p]>0.22:
		return
	if key in ["grab","ride"]:
		if held[p]>=0:
			release_scrap(p,key=="ride")
		elif key=="grab" and pickup_delay[p]<=0:
			var j := accessible_scrap(p)
			if j>=0:
				held[p] = j
				pulling = [false,false]
				litter[j].freeze = true
				litter[j].collision_layer = 0
				litter[j].linear_velocity = Vector3.ZERO
				litter[j].angular_velocity = Vector3.ZERO
		return
	if key=="punch" and punch[p]<=0 and held[p]<0:
		route.hit_glass(players[p].position,1.43)
	if held[p]<0 or key=="jump":
		super.act(p,key)

func sort_waste(j: int) -> void:
	var b := litter[j]
	if b.position.y< -1.0 or not bounds.has_point(Vector2(b.position.x,b.position.z)):
		restore_litter(j)
		return
	if b.position.y>1.51 or b.linear_velocity.y>0:
		return
	for k in 3:
		var distance := b.position-Vector3(CRATES[k])
		if absf(distance.x)>0.79 or absf(distance.z)>0.79:
			continue
		if k==j%3:
			gone[j] = true
			work_done += 1
			binned += 1
			completed_by = thrower[j]
			b.visible = false
			b.freeze = true
			b.collision_layer = 0
		else:
			b.linear_velocity = Vector3(sin(j)*2,3.6,2.95)
			b.angular_velocity = Vector3(3,1,4)
		return

func tick(dt: float) -> void:
	if job!=Job.BIG_CLEAN:
		super.tick(dt)
		return
	if counting_time():
		elapsed += dt
	for p in 2:
		var player := players[p]
		var before := player.position
		pickup_delay[p] = maxf(0,pickup_delay[p]-dt)
		walk(p,dt)
		var diff := player.position-before
		mopping[p] = false
		if held[p]>=0:
			var b := litter[held[p]]
			var wrist := player.position+Vector3.UP*1.43
			var pos := wrist+player.basis.z*0.82
			var ray := Space.ray(self,wrist,pos+player.basis.z*0.28,1|2)
			var collision := get_world_3d().direct_space_state.intersect_ray(ray)
			if collision:
				pos = collision.position-global_position-player.basis.z*0.31
			b.position = pos
			b.rotation = player.rotation
			if hit[p]>0.4 or pulling[1-p]:
				release_scrap(p,false)
		elif acting[p] and hit[p]<0.22 and pickup_delay[p]<=0 and not pulling[p] and not pulling[1-p]:
			mopping[p] = true
			if player.position.y>0.16:
				continue
			var pace := minf(Vector2(diff.x,diff.z).length(),dt*2.66)
			for j in STAINS:
				if erased[j]>=1.0 or player.position.distance_to(mess[j].position)>1.11:
					continue
				erased[j] = minf(1.0,erased[j]+pace/(4.56+j%3*1.51))
				if erased[j]>=1.0:
					swept += 1
					work_done += 1
					completed_by = p
	for j in SCRAPS:
		if not gone[j] and j not in held:
			sort_waste(j)
	if work_done==scrap_count()+spill_count() and not finished:
		pay_work(completed_by)

func animate(dt: float) -> void:
	super.animate(dt)
	if job!=Job.BIG_CLEAN:
		return
	for p in 2:
		var mop: Node3D = mops[p]
		mop.visible = mopping[p] and not on_road(p)
		if mop.visible:
			mop.transform = players[p].transform
			mop.position += mop.basis.z*0.62+mop.basis.x*sin(particle_time*13)*0.29
	for j in STAINS:
		mess[j].visible = erased[j]<1.0
		mess[j].scale = Vector3.ONE*maxf(0.35,1.0-erased[j]*0.66)
	for j in SCRAPS:
		litter[j].visible = not gone[j]

# Quantize only the debris poses to stay inside a single transport datagram.
func pack_sweep() -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(SWEEP_SIZE)
	for j in SCRAPS:
		var b := litter[j]
		var offset := j*12
		var q := Vector4(b.quaternion.x,b.quaternion.y,b.quaternion.z,b.quaternion.w)
		for k in 3:
			s.encode_s16(offset+2*k,clampi(roundi(b.position[k]*100),-32767,32767))
		for k in 4:
			s.encode_s8(offset+6+k,roundi(q[k]*127))
		s[offset+10] = int(gone[j])
	for i in STAINS:
		s[SCRAPS*12+i] = 255 if erased[i]>=1 else floori(erased[i]*255)
	return s

func unpack_sweep(s: PackedByteArray) -> void:
	binned = 0
	swept = 0
	for j in SCRAPS:
		var b := litter[j]
		var offset := j*12
		var q := Vector4.ZERO
		var pos := Vector3.ZERO
		for k in 3:
			pos[k] = s.decode_s16(offset+2*k)*0.01
		for k in 4:
			q[k] = s.decode_s8(offset+6+k)/127.0
		if q.length_squared()>0.87 and q.length_squared()<1.14:
			b.transform = Transform3D(Basis(Quaternion(q.x,q.y,q.z,q.w).normalized()),pos)
		gone[j] = not need_scrap(j) or s[offset+10]!=0
		binned += int(gone[j] and need_scrap(j))
	for i in STAINS:
		erased[i] = s[SCRAPS*12+i]/255.0 if need_spill(i) else 1.0
		swept += int(erased[i]>=1.0 and need_spill(i))
