extends "res://tests/live_winch.gd"
## The rear-facing car is occupied. The guest must keep both axles on
## the tray, lock, turn, stop, release by gravity and exit on both screens.
var ramp := false
var travel := 0.
var end := false

func step(g,p: int,dt: float,send: Callable) -> bool:
	if phase<4: return super.step(g,p,dt,send)
	age += dt
	g.motion[p] = Vector2.ZERO
	g.acting[p] = false
	if phase==16: return age>2.25-1.2*p
	if g.job!=g.Job.TEST_YARD or not g.site or (p==1 and g.target.is_empty()): return false
	var car: Rig = g.site.rigs[Rig.MINI]
	var tug: Rig = g.site.rigs[Rig.TOW]
	if age>17.:
		print("FAIL tray pilot ",p," phase ",phase," crew ",g.site.pilot_id," car ",car.position," tow ",tug.position," reach ",tug.reach," speed ",tug.speed," op ",tug.operating," height ",tug.height," ids ",car.dynamics.owner_id," ",tug.dynamics.load_id," brake ",tug.magnetic," seats ",g.seat)
		g.get_tree().quit(1)
		return false
	match phase:
		4:
			peak = maxf(peak,tug.dynamics.strain)
			if p==1: g.acting[p] = true
			if tug.attached and car.dynamics.owner_id==Rig.TOW and car.dynamics.mode==car.dynamics.BED and car.position.y>.06:
				ramp = true
				advance(5)
		5:
			if p==1 and tug.reach>.02: g.acting[p] = true
			if tug.attached and tug.reach<=.02 and car.position.y>.7:
				if p==1 and age>.38 and not sent:
					send.call("strap")
					sent = true
				if not tug.operating and tug.height==0.: advance(6)
		6:
			if p==1 and tug.position.z> -5.7: g.motion[p] = Vector2(.23,-.66)
			if tug.position.z<=-5.7 and absf(tug.speed)<.14 and car.position.y>.54 and tug.dynamics.load_id==0:
				travel = -tug.position.z-4.
				advance(7)
		7:
			if age>.83 and p==1 and not sent:
				send.call("strap")
				sent = true
			if tug.height==1. and tug.operating: advance(8)
		8:
			if age>.7 and p==1 and not sent:
				send.call("punch")
				sent = true
			if tug.magnetic and tug.reach>.28: advance(9)
		9:
			if not tug.attached and car.dynamics.mode==car.dynamics.ROAD and car.position.y<.035 and car.dynamics.tow_owner<0 and tug.dynamics.tow_id<0:
				end = true
				advance(10)
		10:
			if age>1.18 and absf(car.speed)<.14 and absf(tug.speed)<.14 and not sent:
				send.call("ride")
				sent = true
			if not g.seat.has(true) and not tug.broken and not car.broken and ramp and hooked and end:
				print("Deck driver ",p," travelled ",travel," peak ",peak," release ",car.position)
				advance(16)
	return false
