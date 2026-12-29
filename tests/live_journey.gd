extends RefCounted
var t := .0
var seen := false
var near_cross := false
var crossed := false
var error_m := 0.

func reach(g,c,p: int,z: float):
	var at: Vector3 = c.deck.transform*Vector3(0.,.0,z)
	g.set_actor(p,c.flat(at))
	g.players[p].position.y = at.y+.097
	g.players[p].rotation.y = c.deck.rotation.y

func approach(g,road:=false):
	# Long middle section covered separately, without skipping a single tick.
	var r = g.life.rail
	var c = g.life.carriage
	r.meters = r.path.crossing+35. if road else r.home_m(1-r.dock)-r.direction*5.2
	c.deck.jump(c.pose())
	for p in 2: c.fix_seat(p,true)
	g.life.haul.follow_decks()
	r.publish()
	c.publish()
	t = 0.

func step(g,dt: float) -> bool:
	var c = g.life.carriage
	var j = g.life.journey
	var r = g.life.rail
	var h = g.life.haul
	var peer: bool = g.my==1
	t += dt
	if g.marker>49.:
		g.fail("itinerary "+str([j.sheet(),r.pack(),c.pack(),h.grip,h.units.keys(),seen,error_m]))
		return false
	if c.active() and c.seats==[0,1] and r.running:
		for i in 2:
			error_m = maxf(error_m,c.local_pos(i).distance_to(c.Art.SEAT[i]))
	match g.step_id:
		0:
			if not peer and not r.ready():
				for a in [[1,1],[1,0],[2,0],[2,1],[0,0],[0,1]]: r.finish(0,a[0],a[1])
			if not c.active(): return false
			if not peer:
				reach(g,c,0,-3.22)
				reach(g,c,1,-4.36)
				j.request("name/0/"+j.encoding("둘만의 별빛"))
				g.life.intercept("ride")
			g.step_id = 1
		1:
			if j.rev()!=1 or not c.active() or c.seats[0]!=0: return false
			if peer:
				if c.nearest_seat(1)!=1: return false
				var token: String = c.local_action(1,"ride")
				for i in 2: c.request(token)
			g.step_id = 2
		2:
			if c.seats!=[0,1]: return false
			if peer:
				var token: String = c.local_action(1,"grab")
				for i in 2: c.request(token)
			g.step_id = 3
			t = 0.
		3:
			if not seen and j.running() and j.sheet().mode==0 and r.speed>1.42:
				seen = true
				if j.patron()!="시계공 토리" or c.seats!=[0,1]: g.fail("first travellers")
			if not seen: return false
			if not peer:
				if t<4.2: return false
				approach(g)
			g.step_id = 4
		4:
			if j.rev()!=3 or r.running or r.dock!=1 or c.sheet().at!=1: return false
			if j.sheet().ticket!="둘만의 별빛" or j.sheet().trips!=[1,0,0,0] or j.sheet().first<0: g.fail("first ticket")
			if peer:
				j.request("choose/3/3")
				j.request("choose/3/2")
			g.step_id = 5
		5:
			if j.rev()!=4: return false
			if j.sheet().mode!=3: g.fail("choice")
			# The guest confirms the remote menu before ringing. If the host
			# launches in the same tick the next snapshot may already be v5.
			if peer: g.life.intercept("grab")
			g.step_id = 6
			t = 0.
		6:
			if not j.postal() or not j.mail(): return false
			if not peer:
				if not c.strap(56): g.fail("strap area"); return false
				h.latch(56,63)
				h.publish()
			g.step_id = 7
		7:
			if not j.postal() or not j.mail() or h.units[56].rig!=63: return false
			# Travel through the actual return crossing instead of skipping
			# past it. The rear bench reaches the road sensor first.
			if not peer and not near_cross:
				if t<4.55: return false
				approach(g,true)
			var gap: float = r.meters-r.path.crossing
			if gap<36. and gap>15.: near_cross = true
			if not near_cross or gap> -9.: return false
			if c.seats!=[0,1] or r.obstructed or r.speed<4.: g.fail("return crossing")
			if peer:
				g.mark(Vector2(-616,-1006))
			else:
				if g.life.cursor[1]!=Vector2(-616,-1006): return false
				approach(g)
			crossed = true
			g.step_id = 8
		8:
			if j.rev()!=6 or r.running or r.dock or c.sheet().at or j.mail() or g.book.data.cash!=365: return false
			if not peer: j.finish()
			if not crossed or j.sheet().ticket!="둘만의 별빛" or j.sheet().trips!=[1,0,0,1] or g.book.data.rows.size()!=2 or error_m>.12:
				g.fail("ticket or seat error "+str([j.sheet(),error_m]))
			print("Receipt 50 role ",g.my," first ",j.sheet().ticket," trips ",j.sheet().trips," seat ",error_m," reverse crossing ",crossed)
			return true
	return false
