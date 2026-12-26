extends "res://jobs/workshop_art.gd"
const Space = preload("res://jobs/space.gd")
## All mechanisms use the existing fourteen-number rig frame. Height, stroke,
## yaw, inclination and two auxiliary channels have one meaning per machine.
const MOBILE := [V.SWEEPER,V.ROLLER,V.DOZER]
const HIGH := [V.LADDER,V.SKYLIFT]
const GRIPS := [V.LOGGER,V.LOADER,V.REFUSE]
const LIQUID := [V.MIXER,V.FIRE]
const PRESSURE := 9.81
var contact := Vector3.ZERO
var aim_mark: Node3D
var spray_span := 0.0

func setup(vehicle):
	init(vehicle)
	if r.kind in LIQUID:
		aim_mark = site.group()
		r.hoop(aim_mark,Vector3.ZERO,0.646,0.065,CREAM)
		aim_mark.hide()
	defaults()

func raised() -> bool:
	return (r.kind==V.LADDER and (r.height>0.117 or r.reach>4.294 or absf(r.yaw_arm)>0.129)) or (r.kind==V.SKYLIFT and (r.height>0.463 or absf(r.reach)>0.153))

func defaults():
	if r.kind not in [V.FORK,V.DIGGER]:
		r.yaw_arm = 0.0
		r.reach = 0.0
		r.height = 0.0
	elif r.kind==V.DIGGER:
		r.height = 1.54
		r.reach = 3.92
		r.yaw_arm = 0.0
	r.magnetic = false
	r.blade_down = false
	r.open = false
	r.tilt = 0.0
	r.sway = Vector2.ZERO
	match r.kind:
		V.LADDER:
			r.reach = 4.159
			r.height = 0.053
		V.SKYLIFT:
			r.height = 0.283
		V.LOADER:
			r.height = 0.472
		V.MIXER:
			r.tilt = 0.54
			r.sway.x = 1.0
		V.FIRE:
			r.height = 0.223
			r.reach = 9.0
			r.sway.x = 1.0
		V.LOGGER:
			r.reach = 2.945
			r.height = 2.06
		V.AUGER:
			r.height = 1.203
			r.reach = 2.472
		V.DOZER:
			r.height = 1.166

func label() -> String:
	if r.kind in MOBILE:
		match r.kind:
			V.SWEEPER: return "흡입 %d"%site.cargo_count(r) if r.blade_down else "솔 정지"
			V.DOZER: return "삽날  %d°"%roundi(rad_to_deg(r.tilt)) if r.blade_down else "삽날 ↑"
			V.ROLLER: return "진동 다짐" if r.blade_down else "주행"
	if not r.operating:
		return "주행"
	match r.kind:
		V.LADDER,V.SKYLIFT: return "작업대  %.1fm"%Space.point(site,platform).y
		V.LOADER: return "버킷 %.1fm"%r.height
		V.TIPPER: return "덤프  %d°"%roundi(rad_to_deg(r.height))
		V.MIXER: return "배출  %d%%"%roundi(r.sway.x*100) if r.blade_down else "회전"
		V.FIRE: return "물  %d%%"%roundi(r.sway.x*100)
		V.LOGGER: return "집게  %.1fm"%r.reach
		V.AUGER: return "천공  %.1fm"%maxf(0,-r.height)
		V.REFUSE: return "압축" if r.blade_down else "수거"
	return "작업"

func keys() -> String:
	var op := "Q 주행     " if r.operating else "Q 장치     "
	match r.kind:
		V.FORK: return op+"W·S 승강    A·D 기울기    좌클릭 팔레트"
		V.DIGGER:
			if r.magnetic:
				return op+"W·S 승강   A·D 선회   좌클릭+WASD 팔·버킷    G 자동"
			return op+"W·S 팔    A·D 선회    좌클릭 굴착    G 수동 유압"
		V.LADDER: return op+"A·D 회전    W·S 경사    좌클릭+W·S 신축    동승자 바구니 탑승"
		V.SKYLIFT: return op+"W·S 승강    A·D 돌출    동승자 작업대 탑승"
		V.LOADER: return op+"W·S 승강    A·D 기울기    좌클릭 싣기·내리기"
		V.TIPPER: return op+"W·S 적재함 각도    좌클릭 뒷문"
		V.MIXER: return op+"WASD 슈트    좌클릭 타설    G 채우기"
		V.FIRE: return op+"WASD 방수포    좌클릭 물줄기    G 급수"
		V.SWEEPER: return "Q 회전솔    좌클릭 비우기"
		V.ROLLER: return "Q 진동 다짐    좌클릭 강약"
		V.DOZER: return "Q 삽날    좌클릭 각도    G 높이"
		V.LOGGER: return op+"W·S 승강   A·D 선회    G 길이 전환    좌클릭 집게"
		V.AUGER: return op+"W·S 승강   A·D 선회    좌클릭 천공    G 신축"
		V.REFUSE: return op+"좌클릭 상차    W·S 호퍼    G 압축"
	return op

func toggle():
	if r.kind in MOBILE:
		r.blade_down = not r.blade_down
		if r.kind==V.DOZER:
			r.height = 0.777 if r.blade_down else 1.166
		site.latch()
		return
	if absf(r.speed)>0.48 or (r.kind==V.REFUSE and r.blade_down):
		return
	if r.operating and r.kind==V.AUGER and r.height<0.0:
		return
	if r.operating and r.kind==V.TIPPER and r.height>0.1:
		return
	r.operating = not r.operating
	r.speed = 0.0
	if not r.operating:
		r.blade_down = false
		if r.kind==V.TIPPER:
			r.open = false
		if r.kind==V.AUGER:
			r.height = maxf(r.height,0.625)
	site.latch()

func key(pn: int,action: String) -> bool:
	if r.kind==V.FORK:
		return false
	if r.kind==V.DIGGER:
		if action=="punch" and r.operating:
			r.magnetic = not r.magnetic
			site.latch()
			return true
		if action=="grab" and r.operating:
			if site.code in ["yard","village"] and not r.magnetic and r.snare>=0:
				release_load()
				r.busy = 0.48
			return true
		return false
	if action=="strap":
		toggle()
		return true
	if action=="punch":
		match r.kind:
			V.MIXER,V.FIRE:
				if absf(r.speed)<0.26 and not r.blade_down and site.can_refill(r):
					r.sway.x = 1.0
			V.LOGGER,V.AUGER:
				r.magnetic = not r.magnetic
			V.DOZER:
				if r.blade_down:
					r.height = 0.777 if r.height>0.84 else 1.016
			V.REFUSE:
				if r.operating and r.snare>=0 and r.height>1.01:
					r.blade_down = true
			_:
				return false
		site.latch()
		return true
	if action!="grab":
		return false
	if r.kind==V.REFUSE and r.blade_down:
		return true
	if r.kind in MOBILE:
		if site.attachment_action(r,pn):
			return true
		match r.kind:
			V.SWEEPER: empty_bin()
			V.ROLLER: r.magnetic = not r.magnetic
			V.DOZER: r.tilt = -0.441 if r.tilt>0.17 else 0.0 if r.tilt<0 else 0.441
		site.latch()
		return true
	if not r.operating:
		return true
	if site.attachment_action(r,pn):
		return true
	match r.kind:
		V.LOADER,V.LOGGER,V.REFUSE:
			grip()
		V.TIPPER:
			r.open = not r.open
	site.latch(pn)
	return true

# The cage moves much farther than the pivot. Limit the remote operator's
# commanded travel during one feedback loop, separately from the other
# worker's input. Keep the normal rate on short links and small inputs.
const CAGE_TRAVEL := 0.34
func cage_axis(who: int,axis: float,metres_per_second: float) -> float:
	if who!=1 or axis==0.0: return axis
	var delay: float = site.game.input_delay
	if delay<=.09: return axis
	var cap := CAGE_TRAVEL/(maxf(.001,delay*smoothstep(.09,.17,delay))*maxf(.1,metres_per_second))
	return clampf(axis,-cap,cap)

func controls(dt: float,ctrl: Vector2):
	var held: bool = r.pilot>=0 and site.game.acting[r.pilot]
	var stick: Vector2 = site.game.motion[r.rider] if r.rider>=0 else Vector2.ZERO
	match r.kind:
		V.LADDER:
			var turn := cage_axis(r.pilot,ctrl.x,0.91*r.reach*cos(r.height))
			var tilt := cage_axis(r.pilot,ctrl.y,2.48 if held else 0.51*r.reach)
			var extension := cage_axis(r.rider,stick.y,2.48)
			r.yaw_arm = clampf(r.yaw_arm-turn*dt*0.91,-1.511,1.511)
			if not held:
				r.height = clampf(r.height-tilt*dt*0.51,0.023,1.107)
			r.reach = clampf(r.reach-((tilt if held else 0.0)+extension)*dt*2.48,4.159,10.701)
		V.SKYLIFT:
			r.height = clampf(r.height-ctrl.y*dt*1.881,0.284,6.341)
			r.reach = clampf(r.reach+(ctrl.x+stick.x)*dt*1.17,-0.564,1.69)
		V.LOADER:
			r.height = clampf(r.height-ctrl.y*dt*1.474,0.267,3.361)
			r.tilt = clampf(r.tilt+ctrl.x*dt*1.317,-1.376,0.757)
			if r.tilt< -0.934 and r.snare>=0:
				release_load()
		V.TIPPER:
			r.height = clampf(r.height-ctrl.y*dt*0.542,0,0.949)
		V.MIXER:
			r.yaw_arm = clampf(r.yaw_arm-ctrl.x*dt*1.3,-1.15,1.15)
			r.tilt = clampf(r.tilt+ctrl.y*dt*0.57,0.153,1.051)
		V.FIRE:
			r.yaw_arm = wrapf(r.yaw_arm-ctrl.x*dt*1.336,-PI,PI)
			r.height = clampf(r.height-ctrl.y*dt*0.769,-0.617,0.916)
			r.reach = clampf(r.reach-stick.y*dt*4.6,5.764,14.691)
		V.LOGGER:
			r.yaw_arm = clampf(r.yaw_arm-ctrl.x*dt*1.123,-2.61,2.61)
			if not r.magnetic:
				r.height = clampf(r.height-ctrl.y*dt*1.534,1.046,4.132)
			r.reach = clampf(r.reach-((ctrl.y if r.magnetic else 0.0)+stick.y)*dt*1.826,2.287,5.524)
		V.AUGER:
			if r.height>=0.13:
				r.yaw_arm = clampf(r.yaw_arm-ctrl.x*dt*0.862,-1.582,1.582)
			if r.magnetic and r.height>0.103:
				r.reach = clampf(r.reach-ctrl.y*dt*1.24,2.196,3.59)
			else:
				var lower := -1.254 if held else minf(r.height,0.047)
				r.height = clampf(r.height-ctrl.y*dt*(0.522 if r.height<0.095 else 1.13),lower,1.298)
			r.blade_down = held
		V.REFUSE:
			if not r.blade_down:
				r.height = clampf(r.height-ctrl.y*dt*1.028,0.0,1.373)
	if r.kind in LIQUID:
		r.blade_down = (held or (r.rider>=0 and site.game.acting[r.rider])) and r.sway.x>0.005
		if r.blade_down:
			r.sway.x = maxf(0,r.sway.x-dt*0.041)

func manual_dig(dt: float,ctrl: Vector2):
	var hold: bool = r.pilot>=0 and site.game.acting[r.pilot]
	if hold:
		r.reach = clampf(r.reach-ctrl.y*dt*1.692,2.039,5.277)
		r.tilt = clampf(r.tilt+ctrl.x*dt*1.694,-1.228,1.19)
	else:
		r.yaw_arm = wrapf(r.yaw_arm-ctrl.x*dt*0.88,-PI,PI)
		r.height = clampf(r.height-ctrl.y*dt*1.591,0.349,3.886)

func tip_position() -> Vector3:
	var center: Vector3 = Space.point(site,r.bucket)
	match r.kind:
		V.DIGGER:
			return Space.point(site,r.bucket,v(0,-0.31,0.95))
		V.LOADER:
			return Space.point(site,r.bucket,v(0,0.043,-0.529))
		V.LOGGER:
			return center-Y*0.769
		V.REFUSE:
			return Space.point(site,r.bucket,Y*0.362)
	return center

func slot_at(slot: int,j: int) -> Transform3D:
	var y: float = site.dims[j].y*0.5
	match r.kind:
		V.TIPPER:
			var wide: bool = site.dims[j].x>1.38
			return Space.pose(site,r.plate).translated_local(v(0 if wide else (slot%2-0.5)*1.074,0.158+y,-2.704+slot/2*1.704))
		V.SWEEPER:
			return Space.pose(site,r.shell).translated_local(v(0,1.28,1.014))
		V.DIGGER:
			return Space.pose(site,r.bucket).translated_local(v(0,y-0.199,0.424))
		V.LOADER:
			return Space.pose(site,r.bucket).translated_local(v(0,y-0.101,-0.516))
		V.REFUSE:
			return Transform3D(Basis(Y,r.rotation.y),Space.point(site,r.bucket)+Y*y)
		_:
			return Transform3D(Basis(Y,r.rotation.y+r.yaw_arm),tip_position())

func grip():
	if r.snare>=0:
		if not r.blade_down:
			release_load()
		return
	var found := -1
	var best := 1.327 if r.kind!=V.REFUSE else 1.62
	var tip := tip_position()
	for j in site.goods.size():
		if site.state[j] not in [site.LOOSE,site.RACK,site.RESTING] or site.hand.has(j):
			continue
		var p: Vector3 = site.goods[j].position
		if not site.can_grip(r,j) or not site.clear_path(tip,p):
			continue
		var d := tip.distance_to(p)
		if r.kind==V.DIGGER:
			# A piece can rest inside the curved back before the tip lifts.
			var heel := Space.point(site,r.bucket,v(0,-0.16,0.137))
			d = Geometry3D.get_closest_point_to_segment(p,heel,tip).distance_to(p)
		if d<best and absf(p.y-tip.y)<0.95:
			best = d
			found = j
	r.open = found<0 and not r.open
	if found>=0:
		r.open = false
		site.mount_item(r,found,0,true)

func release_load():
	var j: int = r.snare
	if j<0:
		return
	r.open = true
	r.snare = -1
	r.sway.y = 0
	var pos := tip_position()
	for other in site.rigs:
		if other.kind!=V.TIPPER or other==r or other.height>0.156:
			continue
		var where: Vector3 = Space.local(site,other.plate,pos)
		if absf(where.x)<1.761 and where.z<0.324 and where.z> -3.682 and where.y>0.79:
			var index: int = site.fit_slot(other,j)
			if index>=0:
				site.mount_item(other,j,index)
				return
	site.loose(j,Vector3.DOWN*0.86-r.basis.z*r.speed)

func empty_bin():
	var count := 0
	for j in site.goods.size():
		if site.owner_id[j]!=r.machine_id or site.state[j]!=site.CARGO or not site.tool_load(j):
			continue
		site.goods[j].position = Space.point(site,r,v((count%3-1)*0.689,0.971,2.814+count/3))
		site.loose(j,r.basis.z*1.722)
		count += 1
	r.sway.y = 0.9

func liquid_point(t: float) -> Vector3:
	var speed: float = r.reach if r.kind==V.FIRE else 1.513
	var dir: Vector3 = -r.bucket.global_basis.z if r.kind==V.FIRE else r.bucket.global_basis.z
	return Space.point(site,r.bucket)+dir*speed*t-Y*(0.5*PRESSURE*t*t)

func range_time() -> float:
	var apex: float = -r.bucket.global_basis.z.y*r.reach if r.kind==V.FIRE else r.bucket.global_basis.z.y*1.513
	return (apex+sqrt(maxf(0.021,apex*apex+2*PRESSURE*Space.point(site,r.bucket).y)))/PRESSURE

func position_parts():
	for leg in r.stands:
		leg[0].position.x = (1.124 if r.operating else 0.126)*leg[1]
		leg[0].position.y = 0.576 if r.operating else 0.891
	match r.kind:
		V.LADDER:
			r.head.rotation.y = r.yaw_arm
			r.column.rotation.x = -r.height
			var extension: float = (r.reach-4.159)*0.5
			r.beam.position.z = extension
			shaft.position.z = extension
			r.beam.position.y = 0.063
			shaft.position.y = 0.064
			platform.rotation.x = r.height
		V.SKYLIFT:
			var high: float = r.height/3
			var run := sqrt(maxf(0.084,2.32*2.32-high*high))*0.389
			for part in arms:
				var x: float = part[2]*(0.742+part[3]*0.085)
				var z: float = part[3]*run
				beam(part[0],v(x,part[1]*high,-z),v(x,(part[1]+1)*high,z))
			r.plate.position.y = r.height
			r.bucket.position.z = r.reach
		V.LOADER:
			r.column.rotation.x = asin(clampf((r.height-0.903)/3.858,-0.99,0.99))
			r.bucket.rotation.x = r.tilt-r.column.rotation.x
		V.TIPPER:
			r.plate.rotation.x = r.height
			r.tail.rotation.x = -1.376 if r.open else 0.0
		V.MIXER:
			r.tail.rotation = v(r.tilt,r.yaw_arm,0)
		V.FIRE:
			r.head.rotation.y = r.yaw_arm
			r.column.rotation.x = r.height
		V.SWEEPER:
			r.plate.position.y = 0.464 if r.blade_down else 0.861
			r.tail.rotation.x = -1.31 if r.sway.y>0 else 0.0
		V.ROLLER:
			r.plate.rotation.y = -r.wheel_input*0.218
		V.DOZER:
			r.plate.position.y = r.height
			r.plate.rotation.y = r.tilt
		V.LOGGER:
			r.head.rotation.y = r.yaw_arm
			var dy: float = r.height-1.928
			var hyp := clampf(Vector2(r.reach,dy).length(),0.61,6.04)
			var joint := acos(clampf((3.15*3.15+hyp*hyp-2.899*2.899)/(6.3*hyp),-1,1))
			r.column.rotation.x = -atan2(dy,r.reach)-joint
			r.beam.rotation.x = acos(clampf((hyp*hyp-3.15*3.15-2.899*2.899)/(2*3.15*2.899),-1,1))
			r.bucket.rotation.x = -r.column.rotation.x-r.beam.rotation.x
			for arm in arms:
				arm[0].rotation.z = arm[1]*(0.248 if r.open else -0.484)
		V.AUGER:
			r.head.rotation.y = r.yaw_arm
			r.beam.position.z = r.reach
			r.plate.position.y = r.height-1.133
		V.REFUSE:
			r.plate.rotation.x = -r.height
			r.bucket.rotation.x = r.height*0.61
			var stroke := sin(clampf(r.sway.y,0,1)*PI)
			r.tail.position.y = 2.891-stroke*0.597
			r.tail.position.z = 3.029+stroke*1.304
			if r.snare>=0:
				site.skin[r.snare].scale.y = 1.0-0.59*stroke
				site.skin[r.snare].position.y = -site.dims[r.snare].y*0.295*stroke
	hydraulics()
	if r.kind in LIQUID:
		var duration := range_time()
		spray_span = site.stream_span(r,duration)
		contact = liquid_point(spray_span)
		if spray_span<duration-0.0001:
			aim_mark.rotation = v(PI/2,r.rotation.y+r.yaw_arm,0)
		else:
			aim_mark.rotation = Vector3.ZERO
			contact.y = 0.057
		aim_mark.position = contact
		aim_mark.visible = r.operating and r.mounted(site.game.my)
	elif r.bucket:
		contact = tip_position()

# The automatic return stroke shares the same sweep and rollback as
# commanded motion, including when the operator has left the cab.
func fold(dt: float):
	if r.kind in HIGH and not r.operating:
		if r.kind==V.LADDER:
			r.height = move_toward(r.height,0.053,dt*0.64)
			r.reach = move_toward(r.reach,4.159,dt*3.5)
			r.yaw_arm = move_toward(r.yaw_arm,0.0,dt*1.12)
		else:
			r.height = move_toward(r.height,0.28,dt*2.38)
			r.reach = move_toward(r.reach,0,dt*1.36)

func physics(dt: float):
	if r.kind in [V.FORK,V.DIGGER]:
		if r.kind==V.DIGGER and site.code in ["yard","village"] and r.operating and r.busy<=0:
			if r.snare>=0 and r.tilt< -0.68:
				release_load()
			elif r.snare<0 and r.height<1.06 and r.tilt>0.26:
				grip()
				r.busy = 0.13
		return
	if r.kind==V.REFUSE and r.blade_down:
		r.sway.y += dt*0.752
		if r.sway.y>=1.0:
			r.sway.y = 0
			r.blade_down = false
			if r.snare>=0:
				var j: int = r.snare
				site.compact_load(j,1.0)
				r.height = 0
				r.snare = -1
				site.goods[j].position = Space.point(site,r,v(0,0.887,4.971))
				site.loose(j,r.basis.z*1.62)
				site.latch()
	if r.kind==V.TIPPER and r.height>0.433 and r.open and r.busy<=0:
		for j in site.goods.size():
			if site.owner_id[j]!=r.machine_id or not site.tool_load(j):
				continue
			var box: RigidBody3D = site.goods[j]
			box.position = Space.point(site,r,v((site.slot[j]%2-0.5)*0.971,1.467,3.785))
			site.loose(j,r.basis.z*(2.112+sin(r.height)*3.172))
			box.angular_velocity = r.basis.x*1.84
			r.busy = 0.41
			site.latch()
			break
	if r.kind==V.SWEEPER:
		r.sway.y = maxf(0,r.sway.y-dt)
	if r.blade_down and r.kind in [V.SWEEPER,V.FIRE,V.DOZER]:
		for j in site.goods.size():
			if site.hand.has(j) or site.state[j] not in [site.RACK,site.LOOSE,site.RESTING]:
				continue
			var load: RigidBody3D = site.goods[j]
			var local: Vector3 = Space.local(site,r.bucket,load.position)
			if r.kind==V.SWEEPER and absf(local.x)<1.983 and absf(local.z)<0.965 and load.mass<=18 and site.cargo_count(r)<7 and site.can_grip(r,j):
				site.mount_item(r,j,site.cargo_count(r))
			elif r.kind==V.FIRE and contact.distance_to(load.position)<1.587:
				if site.state[j]!=site.LOOSE:
					site.loose(j)
				load.apply_central_force(-r.bucket.global_basis.z*132+Y*73)
			elif r.kind==V.DOZER and absf(local.x)<1.91 and absf(local.z)<1.022 and local.y<0.414 and local.y> -0.864 and r.speed>0.07:
				if site.state[j]!=site.LOOSE:
					site.loose(j)
				load.linear_velocity = load.linear_velocity.lerp(-r.bucket.global_basis.z*(r.speed+0.457),dt*12)
	site.attachment_step(r,dt)

func visual(dt: float):
	var clock: float = site.game.elapsed
	for j in flashing.size():
		flashing[j].material_override = site.game.paint("fff8ae" if (r.operating or r.blade_down) and (int(clock*4)+j)%2 else GOLD)
	match r.kind:
		V.MIXER:
			r.beam.rotate_z((2.82 if r.operating else 0.64)*dt)
		V.SWEEPER:
			if r.blade_down:
				for j in drums.size():
					drums[j].rotate_y((18 if not j else -18)*dt)
		V.ROLLER:
			r.bucket.rotate_x(-r.speed*dt/0.712)
			r.bucket.position.y = (0.041 if r.magnetic else 0.023)*sin(clock*74) if r.blade_down else 0.0
		V.AUGER:
			if r.blade_down:
				r.bucket.rotate_y(dt*14.73)
	if spray:
		spray.visible = r.operating and r.blade_down
		if spray.visible:
			var span := spray_span
			if r.kind==V.FIRE:
				var normal: Vector3 = Y if contact.y<0.12 else r.bucket.global_basis.z.slide(Y).normalized()
				spray.direct(liquid_point(0),liquid_point(span),normal,PRESSURE*0.125*span*span,clock,false,2.34)
			for i in particles.size():
				var d := fposmod(i/28.0+clock/(span+0.023),1)
				var p := liquid_point(span*d)
				p.x += sin(i*7.3+clock*18)*d*0.132
				p.z += sin(i*3.4+clock*15)*d*0.132
				particles[i].position = p
	hydraulics()
