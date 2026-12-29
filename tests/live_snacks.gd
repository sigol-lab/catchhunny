extends RefCounted
## Log only kitchen counters, never room codes, photos or account fields.
var previous := []
func step(g,_dt: float) -> bool:
	var c = g.life.snacks
	var h = g.life.haul
	var state := [g.step_id,c.rev(),c.last_serial,c.token,int(c.flight>=0.),int(c.ready()),h.grip[1]]
	if state!=previous:
		previous = state
		print("Receipt 46 kitchen role ",g.my," at ",roundi(g.marker*1000)," stage/rev/local/token/flip/made/grip ",state," seq ",g.life.request_id,"/",g.life.last_request[1])
	if g.marker>38.: g.fail("snacks "+str([c.sheet(),h.grip,c.token,c.flight,c.here(1),g.book.data.cash]))
	match g.step_id:
		0:
			if not g.my: g.set_actor(1,c.vendor(0)+Vector2(0,1.54))
			g.step_id = 1
		1:
			if g.my:
				if not c.resident(1,c.vendor(0)): return false
				c.request("hire/0/0")
				c.request("hire/0/0")
			g.step_id = 2
		2:
			if c.rev()<1 or not c.cart() or g.book.data.cash!=100: return false
			if not g.my:
				# Stage a portable bakery at the old tea-house rental point.
				# Darae offers an unrelated tank delivery at the same spot.
				var old_spot: Vector2 = c.vendor(1)+Vector2(2.49,1.13)
				var cart: RigidBody3D = c.cart()
				cart.transform = Transform3D(Basis.IDENTITY,c.world(old_spot,.561))
				cart.linear_velocity = Vector3.ZERO
				cart.angular_velocity = Vector3.ZERO
				cart.reset_physics_interpolation()
				g.set_actor(1,old_spot+Vector2(.27,1.23))
				g.players[1].rotation.y = PI
				g.set_actor(0,c.flat(c.cart().position)+Vector2(-1.26,.51))
				c.request("open/1/1")
			g.step_id = 3
		3:
			if not c.opened() or not c.dish() or not c.here_cart(1): return false
			if g.my:
				print("Receipt 46 kitchen input ",c.local_action(1,"grab")," distance ",c.here(1).distance_to(c.flat(c.cart().position)))
				var heir = g.life.heirloom
				if not heir.resident(1,heir.flat(heir.patron(2))) or not g.life.at_kitchen(): return false
				if not g.talk_here(): g.fail("guest pan")
			g.step_id = 4
		4:
			if not c.ready() or not c.dish() or h.units[53].look!=1: return false
			if g.my:
				if h.locate(1,1.96)!=53: return false
				if not g.talk_here(): g.fail("guest take")
			g.step_id = 5
		5:
			if h.grip[1]!=53: return false
			if not g.my:
				g.set_actor(1,c.counter()+Vector2(0,1.05))
			elif c.near(1,c.counter(),2.51):
				c.request(c.serve_key())
				c.request(c.serve_key())
			else: return false
			g.step_id = 6
		6:
			if c.sheet().served!=1 or g.book.data.cash!=145 or h.grip[1]>=0: return false
			if c.sheet().fans!=1 or c.sheet().left!=2 or c.ready(): g.fail("duplicate meal")
			if g.life.heirloom.task()!=-1 or h.body(50): g.fail("cooking accepted a tank delivery")
			print("Receipt 46 role ",g.my," chef ",c.sheet().served," remaining ",c.sheet().left)
			return true
	return false
