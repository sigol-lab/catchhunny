extends RefCounted
## Start from the actual spawn (or where the previous ticket was closed).
## The inviter visits the resident. The other person may reply remotely.
const Residents = preload("res://village/directory.gd")
const Route = preload("res://village/itinerary.gd")
const RoadUser = preload("res://village/road_body.gd")
const DT := 1./60.

static func request(g,id: int,again: bool) -> bool:
	var town = g.street()
	if not town or g.job!=41 or town.ticket>=0:
		print("FAIL no street ",id," current ",g.job)
		return false
	var first_actor := 1 if id==64 else id%2
	var who := 1-first_actor if again else first_actor
	var npc := Residents.resident(id)
	var anchor: Vector2 = Residents.FOLK[npc][2]
	town.goal = Residents.point(anchor)
	var actor: CharacterBody3D = g.players[who]
	var nav := Route.new()
	var first: Vector2 = town.map_point(actor.position)
	var last := first
	var marker := first
	var metres := 0.
	var peak := 0.
	var held := 0
	var pass_left := 0
	var pass_forward := 0
	var off := Vector2.ZERO
	var onward := Vector2.ZERO
	var dest := first
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.sprinting = [false,false]
	for tick in 28000:
		var here: Vector2 = town.map_point(actor.position)
		var delta := last.distance_to(here)
		last = here
		peak = maxf(peak,delta)
		metres += delta
		if peak>.56 or g.seat.has(true) or town.ticket>=0 or g.job!=41:
			print("FAIL unplanned journey ",id," peak ",peak," seats ",g.seat," ticket ",town.ticket)
			return false
		if town.nearby_resident(who)==npc:
			g.motion[who] = Vector2.ZERO
			g.sprinting[who] = false
			var live_position: Vector2 = town.map_point(town.residents[npc].global_position)
			var gap := here.distance_to(live_position)
			if (again and metres<1.) or gap>=Residents.TALK or metres+.002<first.distance_to(here):
				print("FAIL short approach ",id," via ",who," metres ",metres," from ",first," to ",anchor," npc ",live_position," player ",here," gap ",gap)
				return false
			g.decide(who,"vote%d"%id)
			if g.votes[who]!=id or g.votes[1-who]!=-1 or town.ticket!=-1:
				print("FAIL offer ",id," votes ",g.votes," at ",here," by ",who," site ",town.ticket)
				return false
			g.decide(1-who,"vote%d"%id)
			# supplied() is true immediately for jobs without a crate.
			# Verify that nothing was actually issued instead.
			if town.ticket!=id or town.issued.has(true) or not town.loan_models.is_empty() or town.transfers!=[-1,-1]:
				print("FAIL remote reply ",id," ticket ",town.ticket," votes ",g.votes," gear ",town.issued," loans ",town.loan_models)
				return false
			print("GREETED ",id," ",("return" if again else "start")," via ",who," npc ",npc," metres ",metres," frames ",tick," peak ",peak," start ",first," end ",here," npc ",live_position," gap ",gap)
			return true
		if tick%4==0 or here.distance_to(dest)<.4:
			nav.update(town,who)
			dest = nav.step if town.goal.is_finite() else anchor
		var move := (dest-here)*1.57
		held = held+1 if delta<.012 else 0
		if held>=15 and pass_left==0 and pass_forward==0:
			var test := KinematicCollision3D.new()
			var direction := Vector3(move.x,0,move.y).normalized()
			if actor.test_move(actor.global_transform.translated(Vector3.UP*.072),direction*.67,test,.001,true):
				var obstacle = test.get_collider()
				var offset: Vector3 = actor.global_position-obstacle.global_position
				var direction_side := move.normalized().orthogonal()
				off = direction_side if direction_side.dot(Vector2(offset.x,offset.z))>=0 else -direction_side
				onward = move.normalized()
				var car: bool = obstacle is RoadUser and obstacle.kind==RoadUser.CAR
				pass_left = 28 if car else 13
				pass_forward = 44 if car else 11
		if pass_left:
			pass_left -= 1
			move = off
		elif pass_forward:
			pass_forward -= 1
			move = onward
		if tick%360==359:
			if marker.distance_to(here)<1.2:
				for i in actor.get_slide_collision_count():
					var blocker = actor.get_slide_collision(i).get_collider()
					print("blocked by ",blocker," at ",blocker.global_position)
				print("FAIL walk to neighbour ",id," return ",again," via ",who," at ",here," to ",dest," npc ",anchor," route ",nav.route)
				return false
			marker = here
		await g.get_tree().physics_frame
		g.motion[who] = move.limit_length()
		g.sprinting[who] = here.distance_to(anchor)>6.
		g.tick(DT)
		if tick%30==0: g.animate(DT)
	print("FAIL no approach ",id," via ",who," stopped at ",last," npc ",anchor)
	return false
