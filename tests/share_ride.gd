extends RefCounted
## Only movement, F and the game's parking and door checks. Pick up the
## other worker before travelling to the job without collecting a kit.
const R = preload("res://village/addresses.gd")
const Pilot = preload("res://tests/live_drive.gd")
const DT := 1./60.

static func update(g):
	await g.get_tree().physics_frame
	g.simulate(DT)
	if Engine.get_physics_frames()%7==0: g.animate(DT*7.)

static func enter(h,rig,player: int) -> bool:
	var g = h.g
	var s = g.street()
	h.switch(player)
	var goal: Vector2 = s.flat(rig.to_global(Vector3((-1 if rig.pilot<0 else 1)*(rig.spec[0]*.5+.96),0,-.63)))
	var origin: Vector2 = s.map_point(g.players[player].position)
	var route := PackedVector2Array([origin,goal])
	if origin.distance_to(goal)>50 or origin.x>70: route = s.path.trace(origin,goal)
	var metres := 0.
	var last := origin
	var prev := last
	var target := origin
	print("Return to truck ",player," ",route)
	for i in 4700:
		var pos: Vector2 = s.map_point(g.players[player].position)
		var moved := pos.distance_to(prev)
		if moved>.55: return false
		metres += moved
		prev = pos
		# Use the same body distance and line of sight as the F action.
		# A passing pedestrian may be standing right on a door waypoint.
		if pos.distance_to(goal)<2.36 and s.nearest_rig(player)==rig: break
		if pos.distance_to(target)<.38:
			while route.size()>2 and pos.distance_to(route[1])<.51: route.remove_at(1)
			route[0] = pos
			route = s.path.walk.approach(s,route)
			target = route[1]
		g.motion[player] = ((target-pos)*2.89).limit_length()
		g.sprinting[player] = pos.distance_to(goal)>6.
		await update(g)
		if i%210==209:
			if pos.distance_to(last)<.85:
				var actor: CharacterBody3D = g.players[player]
				for j in actor.get_slide_collision_count():
					var c = actor.get_slide_collision(j).get_collider()
					print("Walking blocker ",c," at ",c.global_position)
				print("FAIL walking to truck ",player," at ",pos," target ",target," ",route)
				return false
			last = pos
	g.motion[player] = Vector2.ZERO
	g.sprinting[player] = false
	await h.frames(9)
	h.key(KEY_F)
	await h.frames(14)
	print("Boarded from ",origin," via ",metres," m at ",prev," seats ",g.seat," pilot ",rig.pilot," rider ",rig.rider)
	return g.seat[player] and s.vehicle(player)==rig

static func travel(h,id: int,driver: int) -> bool:
	var g = h.g
	var s = g.street()
	var rig = s.rigs[2]
	var initial: Vector2 = s.flat(rig.position)
	if not rig.pickup or not await enter(h,rig,driver) or not await enter(h,rig,1-driver): return false
	h.switch(driver)
	var offset := Vector2(4.58 if driver else -4.58,0)
	var goal := R.gate(id)+Vector2.DOWN*R.BAY+offset
	var route: PackedVector2Array = s.path.trace(initial,goal,R.road(id)+offset)
	var pilot := Pilot.new()
	var stage := 1
	var metres := 0.
	var fuel: float = rig.controls_cab.fuel
	var last := initial
	var start := initial
	var prev := initial
	var wait := 0
	var backing := 0
	var yield_for := 0
	var ticks := 0
	var change := .0
	print("Two in pickup ",id," ",route)
	for n in 20000:
		if not g.seat[0] or not g.seat[1] or rig.rider!=1-driver or rig.pilot!=driver or g.job!=41:
			print("FAIL lost a seat ",g.seat," on ",n)
			return false
		ticks += 1
		var pos: Vector2 = s.flat(rig.position)
		var d := prev.distance_to(pos)
		metres += d
		change = maxf(change,d)
		prev = pos
		if stage<route.size():
			var b := route[stage]
			var dir := route[stage-1].direction_to(b)
			var left := (b-pos).dot(dir)
			var final := stage==route.size()-1
			if left<(.83 if final else 4.42):
				stage += 1
				continue
			var aim := b-dir*maxf(0,left-7.65)
			if yield_for>0 and not final:
				aim -= dir.orthogonal()*minf(2.52,left*.246)
				yield_for -= 1
			var speed := 4.41 if left<22. else 12.61
			if final and left<5.: speed = 2.65
			if backing>0:
				backing -= 1
				g.motion[driver] = Vector2.DOWN
			else: pilot.go(g,rig,aim,speed)
			if n%240==239:
				if pos.distance_to(last)<1.15:
					print("Waiting ",n," ",pos," speed ",rig.speed," stage ",stage," broken ",rig.broken," tyre ",rig.controls_cab.flat," hit ",g.hit," hp ",rig.dynamics.kick)
					preload("res://tests/traffic_probe.gd").probe(s,rig)
					backing = 45
					yield_for = 205
				last = pos
			if pos.distance_to(start)>2.:
				wait = 0
				start = pos
			else: wait += 1
			if wait>1600:
				print("FAIL driving to ",id," point ",stage," ",pos," to ",b," yaw ",rig.rotation.y," fuel ",rig.controls_cab.fuel)
				return false
		else:
			g.motion[driver] = Vector2.ZERO
			if absf(rig.speed)<.13: break
		await update(g)
	if stage!=route.size() or change>.54 or metres<100 or prev.distance_to(goal)>2.57 or rig.controls_cab.fuel>=fuel:
		print("FAIL parking ",stage," at ",prev," want ",goal," peak ",change," distance ",metres," fuel ",rig.controls_cab.fuel)
		return false
	for k in [1-driver,driver]:
		h.switch(k)
		h.key(KEY_F)
		await h.frames(11)
	h.switch(0)
	print("Pickup parked ",id," by ",driver," distance ",metres," ticks ",ticks," peak ",change," fuel ",fuel," -> ",rig.controls_cab.fuel," seats ",g.seat," at ",prev," actors ",g.players[0].position," / ",g.players[1].position)
	return not g.seat.has(true) and rig.pilot<0 and rig.rider<0 and not s.supplied() and g.job==41
