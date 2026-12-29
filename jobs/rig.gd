extends "res://jobs/vehicle_art.gd"
const Vehicle = preload("res://jobs/vehicle_art.gd")
const RoadUser = preload("res://village/road_body.gd")
const Space = preload("res://jobs/space.gd")
## One independent vehicle per body. Pilot, rider and trolley pusher are crew
## roles, never peer IDs. All collisions and tool contacts run on the host.
const SIZE := 14
const REST_BUCKET := 2.03
const Winch = preload("res://jobs/winch.gd")
const Flatbed = preload("res://jobs/flatbed.gd")
var tray_origin := Transform3D.IDENTITY
var tray_deploy := 0.
var tray_shell := Transform3D.IDENTITY
const TowLine = preload("res://jobs/tow_line.gd")
var cable: TowLine
const Attachment = preload("res://jobs/attachment.gd")
var dynamics := preload("res://jobs/chassis.gd").new()
var contacts := preload("res://jobs/link_contacts.gd").new()
var tool: Attachment
var available := true
var home_space
var pilot := -1
var rider := -1
var pusher := -1
var starting := Transform3D.IDENTITY
var speed := 0.0
var wheel_input := 0.0
var brake := false
var operating := false
var open := false
var light := true
var magnetic := false
var attached := false
var pinned := false
var blade_down := false
var broken := 0
var height := 0.0
var yaw_arm := 0.0
var reach := 0.0
var tilt := 0.0
var sway := Vector2.ZERO
var pendulum := Vector2.ZERO
var lateral := 0.0
var surge := 0.0
var sway_clock := 0.0
var tow_pos := Vector3.ZERO
var playback := preload("res://net/motion_track.gd").new()
var target_pose: Transform3D
var forecast: Transform3D
var has_forecast := false
var body_roll := 0.0
var springs := []
var debris := preload("res://jobs/impact_fx.gd").new()
var pitch_rate := 0.
var brake_pitch := 0.
const Axle = preload("res://jobs/undercarriage.gd")
var axles: Axle
var tuning := preload("res://jobs/tune_kit.gd").new()
var sample_time := 0.
var travel_pose := Transform3D.IDENTITY

# Wheel travel is local to each axle. Never shift the chassis collision or
# cargo sockets from the render loop. Both peers sample the same heightfield.
func suspend(dt: float):
	if springs.is_empty() or not visible: return
	var reset := position.distance_squared_to(travel_pose.origin)>9.
	sample_time -= dt
	var sample := reset or (sample_time<=0 and transform!=travel_pose)
	if sample:
		sample_time = .033
		travel_pose = transform
	var step := minf(dt,.08)
	var count := maxi(1,ceili(step*90))
	var h := step/count
	var rank := -1
	for row in springs:
		rank += 1
		var axle: Node3D = row[0]
		var rest: Vector3 = row[1]
		if sample:
			var foot := transform*Vector3(rest.x,0,rest.z)
			row[2] = clampf(site.game.floor_at(foot)-foot.y,-.16,.16)
		var aim: float = row[2] if dynamics.mode==dynamics.ROAD else 0. if dynamics.mode==dynamics.BED else -.055
		if axles and rank<axles.wheel_count:
			aim += axles.travel[rank]+axles.service_rise*.78
			axle.scale.y = axles.tire_height(rank)
		elif controls_cab.flat and axle==wheels[0][0]: aim -= .085
		if reset:
			row[3] = aim
			row[4] = 0.
		if is_equal_approx(row[3],aim) and absf(row[4])<.0001 and is_equal_approx(axle.position.y,rest.y+aim): continue
		for i in count:
			row[4] += ((aim-row[3])*330.*tuning.stiffness-row[4]*24.*sqrt(tuning.stiffness))*h
			row[3] += row[4]*h
		axle.position.y = rest.y+clampf(row[3],-.307,.322)

var bounce := 0.0
var busy := 0.0
var helper := -1
var snare := -1
var trailer_yaw := 0.0
var selector := 0
var initial := true
var machine_id := -1
var finish_id := 0
const GaragePaint = preload("res://village/fleet.gd")
var controls := Vector2.ZERO

func start(where,id: int,index: int,pos: Vector3,angle: float):
	machine_id = index
	build(where,id,pos,angle)
	var terrain = site.game.heightfield
	if is_instance_valid(terrain):
		add_collision_exception_with(terrain)
	starting = transform
	target_pose = transform
	trailer_yaw = rotation.y
	match kind:
		DIGGER:
			reach = 3.92
			height = 1.54
		CRANE:
			reach = 4.13
			height = 1.21
			yaw_arm = PI
		FORK:
			height = 0.24
		TOW:
			reach = 1.3
		TRACTOR:
			attached = true
			trail.rotation.y = trailer_yaw
			trail.position = trailer_center()
		_:
			height = 0.0
	if kind in [FORK,DIGGER] or kind>=LADDER:
		tool = Attachment.new()
		tool.setup(self)
	if fleet_model:
		fleet_model.tools(self)
	controls_cab.fit(site.game,self,self,shell,spec[0],spec[1],spec[6],tone)
	if site.code=="village":
		var key := "road-%d-%d"%[machine_id,kind]
		if machine_id>=site.HIRES:
			key = "hire-%d-%d-%d"%[site.job_id(),machine_id-site.HIRES,kind]
		controls_cab.Fuel.bind(controls_cab,site.game,key)
	update_gear()
	contacts.build(self)
	for w in wheels:
		if w[0].get_parent()==under and kind not in [BOAT,DIGGER,DOZER]:
			springs.append([w[0],w[0].position,0.,0.,0.])
	travel_pose.origin = Vector3.INF

func set_finish(shade: int):
	if shade==finish_id or shade<0 or shade>=GaragePaint.COLORS.size():
		return
	finish_id = shade
	var color := Color(GaragePaint.COLORS[shade]) if shade else Color.TRANSPARENT
	if pickup:
		pickup.paint(color)
	elif fleet_model:
		fleet_model.set_finish(color)

func tag() -> String:
	if pinned:
		return "기울어짐   R"
	if brake:
		return "정차"
	if kind>=LADDER:
		return tool.label()
	match kind:
		FORK:
			return ("포크  %.1fm"%height) if operating else "후륜 조향"
		VAN:
			return "리프트 ↓" if open else "리프트 ↑"
		MINI:
			return "뒷자리 접힘" if open else "뒷자리"
		CRANE:
			return ("전자석" if magnetic else "후크")+"  %.1fm"%reach if operating else "주행"
		DIGGER:
			return "버킷  %.1fm"%reach if operating else "무한궤도"
		TOW:
			return "윈치  %.1fm"%reach if operating else "주행"
		TRACTOR:
			return ("제설날 ↓" if blade_down else "제설날 ↑") if site.code=="snow" else ("견인 중" if attached else "분리")
		SKATE:
			return "정찰"
		TROLLEY:
			return "밀기" if pusher>=0 else "카트"
		MOWER:
			return "회전 중" if blade_down else "정지"
		BOAT:
			return "항해"
	return "열림" if open else "닫힘"

func mounted(pn: int) -> bool:
	return pn==pilot or pn==rider

func seat_frame(pn: int) -> Transform3D:
	if home_space and pn==rider: return home_space.passenger(self)
	if pickup:
		return pickup.chairs[0 if pn==pilot else 1].global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	if tool and tool.platform and (operating or tool.raised()) and pn==rider:
		return tool.platform.global_transform.translated_local(Vector3.UP*0.105)
	var pos := p(offset(pn==pilot),spec[6],spec[5])
	var space := shell.global_transform
	if kind==DIGGER:
		space = head.global_transform
		pos = p(-0.5,0.06,-0.08)
	return space*Transform3D(Basis(Vector3.UP,PI),pos)

func board(pn: int) -> bool:
	if dynamics.mode!=dynamics.ROAD or pinned or absf(speed)>0.63 or (tool and tool.raised()):
		return false
	if pilot<0 and kind!=TROLLEY:
		pilot = pn
	elif rider<0 and (two_seats() or kind==TROLLEY):
		rider = pn
	else:
		return false
	site.game.footing[pn].reset()
	if pusher==pn:
		pusher = -1
	return true

func exit_place(pn: int) -> Vector3:
	var g = site.game
	var side := -1.0 if pn==pilot else 1.0
	var v: float = spec[1]*0.5
	if pickup:
		var door: Node3D = pickup.part("exit_L" if pn==pilot else "exit_R")
		var dest: Vector3 = g.step_out(Space.point(site,door))
		if g.bounds.grow(-0.54).has_point(site.flat(dest)) and (g.seat[1-pn] or site.distance(dest,g.players[1-pn].position)>=0.93) and g.clear_pose(g.players[pn],Transform3D(Basis.IDENTITY,dest)) and site.clear_path(position,dest):
			return dest
	for offset_z in [float(spec[5]),0.0,v*0.72,-v*0.72,v+0.76,-v-0.76]:
		for k in [side,-side]:
			var spot: Vector3 = Space.point(site,self,p(k*(spec[0]*0.5+0.82 if absf(offset_z)<=v else 0.29),0.04,offset_z))
			# A stopped cab can be below grade after a collision. Keep the
			# exit on the road and let step_out sample sloping terrain.
			spot.y = maxf(spot.y,0.04)
			spot = g.step_out(spot)
			if not g.bounds.grow(-0.54).has_point(site.flat(spot)):
				continue
			if not g.seat[1-pn] and site.distance(spot,g.players[1-pn].position)<0.93:
				continue
			if g.clear_pose(g.players[pn],Transform3D(Basis.IDENTITY,spot)) and site.clear_path(position,spot):
				return spot
	return Vector3.INF

func leave(pn: int):
	if pn==pilot:
		pilot = rider
		rider = -1
		speed = 0
	elif rider==pn:
		rider = -1

func recover() -> void:
	if kind==TOW and attached:
		Flatbed.recover(self)
		return
	if dynamics.tow_id>=0 or dynamics.tow_owner>=0:
		Winch.release(self)
		return
	if dynamics.supported() or dynamics.mode==dynamics.FLIGHT or (dynamics.mode==dynamics.AIR and not dynamics.lodged()): return
	if absf(speed)>0.9 and not pinned:
		return
	# Do not teleport a passenger down or interrupt the compactor stroke.
	if tool and (tool.raised() or (kind==REFUSE and blade_down)):
		return
	var tank := sway.x
	speed = 0
	if dynamics.mode==dynamics.OVERTURNED or dynamics.lodged():
		var prior := transform
		transform = dynamics.ground_pose(self,position,rotation.y)
		if not steer_clear():
			transform = prior
			return
	else:
		steer_clear()
	dynamics.restore_on_ground(self)
	pendulum = Vector2.ZERO
	sway = Vector2.ZERO
	body_roll = 0
	brake_pitch = 0.
	pitch_rate = 0.
	pinned = false
	brake = false
	operating = false
	wheel_input = 0
	if kind==FORK:
		height = 0.24
		tilt = 0.0
	if kind==TRACTOR and attached:
		trailer_yaw = rotation.y
	if tool:
		tool.defaults()
		if kind in [MIXER,FIRE]:
			sway.x = tank
	update_gear()
	contacts.sync_guard()

func steer_clear() -> bool:
	# Righting a jammed body never skips a street. Test short displacements,
	# starting with a square heading and keeping the road collision mask.
	var angle := snappedf(rotation.y,PI/2)
	for dr in [0.0,0.45,0.88,1.39,1.94,2.66]:
		for j in 8:
			var d: Vector3 = Vector3.BACK.rotated(Vector3.UP,j*TAU/8)*dr
			var desired := road_pose(Transform3D(Basis(Vector3.UP,angle),position+d))
			if not site.game.bounds.grow(-0.6).has_point(site.flat(desired.origin)):
				continue
			if not test_move(site.global_transform*desired,Vector3.ZERO,null,0.002,true) and site.clear_path(position,desired.origin):
				transform = desired
				Space.place_vehicle(self)
				return true
	return false

func action(pn: int,key: String) -> bool:
	if kind==TOW and attached and key in ["strap","punch","grab"]:
		if pn==pilot: Flatbed.command(self,key)
		return true
	if dynamics.tow_id>=0:
		if key=="punch":
			Winch.release(self)
			return true
		if key=="grab": return true
	elif dynamics.tow_owner>=0 and key in ["strap","grab","punch"] and (kind in [TOW,CRANE,FORK,DIGGER,TRACTOR] or kind>=LADDER):
		# Prevent deployment of a second powered tool during a tow.
		return true
	if key=="recover":
		if dynamics.supported(): return site.escape_load(pn,self)
		recover()
		return true
	if dynamics.mode!=dynamics.ROAD:
		return true
	if dynamics.load_id>=0:
		if kind==CRANE and key in ["punch","grab"]:
			if key=="punch": dynamics.release(self)
			return true
		if kind==FORK and key=="grab":
			dynamics.release(self)
			return true
		if kind==CRANE and key=="strap":
			return true
	if key=="jump":
		site.game.horn = 0.48
		if pn==pilot:
			speed *= 0.45
		return true
	if pinned:
		return true
	# The tailgate latch is mechanical, including while parked for service.
	if not controls_cab.running() and key in ["strap","grab","punch"] and not (key=="strap" and controls_cab.has_tail()):
		return true
	if tool and tool.key(pn,key):
		return true
	if site.vehicle_action(self,pn,key):
		return true
	if key=="strap":
		match kind:
			FORK,DIGGER,CRANE,TOW:
				if absf(speed)<0.52:
					operating = not operating
					speed = 0
					open = operating
			TRACTOR:
				if site.code=="snow" or (site.code in ["yard","village"] and not attached):
					blade_down = not blade_down
				elif absf(speed)<0.41:
					hitch()
			MOWER:
				blade_down = not blade_down
			TROLLEY:
				speed = minf(6.5,speed+2.15)
			_:
				if (absf(speed)<0.52 or kind in [CART,SKATE]) and site.tie_down.tail_clear(self):
					open = not open
		site.latch()
	elif key=="punch":
		if kind==CRANE and operating and snare<0:
			magnetic = not magnetic
		elif kind==TRACTOR and site.code in ["yard","village"] and absf(speed)<0.41:
			hitch()
		elif kind==TOW and operating:
			reach = minf(reach+1.5,11.5)
		elif not glass.is_empty():
			broken = controls_cab.pane(broken,(1<<(0 if pn==pilot else 1)) & ~controls_cab.down)
			site.game.punch[pn] = 0.51
		else:
			light = not light
	elif key=="pull" and pn==pilot and absf(speed)<0.52 and (not tool or not tool.raised()):
		if rider>=0:
			var old := pilot
			pilot = rider
			rider = old
		else:
			brake = not brake
	elif key=="grab":
		if kind==TOW and Winch.hook(self): return true
		if kind==CRANE and operating and snare<0 and dynamics.try_hook(self):
			return true
		return site.tool_action(self,pn)
	return true

func hitch():
	if attached:
		attached = false
		blade_down = false
	elif site.distance(trail.position,trailer_center())<1.46:
		attached = true
		trailer_yaw = rotation.y
		blade_down = false

func trailer_center() -> Vector3:
	return position+basis.z*1.76+Vector3.BACK.rotated(Vector3.UP,trailer_yaw)*2.13

func cycle_tool(dt: float,ctrl: Vector2):
	if kind>=LADDER:
		tool.controls(dt,ctrl)
		return
	if kind==DIGGER and magnetic:
		tool.manual_dig(dt,ctrl)
		return
	match kind:
		FORK:
			height = clampf(height-ctrl.y*dt*1.14,0.116,2.69)
			tilt = clampf(tilt+ctrl.x*dt*0.39,-0.095,0.21)
		DIGGER,CRANE:
			yaw_arm = wrapf(yaw_arm-ctrl.x*dt*0.98,-PI,PI)
			var lift: bool = pilot>=0 and site.game.acting[pilot]
			if kind==CRANE:
				# Leave room for the hook below the actual telescoping boom.
				var ceiling := maxf(3.1,Space.point(site,hoist).y-position.y-.27)
				if lift:
					height = clampf(height-ctrl.y*dt*1.52,-0.21,ceiling)
				else:
					reach = clampf(reach-ctrl.y*dt*1.71,2.98,6.92)
				if rider>=0:
					height = clampf(height-site.game.motion[rider].y*dt*1.52,-0.21,ceiling)
			else:
				reach = clampf(reach-ctrl.y*dt*1.81,2.25,5.39)
				# Clear the demolition crew's marking path between swings.
				var stowed := 2.65 if site.code=="demo" else REST_BUCKET
				height = move_toward(height,.43 if lift else stowed,dt*3.8)
				tilt = move_toward(tilt,0.83 if snare>=0 else (0.58 if lift else 0.0),dt*2.45)
		TOW:
			var wind := 1.42 if pilot>=0 and site.game.acting[pilot] else -ctrl.y*2.
			if dynamics.tow_id>=0:
				wind = Flatbed.reel_speed(self,wind)
				reach = clampf(reach-dt*wind,maxf(Winch.MIN_LEN,dynamics.stop_length),Winch.MAX_LEN)
			else:
				reach = clampf(reach-dt*wind,.12,Winch.MAX_LEN)
				tilt = clampf(tilt+ctrl.x*dt*.53,-.53,.53)

func can_forecast() -> bool:
	return pilot==1 and kind in [CART,MINI,PICKUP,VAN] and available and not (pinned or brake or operating or dynamics.engaged() or controls_cab.locked()) and controls_cab.running() and controls_cab.gear!=controls_cab.NEUTRAL

func turn_rate() -> float:
	return steering_rate(wheel_input,speed)

func steering_rate(steering: float,velocity_mps: float) -> float:
	if kind==DIGGER:
		return -steering*1.28
	var cap := 2.24 if kind in [SKATE,TROLLEY,MOWER] else 1.35 if kind!=BOAT else 0.96
	if absf(velocity_mps)>14.0:
		cap = minf(cap,19./absf(velocity_mps))
	if controls_cab.flat:
		cap *= .74
	var rate := -steering*clampf(velocity_mps*spec[4],-cap,cap)
	if kind==FORK:
		# Move the rear, pivot the front axle near the load.
		rate *= 1.27
	return rate

func road_pose(next: Transform3D) -> Transform3D:
	# The chassis is 22 cm above its wheel datum. Collision recovery
	# can push it down by that clearance. Start at the same road datum
	# as a restored snapshot, before applying the grade outside town.
	if kind!=BOAT:
		next.origin.y = 0.0
	return site.game.road_pose(next,clampf(spec[1]*.342,.51,2.71))

func can_boost() -> bool:
	return not (dynamics.mode!=dynamics.ROAD or (kind==TOW and attached) or dynamics.tow_id>=0 or dynamics.tow_owner>=0 or operating or blade_down or pinned or brake or kind in [TROLLEY,MOWER,SKATE] or (tool and tool.raised()))

func steer(dt: float,stick: Vector2):
	var previous := speed
	if axles and (pilot>=0 or absf(speed)>.001 or axles.temp>22.05 or axles.bog>.002 or axles.water>0.):
		axles.ground(self,stick,dt)
	stick.y = controls_cab.throttle(stick.y)
	if site.code=="village" and pilot>=0:
		var world = site.game.hub if site.game.hub else site.game
		if world.life and world.life.bound and world.life.routes.engine(self): stick.y = 0.
	if controls_cab.locked() or not controls_cab.running():
		stick.x = 0
		wheel_input = 0
	if speed==0. and stick==Vector2.ZERO and is_zero_approx(wheel_input) and absf(lateral)<.00001 and dynamics.kick.is_zero_approx() and basis.y.y>.999999 and pusher<0 and kind not in [TRACTOR,TROLLEY]:
		surge = 0.
		body_roll = move_toward(body_roll,0.,dt*.28)
		controls_cab.advance(0.,dt)
		return
	var inertia: float = 1.+dynamics.load_kg/(110. if kind==TROLLEY else 490.)
	if dynamics.load_id>=0:
		inertia = 1.+minf(2.,dynamics.load_kg/dynamics.KG[kind]*1.45)
	var factor: float = site.traction(self)
	var surface_grip := 1.
	if tuning.spec[1]:
		var wet: bool = (site.game.hub.calendar if site.game.hub else site.game.calendar).grip(pilot)<.94
		surface_grip = tuning.grip(site.road_surface(position)==0 if site.code=="village" else not (site.winter_site or site.sea_site),wet)
	if axles:
		surface_grip *= axles.grip
		factor *= axles.engine
	inertia += tuning.equipment/645.
	var reserve := controls_cab.fuel<=8.
	var limit: float = spec[2]*factor*(tuning.top if not operating and not reserve else 1.)
	var boost: bool = pilot>=0 and stick.y<0 and site.game.sprinting[pilot] and can_boost()
	if boost:
		limit *= 2.0
	var skid := kind==BOAT
	var desired: float = clampf(-stick.y,-0.68,1.0)*limit
	var stopping := absf(stick.y)<0.04
	var acceleration: float = spec[3]*(1. if reserve else tuning.power)*surface_grip if not stopping else 1.46 if skid else 8.9*surface_grip
	if kind==TROLLEY:
		if pusher>=0:
			desired = stick.length()*3.8
			var heading := atan2(-stick.x,-stick.y)
			if not stopping or absf(stick.x)>0.01:
				wheel_input = clampf(-wrapf(heading-rotation.y,-PI,PI)*3,-1,1)
			if speed>desired:
				acceleration = 0.68
		else:
			acceleration = 0.74
			desired = 0
		if rider>=0 and pusher<0:
			wheel_input = site.game.motion[rider].x
	else:
		wheel_input = move_toward(wheel_input,stick.x,dt*4.74)
	if controls_cab.gear==controls_cab.NEUTRAL:
		acceleration = 1.63
	if stopping and dynamics.tow_owner>=0:
		acceleration = .37 if controls_cab.gear==controls_cab.NEUTRAL else 1.54
	if brake or pinned or controls_cab.locked():
		acceleration = 18.0
		desired = 0.0
	if boost:
		acceleration *= 1.7
	elif absf(speed)>limit and controls_cab.gear!=controls_cab.NEUTRAL:
		acceleration *= 1.7
	if site.code=="village" and absf(speed)>4.0 and not skid:
		var clock = site.game.hub.calendar if site.game.hub else site.game.calendar
		acceleration *= clock.grip(pilot)
	# A simulated puncture already reduces tyre grip, braking and power
	# through its actual pressure. Only legacy cabs need the flat penalty.
	if not axles and controls_cab.flat and absf(desired)<absf(speed):
		acceleration *= .79
	if absf(speed)>12 and not skid:
		acceleration *= clampf(1.+basis.z.y*signf(speed-desired)*-.6,.74,1.2)
	speed = move_toward(speed,desired,dt*acceleration/inertia)
	controls_cab.advance(speed,dt)
	var rate := turn_rate()+dynamics.tow_turn
	if kind==TROLLEY:
		rate += sin(site.game.elapsed*17.0)*speed*0.045
	rate *= tuning.handling
	if axles:
		rate = (rate+axles.yaw_drag*clampf(speed*.041,-.35,.35))*clampf(.48+.52*axles.grip,.43,1.)
	var roll := rate*speed
	var shift := dynamics.weight_shift(self,roll)
	if axles:
		axles.upset(self,shift,dt)
		if dynamics.mode!=dynamics.ROAD: return
	body_roll = lerpf(body_roll,clampf((roll*.022+shift*.061)*tuning.shock,-.265,.265),dt*6)
	if absf(shift)>.84 and absf(speed)>3.1 and not operating and not pinned:
		# Loss of front grip under a top-heavy load. Steer more gently to
		# recover. The fork cargo can still come free at high acceleration.
		var unload := smoothstep(.84,1.6,absf(shift))
		rate *= 1.-.42*unload
		dynamics.kick = (dynamics.kick+basis.x*signf(shift)*unload*dt*8.1).limit_length(10.)
	if kind==FORK and height>1.84 and dynamics.load_id>=0 and absf(roll)>4.27:
		dynamics.release(self)
		wheel_input = 0.
		speed *= .36
	if kind==FORK and height>1.84 and snare>=0 and absf(roll)>4.27:
		pinned = true
		speed = 0
		site.spill(self)
	if not is_zero_approx(rate) and not pinned:
		var old := transform
		var axle := position-basis.z*0.8
		rotate_y(rate*dt)
		if kind==FORK:
			position = axle+basis.z*0.8
		if test_move(global_transform,Vector3.ZERO,null,0.001,true):
			transform = old
	var slide := -rate*speed*0.13 if skid or site.code=="snow" else 0.0
	if not skid and absf(speed)>14.:
		slide -= rate*speed*smoothstep(14.,29.,absf(speed))*.085
	if axles:
		slide -= rate*speed*(1.-axles.grip)*.133
		if axles.bog>.1: slide = clampf(slide,-.63,.63)
	lateral = lerpf(lateral,slide/surface_grip,dt*2.8)
	var prior := position
	var vector := (-basis.z*speed+basis.x*lateral+dynamics.grip_break(self,dt))*dt
	var clear := false
	if not vector.is_zero_approx():
		var bump := move_and_collide(vector)
		clear = bump==null
		var other := bump.get_collider() as RoadUser if bump else null
		if other and other.driven_into(bump,vector/dt,global_position):
			speed = move_toward(speed*.66,0.,.07)
			lateral = 0.
		elif bump and bump.get_collider() is Vehicle:
			var closing := dynamics.collide(self,bump.get_collider(),bump.get_normal(),bump.get_position())
			controls_cab.impact(closing*tuning.guard,bump.get_position())
			if closing*tuning.guard>5.2 and (glass.size()>=4 or pickup): broken = controls_cab.pane(broken,4 if speed>=0 else 8)
			bounce = minf(.29,closing*.047)
			lateral = 0.
		elif bump:
			dynamics.kick = dynamics.kick.slide(bump.get_normal())*.55
			var impact := other.closing_speed(bump,vector/dt) if other else absf(speed)
			controls_cab.impact(impact*signf(speed)*tuning.guard,bump.get_position())
			if impact*tuning.guard>5.2 and (glass.size()>=4 or (pickup and speed>0)):
				broken = controls_cab.pane(broken,4 if speed>0 else 8)
			bounce = minf(0.29,impact*0.051)
			var follow := other.follow_speed(vector/dt) if other else 0.
			speed = follow*signf(speed) if follow>.05 else -speed*.11
			lateral = 0
		else:
			bumper()
	# Apply grade to the collision body before seating either player or
	# updating a bucket. Cargo and tools use this same basis.
	if not vector.is_zero_approx() or not is_zero_approx(rate):
		var surface := road_pose(transform)
		if not (clear and prior.y>.18 and dynamics.Flight.launch(self,prior,vector/dt,surface,dt)):
			transform = surface
	surge = clampf((speed-previous)/dt,-24,24)
	if kind==TRACTOR and attached:
		var hitch_dir: Vector3 = trail.position-(position+basis.z*1.76)
		var desired_angle := atan2(hitch_dir.x,hitch_dir.z)
		trailer_yaw = rotation.y+clampf(wrapf(desired_angle-rotation.y,-PI,PI),-1.14,1.14)
		trail.transform = site.game.road_pose(Transform3D(Basis(Vector3.UP,trailer_yaw),trailer_center()),1.02)

func bumper():
	if absf(speed)<1.42:
		return
	var g = site.game
	for k in 2:
		if g.seat[k] or g.hit[k]>0 or pusher==k:
			continue
		var off := to_local(g.players[k].global_position)
		var d: float = -off.z*signf(speed)-spec[1]*0.5
		if off.y<1.19 and off.y> -1.42 and absf(off.x)<spec[0]*0.5+0.28 and d> -0.24 and d<0.39:
			g.stumble(k)
			g.impulses[k] = basis*p(4.51*(1 if off.x>0 else -1),3.4,-speed)
			speed *= 0.51

func body_response(dt: float):
	var roll := -body_roll*(1.45 if kind==SKATE else 0.59)
	dynamics.suspension(self,dt)
	var rise := bounce-dynamics.compression+tuning.height
	roll += dynamics.list
	if axles:
		axles.springs(self,dt)
		rise += axles.service_rise-axles.bog*.19
		roll += axles.imbalance
	if kind==BOAT:
		roll += tilt+sin(site.game.elapsed*2.32)*0.046
		rise += sin(site.game.elapsed*2.61)*0.071-height*0.187
	if pinned and dynamics.mode==dynamics.ROAD:
		roll = 0.86
	shell.rotation.z = lerpf(shell.rotation.z,roll,1.0-exp(-dt*7))
	shell.position.y = rise
	# Cargo shift acts through the body mounts, not directly on the
	# collision hull. Keep its filtered angle separate from brake recoil.
	var load_pitch := lerpf(shell.rotation.x-brake_pitch,dynamics.trim,1.-exp(-dt*8.))
	# A damped longitudinal spring leaves a rebound after a hard stop.
	var h := minf(.078,dt)
	var n := maxi(1,ceili(h*120.))
	var load_ratio: float = minf(1.,dynamics.spring_load(self))
	var pitch := clampf(surge*(.00347+.00152*load_ratio),-.068,.068)
	for k in n:
		pitch_rate += ((pitch-brake_pitch)*204.*tuning.stiffness-pitch_rate*18.2*sqrt(tuning.stiffness))*h/n
		brake_pitch = clampf(brake_pitch+pitch_rate*h/n,-.079,.079)
	shell.rotation.x = brake_pitch+load_pitch
	sync_roof()
	if pickup: pickup.sync(self)
	if not tuning.solids.is_empty(): tuning.sync(shell.transform)

var idle := 0.
var idle_pose := Transform3D.IDENTITY
var idle_gear := Vector4.ZERO
var idle_open := false

func tick(dt: float):
	if dynamics.mode!=dynamics.ROAD: return
	dynamics.lockout = maxf(0.,dynamics.lockout-dt)
	var tray := kind==TOW and attached
	var moving := (axles and axles.awake(self)) or (tray and height>0.) or dynamics.standing>0 or pilot>=0 or operating or absf(speed)>.01 or blade_down or busy>0 or not dynamics.kick.is_zero_approx() or (tool and tool.raised())
	var last := transform
	var geometry := Vector4(height,tilt,reach,yaw_arm)
	var old_sway := sway
	if not moving and pilot<0 and rider<0 and pusher<0 and snare<0 and speed==0. and not pinned and not attached and basis.y.y>.999999 and dynamics.load_kg==0. and dynamics.compression<.0001 and absf(lateral)<.00001 and is_zero_approx(wheel_input) and bounce==0. and kind not in [BOAT,TROLLEY] and sway.length_squared()+pendulum.length_squared()<.00001:
		if last==idle_pose and geometry==idle_gear and idle_open==open:
			idle += dt
			if idle>.85:
				site.vehicle_tick(self,dt)
				return
		else:
			idle = 0.
			idle_pose = last
			idle_gear = geometry
			idle_open = open
	else:
		idle = 0.
	if moving:
		contacts.begin()
	if pinned:
		speed = 0
	busy = maxf(0,busy-dt)
	bounce = maxf(0,bounce-dt*0.81)
	controls = Vector2.ZERO
	if pusher>=0:
		controls = site.game.motion[pusher]
	elif pilot>=0:
		controls = site.game.motion[pilot]
	if not operating and tool and tool.raised():
		controls = Vector2.ZERO
	var old_height := height
	var folding := not operating and kind in [LADDER,SKYLIFT]
	if folding: tool.fold(dt)
	if tray:
		tray_origin = last
		tray_deploy = height
		tray_shell = shell.transform
		Flatbed.steer(self,dt)
	elif operating:
		if controls_cab.running():
			cycle_tool(dt,controls)
		steer(dt,Vector2.ZERO)
	else:
		steer(dt,controls)
	if dynamics.mode!=dynamics.ROAD: return
	if pickup:
		tail.rotation.x = move_toward(tail.rotation.x,PI*0.49 if open else 0.0,dt*3.4)
	body_response(dt)
	if kind==CRANE:
		var old_hook := hoist.global_position
		update_gear()
		var delta: Vector2 = site.flat(hoist.global_position-old_hook)
		var damping: float = 3.1 if helper>=0 else 1.57 if dynamics.load_id>=0 else .81
		pendulum += (-sway*5.7-pendulum*damping)*dt
		sway = (sway+pendulum*dt-delta).limit_length(1.47)
	if kind==SKATE and absf(speed)>4.5 and int(absf(position.z)/6.0)!=int(absf(position.z+speed*basis.z.z*dt)/6.0):
		bounce = 0.26
	update_gear()
	dynamics.blocked = moving and (operating or folding or (tray and old_height!=height) or last!=transform) and contacts.hits_wall(self)
	if dynamics.blocked:
		height = geometry.x
		tilt = geometry.y
		reach = geometry.z
		yaw_arm = geometry.w
		if kind==CRANE:
			sway = old_sway
			pendulum = Vector2.ZERO
		if transform!=last:
			transform = last
			speed = 0.
			dynamics.kick = Vector3.ZERO
		update_gear()
	if tool:
		tool.physics(dt)
	if kind==FORK and height>old_height: dynamics.try_forks(self)
	if moving:
		contacts.resolve(self,dt)
	site.vehicle_tick(self,dt)

func update_gear():
	match kind:
		FORK:
			column.rotation.x = -tilt
			plate.position.y = height-0.19
		DIGGER:
			head.rotation.y = yaw_arm
			# Two rigid links with fixed lengths meet at the bucket pivot.
			# +Z points back to the cab. Curling lifts the cutting edge.
			# Keep both the heel and teeth above the ground in manual mode.
			var pitch := 0.42-tilt
			# Project the heel, lower wear plate and tooth caps onto the
			# vertical axis. The plate is lowest between the two extremes.
			var c := cos(pitch)
			var s := sin(pitch)
			var lower := maxf(.432*c+.18*absf(s),maxf(.427*c+.528*s,.345*c+.988*s))
			var dy := maxf(height,lower+0.019)-1.77
			var hyp := clampf(Vector2(reach,dy).length(),0.91,5.78)
			var elbow := acos(clampf((3.3*3.3+hyp*hyp-2.49*2.49)/(6.6*hyp),-1,1))
			column.rotation.x = atan2(dy,reach)+elbow
			beam.rotation.x = -acos(clampf((hyp*hyp-3.3*3.3-2.49*2.49)/(2*3.3*2.49),-1,1))
			bucket.rotation.x = pitch-column.rotation.x-beam.rotation.x
		CRANE:
			head.rotation.y = yaw_arm
			column.rotation.x = 0.68
			beam.position.z = -reach/cos(column.rotation.x)+0.24
			var here := Space.point(site,hoist)
			height = minf(height,here.y-position.y-.25)
			bucket.position = Vector3(here.x+sway.x,height+position.y,here.z+sway.y)
			site.stretch(wire,here,bucket.position+Vector3.UP*0.22)
			plate.visible = magnetic
			for leg in stands:
				leg[0].position.x = (1.14 if operating else -0.05)*leg[1]
				leg[0].position.y = 0.57 if operating else 0.89
		TOW:
			var ramp := height if attached else (1. if operating else 0.)
			plate.rotation.x = .241*ramp
			plate.position.y = lerpf(.86,.743,ramp)
			tail.rotation.x = lerpf(-1.37,-.085,ramp)
			var anchor := Space.point(site,plate,Vector3(0,.43,-1.78))
			var target = Winch.other(self) if dynamics.tow_id>=0 else null
			var carried = dynamics.load_body(self) if attached else null
			contacts.docked = bucket if target or attached else null
			if carried:
				tow_pos = Winch.eye(carried,basis.z.dot(carried.basis.z)<0.)
			elif attached:
				tow_pos = anchor
			elif target:
				tow_pos = Winch.eye(target,dynamics.tow_rear)
			elif snare<0:
				tow_pos = Space.point(site,self,p(sin(tilt)*reach,0.41 if operating else 1.0,2.05+cos(tilt)*reach if operating else -0.44))
			bucket.position = tow_pos
			if not target:
				if cable: cable.hide()
				site.stretch(wire,anchor,bucket.position)
			elif not cable:
				site.stretch(wire,anchor,bucket.position)
		VAN:
			tail.position.y = -0.86 if open else 0.0
		MINI,PICKUP,CART:
			if not pickup:
				tail.rotation.x = PI*0.49 if open else 0.0
			if kind==MINI:
				head.rotation.x = PI*0.49 if open else 0.0
		TRACTOR:
			blade.visible = not attached and site.code!="ranch"
			blade.position.y = 0.49 if blade_down else 1.26
			blade.rotation.y = tilt
		MOWER:
			blade.position.y = 0.13 if blade_down else 0.29
			bucket.rotation.y = site.game.elapsed*21 if blade_down else 0.0
			plate.scale.x = clampf(height,0.01,1.0)

	if tool:
		tool.position_parts()

# Curve once per displayed frame, even with several physics steps. The
# winch eye remains part of the simulated tool in headless play.
func draw_cable():
	if site.game.guest_view: update_gear()
	if DisplayServer.get_name()=="headless" or not is_visible_in_tree(): return
	if not cable:
		cable = TowLine.new()
		cable.setup(self)
	var guide := Space.point(site,plate,Vector3(0,.25,2.06))
	site.stretch(wire,Space.point(site,plate,Vector3(0,.43,-1.78)),guide)
	cable.shape(self,guide,bucket.position,maxf(0.,reach-Winch.lead(self).distance_to(bucket.position)))

var spray_trail: CPUParticles3D


func hard_stop() -> bool:
	return kind!=BOAT and not wheels.is_empty() and absf(speed)>6 and (surge*signf(speed)< -6.5 or brake)

func road_spray():
	if not hard_stop() or not is_visible_in_tree() or DisplayServer.get_name()=="headless":
		if spray_trail and spray_trail.emitting: spray_trail.emitting = false
		return
	var cam := get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(global_position)>1600:
		if spray_trail: spray_trail.emitting = false
		return
	if not spray_trail:
		spray_trail = CPUParticles3D.new()
		spray_trail.amount = 32
		spray_trail.lifetime = .53
		spray_trail.local_coords = false
		spray_trail.gravity = Vector3(0,-1.,0)
		spray_trail.direction = Vector3.UP
		spray_trail.initial_velocity_min = .7
		spray_trail.initial_velocity_max = 1.7
		spray_trail.spread = 45
		spray_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		spray_trail.emission_box_extents = Vector3(spec[0]*.42,.02,.12)
		spray_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var blob := preload("res://village/motes.gd").tuft()
		blob.size = Vector2(.49,.47)
		spray_trail.mesh = blob
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1,1,1,.46),Color(1,1,1,0)])
		spray_trail.color_ramp = fade
		add_child(spray_trail)
	spray_trail.position = Vector3(0,.12,spec[1]*.35*signf(speed))
	var world = site.game.hub if site.game.hub else site.game
	var wet: bool = world.calendar.grip(pilot)<.9
	spray_trail.color = Color("c1dfed") if wet else Color("dec9ac")
	spray_trail.emitting = true

# Only skip settled visual work. Physics, inputs, contact and cabin state
# continue to run on the host. A door or damage change wakes this frame.
var parked_time := 0.
var parked_pose := Transform3D.IDENTITY
var parked_state := -1
var parked_gear := Vector4.ZERO
var last_report := PackedFloat32Array()
var report_pose := Transform3D.IDENTITY

func at_rest(dt: float) -> bool:
	if axles and axles.awake(self): return false
	if pilot>=0 or rider>=0 or pusher>=0 or helper>=0 or snare>=0 or operating or blade_down or pinned or kind in [BOAT,MIXER] or not is_zero_approx(speed) or absf(wheel_input)>.0001 or controls_cab.wipe or dynamics.engaged() or bounce>0. or busy>0. or not dynamics.kick.is_zero_approx() or (spray_trail and spray_trail.emitting):
		parked_time = 0.
		return false
	var state := controls_cab.bits()|(int(open)<<19)|(int(attached)<<20)|(int(brake)<<21)|(int(light)<<22)|(int(magnetic)<<23)|(broken<<24)|(int(visible)<<28)|(controls_cab.dent<<29)
	var gear_pose := Vector4(height,tilt,reach,yaw_arm)
	if state!=parked_state or transform!=parked_pose or gear_pose!=parked_gear or dynamics.load_kg>0. or absf(surge)>.1:
		parked_time = 0.
		parked_pose = transform
		parked_gear = gear_pose
		parked_state = state
		return false
	parked_time = minf(1.5,parked_time+dt)
	return parked_time>=1.5

func animate(dt: float):
	if axles: axles.visual_tick(self,dt)
	if not tuning.spots.is_empty(): tuning.illuminate(self,dt)
	if spray_trail or absf(speed)>6: road_spray()
	var local_drive := has_forecast and can_forecast()
	var goal := forecast if local_drive else target_pose
	if site.game.guest_view and not initial and (goal!=transform or playback.samples.size()>1):
		var before := transform
		playback.advance(self,goal,dt,local_drive)
		if transform != before and dynamics.tow_id<0:
			update_gear()
	if (debris.last_glass!=broken or not debris.pieces.is_empty() or kind in [DIGGER,LOADER]) and (DisplayServer.get_name()!="headless" or "--inspect-art" in OS.get_cmdline_user_args()):
		debris.update(self,dt)
	if at_rest(dt):
		controls_cab.timer += dt
		return
	if kind==TRACTOR and attached:
		trail.transform = site.game.road_pose(Transform3D(Basis(Vector3.UP,trailer_yaw),trailer_center()),1.02)
	controls_cab.animate(dt,pilot>=0,light,site.game.horn if pilot>=0 else 0.0)
	if not axles and controls_cab.jack and not wheels.is_empty():
		wheels[0][0].scale.y = 0.68 if controls_cab.flat else 1.0
	if kind in [DIGGER,DOZER] and fleet_model and (absf(speed)>0.001 or absf(wheel_input)>0.001):
		for i in 2:
			fleet_model.move_belt(i,(speed+(2*i-1)*fleet_model.half_gauge*turn_rate())*dt)
	var spin_speed := speed
	if dynamics.mode==dynamics.BED:
		var carrier = dynamics.support(self)
		if carrier and carrier.kind==TOW:
			spin_speed = -carrier.yaw_arm*signf(carrier.basis.z.dot(basis.z))
	for w in wheels:
		w[0].rotation.y = -wheel_input*0.45*(-1 if kind==FORK else 1) if w[3] else 0.0
		w[1].rotate_x(-spin_speed*dt/w[2])
	for index in glass.size():
		glass[index].visible = (broken&(1<<index))==0
	controls_cab.lamps(site.game,lights,blinkers,light and controls_cab.lights and pilot>=0,speed< -0.01,surge< -0.3 or brake or controls_cab.brake)
	if steering:
		steering.rotation.z = -wheel_input*0.82
	if site.game.guest_view: body_response(dt)
	suspend(dt)
	if pickup:
		if site.game.guest_view:
			tail.rotation.x = move_toward(tail.rotation.x,PI*0.49 if open else 0.0,dt*3.4)
		pickup.sync(self)
	if tool:
		tool.visual(dt)
	mode_light.visible = operating and site.distance(position,site.game.players[site.game.my].position)<(18 if site.code in ["yard","village"] else 9)

func pack(f: PackedFloat32Array,compact:=false):
	var flags := int(operating)+int(open)*2+int(light)*4+int(magnetic)*8+int(attached)*16+int(pinned)*32+int(blade_down)*64+int(brake)*128+broken*256
	var crew := pilot+1+3*(rider+1)+9*(pusher+1)+27*(helper+1)+81*(snare+1)
	# Positive crew records have spare space above the 12 role bits.
	# Negative records already use those bits for the support vehicle.
	if dynamics.mode==dynamics.ROAD:
		if dynamics.blocked: crew |= dynamics.WALL_FLAG
		if dynamics.tow_id>=0: crew |= Winch.encode(self)
	# Each integer remains exact in a float32. Only the tractor needs a trailer
	# angle, and it has no rotating arm. Preserve the original packet size.
	# Keep the original half-percent fields below the one-million frame
	# guard. Eighths carry the 0..4 tenths of correction exactly in float32.
	var amount := controls_cab.reserve()-1
	var halves := ceili(amount/5.0)
	flags |= (halves+1)<<12
	var packed := flags+(halves*5-amount)*0.125
	var n := controls_cab.word()
	if compact:
		f.append_array([position.x,position.z,rotation.y,speed,wheel_input,packed,crew,n])
	else:
		var a: Vector2 = site.flat(trail.position) if kind==TRACTOR else site.flat(tow_pos) if kind==TOW else sway
		if dynamics.tow_id>=0: a = Vector2(dynamics.strain,dynamics.overload)
		f.append_array([position.x,position.z,rotation.y,speed,wheel_input,packed,crew,height,n if kind==TRACTOR else yaw_arm,reach,tilt,a.x,a.y,trailer_yaw if kind==TRACTOR else n])
	dynamics.encode(self,f,crew,8 if compact else SIZE)

func unpack(f: PackedFloat32Array,k: int,snap: bool,compact:=false):
	# Identical *stationary* snapshots do not need terrain queries or a
	# guard rebuild. Never elide an origin change, a resume or a carrier.
	if site.game.guest_view and not snap and not dynamics.engaged() and f[k+3]==0. and f[k+6]==0.:
		var words := f.slice(k,k+(8 if compact else SIZE))
		if last_report==words and report_pose==target_pose and transform==target_pose:
			surge = 0.
			return
		last_report = words
	elif not last_report.is_empty():
		last_report.clear()
	dynamics.tow_owner = -1
	dynamics.tow_turn = 0.
	dynamics.tow_id = -1
	dynamics.tow_rear = false
	var next := dynamics.decode(self,f,k)
	report_pose = next
	# An unacknowledged drive can legitimately lead the last delivery by
	# several metres. Detect a teleport against successive host positions.
	var last_origin := target_pose.origin if has_forecast else position
	initial = snap or last_origin.distance_squared_to(next.origin)>16.
	if initial:
		has_forecast = false
		playback.clear()
		transform = next
	target_pose = next
	var last := speed
	speed = f[k+3] if dynamics.mode==dynamics.ROAD else 0.
	if dynamics.mode==dynamics.FLIGHT:
		speed = dynamics.loose_velocity.dot(Vector3.FORWARD.rotated(Vector3.UP,dynamics.heading))
	surge = (speed-last)*30
	wheel_input = f[k+4] if dynamics.mode==dynamics.ROAD else 0.
	var flags := int(f[k+5])
	operating = flags&1!=0
	open = flags&2!=0
	if initial and pickup:
		tail.rotation.x = PI*.49 if open else 0.
		pickup.sync(self)
	light = flags&4!=0
	magnetic = flags&8!=0
	attached = flags&16!=0
	pinned = flags&32!=0
	blade_down = flags&64!=0
	brake = flags&128!=0
	broken = (flags>>8)&15
	dynamics.blocked = f[k+6]>=0 and bool(int(f[k+6])&dynamics.WALL_FLAG)
	var crew := (int(f[k+6]) if f[k+6]>=0 else -int(f[k+6])-1)&4095
	pilot = crew%3-1
	rider = (crew/3)%3-1
	pusher = (crew/9)%3-1
	helper = (crew/27)%3-1
	snare = clampi(crew/81-1,-1,site.goods.size()-1)
	var tenths := maxi((flags>>12)*5-4-roundi((f[k+5]-flags)*8),0)
	if compact:
		controls_cab.restore_word(f[k+7],tenths)
		height = 0.
		yaw_arm = 0.
		reach = 0.
		tilt = 0.
		sway = Vector2.ZERO
		update_gear()
		contacts.sync_guard()
		return
	height = f[k+7]
	yaw_arm = f[k+8]
	reach = f[k+9]
	tilt = f[k+10]
	controls_cab.restore_word(f[k+8] if kind==TRACTOR else f[k+13],tenths)
	if kind==TRACTOR:
		yaw_arm = 0.0
		trailer_yaw = f[k+13]
		trail.transform = site.game.road_pose(Transform3D(Basis(Vector3.UP,trailer_yaw),p(f[k+11],0,f[k+12])),1.02)
	elif kind==TOW:
		if f[k+6]>0 and Winch.available(self):
			dynamics.tow_id = ((int(f[k+6])>>Winch.TOW_SHIFT)&15)-1
		if dynamics.tow_id>=0:
			dynamics.tow_rear = bool(int(f[k+6])&Winch.REAR_BIT)
			dynamics.strain = clampf(f[k+11],0.,1.)
			dynamics.overload = clampf(f[k+12],0.,.46)
		else:
			dynamics.strain = 0.
			dynamics.overload = 0.
			tow_pos = p(f[k+11],0.42,f[k+12])
			tow_pos.y += site.game.floor_at(tow_pos)
	else:
		sway = Vector2(f[k+11],f[k+12])
	update_gear()
	contacts.sync_guard()
