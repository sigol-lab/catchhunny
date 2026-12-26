extends "res://tests/live_village.gd"
## Two separate processes. Stage the encounter once on the host, then
## actuate both vehicles only through player requests and movement packets.
const Rig = preload("res://jobs/rig.gd")
const D = preload("res://jobs/chassis.gd")
var high := 0.
var distance := 0.
var checked := false

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	if phase==16: return age>1.4-.74*p
	if g.job!=g.Job.TEST_YARD or not g.site or (p==1 and g.target.is_empty()): return false
	var car: Rig = g.site.rigs[Rig.MINI]
	var fork: Rig = g.site.rigs[Rig.FORK]
	if age>16:
		print("FAIL lift phase ",phase," player ",p," crew ",g.site.pilot_id," car ",car.position," mode ",car.dynamics.mode," fork ",fork.position," height ",fork.height," op ",fork.operating)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if p==0 and not sent:
				car.transform = Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO)
				fork.transform = Transform3D(Basis.IDENTITY,Vector3(0,0,2.65))
				for r in [car,fork]:
					r.update_gear()
					r.contacts.sync_guard()
					g.Space.place_vehicle(r)
				g.players[0].position = car.to_global(Vector3(1.83,.08,-.24))
				g.players[1].position = fork.to_global(Vector3(-1.76,.08,.09))
				sent = true
			if age>.6 and fork.position.distance_to(Vector3(0,0,2.65))<.12:
				send.call("ride")
				advance(1)
		1:
			if car.pilot==0 and fork.pilot==1:
				if p==1: send.call("strap")
				advance(2)
		2:
			if not fork.operating: return false
			if fork.height>.125:
				if p==1: g.motion[p] = Vector2.DOWN
			else: advance(3)
		3:
			if p==1 and fork.height<2.33: g.motion[p] = Vector2.UP
			if car.position.y>1.92 and fork.height>2.32 and car.dynamics.mode==D.FORKS and car.dynamics.owner_id==fork.machine_id:
				high = car.position.y
				if p==0: send.call("ride")
				advance(4)
		4:
			if age<.48: return false
			if car.pilot==0 and g.seat==[true,true] and fork.dynamics.load_id==car.machine_id:
				checked = true
				if p==1: send.call("strap")
				advance(5)
		5:
			if fork.operating and p==1: return false
			if fork.position.z<4.29:
				if p==1: g.motion[p] = Vector2.DOWN
			elif absf(fork.speed)<.03 and car.position.z>1. and car.dynamics.mode==D.FORKS:
				distance = car.position.z
				advance(6)
		6:
			if p==1 and not sent and age>.32:
				send.call("strap")
				sent = true
			if not fork.operating: return false
			if fork.height>.125 and p==1: g.motion[p] = Vector2.DOWN
			if car.position.y<.025 and car.dynamics.mode==D.ROAD and fork.height<.13:
				if p==0: send.call("ride")
				advance(7)
		7:
			if not g.seat[0] and car.pilot<0 and g.seat[1] and fork.dynamics.load_id<0 and checked:
				print("Lift confirmed ",p," height ",high," distance ",distance)
				advance(16)
	return false
