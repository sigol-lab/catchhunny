extends RefCounted
## After the interruption at the river, the returning guest boards twice
## with the same observation, paddles, receives a gift, then leaves alone.
const HERE := Vector2(49.,491.)
const PART := Vector2(34.,478.)
const OK := Vector2(38.,487.)
var marker := .0
var time := .0

func step(g,dt: float) -> bool:
	var d = g.life.outings
	var gifts = g.life.together
	time += dt
	if g.marker>29.:
		print("dates ",d.control," ",d.stamp," ",d.here(0)," ",d.here(1)," ",gifts.pack())
		g.fail("boarding and present")
		return false
	if g.my==0:
		match g.step_id:
			0:
				if g.marker<.74: return false
				g.set_actor(0,HERE+Vector2(.61,.117))
				g.set_actor(1,HERE+Vector2(-.456,.323))
				if not g.life.intercept("grab") or d.control[0]!=d.KAYAK: g.fail("host missed kayak")
				g.mark(HERE)
				g.step_id = 1
			1:
				if d.control[1]!=d.KAYAK: return false
				if d.stamp[1]!=1: g.fail("two boardings")
				gifts.give(7)
				gifts.give(5)
				if gifts.parcel[1]!=7: g.fail("sealed gift overwritten")
				g.step_id = 2
			2:
				if not gifts.opened[1] or d.here(0).y>489.5: return false
				if d.here(0).distance_to(d.here(1))>1.7: g.fail("split kayak")
				g.mark(PART)
				g.step_id = 3
			3:
				if d.active(1) or g.life.cursor[1]!=OK: return false
				if not d.active(0) or g.players[1].collision_layer!=8 or g.seat.has(true): g.fail("guest left host stranded")
				g.life.intercept("ride")
				g.step_id = 4
			4:
				if not d.active(0): return true
	else:
		match g.step_id:
			0:
				if g.life.cursor[0]!=HERE or d.target(1)!=d.KAYAK or d.control[0]!=d.KAYAK: return false
				if not g.life.intercept("grab") or not g.life.intercept("grab"): g.fail("guest repeated tap")
				g.step_id = 1
			1:
				if gifts.parcel[1]!=7 or d.control[1]!=d.KAYAK: return false
				gifts.open_one(1,gifts.stamp[1])
				g.motion[1] = Vector2.UP
				g.life.intercept("grab")
				g.step_id = 2
			2:
				if g.life.cursor[0]!=PART or not gifts.opened[1] or d.here(1).y>490.: return false
				g.motion[1] = Vector2.ZERO
				g.life.intercept("ride")
				g.life.intercept("jump")
				g.step_id = 3
			3:
				if d.active(1) or d.stamp[1]!=2 or not d.active(0): return false
				g.mark(OK)
				g.step_id = 4
			4:
				if not d.active(0): return true
	return false
