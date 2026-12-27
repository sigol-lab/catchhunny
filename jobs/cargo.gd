extends "res://jobs/land.gd"
## Hand grips pull on rigid bodies. A fixture/strap replaces the grip only
## after a local contact test. Never create a second copy of a workpiece.
const Rig = preload("res://jobs/rig.gd")
const Flotation = preload("res://village/gear_target.gd")
const LOOSE := 0
const RACK := 1
const CARGO := 2
const FIXED := 3
const STOWED := 4
const HOOK := 5
const RESTING := 6
const GOODS_SIZE := 6
var rigs: Array[Rig] = []
var vehicle_parts := {}
var settling := {}
var display_loads := preload("res://net/goods_playback.gd").new()
var tie_down := preload("res://jobs/bed_freight.gd").new()
var landing := {}
var goods: Array[RigidBody3D] = []
var dims: Array[Vector3] = []
var start_pose: Array[Transform3D] = []
var state := PackedInt32Array()
var amount := PackedFloat32Array()
var owner_id := PackedInt32Array()
var slot := PackedInt32Array()
var skin := []
var lines := []
var hand := [-1,-1]
var grip_side := [-1,1]
var turned := [0,0]
var high := [false,false]
var strained := [0.0,0.0]
var cooldown := [0.0,0.0]
var last_latch := 0
var last_actor := 0
var pause_bodies := false
var last_drop := [-1,-1]
var bump := [0.0,0.0]

func actor(pn: int) -> CharacterBody3D:
	return game.players[pn]

func here(pn: int) -> Vector3:
	return actor(pn).position

func latch(pn := -1):
	last_latch = (last_latch+1)%99999
	if pn>=0:
		last_actor = pn

func spawn(model: int,where: Vector3,angle:=0.0) -> Rig:
	var machine := Rig.new()
	# Register the chassis at its actual pad. Moving a new kinematic body
	# from the origin in one frame can launch cargo at a distant job.
	machine.transform = Transform3D(Basis(Vector3.UP,angle),where)
	add_child(machine)
	var first := get_child_count()-1
	machine.start(self,model,rigs.size(),where,angle)
	vehicle_parts[machine.machine_id] = get_children().slice(first)
	rigs.append(machine)
	return machine

func item(where: Vector3,sz: Vector3,kg: float,color: String,label:="",mode:=LOOSE) -> int:
	var body := RigidBody3D.new()
	var j := goods.size()
	add_child(body)
	goods.append(body)
	dims.append(sz)
	state.append(mode)
	amount.append(0.0)
	owner_id.append(-1)
	slot.append(-1)
	body.freeze = true
	body.mass = kg
	body.position = where+Vector3.UP*(sz.y*0.5+0.033)
	body.collision_mask = 1|2|32
	body.continuous_cd = true
	body.angular_damp = 3.61
	body.linear_damp = 0.74
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.62
	body.physics_material_override.bounce = 0.105
	game.solid(body,Vector3.ZERO,sz)
	var visual := display_loads.add(self,body)
	var model := group(Vector3.ZERO,visual)
	skin.append(model)
	if not color.is_empty():
		box(model,Vector3.ZERO,sz,color,minf(sz.y*0.28,0.11))
		box(model,Vector3.ZERO,sz*Vector3(0.18,1.027,1.019),OAT)
		box(model,at(sz.x*0.19,sz.z*0.51,0),Vector3(0.24,0.17,0.034),OAT)
	if not label.is_empty():
		sign_at(model,Vector3.UP*(sz.y*0.5+0.23),label,INK,0.0057)
	var strap := group(Vector3.ZERO,visual)
	lines.append(strap)
	for s in [-1,1]:
		box(strap,at(sz.x*s*0.29,0,0),Vector3(0.062,sz.y+0.045,sz.z+0.045),INK,0.02)
	strap.hide()
	start_pose.append(body.transform)
	physical(j)
	return j

func tool_load(_j: int) -> bool:
	return true

func can_grip(r: Rig,j: int) -> bool:
	return r.kind!=Rig.REFUSE or (amount[j]<0.95 and goods[j].mass<32.0)

func compact_load(j: int,fraction: float):
	var b := goods[j]
	var crushed := fraction>0.95
	amount[j] = fraction
	var shape: BoxShape3D = b.get_child(0).shape
	if crushed!=(shape.size.y<dims[j].y*0.7):
		shape.size = dims[j]*Vector3(1,0.41 if crushed else 1.0,1)
		b.get_child(0).position.y = -dims[j].y*0.295 if crushed else 0.0
	skin[j].scale.y = 0.41 if crushed else 1.0
	skin[j].position.y = -dims[j].y*0.295 if crushed else 0.0

# Begin the clock after a continuous rest. A throw slows below .5 m/s
# near its apex for ~.10 s. Limit displacement too, including on stacks.
func resting(j: int,dt: float,eligible:=true,duration:=.22) -> bool:
	if state[j]!=LOOSE or not eligible or hand.has(j):
		if not landing.is_empty(): landing.erase(j)
		return false
	var b := goods[j]
	if b.position.y<0. or b.linear_velocity.length_squared()>.27 or b.angular_velocity.length_squared()>1.21:
		landing.erase(j)
		return false
	var anchor: Vector4 = landing.get(j,Vector4(0,0,0,0))
	if anchor.w<=0. or Vector3(anchor.x,anchor.y,anchor.z).distance_squared_to(b.position)>.0064:
		anchor = Vector4(b.position.x,b.position.y,b.position.z,0.)
	anchor.w += dt
	if anchor.w>=duration:
		landing.erase(j)
		return true
	landing[j] = anchor
	return false

func physical(j: int):
	var b := goods[j]
	var loose := state[j]==LOOSE
	b.visible = state[j]!=STOWED
	b.freeze = not loose or game.guest_view or pause_bodies
	b.collision_layer = 32 if loose or state[j]==RACK else 0
	if not b.freeze:
		b.sleeping = false
	lines[j].visible = state[j]==CARGO and (not tie_down.motion.has(j) or tie_down.securing.has(j))

func pin(j: int,mode: int,t: Transform3D):
	if not tie_down.motion.is_empty() or not tie_down.departing.is_empty(): tie_down.clear(j)
	landing.erase(j)
	settling.erase(j)
	for pn in 2:
		if hand[pn]==j:
			unhold(pn)
	var b := goods[j]
	b.freeze = true
	b.transform = t
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.axis_lock_angular_x = false
	b.axis_lock_angular_z = false
	state[j] = mode
	owner_id[j] = -1
	slot[j] = -1
	physical(j)
	b.force_update_transform()

func return_item(j: int):
	pin(j,RACK,start_pose[j])

func loose(j: int,vel:=Vector3.ZERO):
	var t := goods[j].transform
	pin(j,LOOSE,t)
	goods[j].linear_velocity = vel

func store(j: int):
	pin(j,STOWED,start_pose[j])

func clear_path(a: Vector3,b: Vector3,mask:=1) -> bool:
	var ray := Space.ray(self,a+Vector3.UP*0.99,b+Vector3.UP*0.99,mask)
	return game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func heavy(j: int) -> bool:
	return goods[j].mass>=25

func can_carry(_pn: int,j: int) -> bool:
	return state[j] in [LOOSE,RACK,RESTING,CARGO]

func grab_point(j: int,side: int) -> Vector3:
	return goods[j].position+goods[j].basis.x*(side*dims[j].x*0.455 if heavy(j) else 0.0)

func nearest(pn: int) -> int:
	var best := 1.71
	var found := -1
	for j in goods.size():
		if settling.has(j) or not can_carry(pn,j) or (hand[1-pn]==j and not heavy(j)):
			continue
		if state[j]==CARGO and absf(rigs[owner_id[j]].speed)>0.44:
			continue
		for side in [-1,1] if heavy(j) else [1]:
			if hand[1-pn]==j and grip_side[1-pn]==side:
				continue
			var grip := grab_point(j,side)
			var dist := distance(here(pn),grip)
			if not heavy(j) and state[j]==LOOSE:
				var eye := here(pn)+Vector3.UP*0.76
				var half := dims[j]*0.5
				var edge := Space.point(self,goods[j],Space.local(self,goods[j],eye).clamp(-half,half))
				dist = minf(dist,0.53+edge.distance_to(eye)*0.79)
			if state[j]==CARGO:
				dist *= 0.66
			if absf(grip.y-1.02-here(pn).y)>1.48:
				continue
			if dist<best and clear_path(here(pn),grip):
				grip_side[pn] = side
				best = dist
				found = j
	return found

func take(pn: int,j: int):
	landing.erase(j)
	var b := goods[j]
	if state[j]==CARGO:
		var r := rigs[owner_id[j]]
		if r.snare==j:
			r.snare = -1
		b.position.y += 0.46
	if state[j]!=LOOSE:
		loose(j)
	hand[pn] = j
	game.pulling = [false,false]
	high[pn] = false
	turned[pn] = 0
	actor(pn).add_collision_exception_with(b)
	b.sleeping = false
	strained[pn] = 0.0
	latch(pn)

func unhold(pn: int):
	var j: int = hand[pn]
	if j<0:
		return
	hand[pn] = -1
	actor(pn).remove_collision_exception_with(goods[j])
	cooldown[pn] = 0.14
	strained[pn] = 0.0
	high[pn] = false
	if hand[1-pn]!=j:
		goods[j].axis_lock_angular_x = false
		goods[j].axis_lock_angular_z = false

func hand_point(pn: int,k: int) -> Vector3:
	var j: int = hand[pn]
	var side := 2*k-1
	if j>=0:
		var held := display_loads.hand_pose(self,j)
		if heavy(j):
			return held.origin+held.basis.x*(grip_side[pn]*dims[j].x*.455)+held.basis.z*side*grip_side[pn]*minf(dims[j].z*0.34,0.29)
		return held.origin+actor(pn).basis.x*side*minf(0.36,dims[j].x*0.41)
	for r in rigs:
		if not r.available:
			continue
		if r.pusher==pn:
			return Space.point(self,r,at(side*0.33,0.98,1.26))
	return Vector3.INF

func speed(pn: int) -> float:
	var j: int = hand[pn]
	if j<0:
		return 4.68
	var factor := 0.82 if high[pn] else 1.0
	if heavy(j):
		return factor*(2.39 if hand[1-pn]==j else 0.89)
	return factor*clampf(3.43-goods[j].mass*0.066,1.97,3.32)

func adjust(pn: int,step: Vector3) -> Vector3:
	var j: int = hand[pn]
	if j<0:
		return step
	var body := actor(pn)
	var gap := grab_point(j,grip_side[pn])-body.position
	gap.y = 0
	if heavy(j):
		body.rotation.y = lerp_angle(body.rotation.y,atan2(gap.x,gap.z),0.63)
		if gap.length()>0.92:
			step += gap.normalized()*minf(3.52,(gap.length()-0.92)*7.73)
	elif gap.length()>1.61 and gap.dot(step)<0.0:
		step *= 0.55
	return step

func carry(pn: int,dt: float):
	var j: int = hand[pn]
	if j<0:
		return
	var b := goods[j]
	var pair: bool = hand[1-pn]==j
	var strong := not heavy(j) or pair
	var end := grab_point(j,grip_side[pn])
	var arm := end-b.position
	var reach := here(pn)
	if heavy(j):
		reach -= b.basis.x*grip_side[pn]*0.73
	else:
		var angle: float = turned[pn]*PI*0.5
		var turn := wrapf(angle-b.rotation.y,-PI,PI)
		b.angular_velocity.y = clampf(turn*7.9,-6,6)
		reach += actor(pn).basis.z*1.09
	reach.y += maxf(1.12,dims[j].y*0.5+0.64) if strong else 0.89
	if high[pn]:
		reach.y += 0.68
	var straight: bool = strong and (not pair or high[0]==high[1] and absf(here(0).y-here(1).y)<0.13)
	b.axis_lock_angular_x = straight
	b.axis_lock_angular_z = straight
	if straight:
		b.rotation = Vector3(0,b.rotation.y,0)
	var vel := b.linear_velocity+b.angular_velocity.cross(arm)
	var force := ((reach-end)*63.0-vel*12.4+Vector3.UP*9.8)*b.mass/(2 if pair else 1)
	force.y = clampf(force.y,-b.mass*14.0,b.mass*(26.0 if strong else 6.68))
	b.apply_force(force.limit_length(895),arm)
	strained[pn] = strained[pn]+dt if distance(reach,end)>1.92 else 0.0
	if strained[pn]>0.57:
		unhold(pn)

func cargo_count(r: Rig) -> int:
	var result := 0
	for j in goods.size():
		result += int(owner_id[j]==r.machine_id and state[j]==CARGO)
	return result

func inertia(r: Rig) -> float:
	var load_kg := 0.0
	for j in goods.size():
		if owner_id[j]==r.machine_id:
			load_kg += goods[j].mass
	return 1.0+load_kg/(110 if r.kind==Rig.TROLLEY else 490)

func traction(_r: Rig) -> float:
	return 1.0

func slot_pose(r: Rig,idx: int,j: int) -> Transform3D:
	if r.pickup and idx in [0,1,2,3]:
		return r.pickup.slot_at(r,idx,dims[j])
	if r.kind==Rig.DIGGER or r.kind>=Rig.LADDER:
		return r.tool.slot_at(idx,j)
	var base := Space.pose(self,r)
	var y := dims[j].y*0.5
	var off := Vector3.ZERO
	match r.kind:
		Rig.FORK:
			return Space.pose(self,r.bucket).translated_local(Vector3.UP*(y-0.072))
		Rig.CRANE:
			return Transform3D(Basis(Vector3.UP,r.rotation.y+r.yaw_arm),r.bucket.position-Vector3.UP*(y+0.26))
		Rig.TOW:
			return Space.pose(self,r.plate).translated_local(Vector3.UP*(y+0.18))
		Rig.TRACTOR:
			base = Space.pose(self,r.trail)
			off = at((idx%2-0.5)*0.91,(idx/2-0.5)*0.91,0.846+y)
		Rig.TROLLEY:
			off = at(0,(idx-0.5)*0.69,0.52+y)
		Rig.BOAT:
			off = at((idx%2-0.5)*1.05,-1.21 if idx<2 else 1.44,0.58+y)
		_:
			base = Space.pose(self,r.plate)
			var depth := 0.97 if r.kind in [Rig.PICKUP,Rig.VAN] else 0.0
			off = at((idx%2-0.5)*0.92,depth*(idx/2-0.5) if r.kind!=Rig.VAN else depth*(idx/2-1.0),0.116+y)
			if r.kind==Rig.MINI:
				off = at((idx-1)*.65,.14,.11+y)
			if r.kind in [Rig.MINI,Rig.CART,Rig.VAN]:
				var size := tie_down.bed_size(r)
				var room := (size-Vector2(dims[j].x,dims[j].z)*.5).max(Vector2.ZERO)
				off.x = clampf(off.x,-room.x,room.x)
				off.z = clampf(off.z,-room.y,room.y)
			if dims[j].x>1.38:
				off.x = 0
	return base.translated_local(off)

func fit_slot(r: Rig,j: int) -> int:
	if r.dynamics.engaged(): return -1
	if not tie_down.motion.is_empty() and (tie_down.free_count(r)>0 or tie_down.tightening(r)): return -1
	if r.pickup:
		return r.pickup.fit(r,j)
	if r.kind==Rig.TIPPER and r.height>0.144:
		return -1
	var capacity: int = r.spec[7]
	match r.kind:
		Rig.MINI:
			if not r.open:
				capacity = 1
				if dims[j].x>0.86:
					return -1
		Rig.VAN:
			if not r.open and not high.has(true):
				return -1
		Rig.TOW,Rig.FORK,Rig.CRANE,Rig.BOAT:
			return -1
		Rig.TRACTOR:
			if not r.attached:
				return -1
		Rig.TROLLEY,Rig.CART:
			if dims[j].x>1.22:
				return -1
	if capacity==0:
		return -1
	var occupied := 0
	for n in goods.size():
		if owner_id[n]!=r.machine_id or state[n]!=CARGO:
			continue
		occupied |= (3 if dims[n].x>1.38 else 1)<<slot[n]
	for index in capacity:
		var large := dims[j].x>1.38
		if large and (index%2==1 or index+1>=capacity):
			continue
		if not (occupied&((3 if large else 1)<<index)):
			if tie_down.carrier(r) and not tie_down.fits(self,r,j,index): continue
			return index
	return -1

func mount_item(r: Rig,j: int,index: int,hook:=false):
	var from := goods[j].position
	pin(j,HOOK if hook else CARGO,slot_pose(r,index,j))
	if r.pickup and not hook and index>=0 and index<4:
		settling[j] = [Space.local(self,r,from),0.0]
		goods[j].position = from
	slot[j] = index
	owner_id[j] = r.machine_id
	if hook or r.kind in [Rig.FORK,Rig.CRANE,Rig.TOW]:
		r.snare = j
	latch()

func try_cargo(pn: int,j: int) -> bool:
	var lift: float = goods[j].position.y-game.floor_at(goods[j].position)
	if heavy(j) and hand[1-pn]!=j and lift<0.94:
		return false
	for r in rigs:
		if not r.available:
			continue
		if absf(r.speed)>0.45:
			continue
		var id := fit_slot(r,j)
		if id<0:
			continue
		var ref := r.trail if r.kind==Rig.TRACTOR else r.plate if r.plate else r
		var local: Vector3 = Space.local(self,ref,goods[j].position)
		if r.kind==Rig.TIPPER:
			local.z += 1.788
		var length := 2.79 if r.kind==Rig.VAN else 2.344 if r.kind==Rig.TIPPER else 1.81 if r.kind in [Rig.PICKUP,Rig.TRACTOR] else 1.22
		if absf(local.x)>r.spec[0]*0.5+0.45 or absf(local.z)>length or lift<0.59:
			continue
		if r.kind==Rig.VAN and not (r.open and local.z>1.36) and not high[pn]:
			continue
		if r.pickup and (absf(local.x)>1.38 or absf(local.z)>1.29 or lift<1.31):
			continue
		mount_item(r,j,id)
		return true
	return false

func spill(r: Rig):
	if r.snare<0:
		return
	var id := r.snare
	r.snare = -1
	r.helper = -1
	loose(id,-r.basis.z*r.speed)
	latch()

func tool_action(r: Rig,pn: int) -> bool:
	if r.kind==Rig.SKATE:
		var here_now := r.position-r.basis.z*1.75
		toggle_flag(here_now,pn)
		return true
	if r.kind in [Rig.TOW,Rig.CRANE,Rig.FORK]:
		if r.snare>=0:
			spill(r)
			return true
		if not r.operating and r.kind!=Rig.FORK:
			return true
		var best := 1.45
		var found := -1
		for i in goods.size():
			if state[i] not in [LOOSE,RACK,RESTING] or hand.has(i) or not can_grip(r,i):
				continue
			var diff := Space.local(self,r.bucket,goods[i].position)
			if r.kind==Rig.FORK:
				if absf(diff.x)>0.5 or absf(diff.z)>0.79 or absf(diff.y)>0.48 or absf(goods[i].basis.x.dot(r.basis.x))<0.82:
					continue
			elif r.kind==Rig.CRANE:
				diff.y += dims[i].y*0.5
				if r.magnetic and goods[i].mass<14:
					continue
			if diff.length()<best:
				best = diff.length()
				found = i
		if found>=0:
			mount_item(r,found,0,r.kind!=Rig.FORK)
		return true
	r.light = not r.light
	return true

func toggle_flag(_spot: Vector3,_pn: int):
	pass

func follow_cargo():
	if not state.has(CARGO) and not state.has(HOOK): return
	for j in goods.size():
		if state[j]==CARGO or state[j]==HOOK:
			var index := owner_id[j]
			if index<0 or index>=rigs.size():
				continue
			var r := rigs[index]
			if state[j]!=HOOK or r.kind!=Rig.TOW:
				var anchor := slot_pose(r,slot[j],j)
				goods[j].transform = tie_down.pose(j,anchor) if tie_down.motion.has(j) else anchor
				if settling.has(j):
					var t: float = settling[j][1]
					var origin := Space.point(self,r,settling[j][0])
					var end := goods[j].position
					var peak: float = maxf(origin.y,end.y+0.76)
					var pos := origin.lerp(end,smoothstep(0.19,0.81,t))
					pos.y = lerpf(lerpf(origin.y,peak,smoothstep(0,0.25,t)),end.y,smoothstep(0.72,1.0,t))
					goods[j].position = pos

# Sites with water specify the real surface in their local physics frame.
# Archimedes displacement uses the rotated hull height, so turning a crate
# changes its draft without switching solver mode or overriding transforms.
func water_height(_position: Vector3) -> float:
	return -INF

# Split the displaced volume over four sample columns. Their offsets
# reproduce the second moment of a rectangular footprint (L²/12). Give
# a submerged corner the lift lost by its opposite corner. Equal and
# opposite changes conserve the total upward force even at the waterline.
static func pressure_offset(basis: Basis,size0: Vector3,span: float,f: float) -> Vector3:
	if f<=.0001 or f>=.9999: return Vector3.ZERO
	const CENTROID := .28867513459
	var across := basis.x*(size0.x*CENTROID)
	var along := basis.z*(size0.z*CENTROID)
	var a := across+along
	var b := across-along
	var room := minf(f,1.-f)
	var depth := maxf(span,.08)
	var delta_a := clampf(-a.y/depth,-room,room)
	var delta_b := clampf(-b.y/depth,-room,room)
	return (a*delta_a+b*delta_b)/(2.*f)

func displace(j: int,surface: float,dt: float):
	var b := goods[j]
	var span := dims[j].dot(Vector3(b.basis.x.y,b.basis.y.y,b.basis.z.y).abs())
	var f := clampf(.5+(surface-b.position.y)/maxf(.08,span),0.,1.)
	if not f or b.freeze: return
	var kind: int = call("stock_material",j) if has_method("stock_material") else Flotation.TIMBER
	var density: float = Flotation.DENSITY[kind]
	var v := b.linear_velocity
	var drag := Vector3(v.x*1.68,v.y*5.7,v.z*1.68)*minf(f*2.44,1.)
	var force := Vector3.UP*(9.81*f/density)-drag.limit_length(31.)
	if b.sleeping and density>1.: return
	b.apply_central_force(force*b.mass)
	var restore := b.basis.y.cross(Vector3.UP)*(2.14*f)
	if absf(b.basis.y.y)<.99999 and f<1.:
		var offset := pressure_offset(b.basis,dims[j],span,f)
		restore += offset.cross(Vector3.UP)*(9.81*f/density)
	b.apply_torque((restore-b.angular_velocity*(2.6*f))*b.mass)
	if v.y< -6.4: b.linear_velocity.y = lerpf(v.y,-3.4,clampf(dt*f*5.,0.,1.))

func cargo_tick(dt: float):
	if not tie_down.motion.is_empty() or not tie_down.departing.is_empty(): tie_down.step(self,dt)
	if not settling.is_empty():
		for j in settling.keys():
			settling[j][1] += dt/0.46
			if settling[j][1]>=1 or state[j]!=CARGO:
				settling.erase(j)
	if state.has(LOOSE):
		for i in goods.size():
			if state[i]==LOOSE:
				var b := goods[i]
				if b.position.y< -4 or not game.bounds.grow(1.3).has_point(flat(b.position)):
					return_item(i)
					continue
				var surface := water_height(b.position)
				if is_finite(surface): displace(i,surface,dt)
				if not hand.has(i) and b.linear_velocity.length_squared()>256.:
					b.linear_velocity = b.linear_velocity.limit_length(16)
	for pn in 2:
		carry(pn,dt)
	follow_cargo()

func pack_goods(f: PackedFloat32Array):
	for i in goods.size():
		var b := goods[i]
		var angles := b.rotation
		var bits := (roundi(angles.x*64/TAU)&63)|((roundi(angles.z*64/TAU)&63)<<6)|((roundi(angles.y*128/TAU)&127)<<12)
		var status := state[i]+8*(owner_id[i]+1)+128*(slot[i]+1)
		f.append_array([b.position.x,b.position.y,b.position.z,bits,status,amount[i]])
		if tie_down.motion.has(i): tie_down.pack(i,f)
		elif state[i]==LOOSE and tie_down.departing.has(i): tie_down.pack_drop(i,b,f)

func unpack_goods(f: PackedFloat32Array,k: int,reset_view:=true):
	if game.guest_view and display_loads.unchanged(self,f,k,reset_view): return
	var render: bool = game.guest_view and not reset_view and display_loads.roots.size()==goods.size()
	for i in goods.size():
		var bits := int(f[k+3])
		var status := int(f[k+4])
		var b := goods[i]
		var was := state[i]
		var prior_owner := owner_id[i]
		var sliding := render and tie_down.motion.has(i)
		var update: bool = render and ((status&7)==LOOSE or sliding or display_loads.moving.has(i))
		var prior := Transform3D.IDENTITY
		if update:
			prior = display_loads.hand_pose(self,i) if was==CARGO and (status&7)==LOOSE else display_loads.prior(self,i)
		b.position = Vector3(f[k],f[k+1],f[k+2])
		b.rotation = Vector3(bits&63,(bits>>12)*0.5,(bits>>6)&63)*TAU/64
		state[i] = status&7
		owner_id[i] = clampi((status/8)%16-1,-1,rigs.size()-1)
		slot[i] = clampi(((status>>7)&15)-1,-1,7)
		if state[i] in [CARGO,HOOK] and (owner_id[i]<0 or slot[i]<0):
			state[i] = STOWED
		amount[i] = f[k+5]
		var falling := state[i]==LOOSE and bool(status&tie_down.FALLING)
		if falling:
			owner_id[i] = -1
			slot[i] = -1
		if (not falling and (status&tie_down.ACTIVE or not tie_down.motion.is_empty() or not tie_down.departing.is_empty())):
			tie_down.restore(self,i,status,f[k+3])
			if tie_down.motion.has(i):
				b.basis = tie_down.pose(i,slot_pose(rigs[owner_id[i]],slot[i],i)).basis
		physical(i)
		if falling: tie_down.restore_drop(self,i,f[k+4],f[k+3])
		if update: display_loads.received(self,i,was,prior_owner,sliding,prior)
		k += GOODS_SIZE
