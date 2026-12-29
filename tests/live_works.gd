extends RefCounted
## Rejoin, press a stale button on the original plan, brake and try to
## deploy a ramp twice. Only the host tests clearance in its physics world.
var settled := 0

func step(g,_dt: float) -> bool:
	var w = g.life.works
	if g.marker>32.: g.fail("invention "+str([w.site,w.sheet(),g.life.haul.grip]))
	match g.step_id:
		0:
			if g.my==0:
				g.set_actor(1,w.bench+Vector2(-.54,1.5))
				g.set_actor(0,w.bench+Vector2(1.09,-1.3))
			g.step_id = 1
		1:
			if g.my==1:
				if not w.bench_open(1): return false
				w.request("draw/0/0/30/"+w.encoding("둘이서"))
				w.request("draw/0/0/63/"+w.encoding("느린 답장"))
			g.step_id = 2
		2:
			if w.rev()<1: return false
			if w.sheet().plans[0]!=["둘이서",30]: g.fail("conflicting plans")
			if not g.my: w.request("build/1/0")
			g.step_id = 3
		3:
			if not w.cart() or w.active()<0: return false
			if not g.my:
				g.set_actor(1,w.flat(w.cart().position)+Vector2(-1.22,-.46))
				g.set_actor(0,w.flat(w.cart().position)+Vector2(0.,1.56))
			else:
				if not w.nearby(1) or not w.local_action(1,"ride").begins_with("lock/"): return false
				w.request("lock/2")
				w.request("lock/2")
			g.step_id = 4
		4:
			if not w.sheet().lock: return false
			if w.rev()!=3 or not w.cart() or w.cart().physics_material_override.friction<.98:
				g.fail("cart missing brake "+str([w.rev(),w.observed]))
			if not g.my:
				if not w.idle(): return false
				settled+=1
				if settled<18: return false
				if w.valid_open(): g.fail("forgot owner in deployment arc")
				w.request("wing/3")
				if w.opened() or w.rev()!=3: g.fail("unsafe extension")
				print("Receipt 43 blocked swing without consuming revision ",w.rev())
				g.set_actor(0,w.flat(w.cart().position)+Vector2(2.04,1.25))
				g.set_actor(1,w.flat(w.cart().position)+Vector2(-1.22,.86))
			g.step_id = 5
		5:
			if g.my:
				if not w.local_action(1,"ride").begins_with("wing/"): return false
				if not g.life.intercept("ride"): g.fail("guest hinge")
				w.request("wing/3")
				w.request("lock/2")
			g.step_id = 6
		6:
			if not w.opened() or not w.cart() or not is_instance_valid(w.wing_shape) or w.wing_shape.disabled: return false
			if w.rev()!=4 or not w.sheet().lock or w.wing_shape.position.z<1.2: g.fail("hinge after replay")
			print("Receipt 43 role ",g.my," saved cart ",w.sheet().plans," and deployed ramp ",w.wing_shape.position)
			return true
	return false
