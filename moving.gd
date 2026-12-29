extends "res://work.gd"
const Catalog = preload("res://furniture.gd")
const Route = preload("res://route.gd")
const FREE := -1
const DONE := -2
# Stable furniture IDs keep old saves, labels, hinges and destination
# markers aligned. A skipped item is not delivered, selectable or solid.
const OMITTED := -3
const MANIFESTS := [
	[0,1,2,3,7,8,10,11,12,15,16,19],
	[0,1,4,5,6,9,13,14,15,16,17,18]
]
const CARGO_LAYER := 32
const BAY_CENTERS := [Vector3(-0.655,0,0.31),Vector3(0.655,0,0.31),Vector3(-0.655,0,1.71),Vector3(0.655,0,1.71)]
var packing_pattern := 0
var joinery := preload("res://jobs/unbolt.gd").new()
# Sequence counts physics ticks, including idle ticks. Use the echoed
# acknowledgement to measure the control loop without synchronized clocks.
var input_delay := 0.
var cab_claim := 0.
var grip_wait := 0.

func sample_delay(seq: int,ack: int):
	if ack<=0 or seq<ack: return
	var sample := minf(1.10,float(seq-ack)/Engine.physics_ticks_per_second)
	input_delay = lerpf(input_delay,sample,.08)


func moving_count() -> int:
	return MANIFESTS[packing_pattern&1].size() if light_order else Catalog.DATA.size()

func move_required(i: int) -> bool:
	return not light_order or i in MANIFESTS[packing_pattern&1]

func origin_slot(i: int) -> int:
	if packing_pattern&1 and i in [14,18]: return 32-i
	if packing_pattern&2 and i in [8,9]: return 17-i
	return i

var route: Route
var estates := {}
var loads: Array[RigidBody3D] = []
var cargo_draw := preload("res://net/goods_playback.gd").new()
var cargo_name := []
var cargo_bands := []
var bay_markers := []
var bay := []
var settled := []
var wobble := []
var cargo_motion := []
var lining_up := {}
# Keep the first occupied grip in grabbing for legacy saves and shared loads.
var spare_grip := [-1,-1]
var left_only := [false,false]
var spare_lag := [0.,0.]
var grabbing := [-1,-1]
var grip_side := [0,0]
var handle_shift := [0,0]
var rests := {}
var rest_cursor := 0
var raised := [false,false]
const SHOULDER_HEIGHT := 0.68
var stalled := [0.0,0.0]
var grip_cooldown := [0.0,0.0]
var belt_timer := 0.0
var straps_on := false
var truck_rock := 0.0
var truck_risk := 0.0
var last_truck_z := 0.0
var completed_by := 0
var warped := 0.0
var held_exceptions := [-1,-1]

# Distant street views build a few complete items at a time. Bodies stay
# asleep and non-colliding until place_at_start assigns their real location.
func setup_cargo(batch:=0) -> void:
	var last := mini(loads.size()+batch,Catalog.DATA.size()) if batch>0 else Catalog.DATA.size()
	for i in range(loads.size(),last):
		var spec: Array = Catalog.DATA[i]
		var size: Vector3 = spec[2]
		var b := RigidBody3D.new()
		add_child(b)
		b.name = "Cargo%02d"%(i+1)
		b.mass = spec[1]
		b.max_contacts_reported = 6
		b.contact_monitor = true
		b.freeze = true
		b.collision_layer = 0
		b.collision_mask = 1|2|CARGO_LAYER
		b.continuous_cd = true
		b.angular_damp = 4.4 if i not in [3,18] else 2.35
		b.linear_damp = 0.95 if i not in [7,19] else 0.14
		var physics := PhysicsMaterial.new()
		physics.bounce = 0.15 if i in [0,2,16] else 0.04
		physics.friction = 0.15 if i in [7,19] else 0.64
		b.physics_material_override = physics
		solid(b,Vector3.ZERO,size)
		var display := group(b)
		cargo_draw.roots.append(display)
		Catalog.model(self,display,i)
		loads.append(b)
		var label: Label3D = route.sign_text(display, Vector3.UP*(size.y*0.5+0.33),"%02d"%[i+1],Catalog.COLORS[i/5])
		label.visibility_range_end = 12.0
		label.pixel_size = 0.0042
		cargo_name.append(label)
		var band := group(display)
		cargo_bands.append(band)
		for s in SIDES:
			box(band,Vector3(0,0,s*(size.z*0.5+0.05)),Vector3(0.095,size.y+0.16,0.048),DARK)
		box(band,Vector3(0,size.y*0.5+0.056,0),Vector3(0.105,0.055,size.z+0.18),DARK)
		box(band,Vector3(0,size.y*0.5+0.11,0),Vector3(0.23,0.087,0.18),"ffc251")
		bay.append(FREE)
		settled.append(0.0)
		wobble.append(Vector2.ZERO)
		cargo_motion.append(Vector2.ZERO)
	if loads.size()<Catalog.DATA.size() or not bay_markers.is_empty(): return
	for pos in BAY_CENTERS:
		var marker := group(truck,pos+Vector3.UP*0.955)
		bay_markers.append(marker)
		for s in SIDES:
			box(marker,Vector3(0,0,0.59*s),Vector3(1.2,0.02,0.06),MILK)
			box(marker,Vector3(0.59*s,0,0),Vector3(0.06,0.02,1.2),MILK)

func configure_work(next: int, view_only: bool) -> void:
	joinery.reset(self)
	cargo_draw.reset()
	super.configure_work(next,view_only)
	for p in 2:
		unhold(p)
	elapsed = 0
	grabbing = [FREE,FREE]
	grip_side = [0,0]
	handle_shift = [0,0]
	rests.clear()
	raised = [false,false]
	grip_cooldown = [0.0,0.0]
	cab_claim = 0.
	grip_wait = 0.
	stalled = [0.0,0.0]
	straps_on = false
	lining_up.clear()
	truck_risk = 0
	truck_rock = 0
	belt_timer = 0
	warped = 0
	var big := moving_job()
	var estate := big or job==Job.BIG_CLEAN
	training_area.visible = not estate
	training_ground.collision_layer = 0 if estate else 1
	bounds = Route.AREA if estate else Rect2(-8,-30,16,40)
	if estate:
		var style := maxi(0,MOVES.find(next))
		if route and route.style!=style:
			route.enable(false)
		# Practice uses a closed yard. A later street order needs an
		# entrance in that same wall, even when the design is unchanged.
		if estates.has(style) and estates[style].roadside!=street_plot:
			if route==estates[style]: route = null
			estates[style].free()
			estates.erase(style)
		if not estates.has(style):
			route = Route.new()
			add_child(route)
			route.build(self,style)
			estates[style] = route
		else:
			route = estates[style]
		if big and loads.is_empty():
			setup_cargo()
	if route:
		route.enable(estate)
		for j in route.receiver.size():
			route.receiver[j].visible = big and move_required(j)
		for b in bay_markers:
			b.visible = big
		for i in loads.size():
			loads[i].visible = big and move_required(i)
			if loads[i].visible:
				place_at_start(i)
			else:
				bay[i] = OMITTED
				loads[i].transform = Transform3D(Basis.IDENTITY,Vector3.DOWN*24.)
				loads[i].linear_velocity = Vector3.ZERO
				loads[i].angular_velocity = Vector3.ZERO
				loads[i].freeze = true
				loads[i].collision_layer = 0
	if not big:
		return
	truck.position = Route.START_CENTER
	last_truck_z = truck.position.z
	for i in 2:
		players[i].position = route.start_map[0]+Vector3((1.64 if route.ivy else 1.94)*SIDES[i],0.04,0)
		players[i].rotation.y = -SIDES[i]*PI/2

func place_at_start(i: int) -> void:
	var b := loads[i]
	var size: Vector3 = joinery.dimensions(i)
	b.freeze = true
	b.collision_layer = CARGO_LAYER
	b.transform = Transform3D(Basis.IDENTITY,route.start_map[origin_slot(i)]+Vector3.UP*(size.y*0.5+0.03))
	# Commit the new floor before the solver wakes the body. The last vote
	# can arrive between physics ticks while another move is still active.
	b.force_update_transform()
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.axis_lock_angular_x = false
	b.axis_lock_angular_z = false
	b.freeze = guest_view
	b.sleeping = false
	bay[i] = FREE
	settled[i] = 0.0
	wobble[i] = Vector2.ZERO
	cargo_motion[i] = Vector2.ZERO

func physics_pause(pause: bool) -> void:
	if moving_job():
		if route.ivy:
			route.screens.pause(pause)
		for i in loads.size():
			loads[i].freeze = pause or bay[i]!=FREE
		guest_view = false

func grip_world(i: int, side: int) -> Vector3:
	return Space.point(self,loads[i],Vector3(side*joinery.dimensions(i).x*0.49,0,0))

func nearest(p: int, radius := 1.6, small_only := false) -> int:
	var best := FREE
	var wrist := players[p].position+Vector3.UP*1.02
	for i in loads.size():
		if bay[i]==OMITTED: continue
		if spare_grip.has(i) or grabbing[p]==i or (small_only and (Catalog.heavy(i) or Catalog.DATA[i][1]>17)):
			continue
		if (bay[i]==DONE and finished) or (bay[i]>=0 and (absf(speed)>0.25 or straps_on)):
			continue
		if not Catalog.heavy(i) and grabbing[1-p]==i:
			continue
		for side in SIDES:
			if grabbing[1-p]==i and grip_side[1-p]==side:
				continue
			var delta := wrist-grip_world(i,side)
			delta.y *= 0.49
			var d := delta.length()
			if bay[i]==DONE:
				d *= 1.16
			if bay[i]>=0 and Catalog.heavy(i) and not (joinery.dimensions(i).x>1.25):
				d *= 0.73
			if grabbing[1-p]==i:
				d *= 0.7
			if d<radius:
				var ray := Space.ray(self,wrist,grip_world(i,side),1)
				if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					continue
				best = i
				radius = d
	return best

func packed_count() -> int:
	var total := 0
	for i in loads.size():
		if bay[i]>=0:
			total += 2 if (joinery.dimensions(i).x>1.25) else 1
	return total

func payload_kg() -> float:
	if not moving_job():
		return super.payload_kg()
	var weight := 0.0
	for i in bay.size():
		if bay[i]>=0:
			weight += loads[i].mass
	return weight

func used_mask() -> int:
	var mask := 0
	for i in loads.size():
		if bay[i]>=0:
			mask |= (3 if (joinery.dimensions(i).x>1.25) else 1) << int(bay[i])
	return mask

func slot_at(i: int, idx: int) -> Vector3:
	var value: Vector3 = BAY_CENTERS[idx]
	if (joinery.dimensions(i).x>1.25):
		value.x = 0
	value.y = 0.953+joinery.dimensions(i).y*0.5
	return value

func available_slot(i: int) -> int:
	if absf(speed)>0.25 or loads[i].basis.y.y<0.90:
		return FREE
	var mask := used_mask()
	var space := 1.17
	var pos := Space.local(self,truck,loads[i].position)
	if pos.y-joinery.dimensions(i).y*0.5 < 0.76:
		return FREE
	var large := (joinery.dimensions(i).x>1.25)
	if large and absf(loads[i].basis.x.dot(truck.basis.x))<0.84:
		return FREE
	var best := FREE
	for k in 4:
		if large and k%2==1:
			continue
		if mask & ((3 if large else 1)<<k):
			continue
		var delta := pos-slot_at(i,k)
		var d := Vector2(delta.x,delta.z).length()
		if d<space:
			best = k
			space = d
	return best

func release_collision(p: int) -> void:
	var i: int = held_exceptions[p]
	if i>=0:
		players[p].remove_collision_exception_with(loads[i])
		held_exceptions[p] = -1

func drop_spare(p: int):
	if spare_grip[p]>=0:
		players[p].remove_collision_exception_with(loads[spare_grip[p]])
	spare_grip[p] = FREE
	spare_lag[p] = 0.

func unhold(p: int) -> void:
	drop_spare(p)
	left_only[p] = false
	release_collision(p)
	grabbing[p] = FREE
	grip_side[p] = 0
	handle_shift[p] = 0
	raised[p] = false
	stalled[p] = 0

func cargo_grab(p: int, left:=false) -> void:
	var i: int = grabbing[p]
	if spare_grip[p]>=0:
		if left:
			drop_spare(p)
		else:
			release_collision(p)
			grabbing[p] = spare_grip[p]
			held_exceptions[p] = spare_grip[p]
			spare_grip[p] = FREE
			left_only[p] = true
			stalled[p] = spare_lag[p]
			spare_lag[p] = 0.
		completed_by = p
		return
	if i>=0 and left!=left_only[p]:
		if Catalog.heavy(i) or Catalog.DATA[i][1]>17:
			return
		var next := nearest(p,1.65,true)
		if next<0: return
		spare_grip[p] = i if left_only[p] else next
		grabbing[p] = next if left_only[p] else i
		held_exceptions[p] = grabbing[p]
		left_only[p] = false
		players[p].add_collision_exception_with(loads[next])
		unpack_grip(next)
		return
	var other := 1-p
	if i>=0:
		var idx := available_slot(i)
		if idx>=0 and not straps_on and grabbing[other]==i:
			# Let go together over open space, keeping the actual velocities.
			# Missing the bed or balancing across a rail does not count.
			unhold(other)
			grip_cooldown[other] = 0.46
		unhold(p)
		completed_by = p
		return
	if grip_cooldown[p]>0:
		return
	i = nearest(p,1.6,left)
	if i<0:
		return
	grabbing[p] = i
	left_only[p] = left
	if not Catalog.heavy(i):
		var dir := players[p].position.direction_to(loads[i].position)
		players[p].rotation.y = atan2(dir.x,dir.z)
	pulling = [false,false]
	var b := loads[i]
	grip_side[p] = signi(roundi(Space.local(self,b,players[p].position).x*100))
	if grip_side[p]==0:
		grip_side[p] = SIDES[p]
	if grabbing[other]==i:
		grip_side[p] = -grip_side[other]
	players[p].add_collision_exception_with(b)
	held_exceptions[p] = i
	unpack_grip(i)

func unpack_grip(i: int):
	lining_up.erase(i)
	var b := loads[i]
	if bay[i]!=FREE:
		if bay[i]==DONE:
			work_done = maxi(0,work_done-1)
			settled[i] = 0.0
		bay[i] = FREE
		b.freeze = false
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.sleeping = false
		if packed_count()==0:
			straps_on = false
	b.sleeping = false

func act(p: int, key: String) -> void:
	if not moving_job():
		super.act(p,key)
		return
	if key=="reset":
		vote(p,job)
		return
	if key=="recover":
		recover(p)
		return
	if key=="strap" and near_truck(p) and absf(speed)<0.3 and packed_count()>0 and belt_timer<=0:
		straps_on = not straps_on
		belt_timer = 0.45
		truck_risk = 0
		return
	if not seat[p] and key in ["grab","offhand"] and hit[p]<0.22:
		var before: int = grabbing[p]
		if p==1 and key=="grab" and grip_wait>0 and before>=0 and Catalog.heavy(before):
			return
		cargo_grab(p,key=="offhand")
		if p==1 and grabbing[p]!=before:
			grip_wait = minf(.79,input_delay+.035) if input_delay>.44 and grabbing[p]>=0 and Catalog.heavy(grabbing[p]) else 0.
		return
	if grabbing[p]>=0 and key=="ride" and hit[p]<=0.22:
		raised[p] = not raised[p]
		return
	if grabbing[p]>=0 and key not in ["jump"]:
		return
	if key=="jump" and not seat[p] and hit[p]<=0.22 and (players[p].is_on_floor() if route.hill else players[p].position.y<0.08):
		impulses[p].y = footing[p].jump(self,p,5.51)
		pulling[1-p] = false
		return
	if key=="punch" and not seat[p] and punch[p]<=0 and hit[p]<=0.22:
		if route.ivy and route.screens.shove(players[p].position,motion[p]):
			players[p].rotation.y = -signf(players[p].position.x)*PI/2 if absf(players[p].position.x)>3.18 else signf(players[p].position.x)*PI/2
			punch[p] = 0.55
			return
		if route.hit_glass(players[p].position,1.43):
			punch[p] = 0.55
			return
	var boarding: bool = key=="ride" and not seat[p]
	var vacant := driver<0
	super.act(p,key)
	if boarding and seat[p]:
		if vacant and p==0:
			# Reserve one measured one-way trip, never a full RTT. The
			# passenger can have asked to board before we sat down.
			cab_claim = clampf(input_delay*.5,.0,.55)
		elif p==1 and driver==0 and cab_claim>0 and is_zero_approx(speed) and motion[0].is_zero_approx():
			driver = 1
			cab_claim = 0.
	if hit[1-p]>0.22 or pulling[p]:
		unhold(1-p)

func stumble(p: int) -> void:
	if moving_job():
		unhold(p)
	super.stumble(p)

func move_handle(p: int,i: int,offset: int) -> bool:
	if not moving_job() or i<0 or i>=loads.size() or grabbing[p]!=i or seat[p] or abs(offset)>1 or not Catalog.heavy(i): return false
	var next: Vector3 = grip_world(i,grip_side[p])+loads[i].basis.z*offset*handle_room(i)
	var wrist: Vector3 = players[p].position+Vector3.UP*1.05
	if wrist.distance_to(next)>2.1 or not get_world_3d().direct_space_state.intersect_ray(Space.ray(self,wrist,next,1)).is_empty(): return false
	handle_shift[p] = offset
	return true

func handle_room(i: int) -> float:
	return clampf(joinery.dimensions(i).z*.29,.10,.42)

func pass_load(p: int,i: int) -> bool:
	var q := 1-p
	if not moving_job() or i<0 or i>=loads.size() or grabbing[p]!=i or Catalog.heavy(i) or spare_grip[p]>=0: return false
	if grabbing[q]>=0 or spare_grip[q]>=0 or seat.has(true) or hit[q]>.2 or pulling.has(true) or bay[i]!=FREE or on_road(q): return false
	var wrist: Vector3 = players[q].position+Vector3.UP*1.02
	var b := loads[i]
	if wrist.distance_to(b.position)>1.8 or not get_world_3d().direct_space_state.intersect_ray(Space.ray(self,wrist,b.position,1)).is_empty(): return false
	unhold(p)
	grabbing[q] = i
	grip_side[q] = SIDES[q]
	players[q].add_collision_exception_with(b)
	held_exceptions[q] = i
	var d := b.position-players[q].position
	players[q].rotation.y = atan2(d.x,d.z)
	grip_cooldown[p] = .35
	return true

# Check only one box per tick. Keep a nearby resting pose, never a route skip.
func remember_rest(i: int):
	if bay[i]!=FREE or grabbing.has(i) or spare_grip.has(i): return
	var b := loads[i]
	if b.basis.y.y<.98 or b.linear_velocity.length_squared()>.017 or b.angular_velocity.length_squared()>.025: return
	if rests.has(i) and rests[i].origin.distance_squared_to(b.position)<.04: return
	if not bounds.has_point(Vector2(b.position.x,b.position.z)): return
	var y: float = floor_at(b.position)+joinery.dimensions(i).y*.5
	if absf(b.position.y-y)>.11: return
	var pose := Transform3D(Basis(Vector3.UP,b.rotation.y),Vector3(b.position.x,y+.07,b.position.z))
	if clear_pose(b,pose): rests[i] = pose

func safe_reset(i: int,b: RigidBody3D) -> bool:
	if not rests.has(i): return false
	var pose: Transform3D = rests[i]
	var d := pose.origin-b.position
	if d.length_squared()>.0 and d.length_squared()<12.25 and absf(d.y)<1.4:
		var goal: Vector3 = route.target_map[i]
		if absf(pose.origin.x-goal.x)<1.2 and absf(pose.origin.z-goal.z)<1.2: return false
		var space := get_world_3d().direct_space_state
		for x in [0,-1,1]:
			var end: Vector3 = pose.basis.x*joinery.dimensions(i).x*.45*x
			if not space.intersect_ray(Space.ray(self,b.position+end,pose.origin+end,1|4|8)).is_empty(): return false
		if clear_pose(b,pose):
			b.transform = pose
			b.reset_physics_interpolation()
			return true
	return false

func recover(p: int) -> void:
	if warped>0:
		return
	if seat[p]:
		if absf(speed)>0.02 or driver!=p:
			return
		# A short nudge at the same road position. Never skip a section.
		var angle := 0.0 if truck.basis.z.z>=0 else PI
		var pos := truck.position
		for offset in [0.0,-0.52,0.52,-1.0,1.0]:
			var fresh := Transform3D(Basis(Vector3.UP,angle),pos+Vector3.RIGHT*offset)
			if clear_pose(truck,fresh):
				truck.transform = fresh
				last_truck_z = truck.position.z
				warped = 2.0
				return
		return
	var i: int = grabbing[p] if grabbing[p]>=0 else nearest(p,2.15)
	if i>=0 and i!=grabbing[1-p] and not spare_grip.has(i) and spare_grip[p]<0 and bay[i]==FREE:
		var b := loads[i]
		var room = get("hub") if get("hub") else self
		if room.get("life") and room.life.rigging.tied(job+1,200+i): return
		if b.linear_velocity.length_squared()>.36 or b.angular_velocity.length_squared()>.49: return
		if safe_reset(i,b):
			unhold(p)
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
			b.sleeping = false
			warped = .8
			return
		var pos := b.position
		var half: Vector3 = joinery.dimensions(i)*0.5
		for angle in [b.rotation.y,0.0,PI/2]:
			var rotation_basis := Basis(Vector3.UP,angle)
			var top := floor_at(pos)
			if route.hill:
				for side in SIDES:
					for end in SIDES:
						var corner := pos+rotation_basis*Vector3(side*half.x,0,end*half.z)
						top = maxf(top,floor_at(corner))
			pos.y = top+half.y+0.12
			var pose := Transform3D(rotation_basis,pos)
			if clear_pose(b,pose):
				unhold(p)
				b.transform = pose
				b.linear_velocity = Vector3.ZERO
				b.angular_velocity = Vector3.ZERO
				b.sleeping = false
				warped = 0.8
				return

func floor_at(at: Vector3) -> float:
	return route.surface(at) if job==Job.HILL_MOVE else 0.0

func walk_speed(p: int) -> float:
	if moving_job() and grabbing[p]>=0:
		var i: int = grabbing[p]
		var ease := 0.78 if raised[p] else 1.0
		if spare_grip[p]>=0:
			return ease*(3.5-.045*(Catalog.DATA[i][1]+Catalog.DATA[spare_grip[p]][1]))
		if Catalog.heavy(i):
			var together: bool = grabbing[1-p]==i
			var pace := 1.-.38*smoothstep(.39,.59,input_delay) if together else 1.
			return pace*ease*(2.83-Catalog.DATA[i][1]*0.012 if together else 1.48-Catalog.DATA[i][1]*0.013)
		return ease*(3.82-Catalog.DATA[i][1]*0.032)
	return super.walk_speed(p)

func grip_balance(p: int) -> Vector2:
	if not moving_job() or grabbing[p]<0: return Vector2.ZERO
	var load_mass: float = Catalog.DATA[grabbing[p]][1]
	if spare_grip[p]>=0:
		var second_mass: float = Catalog.DATA[spare_grip[p]][1]
		return Vector2(-.003*(load_mass+second_mass),.011*(load_mass-second_mass))
	var lean: float = 0.
	if Catalog.heavy(grabbing[p]):
		var d: RigidBody3D = loads[grabbing[p]]
		lean = clampf(d.linear_velocity.dot(players[p].basis.x)*.026+handle_shift[p]*.075,-.19,.19)
	return Vector2(-.002*load_mass,lean)

func carrying_heavy(p: int) -> bool:
	return grabbing[p]>=0 if moving_job() else super.carrying_heavy(p)

func turn_to_load(p: int) -> float:
	if moving_job() and grabbing[p]>=0 and Catalog.heavy(grabbing[p]):
		var v := Space.local(self,players[p],grip_world(grabbing[p],grip_side[p]))
		return atan2(v.x,v.z)
	return super.turn_to_load(p)

func load_pose(i: int) -> Transform3D:
	if not cargo_draw.moving.has(i): return loads[i].transform
	return loads[i].transform*cargo_draw.roots[i].transform

func hand_task(p: int,k: int) -> Vector3:
	if moving_job() and grabbing[p]>=0:
		var i: int = grabbing[p]
		var held := load_pose(i)
		if Catalog.heavy(i):
			var half: Vector3 = joinery.dimensions(i)*0.5
			var offset: float = handle_shift[p]*handle_room(i)
			return held*Vector3(grip_side[p]*half.x*.98,-maxf(0,half.y-.66),offset+float(SIDES[k]*grip_side[p])*minf(.33,(half.z-absf(offset))*.85))
		if spare_grip[p]>=0:
			return (load_pose(spare_grip[p]).origin if k==0 else held.origin)-players[p].basis.x*SIDES[k]*.19
		return held.origin+players[p].basis.x*SIDES[k]*0.29
	return super.hand_task(p,k)

func adjust_step(p: int, step: Vector3) -> Vector3:
	var i: int = grabbing[p]
	if not moving_job() or i==FREE:
		return step
	var player := players[p]
	if not Catalog.heavy(i):
		var tug := player.position+player.basis.z*1.15-loads[i].position
		tug.y = 0.0
		# The arm stretches before a snag pulls the object free.
		if tug.dot(step)>0.0:
			step *= 1.0-0.54*smoothstep(0.96,1.8,tug.length())
		return step
	var gap := grip_world(i,grip_side[p])-player.position
	gap.y = 0
	player.rotation.y = lerp_angle(player.rotation.y,atan2(gap.x,gap.z),0.45)
	var dist := gap.length()
	if dist>1.01:
		step += gap.normalized()*minf(4,(dist-1.01)*9)
	elif dist<0.59:
		step -= gap.normalized()*(0.59-dist)*8
	return step

func balance_ends(b: RigidBody3D, width: float) -> bool:
	var difference := players[0].position.y-players[1].position.y
	difference += SHOULDER_HEIGHT*(int(raised[0])-int(raised[1]))
	var gap: float = difference*grip_side[0]
	if absf(gap)<0.08 and b.basis.y.y>0.99945:
		return true
	# A new helper takes up the weight over time. One player jumping lifts
	# their own end, retaining yaw from both players' sideways tug.
	var along := Vector3(b.basis.x.x,0,b.basis.x.z).normalized()
	var slope := clampf(gap/(width+0.45),-0.65,0.65)
	var up := (Vector3.UP-along*slope).normalized()
	var correction := b.basis.y.cross(up)
	if b.basis.y.dot(up)< -0.9 and correction.length_squared()<0.01:
		correction = b.basis.z
	var rate := b.angular_velocity
	rate.y = 0.0
	var inertia := b.mass*clampf((width*width+1)/12,0.23,0.72)
	b.apply_torque((correction*48-rate*5.5)*inertia)
	return false

func lift_piece(i: int, dt: float) -> void:
	var b := loads[i]
	var pair: bool = grabbing[0]==i and grabbing[1]==i
	var heavy := Catalog.heavy(i)
	var half_h: float = joinery.dimensions(i).y*0.5
	var enough := pair or not heavy
	var level := enough and (not pair or balance_ends(b,joinery.dimensions(i).x))
	b.axis_lock_angular_x = level
	b.axis_lock_angular_z = level
	if level:
		b.rotation = Vector3(0,b.rotation.y,0)
	for p in 2:
		if grabbing[p]!=i and spare_grip[p]!=i:
			continue
		var body := players[p]
		var grip := grip_world(i,grip_side[p]) if heavy else b.position
		if heavy and handle_shift[p]: grip += b.basis.z*handle_shift[p]*handle_room(i)
		var arm := grip-b.position
		var goal := body.position
		if heavy:
			goal -= b.basis.x*grip_side[p]*0.69
		else:
			goal += body.basis.z*1.15
			if spare_grip[p]>=0:
				goal += body.basis.x*(-.65 if spare_grip[p]==i else .65)
			b.angular_velocity.y = clampf(wrapf(body.rotation.y-b.rotation.y,-PI,PI)*8,-5,5)
		var near := near_truck(p)
		goal.y += half_h + (1.35 if near and enough else 0.54 if enough else 0.77)
		if raised[p]:
			goal.y += SHOULDER_HEIGHT if enough else 0.26
		var velocity := b.linear_velocity+b.angular_velocity.cross(arm)
		var portion := b.mass*(0.5 if pair else 1.0)
		var force := ((goal-grip)*49-velocity*11.7+Vector3.UP*9.8)*portion
		var strength := book.proficiency()
		var up := (326.0 if enough else b.mass*6.75)*strength
		force.y = clampf(force.y,-310,up)
		# Support the weight even while the player pushes against a bed rail.
		# The available sideways pull is the remainder of the arm force.
		if enough:
			var lateral := Vector2(force.x,force.z).limit_length(sqrt(510*510*strength*strength-force.y*force.y))
			force = Vector3(lateral.x,force.y,lateral.y)
		b.apply_force(force.limit_length(510*strength),arm)
		var horizontal := Vector2(goal.x-grip.x,goal.z-grip.z).length()
		if spare_grip[p]==i:
			spare_lag[p] = spare_lag[p]+dt if horizontal>1.47 else 0.
			if spare_lag[p]>.52: drop_spare(p)
			continue
		stalled[p] = stalled[p]+dt if horizontal>1.47 else 0.0
		if stalled[p]>(0.79 if fitted(31) else 0.52):
			unhold(p)

func catch_in_bed(i: int) -> bool:
	# A load is registered only after the body has landed on the bed.
	var b := loads[i]
	if straps_on or b.position.distance_squared_to(truck.position)>21.0:
		return false
	var at := Space.local(self,truck,b.position)
	var bottom: float = at.y-joinery.dimensions(i).y*0.5
	if absf(bottom-0.94)>0.086 or absf(at.x)>1.27 or at.z< -0.22 or at.z>2.48:
		return false
	if b.linear_velocity.length()>0.86 or b.angular_velocity.length()>1.15:
		return false
	var idx := available_slot(i)
	if idx<0:
		return false
	# Only a real contact counts. A passing object can be in range
	# without ever touching the bed, e.g. it may be resting on a box.
	if truck not in b.get_colliding_bodies():
		return false
	var drift := at-slot_at(i,idx)
	var velocity := truck.basis.inverse()*b.linear_velocity
	wobble[i] = Vector2(drift.x,drift.z).limit_length(0.32)
	cargo_motion[i] = Vector2(velocity.x,velocity.z)
	lining_up[i] = [truck.quaternion.inverse()*b.quaternion,0.0]
	bay[i] = idx
	b.freeze = true
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	return true

func load_motion(i: int, local_accel: Vector2, dt: float, impact := 0.0) -> void:
	var b := loads[i]
	var s := slot_at(i,bay[i])
	var broad := (joinery.dimensions(i).x>1.25)
	var top_heavy := clampf(joinery.dimensions(i).y/1.6,0.32,1.33)
	var resistance := 0.31 if straps_on else (1.42 if i in [7,19] else 0.78+top_heavy*0.45)
	var k := 130.0 if straps_on else 19.0
	var damp := 18.0 if straps_on else 4.2
	var displacement: Vector2 = wobble[i]
	var v: Vector2 = cargo_motion[i]
	v += (-local_accel*resistance-k*displacement-damp*v)*dt
	displacement = (displacement+v*dt).limit_length(0.045 if straps_on else 0.32)
	wobble[i] = displacement
	cargo_motion[i] = v
	var up := truck_rock*resistance
	var rot := Basis.from_euler(Vector3(-displacement.y*0.37,0,displacement.x*0.38))
	if lining_up.has(i):
		var arrival: Array = lining_up[i]
		arrival[1] = minf(1,arrival[1]+dt*3.4)
		var original: Quaternion = arrival[0]
		rot = Basis(original.slerp(rot.get_rotation_quaternion(),smoothstep(0,1,arrival[1])))
		if arrival[1]>=1:
			lining_up.erase(i)
	b.transform = truck.transform*Transform3D(rot,s+Vector3(displacement.x,up,displacement.y))
	# On impact the truck has already stopped. Loose cargo retains its
	# previous velocity until it meets the rail, the cab or a roadside object.
	if not straps_on and (absf(impact)>5.3 or (truck_risk>0.98 and absf(speed)>2)):
		var dir := 1.0 if (b.position-truck.position).dot(truck.basis.x)>=0 else -1.0
		if broad:
			dir = 0.0
		bay[i] = FREE
		b.freeze = false
		b.sleeping = false
		var forward := impact*0.85 if absf(impact)>5.3 else speed*0.23
		var bounce := 2.48 if absf(impact)>5.3 else 3.4
		b.linear_velocity = -truck.basis.z*forward+Vector3.UP*bounce+truck.basis.x*dir*2.5
		b.angular_velocity = truck.basis*Vector3(dir*0.8+forward*top_heavy*0.4,0.48,1.25)
		truck_risk = 0.22

func move_tick(dt: float) -> void:
	rest_cursor = (rest_cursor+1)%loads.size()
	remember_rest(rest_cursor)
	if route.ivy:
		route.screens.tick()
	var v0 := -truck.basis.z*speed
	var approach := speed
	steer_truck(dt)
	var impact := approach if absf(approach)>5.3 and is_zero_approx(speed) else 0.0
	if absf(v0.length()-absf(speed))>2.5:
		for k in SIDES:
			route.hit_glass(Space.point(self,truck,Vector3(0,0,k*2.5)),1.58)
	var accel := truck.basis.inverse()*(-truck.basis.z*speed-v0)/dt
	var force2 := Vector2(accel.x,accel.z).limit_length(20)
	truck_rock = move_toward(truck_rock,0,dt*1.7)
	warped = maxf(0,warped-dt)
	belt_timer = maxf(0,belt_timer-dt)
	for z in [-21,-32,-41]:
		if (last_truck_z-z)*(truck.position.z-z)<0:
			truck_rock = absf(speed)*(0.031 if fitted(33) else 0.045)
			if absf(speed)>5.4:
				truck_risk += 0.46 if fitted(33) else 0.59
	last_truck_z = truck.position.z
	if straps_on or packed_count()==0:
		truck_risk = 0
	else:
		truck_risk = clampf(truck_risk+(force2.length()-7.2)*dt*0.23,0,1.1) if force2.length()>7.2 else maxf(0,truck_risk-dt*0.066)
	for p in 2:
		grip_cooldown[p] = maxf(0,grip_cooldown[p]-dt)
		walk(p,dt)
		if route.ivy and not seat[p]:
			route.screens.shoulder(players[p],motion[p])
	for i in loads.size():
		if bay[i]==OMITTED: continue
		var b := loads[i]
		if bay[i]==FREE and not b.sleeping and route.shattered!=(1<<route.panels.size())-1 and b.linear_velocity.length_squared()>2.89:
			for k in SIDES:
				var reach := clampf(.39+b.mass*b.linear_velocity.length()*.0016,.48,.85)
				if route.hit_glass(grip_world(i,k),reach):
					b.linear_velocity *= .84
					b.angular_velocity *= .78
					break
		if bay[i]==DONE:
			continue
		if bay[i]>=0:
			load_motion(i,force2,dt,impact)
		elif grabbing.has(i) or spare_grip.has(i):
			settled[i] = 0.0
			lift_piece(i,dt)
		else:
			b.axis_lock_angular_x = false
			b.axis_lock_angular_z = false
			if catch_in_bed(i):
				continue
			var rel: Vector3 = b.position-route.target_map[i]
			if absf(rel.x)<1.06 and absf(rel.z)<1.08 and absf(rel.y-joinery.dimensions(i).y*0.5)<0.32 and b.linear_velocity.length()<0.46 and b.basis.y.y>0.7:
				settled[i] += dt
				if settled[i]>0.41:
					if joinery.compact(i): joinery.shape(self,i,false,false)
					bay[i] = DONE
					b.freeze = true
					b.position = route.target_map[i]+Vector3.UP*(joinery.dimensions(i).y*0.5+0.055)
					b.rotation = Vector3.ZERO
					work_done += 1
			else:
				settled[i] = 0.0
			if b.position.y< -3 or not bounds.grow(0.25).has_point(Vector2(b.position.x,b.position.z)):
				place_at_start(i)
	belted = straps_on
	if work_done==moving_count() and not finished:
		pay_work(completed_by)

func tick(dt: float) -> void:
	if counting_time():
		elapsed += dt
	if moving_job():
		cab_claim = maxf(0.,cab_claim-dt) if is_zero_approx(speed) and seat[0] and motion[0].is_zero_approx() else 0.
		grip_wait = maxf(0.,grip_wait-dt)
		move_tick(dt)
	else:
		super.tick(dt)

func move_visuals(me: int) -> void:
	if not moving_job():
		return
	var mask := used_mask()
	for k in 4:
		bay_markers[k].visible = not (mask&(1<<k))
	for i in loads.size():
		if bay[i]==OMITTED: continue
		route.receiver[i].visible = bay[i]!=DONE
		cargo_name[i].visible = bay[i]!=DONE and not seat[me] and not grabbing.has(i) and not spare_grip.has(i) and players[me].position.distance_to(loads[i].position)<4.1
		cargo_bands[i].visible = bay[i]>=0 and straps_on
