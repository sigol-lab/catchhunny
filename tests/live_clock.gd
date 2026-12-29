extends RefCounted
func step(g,_dt: float) -> bool:
	var h = g.life.heirloom
	var b: RigidBody3D = g.life.haul.body(h.K)
	if g.marker>32.: g.fail("clock "+str([h.sheet(),g.life.haul.grip,h.fault,h.safe_time]))
	match g.step_id:
		0:
			if g.my==0:
				g.set_actor(1,h.flat(h.patron(0))+Vector2(.0,-.97))
			g.step_id = 1
		1:
			if g.my==1:
				if not h.resident(1,h.flat(h.patron(0))): return false
				h.request("order/0/0")
				h.request("order/0/0")
			g.step_id = 2
		2:
			if h.task()!=0 or not b: return false
			if g.my==0:
				g.set_actor(1,h.flat(b.position)+Vector2(0.,-1.1))
				g.players[1].rotation.y = .0
				g.set_actor(0,h.flat(b.position)+Vector2(1.89,.0))
				g.players[0].rotation.y = -PI*.5
				if not g.life.intercept("grab"): g.fail("first grip")
			elif g.life.haul.grip[0]==h.K and g.life.haul.locate(1,1.96)==h.K:
				if not g.life.intercept("grab"): g.fail("second grip")
			else: return false
			g.step_id = 3
		3:
			if g.life.haul.grip!=[h.K,h.K]: return false
			if g.my==1:
				var token: String = g.life.haul.local_action(1,"grab")
				g.life.haul.request(token)
				g.life.haul.request(token)
			g.step_id = 4
		4:
			if g.life.haul.grip[1]>=0: return false
			if g.my==0:
				g.life.haul.leave(0)
				b.transform = Transform3D(Basis.IDENTITY,h.goal(0))
				b.linear_velocity = Vector3.ZERO
				b.angular_velocity = Vector3.ZERO
				h.fault = true
				h.send(h.pack())
				g.set_actor(1,h.flat(h.goal(0))+Vector2(0,1.58))
				g.set_actor(0,h.flat(h.goal(0))+Vector2(1.9,0))
			elif h.fault and h.near_item(1):
				if not g.life.intercept("ride"): g.fail("guest clock key")
			else: return false
			g.step_id = 5
		5:
			if h.task()>=0 or b or g.book.data.cash!=740: return false
			print("Receipt 42 role ",g.my," clock ",h.sheet().runs," paid ",g.book.data.cash)
			return true
	return false
