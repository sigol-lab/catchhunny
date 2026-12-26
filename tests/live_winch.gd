extends "res://tests/live_village.gd"
## The guest tows, the host selects neutral in the rear-facing mini.
const Rig = preload("res://jobs/rig.gd")
var peak := 0.
var closest := 0.
var hooked := false

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	g.acting[p] = false
	if phase==16: return age>2.0-1.2*p
	if g.job!=g.Job.TEST_YARD or not g.site or (p==1 and g.target.is_empty()): return false
	var car: Rig = g.site.rigs[Rig.MINI]
	var tug: Rig = g.site.rigs[Rig.TOW]
	if age>17.:
		print("FAIL winch pilot ",p," phase ",phase," crew ",g.site.pilot_id," car ",car.position," tow ",tug.position," reach ",tug.reach," speed ",car.speed," op ",tug.operating," ids ",car.dynamics.tow_owner," ",tug.dynamics.tow_id)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if p==0 and not sent:
				tug.transform = Transform3D(Basis.IDENTITY,Vector3(0,0,-4))
				car.transform = Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,4))
				for r in [car,tug]:
					r.update_gear()
					r.contacts.sync_guard()
					g.Space.place_vehicle(r)
				g.players[0].position = car.to_global(Vector3(1.85,.08,-.24))
				g.players[1].position = tug.to_global(Vector3(-2.16,.08,-2.03))
				sent = true
			if age>.7 and absf(tug.position.z+4.)<.1:
				send.call("ride")
				advance(1)
		1:
			if car.pilot==0 and tug.pilot==1:
				if p==1: send.call("strap")
				else: send.call("dash/%d/0/1/n"%g.round_id)
				advance(2)
		2:
			if tug.operating and car.controls_cab.gear==car.controls_cab.NEUTRAL:
				if p==1 and tug.reach<3.67: g.motion[p] = Vector2(0,.52)
				if tug.reach>=3.67: advance(3)
		3:
			if age>1.06 and p==1 and not sent:
				send.call("grab")
				sent = true
			if tug.dynamics.tow_id==0 and tug.dynamics.tow_rear and car.dynamics.tow_owner==Rig.TOW:
				hooked = true
				advance(4)
		4:
			peak = maxf(peak,tug.dynamics.strain)
			if p==1 and tug.reach>3.04: g.acting[p] = true
			if car.position.z<3.61 and tug.reach<3.05: advance(5)
		5:
			if age>.81 and p==1 and not sent:
				send.call("strap")
				sent = true
			if not tug.operating and car.dynamics.tow_owner==Rig.TOW: advance(6)
		6:
			if tug.position.z> -5.59 and p==1: g.motion[p] = Vector2(0,-.42)
			if tug.position.z<=-5.59 and car.position.z<2.1 and absf(tug.speed)<.2 and tug.dynamics.tow_id==0:
				closest = car.position.z
				advance(7)
		7:
			if age>.89 and p==1 and not sent:
				send.call("punch")
				sent = true
			if tug.dynamics.tow_id<0 and car.dynamics.tow_owner<0 and not tug.broken and hooked: advance(8)
		8:
			if age>.62 and absf(car.speed)<.14 and absf(tug.speed)<.14 and not sent:
				send.call("ride")
				sent = true
			if not g.seat.has(true) and tug.broken==0 and car.broken==0:
				print("Winch driver ",p," peak ",peak," final ",car.position," pull ",4.-closest)
				advance(16)
	return false
