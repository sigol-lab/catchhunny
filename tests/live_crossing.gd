extends RefCounted
## Test the pause on a real disconnect during the crossing. Only the setup
## places the test vehicle. Normal seat requests, host physics, voyage
## reports and the resumed process must bring both occupants ashore.
const I = preload("res://village/islet.gd")
const DECK := Vector2(770.,I.SEA)
const READY := DECK+Vector2(0.,5.)
const DOCK := Vector2(920.,I.SEA)
var max_slip := .0
var seat_lag := .0
var total := 0
var restarted := false

func seating(g,_dt: float) -> bool:
	if g.book.data.cash!=130 or not g.life.help.done(): return false
	var f = g.life.voyage.ferry
	var s = g.street()
	var r = s.rigs[2]
	if g.marker>39.:
		print("Crossing ",f.pack()," ",f.lead(1)," ",r.position," ",g.seat," ",r.pilot," ",r.rider," ",max_slip," ",seat_lag)
		g.fail("passenger timeout")
	if g.round_stage==2:
		if not g.my:
			r.transform = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(DECK.x,0.,DECK.y))
			r.force_update_transform()
			r.update_gear()
			g.set_actor(0,DECK-Vector2(0,1.82))
			g.set_actor(1,DECK+Vector2(0,1.82))
			g.mark(READY)
			g.marker = 0.
			g.round_stage = 3
		elif g.life.cursor[0]==READY and r.pilot==0 and f.lead(1).distance_to(DECK)<2.6:
			g.request("ride")
			g.marker = 0.
			g.round_stage = 3
	elif g.round_stage==3:
		if not g.my:
			if g.step_id==0 and g.marker>.67:
				g.request("ride")
				g.step_id = 1
			if r.pilot!=0 or r.rider!=1: return false
			if not g.life.intercept("grab"): g.fail("driver sail")
			g.round_stage = 4
		elif f.moving and f.clock>4.7 and r.rider==1:
			if f.manifest!=3 or not g.seat[1] or r.pilot!=0: g.fail("first cabin")
			g.ok("exit while sailing")
	elif g.round_stage==10:
		if not f.moving or f.clock<4. or r.rider!=1 or not g.seat[1] or g.marker<1.25: return false
		if f.clock>14. or f.manifest!=3 or r.pilot!=0 or f.id!=1: g.fail("restart ship clock")
		print("Crossing restart at ",f.clock," side ",g.my," ",r.position," ship ",f.x)
		restarted = true
		g.round_stage = 11
	elif g.round_stage==11:
		if r.rider!=1 or r.pilot!=0 or g.seat!=[true,true] or not restarted: g.fail("lost seat")
		if f.moving:
			if f.clock<16.5:
				total += 1
				seat_lag = maxf(seat_lag,g.players[1].global_position.distance_to(r.seat_frame(1).origin))
				max_slip = maxf(max_slip,absf(r.position.x-f.x))
			return false
		if f.dock!=1 or f.id!=2 or g.life.voyage.flags()!=1: return false
		if f.lead(1).distance_to(DOCK)>.76: return false
		print("Crossing peak deck error ",max_slip," seat ",seat_lag," samples ",total," role ",g.my)
		if total<48 or seat_lag>.432 or max_slip>.32: g.fail("drifting deck or seat")
		if g.my: g.request("ride")
		g.round_stage = 12
	elif g.round_stage==12:
		if r.rider!=-1 or g.seat[1]: return false
		if not g.my: g.request("ride")
		g.round_stage = 13
	elif g.round_stage==13:
		if g.seat.has(true) or r.pilot!=-1: return false
		if f.lead(1).distance_to(DOCK)>6. or f.lead(0).distance_to(DOCK)>6.: g.fail("wrong exit point")
		return true
	return false
