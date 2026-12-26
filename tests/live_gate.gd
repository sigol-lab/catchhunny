extends "res://tests/live_village.gd"
## Two PCs. Stage the driveway only, then the guest operates the lift and
## drives across the door with the other player inside a public mini.
const Rig = preload("res://jobs/rig.gd")
const D = preload("res://jobs/chassis.gd")
const BAY := 8
const MINI := 3
const JOB := 14
var crossed := false
var carried := false

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	if phase==16: return age>1.68-.84*p
	var s = g.street()
	if not s or s.rigs.size()<=BAY or (p and g.target.is_empty()): return false
	var car: Rig = s.rigs[MINI]
	var fork: Rig = s.rigs[BAY]
	var loaded := car.dynamics.mode==D.FORKS and car.dynamics.owner_id==BAY and fork.dynamics.load_id==MINI
	var gates: bool = g.street_plot and g.job==JOB and s.ticket==JOB
	var z: float = fork.position.z-s.gate().z if s.ticket==JOB else INF
	if age>20.:
		print("FAIL gate ",p," phase ",phase," job ",g.job," street ",s.ticket," fork ",fork.position," deck ",fork.height," driver ",fork.pilot," op ",fork.operating," load ",fork.dynamics.load_id," mode ",car.dynamics.mode," car ",car.position," driver ",car.pilot," transfer ",s.transfers," seats ",g.seat)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if returning:
				if gates and loaded and car.pilot==0 and fork.pilot==1 and g.seat==[true,true] and car.position.y>1.6 and age>.35:
					carried = true
					print("PASS 2PC returned to occupied lift ",z," m")
					advance(5)
				return false
			if p==0 and not sent and g.job==g.Job.VILLAGE:
				s.assign(JOB)
				var pos: Vector3 = s.gate()+Vector3(1.8,0,16.)
				car.transform = Transform3D(Basis(Vector3.UP,PI*.5),pos+Vector3.FORWARD*2.65)
				fork.transform = Transform3D(Basis.IDENTITY,pos)
				for r in [car,fork]:
					r.update_gear()
					r.contacts.sync_guard()
					g.Space.place_vehicle(r)
				g.players[0].position = car.to_global(Vector3(1.86,.08,-.29))
				g.players[1].position = fork.to_global(Vector3(-1.76,.08,.09))
				sent = true
			if age>.6 and s.ticket==JOB and absf(z-16.)<.1:
				send.call("ride")
				advance(1)
		1:
			if car.pilot==0 and fork.pilot==1:
				if p: send.call("strap")
				advance(2)
		2:
			if not fork.operating: return false
			if fork.height>.125:
				if p: g.motion[p] = Vector2.DOWN
			else: advance(3)
		3:
			if p and fork.height<2.33: g.motion[p] = Vector2.UP
			if car.position.y>1.91 and fork.height>2.32 and loaded:
				if p==0: send.call("ride")
				advance(4)
		4:
			if age>.65 and loaded and car.pilot==0 and g.seat==[true,true]:
				carried = true
				if p: send.call("strap")
				advance(5)
		5:
			if not loaded or fork.operating: return false
			if gates and p and rejoin and not returning and z<1.:
				print("PASS 2PC leave with occupied lift ",z," m")
				advance(16)
				return false
			if z> -4.7:
				if p: g.motion[p] = Vector2(0,-.72)
			elif gates and absf(fork.speed)<.05 and car.position.y>1.6 and s.working.is_empty() and g.seat==[true,true]:
				crossed = true
				print("Lift through active lot ",p," z ",z," height ",car.position.y)
				advance(6)
		6:
			if p and not sent and age>.72:
				send.call("strap")
				sent = true
			if not fork.operating: return false
			if fork.height>.125 and p: g.motion[p] = Vector2.DOWN
			if car.position.y<.025 and car.dynamics.mode==D.ROAD and fork.height<.13 and fork.dynamics.load_id<0:
				if p==0: send.call("ride")
				advance(7)
		7:
			if not g.seat[0] and car.pilot<0 and g.seat[1] and crossed and carried:
				if p: send.call("strap")
				advance(8)
		8:
			if not s.working.has(BAY):
				if p and not fork.operating: g.motion[p] = Vector2(0,.65)
				return false
			var active: Rig = s.working[BAY]
			if active.pilot==1 and g.mounted_body(1)==active and not fork.available and fork.contacts.guard.collision_layer==0 and active.contacts.guard.collision_layer!=0:
				advance(9)
		9:
			var active: Rig = s.working[BAY]
			if p and active.pilot==1 and not sent and absf(active.speed)<.05 and age>.7:
				send.call("ride")
				sent = true
			if not g.seat.has(true) and active.pilot<0 and g.visit.incoming_cars.size()==1 and not g.finished:
				print("PASS 2PC lift through gate, release and single guard ",p)
				advance(16)
	return false
