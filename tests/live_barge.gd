extends RefCounted
var cargo_peak := .0
var passenger_peak := .0
var count := 0
var origin := Vector3.ZERO
var missed := 0
var first := true
func step(g,dt: float) -> bool:
	var b = g.life.barge
	var h = g.life.haul
	var other: bool = g.my==1
	if g.marker>51.:
		g.fail("barge "+str([b.pack(),b.point0,b.received,b.where(1),g.motion[0],count]))
		return false
	match g.step_id:
		0:
			if not other:
				g.set_actor(0,b.office(0)+Vector2(.0,-1.15))
				g.players[0].position.y = .69
				b.request("order/0/0")
			g.step_id = 1
		1:
			if b.job()!=0 or not b.object(): return false
			if not other:
				var box: RigidBody3D = b.object()
				box.position = b.deck.transform*Vector3(.714,.66,.781)
				h.latch(54,62)
				g.set_actor(1,b.address(b.Art.HELM)+Vector2(-.92,0))
				g.set_actor(0,b.address(Vector3(1.285,0,-.413)))
				for p in 2: g.players[p].position.y = .689
				h.publish()
			g.step_id = 2
		2:
			if not b.boat or h.units[54].rig!=62: return false
			if other:
				var token: String = b.local_action(1,"ride")
				if not token.begins_with("pilot"): return false
				b.request(token)
				b.request(token)
			g.step_id = 3
		3:
			if b.pilot!=1: return false
			if other: g.life.intercept("ride")
			g.step_id = 4
		4:
			if b.pilot!=-1: return false
			if other:
				g.mark(Vector2(777,-182))
			else:
				if g.life.cursor[1]!=Vector2(777,-182): return false
				g.set_actor(0,b.address(b.Art.HELM)+Vector2(-1.,0))
				g.set_actor(1,b.address(Vector3(-.9,.0,-1.43)))
				for p in 2: g.players[p].position.y = .696
				if not g.life.intercept("ride") or not g.life.intercept("strap"): g.fail("captain")
			g.step_id = 5
		5:
			# The last movement frame and the anchor may arrive in the
			# same batch. The guest still has to see the entire crossing.
			if b.pilot!=0 and not (other and count>=60 and b.anchor): return false
			if not other: g.motion[0] = Vector2(0,-1)
			if b.point0.x<778.: return false
			var pos: Vector3 = b.deck.to_local(g.players[1].global_position)
			if first:
				origin = pos
				first = false
			if b.point0.x<803. and b.point0.x>782.:
				count += 1
				var gap: float = pos.distance_to(origin)
				passenger_peak = maxf(passenger_peak,gap)
				if gap>.27: missed += 1
				var load_pos: Vector3 = b.deck.to_local(b.object().global_position)
				cargo_peak = maxf(cargo_peak,load_pos.distance_to(Vector3(.71,.602,.78)))
			if b.point0.x<806.: return false
			if not other:
				g.motion[0] = Vector2.ZERO
				g.life.intercept("ride")
			g.step_id = 6
		6:
			if b.pilot>=0 or not b.anchor or b.velocity.length()>.14: return false
			print("Receipt 47 role ",g.my," load ",cargo_peak," guest ",passenger_peak," samples ",count," missed ",missed," local ",origin," W ",g.life.packed_at)
			if missed>4 or count<60 or cargo_peak>.12 or origin.length()>3.55 or h.units[54].rig!=62: g.fail("deck drift")
			return true
	return false
