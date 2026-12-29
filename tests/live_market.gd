extends "res://tests/live_journey.gd"
## A new client returns, rides the first trip, orders market service, then
## walks both ways using guest input reports while the train changes height.
var visits := 0
var start_m := .0
var stale := ""
var came_back := false
var nearest := 99.
var farthest := -99.

func aisle(g,c,towards: float,boost: float):
	var z: float = c.local_pos(1).z
	var error := towards-z
	var thrust := signf(error)*minf(boost,absf(error)*.287)
	if absf(error)<.17: thrust = .0
	g.motion[1] = c.flat(c.deck.basis*Vector3(.0,.0,thrust))

func step(g,dt: float) -> bool:
	if g.step_id<4: return super.step(g,dt)
	var c = g.life.carriage
	var j = g.life.journey
	var r = g.life.rail
	var h = g.life.haul
	var peer: bool = g.my==1
	if g.marker>54. or not c.active():
		g.fail("market "+str([j.sheet(),r.pack(),c.pack(),h.grip,c.local_pos(1),visits,nearest,farthest,came_back]))
		return false
	t += dt
	if j.selling() and h.grip[1]==57:
		visits += 1
		var pos: Vector3 = c.local_pos(1)
		nearest = minf(nearest,pos.z)
		farthest = maxf(farthest,pos.z)
		if not c.aboard(1) or c.seats[0]!=0: g.fail("dropped off the moving saloon")
	match g.step_id:
		4:
			if j.rev()!=3 or r.running or r.dock!=1: return false
			if peer:
				j.request("choose/3/2")
				j.request("choose/3/3")
			g.step_id = 5
		5:
			if j.rev()!=4: return false
			if j.sheet().mode!=2: g.fail("duplicate choice")
			if peer: g.life.intercept("grab")
			g.step_id = 6
		6:
			if not j.selling() or r.speed<3.62: return false
			if peer:
				var leave: String = c.local_action(1,"ride")
				c.request(leave)
				c.request(leave)
			start_m = r.meters
			g.step_id = 7
		7:
			if not j.at_counter(1) or c.sitting(1): return false
			if peer:
				var take0: String = j.local_action(1,"grab")
				if not take0.begins_with("take/"): return false
				stale = take0
				g.life.intercept("grab")
				j.request(take0)
			g.step_id = 8
		8:
			if not j.food() or h.grip[1]!=57: return false
			if peer: j.request("sell/%d/0"%j.rev())
			t = .0
			g.step_id = 9
		9:
			if t<1.47: return false
			if not j.food() or j.sheet().served!=0 or g.book.data.cash!=130: g.fail("sold at kitchen")
			g.step_id = 10
		10:
			if peer:
				if c.local_pos(1).z<2.95:
					aisle(g,c,3.61,.86)
					return false
				g.motion[1] = Vector2.ZERO
				if not j.at_guest(1): return false
				var item: String = j.hand(1,"ride")
				if not item.begins_with("sell/"): return false
				g.life.intercept("ride")
				j.request(item)
				j.request(stale)
			g.step_id = 11
		11:
			if j.sheet().served!=1 or g.book.data.cash!=175 or j.food() or h.grip[1]!=-1: return false
			if not j.selling() or j.meal()!=1 or g.book.data.rows.size()!=2 or visits<48 or farthest-nearest<6.:
				g.fail("one paid crossing "+str([visits,nearest,farthest,g.book.data.cash]))
				return false
			g.step_id = 12
		12:
			if peer:
				if c.local_pos(1).z> -3.86:
					aisle(g,c,-4.6,.92)
					return false
				g.motion[1] = Vector2.ZERO
				if c.nearest_seat(1)!=1: return false
				if not g.life.intercept("ride"): g.fail("sit again")
			g.step_id = 13
		13:
			if c.seats!=[0,1]: return false
			came_back = true
			if peer:
				# A distant confirmation is a map route, not a local hand signal.
				g.life.ask("pin/route/-2464/-4024")
			else:
				if g.life.cursor[1]!=Vector2(-616,-1006): return false
				if absf(r.meters-start_m)<21.: g.fail("no motion")
				approach(g)
			g.step_id = 14
		14:
			if r.running or r.dock or j.sheet().trips!=[1,0,1,0]: return false
			if not came_back or g.book.data.cash!=175 or j.food() or j.sheet().ticket!="둘만의 별빛" or c.seats!=[0,1]:
				g.fail("unexpected arrival")
				return false
			print("Receipt 50sale role ",g.my," samples ",visits," span ",farthest-nearest," sale ",g.book.data.cash," seat ",c.seats)
			return true
	return false
