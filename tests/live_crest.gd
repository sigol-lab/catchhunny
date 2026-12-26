extends "res://tests/live_village.gd"
## Only the initial parking spot is staged. Guest drives, host rides.
## Both clients watch the same ground, flight, landing and final stop.
const START := Vector3(180.,0.,1001.)
var peak := 0.
var samples := 0
var airborne := false
var landed := false

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	g.sprinting[p] = false
	if phase==16: return age>2.32-1.12*p
	if g.job!=g.Job.VILLAGE or not g.site or (p and g.target.is_empty()): return false
	var r = g.site.rigs[3]
	if age>19.:
		print("FAIL crest phase ",phase," side ",p," pos ",r.position," seats ",g.seat," speed ",r.speed," peak ",peak," samples ",samples," mode ",r.dynamics.mode)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if p==0 and not sent and (g.book.memory_only or g.book.path.get_file().begins_with("test_")):
				var at := START
				at.y = g.floor_at(at)
				r.transform = Transform3D(Basis.IDENTITY,at)
				r.target_pose = r.transform
				r.update_gear()
				r.contacts.sync_guard()
				g.Space.place_vehicle(r)
				for i in 2:
					g.players[i].position = r.to_global(Vector3((1-i*2)*1.88,.08,-.24))
					g.players[i].force_update_transform()
				sent = true
			if age>.86 and absf(r.position.z-START.z)<.14 and r.position.y>7.:
				if p==1: send.call("ride")
				advance(1)
		1:
			if r.pilot==1:
				if p==0: send.call("ride")
				advance(2)
		2:
			if r.rider==0 and g.seat==[true,true]: advance(3)
		3:
			if p==1 and r.dynamics.mode==r.dynamics.ROAD:
				g.sprinting[p] = true
				g.motion[p] = Vector2.UP
			if r.dynamics.mode==r.dynamics.FLIGHT:
				airborne = true
				if p==0: send.call("ride")
				advance(4)
		4:
			if r.dynamics.mode==r.dynamics.FLIGHT:
				peak = maxf(peak,r.position.y-g.floor_at(r.position))
				samples += 1
				if p==1 and samples==4: send.call("recover")
			if r.dynamics.mode==r.dynamics.ROAD and samples>=4 and peak>.55 and g.seat==[true,true]:
				landed = true
				advance(5)
		5:
			if age>.7 and r.position.z<946. and absf(r.speed)<.12:
				if not sent:
					send.call("ride")
					sent = true
				if not g.seat.has(true):
					print("Crest ",p," peak ",peak," samples ",samples," stopped ",r.position)
					advance(16)
	return false
