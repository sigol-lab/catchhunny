extends "res://play.gd"

# Jobs share the same village, two characters and cashbook.
enum Job { MOVE, WASH, CLEAN, BIG_MOVE, BIG_WASH, BIG_CLEAN, HOME, SCRAP, RESTORE, REMODEL, IVY_MOVE, HILL_MOVE,
	TOW, TOW_B,
	DEMO, DEMO_B,
	PARCEL, PARCEL_B,
	BUILD, BUILD_B,
	WINDOW, WINDOW_B,
	CAMP, CAMP_B,
	SALVAGE, SALVAGE_B,
	SNOW, SNOW_B,
	RANCH, RANCH_B,
	GARDEN, GARDEN_B,
	PARK, PARK_B,
	BOAT, BOAT_B,
	POLISH, POLISH_B,
	REPAIR, REPAIR_B,
	TEST_YARD, VILLAGE, MACHINES,
	RECYCLE,
	DEPOT,
	LIGHTS,
	CIVIL, CIVIL_B,
	BRIGADE, BRIGADE_B,
	AQUARIUM,
	PIANO,
	WEDDING,
	STUDIO,
	PATISSERIE,
	REFUGE,
	FLOOD,
	PARADE,
	CLIFFTOW,
	LUMBER,
	INFLATABLE,
	BALLOON,
	SPAN,
	GUST,
	HARBOUR }
const Atlas = preload("res://jobs/manifest.gd")
const MOVES := [Job.BIG_MOVE,Job.IVY_MOVE,Job.HILL_MOVE]
const BIN_POSITIONS := [Vector3(-3.8,0,1.1), Vector3(3.8,0,1.1)]
const LITTER_POINTS := [Vector2(-1,4),Vector2(1,4),Vector2(3,2.9),Vector2(-3,2.9),
	Vector2(-1,-1.9),Vector2(1,-1.9),Vector2(-5.3,4.7),Vector2(5.3,4.7),
	Vector2(4.2,-4.0),Vector2(-2.5,-3.6),Vector2(1.6,6.4),Vector2(-1.6,6.4)]
const BIN_COLORS := ["3d956a","4486c8"]
var job := Job.MOVE
var votes := [-1,-1]
var round_id := 0
var guest_view := false
var acting := [false,false]
var film := preload("res://jobs/wash_film.gd").new()
var spots := []
var canopy_closed := false
var foam_mode := [true,false]
var aiming := [-1,-1]
var sprayers := []
var jets := []
var sprayed := [0.0,0.0]
var wash_ground: Node3D
var runoff := ShaderMaterial.new()
var bins: Node3D
var items: Array[RigidBody3D] = []
var disposed := []
var held := [-1,-1]
var particle_time := 0.0
var work_done := 0
var elapsed := 0.0
# Old field saves include absolute indexes into their longer equipment arrays.
const SHORT_BATCH := 1<<17
# The layout belongs to this contract, never to the account or the guest.
# Older checkpoints omit bit 19 and retain their exact slot numbers.
const LIGHT_ORDER := 1<<19
var light_order := "--full-orders" not in OS.get_cmdline_user_args()
var legacy_batch := false
var second_fleet := false
var hub # The main room, only set on its additional work site.
var bin_labels := []

signal round_started

func moving_job() -> bool:
	return job in MOVES

func cab_breakable() -> bool:
	return moving_job() or job in [Job.HOME,Job.MOVE]

func wave_out(i: int) -> bool:
	return acting[i] and cab_breakable() and bool((cab_damage|controls_cab.down) & (1<<(0 if driver==i else 1)))

func job_uses_tires() -> bool:
	return moving_job() or job in [Job.BIG_WASH,Job.HOME,Job.SCRAP,Job.RESTORE]

func setup_work(preview_only := false) -> void:
	wash_ground = group(self)
	bins = group(self)
	for side in SIDES:
		for z in [-1.9,-0.8,0.09,1.18,2.03]:
			var y := 1.04 if z<0 else 0.62
			add_spot(Vector3(side*1.431,y,z),Vector3(side,0,0))
		for z in [-1.31,1.18]:
			add_spot(Vector3(side*(1.265 if z<0 else 1.415),1.8 if z<0 else 1.03,z),Vector3(side,0,0))
		for x in [-0.98,-0.31,0.31,0.98]:
			add_spot(Vector3(x,1.12 if side<0 else 0.65,side*2.618),Vector3(0,0,side))
		add_spot(Vector3(side*0.5,1.79,-1.977),Vector3.FORWARD)
		box(wash_ground,Vector3(side*2,0.02,-1.2),Vector3(0.18,0.025,7.7),MILK,0.0)
		box(wash_ground,Vector3(0,0.02,-1.2+side*3.86),Vector3(4.18,0.025,0.14),MILK,0.0)
	var floor_sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(9.1,8.1)
	floor_sheet.mesh = plane
	floor_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_sheet.position = Vector3(0,0.018,-1.2)
	runoff.shader = preload("res://jobs/runoff.gdshader")
	floor_sheet.material_override = runoff
	wash_ground.add_child(floor_sheet)
	film.mount(starter_model.model if starter_model else truck,spots)
	var label_font := SystemFont.new()
	label_font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	for i in 2:
		var spray := group(self)
		sprayers.append(spray)
		box(spray,Vector3(0,-0.07,0),Vector3(0.15,0.35,0.19),DARK)
		box(spray,Vector3(0,0.1,0.1),Vector3(0.28,0.26,0.52),"ebb443" if i==0 else "4798c9",0.09)
		box(spray,Vector3(0,0.1,0.45),Vector3(0.12,0.12,0.44),DARK)
		for ring in [[0.423,0.099,0.095,"abc4ca"],[0.584,0.081,0.142,"433e49"],[0.669,0.068,0.047,"edb64d"],[0.696,0.038,0.013,DARK]]:
			cylinder(spray,Vector3(0,0.1,ring[0]),ring[1],ring[2],ring[3]).rotation.x = PI/2
		var stream := preload("res://jobs/water_jet.gd").new()
		add_child(stream)
		jets.append(stream)
		var bin := group(bins,BIN_POSITIONS[i])
		box(bin,Vector3(0,0.58,0),Vector3(1.12,1.18,1.07),BIN_COLORS[i],0.135)
		box(bin,Vector3(0,1.19,0),Vector3(1.23,0.14,1.16),MILK)
		box(bin,Vector3(0,1.26,0),Vector3(0.99,0.06,0.88),DARK)
		for side in SIDES:
			ball(bin,Vector3(side*0.48,0.15,0),Vector3(0.23,0.38,0.39),DARK)
		var signboard := Label3D.new()
		bin.add_child(signboard)
		bin_labels.append(signboard)
		signboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		signboard.text = "종이" if i==0 else "캔"
		signboard.position.y = 1.63
		signboard.pixel_size = 0.008
		signboard.font_size = 38
		signboard.outline_size = 12
		signboard.outline_modulate = Color(BIN_COLORS[i])
		signboard.font = label_font
	for j in LITTER_POINTS.size():
		var obj := RigidBody3D.new()
		add_child(obj)
		items.append(obj)
		obj.mass = 1.3
		obj.angular_damp = 2
		obj.linear_damp = 0.45
		obj.continuous_cd = true
		obj.collision_mask = 1|2|16
		solid(obj,Vector3.ZERO,Vector3(0.45,0.57,0.45))
		if j%2 == 0:
			box(obj,Vector3.ZERO,Vector3(0.54,0.55,0.48),"e2b061",0.05)
			box(obj,Vector3.ZERO,Vector3(0.16,0.568,0.50),BIN_COLORS[0])
			box(obj,Vector3(0,0.07,0.255),Vector3(0.37,0.18,0.024),MILK)
		else:
			cylinder(obj,Vector3.ZERO,0.22,0.55,BIN_COLORS[1])
			for side in SIDES:
				cylinder(obj,Vector3(0,side*0.258,0),0.229,0.065,"b6c5cd")
			cylinder(obj,Vector3.ZERO,0.222,0.13,MILK)
		disposed.append(false)
	# The initial sofa is scenery while a second plot is being allocated.
	# Only an accepted offer may start the corresponding paid contract.
	configure_work(Job.MOVE,preview_only)

func cylinder(n: Node3D, p: Vector3, radius: float, height: float, color: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	return piece(n,mesh,p,color)

func add_spot(p: Vector3, normal: Vector3) -> void:
	spots.append({"p":p,"normal":normal,"value":0.0})

func configure_work(next: int, view_only: bool) -> void:
	canopy_closed = false
	training_horizon.visible = not street_plot
	training_gate.visible = not street_plot
	training_stop.disabled = street_plot
	guest_view = view_only
	job = next
	votes = [-1,-1]
	work_done = 0
	acting = [false,false]
	sprinting = [false,false]
	aiming = [-1,-1]
	sprayed = [0.0,0.0]
	foam_mode = [true,false]
	held = [-1,-1]
	reset_yard()
	film.enable(job in [Job.WASH,Job.BIG_WASH],job==Job.BIG_WASH)
	for stream in jets:
		stream.hide()
	wash_ground.visible = job in [Job.WASH,Job.BIG_WASH]
	wash_ground.position.z = -7.8 if job==Job.BIG_WASH else 0
	bins.visible = job==Job.CLEAN
	sofa.visible = job==Job.MOVE
	sofa.freeze = view_only or job!=Job.MOVE
	sofa.collision_layer = 4 if job==Job.MOVE else 0
	if job!=Job.MOVE:
		sofa.position = Vector3(0,-20,0)
		truck.position.z = -1.2 if job==Job.WASH else -10
	for k in 2:
		if job==Job.WASH:
			players[k].position = Vector3(SIDES[k]*2.56,0.08,1.5)
	for spot in spots:
		spot.value = 0.0
	for j in items.size():
		var obj := items[j]
		disposed[j] = false
		obj.freeze = true
		obj.visible = job==Job.CLEAN
		obj.collision_layer = 16 if job==Job.CLEAN else 0
		obj.position = Vector3(LITTER_POINTS[j].x,0.45,LITTER_POINTS[j].y)
		obj.rotation = Vector3(0,j*1.2,0)
		obj.linear_velocity = Vector3.ZERO
		obj.angular_velocity = Vector3.ZERO
		obj.freeze = view_only or job!=Job.CLEAN
		obj.sleeping = false
	round_started.emit()

func vote(i: int, next: int) -> void:
	if next<0 or next>=Wallet.JOBS.size():
		return
	votes[i] = -1 if votes[i]==next else next
	if votes[0] >= 0 and votes[0]==votes[1]:
		round_id += 1
		configure_work(next,false)

func act(i: int, key: String) -> void:
	if key=="reset":
		vote(i,job)
		return
	if moving_job() or job in [Job.MOVE,Job.BIG_WASH,Job.HOME,Job.SCRAP,Job.RESTORE]:
		super.act(i,key)
		return
	if hit[i]>0.22:
		return
	if job==Job.WASH and key=="ride":
		foam_mode[i] = not foam_mode[i]
		return
	if job==Job.CLEAN and key in ["grab","ride"]:
		clean_action(i,key=="ride")
		return
	if key in ["punch","jump","pull"]:
		super.act(i,key)

func at_site(p: int) -> bool:
	return not on_road(p)

func counting_time() -> bool:
	return not finished and (not street_plot or at_site(0) or at_site(1))

func pay_work(i: int) -> void:
	if finished or save_error:
		return
	finished = book.record(clampi(i,0,1),-1,job,elapsed)
	save_error = not finished
	if finished:
		sync_book()

func tick(dt: float) -> void:
	if job==Job.MOVE:
		super.tick(dt)
		return
	for i in 2:
		walk(i,dt)
	if job==Job.WASH:
		wash_tick(dt)
	elif job==Job.CLEAN:
		clean_tick()

func washer_target(i: int) -> int:
	var from := Space.local(self,truck,players[i].position+Vector3.UP*1.05)
	var best := 3.95
	var index := -1
	for k in spots.size():
		var entry: Dictionary = spots[k]
		if canopy_closed and k in [4,16] and (from.z<2. or absf(from.x)<1.74): continue
		if entry.value>=2 or (not sprinting[i] and foam_mode[i]!=(entry.value<1.0)):
			continue
		var vector: Vector3 = from - entry.p
		if vector.dot(entry.normal)<0.04:
			continue
		var cost := vector.length() - (0.36 if aiming[i]==k else 0.0)
		if cost<best:
			best = cost
			index = k
	return index

func wash_tick(dt: float) -> void:
	for i in 2:
		sprayed[i] = maxf(0,sprayed[i]-dt)
		aiming[i] = washer_target(i)
		if not acting[i] or hit[i]>0.25 or pulling[i]:
			continue
		var p := players[i]
		var idx: int = aiming[i]
		var direction := p.basis.z
		if idx>=0:
			var entry: Dictionary = spots[idx]
			direction = p.position.direction_to(Space.point(self,truck,entry.p))
			p.rotation.y = atan2(direction.x,direction.z)
			var threshold := 1.0 if foam_mode[i] and not sprinting[i] else 2.0
			entry.value = minf(threshold,entry.value+dt*2.15)
			if entry.value>=2.0:
				work_done += 1
				if work_done==spots.size():
					pay_work(i)
		impulses[i] -= p.basis.z*dt*1.25
		var other := 1-i
		var gap := players[other].position-p.position
		if gap.length()<3.6 and gap.normalized().dot(p.basis.z)>0.89 and (idx<0 or gap.length()<p.position.distance_to(Space.point(self,truck,spots[idx].p))):
			impulses[other] += p.basis.z*dt*14
			sprayed[other] = 0.65

func closest_item(i: int) -> int:
	var dist := 1.66
	var best := -1
	for j in items.size():
		if disposed[j] or held.has(j):
			continue
		var d := (players[i].position+Vector3.UP*0.56).distance_to(items[j].position)
		if d < dist:
			best = j
			dist = d
	return best

func clean_action(i: int, throwing: bool) -> void:
	var p := players[i]
	var j: int = held[i]
	if j<0:
		j = closest_item(i)
		if j>=0:
			held[i] = j
			items[j].freeze = true
			items[j].collision_layer = 0
		return
	var dest: Vector3 = BIN_POSITIONS[j%2]
	var obj := items[j]
	var dist := p.position.distance_to(dest)
	held[i] = -1
	if dist<1.72:
		disposed[j] = true
		obj.visible = false
		work_done += 1
		if work_done==items.size():
			pay_work(i)
		return
	obj.freeze = false
	obj.collision_layer = 16
	obj.sleeping = false
	if throwing and dist<5.6:
		var t := 0.75
		var aim := dest+Vector3.UP*1.39
		obj.linear_velocity = (aim-obj.position)/t+Vector3.UP*(4.9*t)
		obj.linear_damp = 0
	else:
		obj.linear_velocity = p.basis.z*(4.8 if throwing else 0.5)+Vector3.UP*(2.7 if throwing else 0.1)
	obj.angular_velocity = Vector3(0,1.5,2.8)
	collector = i

func clean_tick() -> void:
	for i in 2:
		if held[i]>=0:
			var p := players[i]
			items[held[i]].position = p.position+Vector3.UP*0.94+p.basis.z*0.65
			if hit[i]>0.4 or pulling[1-i]:
				clean_action(i,false)
	for j in items.size():
		var obj := items[j]
		if disposed[j] or held.has(j):
			continue
		var d := obj.position-Vector3(BIN_POSITIONS[j%2])
		if Vector2(d.x,d.z).length()<0.78 and d.y<1.66 and obj.linear_velocity.y<0:
			disposed[j] = true
			work_done += 1
			obj.freeze = true
			obj.visible = false
			obj.collision_layer = 0
			if work_done==items.size():
				pay_work(maxi(collector,0))
		elif absf(obj.position.x)>7.72 or obj.position.z>9.5 or obj.position.z < -14 or obj.position.y < -1:
			obj.position = Vector3(LITTER_POINTS[j].x,0.68,LITTER_POINTS[j].y)
			obj.linear_velocity = Vector3.ZERO
			obj.angular_velocity = Vector3.ZERO

func on_road(_p: int) -> bool:
	return job==Job.VILLAGE

func water_gun_visible(i: int) -> bool:
	return job==Job.WASH and not on_road(i)

func show_sprayer(i: int):
	var gun: Node3D = sprayers[i]
	var stream = jets[i]
	gun.visible = water_gun_visible(i)
	if not gun.visible:
		stream.hide()
		return
	var p := players[i]
	var hand := p.position+Vector3.UP*0.93+p.basis.x*0.31
	var source := hand+p.basis.z*0.43
	var dest := source+p.basis.z*4.95
	var normal := Vector3.UP
	var locked: bool = aiming[i]>=0 and aiming[i]<spots.size()
	if locked:
		var mark: Dictionary = spots[aiming[i]]
		normal = truck.basis*mark.normal
		dest = Space.point(self,truck,mark.p)+normal*0.024
		# Draw the arms back at point-blank range. A full-length lance
		# here would poke through the panel and shoot back at the user.
		var depth := (hand-dest).dot(normal)
		source = hand+p.basis.z*clampf(depth-0.84,-0.1,0.43)
	var direction := dest-source
	if direction.length_squared()<0.0004:
		direction = p.basis.z*0.02
	var stretch := clampf(direction.length()/1.11,0.31,1.)
	gun.basis = Basis.looking_at(direction,Vector3.UP if absf(direction.normalized().y)<0.997 else p.basis.x,true).scaled_local(Vector3(1,1,stretch))
	gun.position = source-gun.basis.y*0.1
	if not acting[i] or hit[i]>=0.25 or pulling[i] or (job==Job.BIG_WASH and pulling[1-i]):
		stream.hide()
		return
	var tip := gun.transform*Vector3(0,0.10,0.70)
	if not locked:
		dest.y = 0.042
		# Free spraying against a panel still produces splashback. This
		# is visual only and does not advance the wrong tool or stage.
		var a := Space.local(self,truck,tip)
		var b := Space.local(self,truck,dest)
		var face = AABB(Vector3(-1.43,0.14,-2.61),Vector3(2.86,1.12,5.22)).intersects_segment(a,b)
		if face is Vector3 and a.distance_squared_to(face)>0.01:
			var side: bool = absf(face.x/1.43)>absf(face.z/2.61)
			normal = truck.basis*(Vector3(signf(face.x),0,0) if side else Vector3(0,0,signf(face.z)))
			dest = Space.point(self,truck,face)+normal*0.018
	var other := players[1-i].position+Vector3.UP*0.92
	var nearest := Geometry3D.get_closest_point_to_segment(other,tip,dest)
	if not seat[1-i] and nearest.distance_to(other)<0.51 and tip.distance_to(nearest)>0.34:
		normal = tip.direction_to(dest)*-1.
		dest = nearest+normal*0.26
	var length_m := tip.distance_to(dest)
	var bend := length_m*length_m*(0.017 if foam_mode[i] else 0.011)
	stream.direct(tip,dest,normal,bend,particle_time+0.193*i,foam_mode[i])

func animate(dt: float) -> void:
	super.animate(dt)
	unloading_mat.visible = job==Job.MOVE
	particle_time += dt
	for i in 2:
		show_sprayer(i)
	if job in [Job.WASH,Job.BIG_WASH]:
		film.update(truck,spots,particle_time,3.0 if job==Job.BIG_WASH else 2.0)
		runoff.set_shader_parameter(&"clock",fposmod(particle_time,600.0))
		for i in 2:
			var hit_at: Vector3 = jets[i].end_point-wash_ground.position
			runoff.set_shader_parameter(&"splash_left" if i==0 else &"splash_right",
				Vector3(hit_at.x,hit_at.z,1.0 if jets[i].visible else 0.0))
	if job==Job.CLEAN:
		for j in items.size():
			items[j].visible = not disposed[j]

func hand_task(i: int,k: int) -> Vector3:
	if job==Job.CLEAN and held[i]>=0:
		return items[held[i]].position+players[i].basis.x*SIDES[k]*0.27
	if water_gun_visible(i) and not pulling[i] and punch[i]<0.31:
		return sprayers[i].position+sprayers[i].basis.z*(0.32 if k==0 else 0.03)
	return Vector3.INF
