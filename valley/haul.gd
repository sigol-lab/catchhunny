extends "res://valley/chapter.gd"
## Continuous street freight. Geared winches use slots 200..259 in scope 0.
## The host alone advances rigid bodies. Room join and grip mutations carry
## a complete keyframe. No rigid transforms are added to the 1076-byte tick.
const Gear = preload("res://village/gear_target.gd")
const LOAD := 200
const MAX := 60
const CORD := Color("e89346")
var units := {}
var grip := [-1,-1]
# The primary grip keeps compatibility with winches, truck sockets and
# joint carry. When one is released the other retains its original hand.
const SMALL := 42.
var spare := [-1,-1]
var left := [false,false]
var spare_lag := [0.,0.]
var high := [false,false]
var lift_floor := [0.,0.]
var hands := [Vector3.ZERO,Vector3.ZERO]
var delays := [0.,0.]
var ages := [0,0]
var sequence := 0
var timer := 0.
var prior := []
var incoming := {}
var sent := 0
var waiting := false

func begin():
	reset()
	sequence = 0
	ages.fill(0)
	sent = 0
	incoming.clear()

func stop():
	begin()
	super.stop()

func reset():
	units.clear()
	grip.fill(-1)
	spare.fill(-1)
	left.fill(false)
	spare_lag.fill(0.)
	high.fill(false)
	lift_floor.fill(0.)
	prior.clear()
	delays.fill(0.)
	timer = 0.
	waiting = false

func mount(s):
	super.mount(s)
	reset()
	area.name = "SharedFreight"
	if not authority() and not incoming.is_empty():
		apply(incoming)

func resume():
	if not authority() and not incoming.is_empty(): apply(incoming)
	if authority(): publish()

func checkpoint_now():
	if not roads(): return
	for p in 2:
		if busy(p): leave(p)
	if waiting: publish()

func peer_left(p: int):
	if authority() and busy(p):
		leave(p)
		publish()

func type(slot: int) -> String:
	if slot<12: return "finds"
	if slot<15: return "campers"
	if slot<19: return "shops"
	if slot<25: return "rescue"
	if slot<29: return "team"
	if slot<39: return "routes"
	if slot<42: return "commons"
	if slot<50: return "axles"
	if slot==50: return "heirloom"
	if slot==51: return "works"
	if slot in [52,53]: return "snacks"
	if slot==54: return "barge"
	if slot==55: return "carriage"
	if slot in [56,57]: return "journey"
	return ""

func unsecured(slot: int):
	if slot==57 and not game.life.journey.selling(): return null
	if slot==52 and game.life.snacks.opened(): return null
	if slot==53 and not game.life.snacks.ready(): return null
	if slot>=12 and slot<15 and units.has(slot) and units[slot].look==0: return null
	return body(slot)

func data_for(slot: int,model: int) -> Array:
	if slot>=50 and not game.life.starlight: return []
	var key := type(slot)
	if key=="" or not game.life.registry.has(key): return []
	return game.life.registry[key].definition(slot,model)

func body(slot: int) -> RigidBody3D:
	if not units.has(slot): return null
	var b = units[slot].b
	if not is_instance_valid(b) or b.is_queued_for_deletion(): return null
	return b

func held(k: int) -> bool:
	return k>=0 and (k in grip or k in spare)

func palm(p: int,off: bool) -> int:
	return grip[p] if left[p]==off else spare[p]

func busy(p: int) -> bool:
	return grip[p]!=-1 and roads() and body(grip[p])!=null

func pace(p: int) -> float:
	if not busy(p): return 1.
	var kg := body(grip[p]).mass
	if body(spare[p]): kg += body(spare[p]).mass
	var together: bool = grip[1-p]==grip[p]
	var speed := clampf(1.1/(1.+kg/(310. if together else 60.)),.19,.99)
	if together and kg>155. and high[p]:
		# Shorten the stride when a raised, very heavy object lags behind.
		# Feet can still move, and the release threshold stays unchanged.
		var anchor := body(grip[p]).to_global(hands[p])
		var arm: Vector2 = flat(anchor-game.current(p).players[p].global_position)
		speed *= 1.-.79*smoothstep(.94,1.91,arm.length())
	return speed

func hand_target(p: int,k: int) -> Vector3:
	if not busy(p): return Vector3.INF
	var b := body(grip[p])
	var single = b.mass<=SMALL and grip[1-p]!=grip[p]
	var hand := palm(p,k==0) if single else int(grip[p])
	if not body(hand): return Vector3.INF
	var aim: Vector3 = b.to_global(hands[p]) if hand==grip[p] else body(hand).global_position
	var who: CharacterBody3D = game.current(p).players[p]
	var shoulder := who.to_global(Vector3((k*2-1)*.27,1.04,.1))
	var across := who.global_basis.x*(k*2-1)
	if b.mass>SMALL and high[p]:
		# Bring a raised palm to the near corner/underside. Aiming at the
		# centre of a tall box leaves the wrist suspended below the load.
		var half: Vector3 = units[hand].size*.5
		var palm_at := shoulder+Vector3.UP*.38+across*.094
		var close := b.to_global(b.to_local(palm_at).clamp(-half,half))
		var weight := smoothstep(.21,.83,b.global_position.y-shoulder.y)
		var goal := (aim+across*.16).lerp(close,weight)
		return shoulder+(goal-shoulder).limit_length(lerpf(.82,2.32,weight))
	return shoulder+(aim+across*.16-shoulder).limit_length(.68)

func make(slot: int,model: int,look: int,at: Vector3,angles:=Vector3.ZERO) -> RigidBody3D:
	if slot<0 or slot>=MAX or not roads(): return null
	var data := data_for(slot,model)
	if data.is_empty() or body(slot): return null
	var b := preload("res://valley/parcel_body.gd").new()
	b.mass = data[2]
	# Metal runners slide with a winch. Upholstery and stone bite the floor.
	# Keep the stock floor friction for the player and other furniture.
	var finish := PhysicsMaterial.new()
	finish.friction = [.51,.346,.79,.63,.55,.425][clampi(data[3],0,5)]
	finish.bounce = .053 if data[3]==2 else .012
	b.physics_material_override = finish
	b.set_meta("label",data[0])
	b.set_meta("fabric",data[3])
	b.name = "Freight_%02d"%slot
	b.contact_monitor = false
	b.max_contacts_reported = 5 if authority() else 0
	b.collision_mask = 1|2|32|preload("res://jobs/footing.gd").DECK|preload("res://jobs/link_contacts.gd").TOOL_LAYER
	b.collision_layer = 32
	b.freeze = not authority()
	b.continuous_cd = authority()
	b.linear_damp = .35
	b.angular_damp = 1.8
	b.position = at
	b.rotation = angles
	var ext: Vector3 = data[1]
	Shape.shape(b,Vector3.ZERO,ext)
	area.add_child(b)
	units[slot] = {"b":b,"born":sequence+1,"size":ext,"model":model,"look":-1,"skin":null,"rig":-1,"offset":Vector3.ZERO,"mount_id":0,"tied":null,"u":Transform3D.IDENTITY,"vel":Vector3.ZERO,"to":b.transform,"origin":at,"idle":0.}
	dress(slot,look)
	changed()
	return b

func dress(slot: int,look: int):
	if not body(slot): return
	var d: Dictionary = units[slot]
	if d.look==look and is_instance_valid(d.skin): return
	remove(d.skin)
	d.look = look
	d.skin = game.group(d.b)
	game.life.registry[type(slot)].dress(d.skin,d.model,look)
	game.detail_ranges(d.skin)
	changed()

func changed():
	waiting = true

func erase(slot: int):
	if not units.has(slot): return
	for p in 2:
		release_slot(p,slot)
	var tools = game.life.rigging
	var dirty := false
	for j in tools.joints.duplicate():
		if j[1]==0 and LOAD+slot in [j[2],j[3]]:
			tools.detach(j)
			dirty = true
	if dirty and authority(): tools.publish()
	remove(units[slot].b)
	units.erase(slot)
	changed()

func rebase():
	for k in units:
		var b := body(k)
		if not b: continue
		var v := b.linear_velocity
		var spin := b.angular_velocity
		var one := b.freeze
		b.freeze = true
		b.force_update_transform()
		b.reset_physics_interpolation()
		b.freeze = one
		b.linear_velocity = v
		b.angular_velocity = spin

func aboard(id: int) -> bool:
	for row in units.values():
		if row.rig==id: return true
	return false

func payloads(s):
	# Field rigs can tick before the town service attaches, and during
	# hand-over between two remote plots. No workshop exists in that gap.
	if not is_instance_valid(area) or not is_instance_valid(game): return
	if game.life.starlight: game.life.works.payload(s)
	if units.is_empty(): return
	for k in units:
		var row: Dictionary = units[k]
		if row.rig>=0 and row.rig<s.rigs.size() and body(k):
			var r = s.rigs[row.rig]
			r.dynamics.add_mass(r,row.b.mass,s.to_local(row.b.global_position))

func pinned(k: int) -> bool:
	return held(k) or (units.has(k) and units[k].rig>=0)

func locate(p: int,reach:=2.3,allow_tied:=true,second:=false) -> int:
	if not roads() or not can_walk(p) or units.is_empty(): return -1
	var who: Node3D = game.current(p).players[p]
	var palm := who.global_position+Vector3.UP*.93
	var found := -1
	var best := reach+.5
	for k in units:
		var b := body(k)
		if not b or not unsecured(k) or (not allow_tied and pinned(k)): continue
		if k in spare or (second and (held(k) or b.mass>SMALL or units[k].rig>=0)): continue
		if grip[1-p]==k and (spare[1-p]>=0 or busy(p)): continue
		var half: Vector3 = units[k].size*.5
		var point0 := b.to_global(b.to_local(palm).clamp(-half,half))
		if b.has_meta("tow_eye"):
			var hook0 := b.to_global(b.get_meta("tow_eye"))
			if hook0.distance_squared_to(palm)<point0.distance_squared_to(palm): point0 = hook0
		var dist := point0.distance_to(palm)
		if dist>reach: continue
		var score := dist-.4*(point0-palm).normalized().dot(who.global_basis.z)
		if score>=best: continue
		if dist>.22:
			var ray := PhysicsRayQueryParameters3D.create(palm,point0,1)
			if not b.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		best = score
		found = k
	return found

func hook(r,d: Dictionary) -> Transform3D:
	var pos: Transform3D
	if r.kind in [Rig.FORK,Rig.LOADER,Rig.DIGGER] and is_instance_valid(r.bucket):
		pos = r.bucket.global_transform
		pos.origin += pos.basis.y*d.size.y*.5
	elif r.kind==Rig.TRACTOR and is_instance_valid(r.trail):
		pos = r.trail.global_transform.translated_local(Vector3.UP*(.85+d.size.y*.5))
	elif r.kind==Rig.CRANE and is_instance_valid(r.bucket):
		pos = r.bucket.global_transform.translated_local(Vector3.DOWN*(.23+d.size.y*.5))
	elif r.pickup:
		pos = r.site.global_transform*r.pickup.slot_at(r,0,d.size)
		pos.origin = r.to_global(Vector3(0,r.to_local(pos.origin).y,r.plate.position.z))
		if game.life.starlight and game.life.works.has_rail(r):
			pos = pos.translated_local(Vector3.UP*.105)
			if d.size.x>1.88 and d.size.z<1.5: pos.basis = pos.basis*Basis(Vector3.UP,PI*.5)
	elif is_instance_valid(r.plate):
		pos = r.plate.global_transform.translated_local(Vector3.UP*(.16+d.size.y*.5))
	else:
		pos = r.global_transform.translated_local(Vector3(0,1.89+d.size.y*.5,.1))
	if d.get("rig",-1)==r.machine_id:
		pos = pos.translated_local(d.offset)
	return pos

func deck(k: int,range0:=1.72) -> int:
	if not roads() or not body(k): return -1
	if k==53 or (k==52 and game.life.snacks.opened()): return -1
	var d: Dictionary = units[k]
	var best := -1
	var gap := range0
	if game.life.starlight and game.life.barge.strap(k): return 62
	if game.life.starlight and game.life.carriage.strap(k): return 63
	if game.life.starlight and game.life.works.can_stack(k,range0): return 61
	if game.life.motor.place_trailer(d,range0): return 60
	for r in game.street().rigs:
		if not r.visible or not r.available or not r.collision_layer or absf(r.speed)>1.9: continue
		if r.home_space or r.kind in [Rig.SKATE,Rig.MOWER]: continue
		if r.global_position.distance_squared_to(d.b.global_position)>169.: continue
		var size: Vector3 = d.size
		if size.x>1.88 and r.kind not in [Rig.FORK,Rig.CRANE,Rig.TOW,Rig.VAN,Rig.LOADER,Rig.DIGGER,Rig.TIPPER]:
			if not (game.life.starlight and game.life.works.has_rail(r) and size.x<=2.35 and size.z<1.5): continue
		if k==51 and (game.life.works.opened() or (r.pickup and not game.life.works.has_rail(r))): continue
		if size.z>2.1 and r.kind not in [Rig.FORK,Rig.CRANE,Rig.TOW,Rig.LOADER,Rig.DIGGER]: continue
		if r.kind in [Rig.TROLLEY,Rig.CART,Rig.MINI] and d.b.mass>130.: continue
		if r.dynamics.load_id>=0 or r.site.cargo_count(r)>0: continue
		var full := false
		for j in units:
			if j!=k and units[j].rig==r.machine_id: full = true
		if full: continue
		var point0 := hook(r,d)
		var delta: Vector3 = point0.affine_inverse()*d.b.global_position
		# Wide crates contact the pickup wall before their centre reaches
		# the strap. Measure from its nearest edge while lifting at bed height.
		if r.pickup and delta.y>=-.86 and delta.y<.84 and held(k):
			delta.x = maxf(0.,absf(delta.x)-minf(.58,size.x*.49))
			delta.z = maxf(0.,absf(delta.z)-minf(.29,size.z*.23))
		var dist: float = delta.length()
		if dist>gap: continue
		var ray := PhysicsRayQueryParameters3D.create(d.b.global_position,point0.origin,1)
		if not d.b.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		best = r.machine_id
		gap = dist
	return best

func latch(k: int,idx: int):
	if not body(k): return
	var d: Dictionary = units[k]
	var b: RigidBody3D = d.b
	remove(d.tied)
	d.tied = null
	d.offset = Vector3.ZERO
	if authority() and idx>=0 and idx<game.street().rigs.size():
		var r = game.street().rigs[idx]
		if r.pickup or r.kind in [Rig.VAN,Rig.TIPPER,Rig.MINI,Rig.CART]:
			var offset: Vector3 = hook(r,d).affine_inverse()*b.global_position
			var dx := maxf(0.,float(r.spec[0])*.366-d.size.x*.5)
			var dz := maxf(0.,float(r.spec[1])*.17-d.size.z*.5)
			d.offset = Vector3(snappedf(clampf(offset.x,-dx,dx),.01),0.,snappedf(clampf(offset.z,-dz,dz),.01))
	d.rig = idx
	if idx==62 and authority(): d.offset = game.life.barge.tie_pos(k)
	if idx==63 and authority(): d.offset = game.life.carriage.tie_pos(k)
	d.mount_id = 0
	if idx>=0 and idx<game.street().rigs.size():
		d.mount_id = game.street().rigs[idx].get_instance_id()
	b.freeze = idx>=0 or not authority()
	b.collision_layer = 0 if idx>=0 else 32
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	if idx>=0:
		for p in 2:
			release_slot(p,k)
		var half: Vector3 = d.size*.5
		d.tied = game.group(b)
		for side in [-1.,1.]:
			var at = side*half.z*.54
			game.box(d.tied,Vector3(0,half.y+.016,at),Vector3(2.*half.x+.06,.044,.069),"df8136",.01)
			for x in [-1.,1.]:
				game.box(d.tied,Vector3((half.x+.015)*x,0,at),Vector3(.045,half.y*2.,.069),"e29d48",.01)
		follow(k)
	else:
		b.sleeping = false
	changed()

func follow_decks(display:=false):
	# Recompute in the carrier's frame *after* integration/interpolation.
	# A tied piece uses the same rendered transform, even with a late packet.
	if units.is_empty() or not roads(): return
	for k in units:
		if units[k].rig>=0 and body(k): follow(k,display)

func follow(k: int,display:=false):
	var d: Dictionary = units[k]
	var idx: int = d.rig
	if idx<0 or not roads(): return
	if idx==61:
		game.life.works.follow(k)
		return
	if idx==62:
		game.life.barge.follow(k,display)
		return
	if idx==63:
		game.life.carriage.follow(k,display)
		return
	if idx==60:
		var tractor = game.life.motor.trailer
		if is_instance_valid(tractor): d.b.global_transform = tractor.cargo(d.size)
		return
	var all_rigs: Array = game.street().rigs
	if idx>=all_rigs.size() or not all_rigs[idx].visible or not all_rigs[idx].available or (authority() and d.mount_id!=all_rigs[idx].get_instance_id()):
		if authority(): latch(k,-1)
		return
	d.b.global_transform = hook(all_rigs[idx],d)

func take(p: int,k: int,off:=false):
	if not body(k) or busy(p) or not vacant(p) or k in spare: return
	if k==52 and game.life.snacks.opened(): return
	if grip[1-p]==k and spare[1-p]>=0: return
	if k>=12 and k<15 and units[k].look==0: return
	var d: Dictionary = units[k]
	var b: RigidBody3D = d.b
	var unload := .0
	if d.rig>=0:
		if game.life.motor.deck_speed(d.rig)>1.8: return
		if d.rig<game.street().rigs.size() and absf(game.street().rigs[d.rig].speed)>1.8: return
		# Keep the first lift above the sideboard. Q near a bed would
		# otherwise just tie down a box whose centre was below the rail.
		if d.rig<game.street().rigs.size() and game.street().rigs[d.rig].pickup:
			var truck = game.street().rigs[d.rig]
			var top: float = truck.pickup.rail_top(truck)
			var feet: float = game.current(p).players[p].global_position.y
			unload = clampf(top-feet+.125+float(d.size.y)*.5,2.16,3.37)
		if unload>0.: d.unloading = b.global_position
		latch(k,-1)
	elif grip[1-p]==k and high[1-p]:
		# Both hands start a pickup unload at the same height.
		# In particular, taking it off a sideboard must not pull it
		# straight back down while Q would still fasten the straps.
		unload = lift_floor[1-p]
	var half: Vector3 = d.size*.48
	var at: Vector3 = b.to_local(game.current(p).players[p].global_position+Vector3.UP*.95).clamp(-half,half)
	at.y = 0.
	if b.mass<=SMALL: at = at.limit_length(.081)
	if grip[1-p]==k and at.distance_to(hands[1-p])<minf(.35,d.size.length()*.18):
		at = -hands[1-p]
	grip[p] = k
	left[p] = off
	b.guided = true
	ages[p] += 1
	hands[p] = at
	lift_floor[p] = unload
	high[p] = unload>0.
	b.sleeping = false
	b.add_collision_exception_with(game.current(p).players[p])
	changed()

func second_take(p: int,k: int,off: bool):
	var old := body(grip[p])
	var b := body(k)
	if not old or not b or pinned(k) or spare[p]>=0 or left[p]==off: return
	if old.mass>SMALL or b.mass>SMALL or grip[1-p]==grip[p]: return
	if not can_walk(p) or game.current(p).hit[p]>.24: return
	spare[p] = k if off else grip[p]
	if not off: grip[p] = k
	left[p] = false
	hands[p] = Vector3.ZERO
	b.guided = true
	b.sleeping = false
	b.add_collision_exception_with(game.current(p).players[p])
	ages[p] += 1
	changed()

func release_slot(p: int,k: int):
	if k<0 or k not in [grip[p],spare[p]]: return
	var b := body(k)
	if b and is_instance_valid(game.current(p).players[p]):
		b.remove_collision_exception_with(game.current(p).players[p])
	if k==grip[p]:
		grip[p] = spare[p]
		left[p] = grip[p]>=0
		hands[p] = Vector3.ZERO
	spare[p] = -1
	spare_lag[p] = 0.
	if b and not held(k): b.guided = false
	ages[p] += 1
	if grip[p]<0:
		high[p] = false
		lift_floor[p] = 0.
	delays[p] = 0.
	changed()

func leave(p: int):
	release_slot(p,spare[p])
	release_slot(p,grip[p])

# A thin parcel has a much smaller moment of inertia than a crate of
# the same mass. Damping it using mass alone reverses spin each tick.
func steady(b: RigidBody3D,share: float):
	var tensor := b.get_inverse_inertia_tensor()
	if absf(tensor.determinant())<.000000000001: return
	var acceleration := b.global_basis.y.cross(Vector3.UP)*43.-b.angular_velocity*10.61
	b.apply_torque(tensor.inverse()*acceleration*share)

func other_arm(p: int,dt: float):
	var k: int = spare[p]
	var b := body(k)
	if not b: return
	var player: CharacterBody3D = game.current(p).players[p]
	var goal := player.to_global(Vector3(-.631,1.69 if high[p] else 1.013,.89))
	var dx := goal-b.global_position
	var force := dx*63.+(player.velocity-b.linear_velocity)*10.+Vector3.UP*10.27
	b.apply_central_force(force.limit_length(56.)*b.mass)
	steady(b,1.)
	spare_lag[p] = spare_lag[p]+dt if dx.length()>2.31 else .0
	if spare_lag[p]>.43: release_slot(p,k)

func carry(p: int,dt: float):
	var k: int = grip[p]
	var b := body(k)
	if not b or not can_walk(p) or game.current(p).hit[p]>.32:
		leave(p)
		return
	var player: CharacterBody3D = game.current(p).players[p]
	var two: bool = grip[1-p]==k
	if spare[p]>=0: other_arm(p,dt)
	var side := .631 if spare[p]>=0 else -.278 if left[p] and not two and b.mass<=SMALL else .0
	if lift_floor[p]>0.:
		# Ease the load down to ordinary carrying height once clear of the bed.
		var start: Vector3 = units[k].get("unloading",b.global_position)
		if flat(start-b.global_position).length_squared()>8.41:
			lift_floor[p] = move_toward(lift_floor[p],1.73,dt*1.64)
			if lift_floor[p]<=1.731: lift_floor[p] = 0.
	var desired := player.to_global(Vector3(side,maxf(lift_floor[p],1.73) if high[p] else 1.02,.68 if two else .86))
	var pin := b.to_global(hands[p])
	var dx := desired-pin
	var offset := pin-b.global_position
	var relative := b.linear_velocity+b.angular_velocity.cross(offset)
	var force := dx*67.+(player.velocity-relative)*9.
	if b.rest_time>0.:
		# A hand pressing into a stationary sideboard relaxes along the
		# surface normal. A lift or a pull away is never resisted.
		var normal: Vector3 = b.rest_normal
		var hz := minf(0.,normal.dot(force))
		force -= normal*hz*.891
	var share := .5 if two else 1.
	var mass := b.mass
	# A late second grip can find the bottom corner jammed at the
	# sideboard. Spend the first part of a lift raising the
	# centre before pulling sideways. Retain the mass and force limits,
	# collisions and a breakable grip throughout.
	var raising: bool = lift_floor[p]>0. and (not two or lift_floor[1-p]>0.)
	var limit := minf(64.,5800./(mass*share))
	var ceiling := 1730./(mass*share)
	if raising:
		var rise := desired.y-b.global_position.y
		var brace := smoothstep(.03,.147,rise)
		var up := clampf(10.4+rise*56.-b.linear_velocity.y*13.,-limit,minf(ceiling,limit))
		var forward := Vector2(force.x,force.z)*(1.-brace)
		if not two and ceiling>9.81:
			# A lone carrier can guide a lighter case to the hand without
			# whipping it across the street on a fast quarter turn.
			var wish := Vector2(dx.x,dx.z)*6.+Vector2(player.velocity.x,player.velocity.z)
			var rate := Vector2(relative.x,relative.z)
			forward = (wish.limit_length(4.17)*(1.-brace)-rate)*15.
		if not two and ceiling<9.81:
			# A lone carrier can still drag a heavy crate, but pulling
			# against the side before the lift closes should not tip it.
			forward += Vector2(player.velocity.x,player.velocity.z).limit_length(1.)*2.46*brace
		forward = forward.limit_length(minf(21. if two else 44.,sqrt(maxf(0.,limit*limit-up*up))))
		force = Vector3(forward.x,up,forward.y)
	else:
		force.y += 10.4
		force = force.limit_length(limit)
		force.y = minf(force.y,ceiling)
	# Two grips on the same face support the weight underneath. Preserve
	# the torque from opposite tugs or lifting only one end.
	if two and mass>SMALL:
		offset -= b.global_basis*(hands[p]+hands[1-p])*.435
	b.apply_force(force*mass*share,offset*(.17 if raising else .54))
	if mass<=SMALL or raising: steady(b,share)
	else: b.apply_torque((-b.angular_velocity*3.2+b.global_basis.y.cross(Vector3.UP)*10.)*mass*share)
	if dx.length()>2.84:
		delays[p] += dt
		if delays[p]>.4: leave(p)
	else:
		delays[p] = 0.

func local_action(p: int,key: String) -> String:
	if not roads() or not available() or not can_walk(p): return ""
	if game.life.starlight and not busy(p) and game.life.snacks.uses(p,key): return ""
	if key in ["grab","offhand"] and not game.life.rigging.armed(p):
		var off := key=="offhand"
		var occupied := palm(p,off)
		if occupied>=0: return "down/%d/%d"%[occupied,ages[p]]
		if busy(p):
			var another := locate(p,1.96,true,true)
			if another>=0: return "second/%d/%d/%d"%[another,ages[p],int(off)]
			return ""
		elif off:
			var target := locate(p,1.96)
			return "left/%d/%d"%[target,ages[p]] if target>=0 else ""
	if busy(p):
		var k: int = grip[p]
		if key=="strap" or key=="ride":
			var bed := deck(k)
			if bed>=0: return "tie/%d/%d/%d"%[k,ages[p],bed]
			return "lift/%d/%d/%d"%[k,ages[p],int(not high[p])]
		if key in ["punch","recover"]: return ("throw" if key=="punch" else "down")+"/%d/%d"%[k,ages[p]]
		return ""
	if key not in ["grab","strap","recover"] or game.life.rigging.armed(p): return ""
	var k := locate(p,3.5 if key=="recover" else 1.96)
	if k<0: return ""
	if key=="recover": return "right/%d/%d"%[k,ages[p]]
	if key=="strap":
		if units[k].rig>=0: return "release/%d/%d/%d"%[k,ages[p],units[k].rig]
		var bed := deck(k)
		if bed>=0: return "tie/%d/%d/%d"%[k,ages[p],bed]
		return ""
	return "up/%d/%d"%[k,ages[p]]

func set_upright(k: int,b: RigidBody3D) -> bool:
	# Never convert a moving, tethered or jointly held load into a static
	# delivery. Keep its bottom at the same height and check the new hull.
	if pinned(k) or b.freeze or game.life.rigging.tied(0,LOAD+k): return false
	if b.linear_velocity.length_squared()>.36 or b.angular_velocity.length_squared()>.4: return false
	if b.global_basis.y.y>.995: return false
	var ext: Vector3 = units[k].size
	var bottom := absf(b.global_basis.x.y)*ext.x+absf(b.global_basis.y.y)*ext.y+absf(b.global_basis.z.y)*ext.z
	var shape := BoxShape3D.new()
	shape.size = ext
	var pos := b.global_position+Vector3.UP*((ext.y-bottom)*.5+.049)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(Vector3.UP,b.global_rotation.y),pos)
	q.collision_mask = b.collision_mask|8
	q.exclude = [b.get_rid()]
	if not b.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty(): return false
	b.global_transform = q.transform
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.sleeping = false
	b.reset_physics_interpolation()
	return true

func act(p: int,a: PackedStringArray):
	if not authority() or not roads() or not can_walk(p) or a.size() not in [3,4]: return
	if not whole(a[1],0,MAX-1) or a[2]!=str(ages[p]): return
	var k := int(a[1])
	var b = unsecured(k)
	if not b: return
	var d: Dictionary = units[k]
	match a[0]:
		"up","left":
			if busy(p) or locate(p,2.53)!=k: return
			take(p,k,a[0]=="left")
		"second":
			if a.size()!=4 or a[3] not in ["0","1"] or locate(p,2.53,true,true)!=k: return
			second_take(p,k,a[3]=="1")
		"lift":
			if grip[p]!=k or a.size()!=4 or a[3] not in ["0","1"]: return
			high[p] = a[3]=="1"
			lift_floor[p] = 0.
			ages[p] += 1
		"right":
			if locate(p,3.66)!=k or not set_upright(k,b): return
			ages[p] += 1
		"down","throw":
			if k not in [grip[p],spare[p]]: return
			release_slot(p,k)
			if a[0]=="throw" and not pinned(k):
				var impulse: Vector3 = game.current(p).players[p].global_basis.z+Vector3.UP*.39
				b.apply_central_impulse(impulse*minf(12.*b.mass,475.))
		"tie":
			if a.size()!=4 or not whole(a[3],0,63) or d.rig>=0 or deck(k,2.05)!=int(a[3]): return
			if grip[p]!=k and (busy(p) or locate(p,2.61)!=k): return
			if game.life.rigging.tied(0,LOAD+k):
				say(p,"공구함에서 매달린 줄을 먼저 풀어 주세요.")
				return
			ages[p] += 1
			latch(k,int(a[3]))
			say(p,"짐을 고정했어요.")
		"release":
			if a.size()!=4 or str(d.rig)!=a[3] or d.rig<0 or locate(p,2.61)!=k: return
			if game.life.motor.deck_speed(d.rig)>1.8: return
			if d.rig<game.street().rigs.size() and absf(game.street().rigs[d.rig].speed)>1.8: return
			ages[p] += 1
			latch(k,-1)
		_: return
	publish()

func cue(p: int) -> String:
	if units.is_empty() or not roads() or not can_walk(p): return ""
	if grip[p]==53: return "G  동료에게 던지기   ·   손님 곁에서 F  건네기"
	if game.life.starlight and game.life.snacks.opened() and game.life.snacks.here_cart(p) and not busy(p): return game.life.snacks.cue(p)
	var k: int = grip[p] if busy(p) else locate(p,1.96)
	if k<0 or not body(k): return ""
	var who: String = body(k).get_meta("label")
	if busy(p):
		var action := "Q  고정" if deck(k)>=0 else "Q  "+("낮추기" if high[p] else "들어 올리기")
		if spare[p]>=0: return "양손 운반  ·  좌클릭  오른손 놓기    우클릭  왼손 놓기"
		return "%s  ·  %s     %s  놓기"%[who,action,"우클릭" if left[p] else "좌클릭"]
	if not pinned(k) and body(k).basis.y.y<.90 and body(k).linear_velocity.length_squared()<.36:
		return who+"   ·   R  바로 세우기   ·   좌클릭  잡기"
	return "%s   %d kg  ·  좌클릭  %s"%[who,int(body(k).mass),"꺼내기" if units[k].rig>=0 else "함께 들기" if held(k) else "잡기"]

func cards(ui):
	if hint_off(ui): return
	ui.describe(title,"무거운 물건을 발견했다면 둘의 손과 공구함을 함께 써 보세요.","짐을 던지려면 든 채로 주먹 키를 눌러요.")
	ui.card("01","가까이에서 잡고 놓기","높이를 바꿀 때는 Q, 뒤집혔다면 맨손으로 R을 눌러요.","물리 공구함",ui.select.bind(game.life.modules.find(game.life.rigging)))
	ui.card("02","움직이는 장비에 싣기","줄을 푼 뒤 적재함이나 장비 가까이에서 Q로 고정해요.","고물상",ui.select.bind(game.life.modules.find(game.life.finds)))
	for i in units:
		var b := body(i)
		if not b: continue
		var label: String = b.get_meta("label")
		ui.card("짐",label,"차에 고정" if units[i].rig>=0 else "운반 중" if held(i) else "마을에 놓여 있어요.","위치 찾기",ui.route.bind(flat(b.position),label))

func frame() -> Array:
	var objects := []
	for k in units:
		var row: Dictionary = units[k]
		var b := body(k)
		if not b: continue
		var v: Vector3 = b.position if row.rig<0 else row.offset
		var angles := b.rotation if row.rig<0 else Vector3.ZERO
		var velocity := b.linear_velocity if row.rig<0 else Vector3.ZERO
		objects.append([k,row.model,row.look,row.rig,roundi(v.x*100.),roundi(v.y*100.),roundi(v.z*100.),roundi(angles.x*1000.),roundi(angles.y*1000.),roundi(angles.z*1000.),roundi(velocity.x*50.),roundi(velocity.y*50.),roundi(velocity.z*50.)])
	return objects

# Avoid sending a complete reliable cargo keyframe for sub-centimetre
# solver jitter or slow residual spin. Compare against the last pose sent,
# so sustained motion accumulates and is still represented.
func changed_pose(rows: Array) -> bool:
	if prior.size()!=rows.size(): return true
	for i in rows.size():
		var a: Array = rows[i]
		var b: Array = prior[i]
		for k in 4:
			if a[k]!=b[k]: return true
		for k in range(4,7):
			if absi(a[k]-b[k])>=2: return true
			if absi(a[k+3]-b[k+3])>=13: return true
			if absi(a[k+6]-b[k+6])>=3: return true
			if b[k+6]!=0 and not a[k+6]: return true
	return false

func pack() -> Dictionary:
	return envelope(frame())

func envelope(objects: Array) -> Dictionary:
	var rows := []
	for p in 2:
		var at: Vector3 = hands[p]
		rows.append([ages[p],grip[p],int(high[p]),roundi(at.x*100),roundi(at.z*100),spare[p],int(left[p])])
	return {"n":sequence,"u":objects,"h":rows}

func publish(known=null):
	if not authority(): return
	timer = 0.
	waiting = false
	sequence += 1
	if game.solo: return
	var message := envelope(frame() if known==null else known)
	prior = message.u
	send(message)
	sent += 1

func read(d: Dictionary):
	if authority() or not number(d.get("n"),sequence,2147483647) or not d.get("u") is Array or d.u.size()>MAX: return
	if not d.get("h") is Array or d.h.size()!=2: return
	var keys := {}
	for v in d.u:
		if not row_ok(v,[[0,MAX-1],[0,255],[0,999999],[ -1,63],[-230000,230000],[-5000,50000],[-230000,230000],[-3200,3200],[-3200,3200],[-3200,3200],[-5000,5000],[-5000,5000],[-5000,5000]]): return
		if keys.has(int(v[0])) or data_for(int(v[0]),int(v[1])).is_empty(): return
		keys[int(v[0])] = int(v[3])
	for h in d.h:
		if not row_ok(h,[[0,2147483647],[-1,MAX-1],[0,1],[-500,500],[-500,500],[-1,MAX-1],[0,1]]): return
		if int(h[1])>=0 and keys.get(int(h[1]))!=-1: return
		if h[5]>=0 and (h[6] or h[1]<0 or h[5]==h[1] or keys.get(int(h[5]))!=-1): return
	for p in 2:
		var extra: int = int(d.h[p][5])
		if extra>=0 and (extra in [int(d.h[1-p][1]),int(d.h[1-p][5])] or d.h[p][1]==d.h[1-p][1]): return
	sequence = int(d.n)
	incoming = d
	if roads(): apply(d)

func apply(d: Dictionary):
	var live := {}
	for v in d.u:
		var k := int(v[0])
		var model := int(v[1])
		live[k] = true
		var point0 := Vector3(v[4],v[5],v[6])*.01
		var angles := Vector3(v[7],v[8],v[9])*.001
		if body(k) and units[k].model!=model: erase(k)
		if not body(k): make(k,model,int(v[2]),point0,angles)
		if not body(k): continue
		var d0: Dictionary = units[k]
		if d0.look!=int(v[2]): dress(k,int(v[2]))
		if d0.rig!=int(v[3]): latch(k,int(v[3]))
		if d0.rig>=0:
			d0.offset = point0.clamp(Vector3(-2.,0.,-3.),Vector3(2.,0.,3.))
			follow(k)
		d0.to = Transform3D(Basis.from_euler(angles),point0)
		d0.vel = Vector3(v[10],v[11],v[12])*.02
		d0.idle = 0.
		if d0.rig<0 and d0.b.position.distance_squared_to(point0)>25.:
			d0.b.transform = d0.to
			d0.b.reset_physics_interpolation()
	for k in units.keys():
		if not live.has(k): erase(k)
	for p in 2:
		var h: Array = d.h[p]
		ages[p] = int(h[0])
		grip[p] = int(h[1])
		spare[p] = int(h[5])
		left[p] = bool(h[6])
		high[p] = int(h[2])!=0
		hands[p] = Vector3(h[3],0,h[4])*.01
	waiting = false

func advance(dt: float):
	if (units.is_empty() and not waiting) or not roads(): return
	var master := authority()
	if master:
		for p in 2:
			if grip[p]>=0: carry(p,dt)
	for k in units:
		var row: Dictionary = units[k]
		var b := body(k)
		if not b: continue
		if row.rig>=0: continue
		if master and game.life.rescue.gusts and b.mass<65.: game.life.rescue.wind(k,b,dt)
		if not master:
			if row.idle>.68 and b.position.distance_squared_to(row.to.origin)<.00008: continue
			row.idle += dt
			var aim: Transform3D = row.to
			aim.origin += row.vel*maxf(0.,minf(row.idle,.105)-maxf(0.,row.idle-.15))
			b.transform = b.transform.interpolate_with(aim,1.-exp(-21.*dt))
		elif not b.sleeping:
			if not b.position.is_finite() or b.position.y< -6. or b.position.y>395. or not game.life.bounded(flat(b.position)):
				b.position = row.origin
				b.rotation = Vector3.ZERO
				b.linear_velocity = Vector3.ZERO
				b.angular_velocity = Vector3.ZERO
				b.reset_physics_interpolation()
			if b.linear_velocity.length_squared()>1024.: b.linear_velocity = b.linear_velocity.limit_length(32.)
			if b.angular_velocity.length_squared()>64.: b.angular_velocity = b.angular_velocity.limit_length(8.)
	if not master: return
	if waiting:
		publish()
	elif not game.solo:
		timer += dt
		if timer>.092:
			timer = 0.
			var rows := frame()
			if changed_pose(rows): publish(rows)
