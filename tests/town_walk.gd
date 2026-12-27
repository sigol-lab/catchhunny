extends RefCounted
## --full-route walks to the resident from spawn. Shorter cases begin at
## the offer. Both workers follow independent HUD updates until inside.
const RoadUser = preload("res://village/road_body.gd")
const D = preload("res://tests/drive_steps.gd")
const R = D.R
const DT := 1./60.

static func approach(g,id: int) -> bool:
	g.started = true
	g.online = true
	g.configure_work(g.Job.VILLAGE,false)
	var s = g.site
	for i in 8:
		await g.get_tree().physics_frame
		g.tick(DT)
	var npc: int = D.D.resident(id)
	if "--full-route" in OS.get_cmdline_user_args():
		if not await preload("res://tests/resident_walk.gd").request(g,id,false): return false
	else:
		D.stand(g,1,s.residents[npc].position+Vector3(.91,0,2.02))
		D.ask(g,id)
	if s.ticket!=id:
		print("FAIL no offer ",id," npc ",npc," pos ",g.players[0].position," near ",s.nearby_resident(0))
		return false
	for i in 27:
		await g.get_tree().physics_frame
		g.tick(DT)
	return await follow_case(g,id)

static func follow_case(g,id: int,practice:=false) -> bool:
	var s = g.street()
	var planners := [s.path,preload("res://village/itinerary.gd").new()]
	var gate := R.gate(id)
	var pos := [s.map_point(g.players[0].position),s.map_point(g.players[1].position)]
	var total := [0.,0.]
	var marker := pos.duplicate()
	var done := [false,false]
	var stopped := [0,0]
	var dodge := [0,0]
	var side := [Vector2.ZERO,Vector2.ZERO]
	var ahead_of := [Vector2.ZERO,Vector2.ZERO]
	var cross := [0,0]
	var detours := [0,0]
	var inside := [false,false]
	var dest := [Vector2.ZERO,Vector2.ZERO]
	for n in 26000:
		await g.get_tree().physics_frame
		for p in 2:
			if done[p]: continue
			var here: Vector2 = s.map_point(g.players[p].position)
			var distance := here.distance_to(pos[p])
			if distance>.56:
				print("FAIL stepped ",distance," m at ",here," from ",pos[p])
				return false
			total[p] += distance
			stopped[p] = stopped[p]+1 if distance<.012 else 0
			pos[p] = here
			var planner = planners[p]
			if not inside[p] and here.distance_to(gate)<14.:
				inside[p] = true
				dest[p] = gate+Vector2(.72 if p else -.72,-2.35)
			elif not inside[p] and (n%4==0 or here.distance_to(dest[p])<.44):
				planner.update(s,p)
				if n==0: print("route ",p," ",planner.route)
				dest[p] = planner.step
			var delta: Vector2 = dest[p]-here
			g.sprinting[p] = true
			g.motion[p] = (delta*2.1).limit_length()
			# A crossing car may brake and wait indefinitely for the same
			# pedestrian. Only step around a real mobile body, never a wall.
			if stopped[p]>=18 and dodge[p]<=0 and cross[p]<=0:
				var actor: CharacterBody3D = g.players[p]
				var ahead := KinematicCollision3D.new()
				var wish := Vector3(delta.x,0,delta.y).normalized()
				if actor.test_move(actor.global_transform.translated(Vector3.UP*.08),wish*.7,ahead,.001,true):
					var other = ahead.get_collider()
					if other is RoadUser or other==g.players[1-p]:
						var offset: Vector3 = actor.global_position-other.global_position
						var tangent := delta.normalized().orthogonal()
						side[p] = tangent if Vector2(offset.x,offset.z).dot(tangent)>=0. else -tangent
						var car: bool = other is RoadUser and other.kind==RoadUser.CAR
						dodge[p] = 27 if car else 11
						ahead_of[p] = delta.normalized()
						cross[p] = 44 if car else 11
						detours[p] += 1
			if dodge[p]>0:
				dodge[p] -= 1
				g.motion[p] = side[p]
			elif cross[p]>0:
				cross[p] -= 1
				g.motion[p] = ahead_of[p]
			if inside[p] and delta.length()<.28:
				done[p] = true
				g.sprinting[p] = false
				g.motion[p] = Vector2.ZERO
			elif n%300==299:
				if here.distance_to(marker[p])<2:
					for c in g.players[p].get_slide_collision_count():
						var hit = g.players[p].get_slide_collision(c)
						var collider = hit.get_collider()
						print("blocker ",collider," pos ",collider.global_position," parent ",collider.get_parent()," mask ",collider.collision_layer," norm ",hit.get_normal())
					print("FAIL stuck ",id," player ",p," from ",here," to ",dest[p]," at ",n," job ",g.job," hit ",g.hit[p]," detours ",detours," path ",planner.route)
					return false
				marker[p] = here
		if practice:
			g.life.tick(DT)
			g.calendar.run(g,DT)
		g.tick(DT)
		if practice: g.shifts.advance(g,DT)
		if n%60==0: g.animate(DT)
		if done[0] and done[1]:
			for p in 2:
				g.motion[p] = Vector2.ZERO
				g.sprinting[p] = false
			for i in 19:
				await g.get_tree().physics_frame
				g.tick(DT)
			print("WALKED ",id," total ",total," dodges ",detours," frames ",n," scene ",g.job," actors ",g.players[0].position," ",g.players[1].position)
			return g.job==id and g.street_plot and g.parked_town==s and not g.on_road(0) and not g.on_road(1) and g.visit.incoming_cars.is_empty() and not g.finished and not g.seat.has(true)
	return false
