extends Camera3D
## Independent per-PC orbit. The world and steering stay host authoritative.
var yaw := 0.0
const WALK_PITCH := 0.19
var pitch := WALK_PITCH
var free_look := false
var distance := 6.7
var elevated := false
var focus := Vector3.ZERO
var fresh := true
var looking := false
var relative_yaw := 0.0
var work_orbit := 0.0
var work_zoom := 0.0
var seated := false
var vehicle_yaw := 0.0
var obstruction := 0.0
var cursor := Vector2.ZERO
var outline := preload("res://village/actor_outline.gd").new()
var reverse_view := 0.
var velocity := 0.
var recoil := 0.
var ahead := 0.
var speed_pull := 0.
var actor_id := 0
var last_hit := 0.
var mode := "walk"

func soften(g,person: Node3D,dt: float):
	var index: int = g.my
	var seated_now: bool = g.seat[index]
	var target: Node3D = g.mounted_body(index) if seated_now else person
	var tool: bool = seated_now and target!=g.truck and target.operating
	var speed: float = (g.speed if target==g.truck else target.speed) if seated_now else 0.
	var force := 0.
	if g.get("life"):
		var host = g.hub if g.hub else g
		force = host.life.preferences.shake*.5
	var jumped := target.get_instance_id()!=actor_id or fresh or dt>.17
	if jumped:
		velocity = speed
		actor_id = target.get_instance_id()
		last_hit = g.hit[index]
		recoil = 0.
		ahead = 0.
		speed_pull = 0.
		reverse_view = 0.
	var available := not elevated and not tool and not looking
	var run: float = g.stride_gain[index] if g.sprinting[index] and not seated_now else 0.
	var fast := smoothstep(4.1,18.,absf(speed)) if available else 0.
	var blend := 1.-exp(-minf(dt,.2)*6.3)
	var reversing := 1.-smoothstep(-3.8,-.35,speed) if seated_now and available else 0.
	reverse_view = lerpf(reverse_view,reversing,blend)
	speed_pull = lerpf(speed_pull,fast*2.33,blend)
	fov = lerpf(fov,53.+4.38*run+fast*4.1,blend)
	var stop := maxf(0.,absf(velocity)-absf(speed))
	recoil *= exp(-dt*10.)
	if force>0. and available:
		recoil += minf(.116,maxf(0.,g.hit[index]-last_hit)*.12+maxf(.0,stop-.4)*.013)
		recoil = minf(.138,recoil)
	else: recoil = 0.
	last_hit = g.hit[index]
	ahead = lerpf(ahead,clampf((velocity-speed)*.32,-.146,.282)*force if available else 0.,blend)
	velocity = lerpf(velocity,speed,1.-exp(-18.*dt))
	mode = "work" if tool else "reverse" if reverse_view>.28 else "drive" if seated_now else "run" if run>.2 else "walk"
	return force

func menu_pose() -> void:
	release_cursor()
	projection = PROJECTION_PERSPECTIVE
	keep_aspect = KEEP_HEIGHT
	fov = 44
	outline.hide()
	position = Vector3(-3.75,2.93,9.45)
	look_at(Vector3(-2.12,1.43,2.86))
	fresh = true

func start_view() -> void:
	projection = PROJECTION_PERSPECTIVE
	keep_aspect = KEEP_HEIGHT
	fov = 53
	fresh = true
	center()

func center() -> void:
	yaw = 0
	relative_yaw = 0
	pitch = WALK_PITCH
	distance = 6.7

func walk_mouse(active: bool) -> void:
	if active and not looking and not free_look and not elevated:
		cursor = get_viewport().get_mouse_position()
		free_look = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif free_look and (not active or elevated):
		release_cursor()

func release_cursor() -> void:
	if looking or free_look:
		free_look = false
		looking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.warp_mouse(cursor)

func control(event: InputEvent,command: String="") -> void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed:
				if free_look: return
				looking = true
				cursor = event.position
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				release_cursor()
		elif event.pressed and event.button_index==MOUSE_BUTTON_MIDDLE:
			center()
			elevated = false
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(3.0,distance-0.55)
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(11.5,distance+0.55)
	elif event is InputEventMouseMotion and (looking or free_look):
		elevated = false
		if seated:
			relative_yaw -= event.relative.x*0.005
		else:
			yaw -= event.relative.x*0.005
		pitch = clampf(pitch+event.relative.y*0.004,0.065,1.32)
	elif event is InputEventKey and event.pressed and not event.echo:
		if command=="view":
			elevated = not elevated
		elif command=="center":
			center()
			elevated = false

func movement(stick: Vector2, driving: bool) -> Vector2:
	if driving or elevated:
		return stick
	return stick.rotated(-yaw)

func follow(game, dt: float) -> void:
	var me: int = game.my
	var rider: bool = game.seat[me]
	var body: Node3D = game.players[me]
	var shake: float = soften(game,body,dt)
	if game.get("life") and not rider:
		var town_service = game.hub.life if game.hub else game.life
		if town_service.bound and town_service.starlight and town_service.carriage.window_pose(me,self):
			return
	var anchor := body.get_global_transform_interpolated() if dt<0.2 and body.is_physics_interpolated_and_enabled() else body.global_transform
	var aim := anchor.origin + Vector3.UP*1.13
	var arm := distance
	if seated and not rider:
		yaw = vehicle_yaw
		pitch = WALK_PITCH
	var angle := yaw
	var tilt := pitch
	var work_angle := 0.0
	var work_distance := 0.0
	if game.field_job() and game.site.fixed_view(me):
		angle = 0.0
		tilt = 0.157
		arm = maxf(8.5,arm)
		aim.y += 0.28
	elif rider:
		var mount: Node3D = game.mounted_body(me)
		var pose := mount.get_global_transform_interpolated() if dt<0.2 and mount.is_physics_interpolated_and_enabled() else mount.global_transform
		aim = pose.origin + Vector3.UP*1.23 - pose.basis.z*1.35
		if not seated:
			relative_yaw = 0.0
			vehicle_yaw = pose.basis.get_euler().y
		if not looking and (mount==game.truck or not mount.operating):
			relative_yaw = lerp_angle(relative_yaw,0.0,1-exp(-7.5*dt))
		vehicle_yaw = lerp_angle(vehicle_yaw,pose.basis.get_euler().y,1-exp(-16*dt))
		angle = vehicle_yaw+relative_yaw
		arm += 3.7+speed_pull+reverse_view*1.19
		aim += pose.basis.z*(reverse_view*2.42-ahead)
		tilt = maxf(tilt,.235+reverse_view*.235)
		tilt = maxf(tilt,0.235)
		if game.field_job() or mount!=game.truck:
			tilt = maxf(tilt,0.25 if game.on_road(me) else 0.32)
			if mount!=game.truck and (mount.dynamics.mode==mount.dynamics.BED or mount.dynamics.tow_owner>=0):
				# A rear-first load puts the tow cab right between the driver
				# and the camera. Follow the two bodies from the side. Keep
				# normal steering view for front-first towing on the road.
				var on_tray: bool = mount.dynamics.mode==mount.dynamics.BED
				var tug = mount.dynamics.support(mount) if on_tray else mount.Winch.truck(mount)
				if tug and tug.kind==mount.TOW and (on_tray or tug.dynamics.tow_rear):
					var cab: Vector3 = tug.global_position
					var gap := pose.origin.distance_to(cab)
					work_angle = 1.28
					work_distance = maxf(0.0,gap*.72-3.65)
					tilt = maxf(pitch,.415)
					aim = pose.origin.lerp(cab,.32)+Vector3.UP*1.03
			if mount!=game.truck and mount.kind==mount.TOW and mount.attached and not mount.operating:
				# Look over the load without turning the driving axis sideways.
				tilt = maxf(tilt,.48)
				aim.y += 1.01
				arm += 2.15
			if mount!=game.truck and mount.operating:
				arm += 2.42
				tilt = maxf(tilt,0.91)
				if mount.bucket:
					aim = pose.origin.lerp(mount.bucket.global_position,0.5)+Vector3.UP*0.4
				if mount.kind==mount.TOW and mount.site.code in ["yard","village"]:
					# A side view keeps both axles and the break-over angle visible.
					work_angle = 1.12
					tilt = maxf(pitch,.38)
					var trailer = mount.dynamics.load_body(mount) if mount.attached else mount.Winch.other(mount)
					var rear: Vector3 = trailer.global_position if trailer else mount.bucket.global_position
					var extent := pose.origin.distance_to(rear)
					work_distance = maxf(0.,extent*.77-4.85)
					aim = pose.origin.lerp(rear,.49)+Vector3.UP*1.04
				if mount.tool:
					var target: Vector3 = mount.tool.contact+game.global_position
					if mount.tool.platform:
						work_angle = 1.29
						tilt = maxf(pitch,0.386)
						var platform: Vector3 = mount.bucket.global_position+Vector3.UP
						if mount.rider==me:
							aim = platform.lerp(pose.origin,0.145)
							arm = maxf(distance,7.21)
						else:
							aim = pose.origin.lerp(platform,0.57)
							work_distance = maxf(0,platform.distance_to(pose.origin)*0.6-2.4)
						if game.job==game.Job.LIGHTS:
							var bridge: bool = mount.kind==mount.LADDER
							work_angle = 2.311 if bridge else -0.914
							tilt = maxf(0.241,pitch-0.031)
							work_distance = 0.0
							arm = clampf(distance+1.586,6.808,10.147)
							aim = pose.origin.lerp(platform,0.83 if bridge else 0.86)
							aim.y = maxf(aim.y+0.933,5.63)
					elif mount.tool.aim_mark:
						work_angle = 0.34 if mount.kind==mount.MIXER else 0.0
						aim = pose.origin.lerp(target,0.564)+Vector3.UP*0.64
						work_distance = maxf(0.0,target.distance_to(pose.origin)-6.0)
						if game.job in [game.Job.BRIGADE,game.Job.BRIGADE_B]:
							work_distance = 5.436
							aim.y = 1.841
							tilt = maxf(pitch,0.697)
					elif mount.kind in [mount.DIGGER,mount.FORK,mount.LOGGER,mount.LOADER,mount.AUGER,mount.TIPPER,mount.REFUSE]:
						tilt = maxf(pitch,0.574)
						work_angle = 1.059
						if mount.kind==mount.FORK:
							mode = "fork"
							var prongs: Vector3 = mount.plate.to_global(Vector3(0.,.089,-.79))
							aim = pose.origin.lerp(prongs,.68)+Vector3.UP*.565
							arm = clampf(distance+2.17,6.4,12.5)
							tilt = maxf(pitch,.341)
							work_angle = 1.129
						elif mount.kind in [mount.DIGGER,mount.LOADER]:
							mode = "bucket"
							var tooth: Vector3 = mount.site.to_global(mount.tool.tip_position())
							aim = pose.origin.lerp(tooth,.608)+Vector3.UP*.85
							work_distance = maxf(.0,pose.origin.distance_to(tooth)*.675-2.4)
							work_angle = wrapf(1.014+mount.yaw_arm,-PI,PI)
							tilt = maxf(pitch,.397)
						if mount.kind==mount.TIPPER:
							aim = pose.origin+Vector3.UP*1.31+pose.basis.z*1.0
	elif game.job==6:
		var indoors := smoothstep(0.0,2.0,-aim.z)
		tilt = maxf(tilt,lerpf(0.34,0.85,indoors))
		if game.home.seated[me]>0:
			tilt = maxf(pitch,0.42)
			arm = minf(distance,5.28)
			if game.home.seated[1-me]==game.home.seated[me]:
				aim = aim.lerp(game.players[1-me].global_position+Vector3.UP*1.04,0.48)
	elif game.on_road(me):
		arm += 0.8
		tilt = maxf(tilt,0.13)
	elif game.site:
		tilt = maxf(tilt,0.24)
		arm = maxf(arm,8.4)
		if game.job in [game.Job.LIGHTS,game.Job.BRIGADE,game.Job.BRIGADE_B] and game.acting[me]:
			tilt = 0.267 if not looking else pitch
			arm += 3.425
			aim.y += 1.45
		if game.job==game.Job.MACHINES and game.site.fixed_view(me):
			tilt = maxf(pitch,0.47)
			arm = maxf(arm,9.81)
		if game.field_job() and game.site.code=="park" and not looking and not elevated:
			var panorama: float = 1.0 if game.site.driver==me else (1.0-smoothstep(0.0,4.7,game.elapsed))
			if panorama>0.0:
				aim = aim.lerp(game.global_position+(Vector3(0,3.14,0) if game.site.alt else Vector3(0,8.26,0)),panorama)
				arm = lerpf(arm,26.5 if game.site.alt else 31.4,panorama)
				tilt = lerpf(tilt,0.264 if game.site.alt else 0.126,panorama)
				angle = lerp_angle(angle,0.0,panorama)
	elif game.job==5 and absf(aim.x-game.global_position.x)>3.4:
		tilt = maxf(tilt,0.73)
	elif game.moving_job() and game.grabbing[me]>=0:
		var load_pos: Vector3 = game.loads[game.grabbing[me]].global_position
		aim = aim.lerp(load_pos,0.46)
		arm = maxf(arm,7.35)
		tilt = maxf(tilt,0.55)
	elif game.moving_job() and absf(aim.x-game.global_position.x)>3.5:
		tilt = maxf(tilt,0.52)
		aim += body.basis.z*0.58
	elif game.carried[me]:
		aim = aim.lerp(game.sofa.global_position,0.43)
		arm = maxf(arm,7.2)
		tilt = maxf(tilt,0.48)
	elif body.global_position.distance_to(game.sofa.global_position)<3 and not game.belted:
		aim = aim.lerp(game.sofa.global_position,0.24)
	work_orbit = lerp_angle(work_orbit,work_angle,1-exp(-7.1*dt))
	work_zoom = lerpf(work_zoom,work_distance,1-exp(-6.4*dt))
	if rider:
		angle += work_orbit
		arm += work_zoom
	if game.get("life")!=null and game.playtime.on_date(game,me):
		var amusement = (game.hub.life if game.hub else game.life).outings
		var adjusted: Vector3 = amusement.camera(me,angle,tilt,arm)
		if is_instance_valid(amusement.area): aim = amusement.aim(me,aim)
		angle = adjusted.x
		tilt = adjusted.y
		arm = adjusted.z
	elif elevated:
		angle = 0.0
		tilt = 0.98
		arm = maxf(arm,11.8)
	seated = rider
	if fresh or focus.distance_to(aim)>9:
		focus = aim
		fresh = false
	focus = focus.lerp(aim,1-exp(-11*dt))
	var back := Vector3(sin(angle),0,cos(angle))
	# Raise the orbit over fences and over the truck if it hides a player.
	var want := tilt
	var projection_pos := focus+back*arm*cos(tilt)+Vector3.UP*arm*sin(tilt)
	var q := PhysicsRayQueryParameters3D.create(focus,projection_pos,1 if rider else 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		var clearance := maxf(0.4,focus.distance_to(hit.position)-0.4)
		want = maxf(tilt,atan2(2.3,clearance))
		if game.on_road(me):
			# Houses have different roof lines. Test the raised arm itself
			# until both the roof and the near edge of the building clear.
			var space := get_world_3d().direct_space_state
			while want<1.4:
				q.to = focus+(back*cos(want)+Vector3.UP*sin(want))*arm
				if space.intersect_ray(q).is_empty():
					break
				want += 0.135
			want = minf(1.43,want+0.08)
	elif game.on_road(me) and not elevated and not (rider and work_angle!=0.):
		var town = game.street()
		if town and is_instance_valid(town.land):
			var weight: float = town.neighbourhood.close_eave(town.land.to_local(projection_pos))
			if weight>0.:
				var above := asin(minf(.92,4.68/arm))
				want = lerpf(tilt,maxf(tilt,above),weight)
	var zone: Rect2 = game.bounds.grow(0.4)
	zone.position += Vector2(game.global_position.x,game.global_position.z)
	var edge := zone.get_center()
	var margin := minf(zone.size.x/2-absf(focus.x-edge.x),zone.size.y/2-absf(focus.z-edge.y))
	if not zone.has_point(Vector2(projection_pos.x,projection_pos.z)):
		want = maxf(want,atan2(4.4,maxf(0.8,margin)))
	obstruction = lerpf(obstruction,maxf(0,want-tilt),1-exp(-12*dt))
	tilt = minf(1.43,tilt+obstruction)
	position = focus + (back*cos(tilt)+Vector3.UP*sin(tilt))*arm
	if shake>0. and recoil>.0002:
		position += Vector3(sin(game.clock_time*42.),cos(game.clock_time*34.),0.)*recoil*shake
	look_at(focus)
	preload("res://village/collection.gd").sightline(global_position,focus)
	outline.update(game,self,dt)
	if game.street():
		var street = game.hub.street() if game.hub else game.street()
		street.art.belt.sightline(global_position,focus)
