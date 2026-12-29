extends RefCounted
var count := 0
var measure_ticks := 198
var seat_lag := .0
var luggage := .0
var sway := .0
var initial_sway := .0
var go := false
var prep := false

func at(g,c,p: int,v: Vector3):
	var a: Vector3 = c.deck.transform*v
	g.set_actor(p,c.flat(a))
	g.players[p].position.y = a.y+.095
	g.players[p].rotation.y = c.deck.rotation.y

func seating(g,dt: float) -> bool:
	var c = g.life.carriage
	var r = g.life.rail
	var h = g.life.haul
	var other: bool = g.my>0
	if g.round_stage==10 and g.marker>10. and (not c.active() or c.sheet().bag!=2):
		g.fail("missing full book "+str([g.life.accepted,c.active(),c.sheet(),g.life.journey.sheet(),c.tickets]))
		return false
	if g.book.data.cash!=130 or not g.life.help.done(): return false
	if g.marker>43.:
		g.fail("cabin "+str([r.pack(),c.sheet(),c.pack(),c.where(0),c.where(1),c.here(1),count,seat_lag,luggage]))
		return false
	match g.round_stage:
		2:
			if not other and not r.ready():
				for v in [[2,0],[2,1],[0,0],[0,1],[1,1],[1,0]]: r.finish(0,v[0],v[1])
			if not c.active(): return false
			if not other:
				at(g,c,0,Vector3(.0,.0,-3.26))
				at(g,c,1,Vector3(.0,.0,3.51))
				c.request("case/0")
				c.request("plan/1/-1/2/120/180/1/1")
				if not c.bag(): g.fail("no case"); return false
				c.bag().global_position = c.deck.to_global(c.Art.STOW+Vector3.UP*.608)
				h.latch(55,63)
				h.publish()
				g.life.intercept("ride")
			g.round_stage = 3
		3:
			if not c.active() or not c.bag() or h.units[55].rig!=63 or c.sheet().bag!=2: return false
			if other and not prep:
				var token: String = c.local_action(1,"ride")
				if not token.begins_with("sit/") or not token.ends_with("/2"): return false
				c.request(token)
				c.request(token)
				prep = true
			if c.seats!=[0,2]: return false
			if not other: c.request("ring/"+str(r.stamp))
			g.round_stage = 4
		4:
			if other and r.running and r.speed>4.1:
				if c.seats!=[0,2] or c.sheet().rows.size()!=1: g.fail("initial driver")
				g.ok("exit driving train")
		10:
			if not c.active() or not c.bag() or c.sheet().bag!=2 or not r.running or g.marker<1.26: return false
			if c.pilot()>=0 or c.seats[0]!=0 or r.brake: g.fail("abandoned train "+str([r.pack(),c.pack()]))
			if not other: at(g,c,1,Vector3(.02,.0,-4.39))
			g.round_stage = 11
		11:
			if other and c.nearest_seat(1)==1:
				if not g.life.intercept("ride"): g.fail("no boarding action")
				g.round_stage = 12
			elif not other and c.seats==[0,1]: g.round_stage = 12
		12:
			if c.seats!=[0,1]: return false
			seat_lag = maxf(seat_lag,c.local_pos(1).distance_to(c.Art.SEAT[1]))
			luggage = maxf(luggage,c.deck.to_local(c.bag().global_position).distance_to(c.Art.STOW+Vector3.UP*.565))
			sway = maxf(sway,c.cabin.roll.length())
			count += 1
			# Preserve the original first 198 samples. The longer rendered
			# journey enters a curve. The straps can then swing up to .58.
			if count<=198: initial_sway = sway
			if count<measure_ticks: return false
			if seat_lag>.12 or luggage>.12 or initial_sway>.213 or sway>.581 or h.units[55].rig!=63 or c.sheet().rows!=[[2,120,180,1,1]] or not r.running:
				g.fail("moving deck "+str([count,seat_lag,luggage,initial_sway,sway,c.sheet(),r.pack()]))
			print("Receipt 49 role ",g.my," samples ",count," seat ",seat_lag," bag ",luggage," sway ",sway," m ",r.meters)
			return true
	return false
