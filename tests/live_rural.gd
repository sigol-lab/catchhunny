extends "res://tests/live_village.gd"
## Guest asks for emergency fuel outside the former coordinate range, then
## drives a loaded pickup on a real slope with the host as passenger.
const B = preload("res://village/backroads.gd")
const START := Vector2(-1820,-642)
var high := -INF
var low := INF
var driven := 0
var ready_since := -1.

func step(g,p: int,dt: float,send: Callable) -> bool:
	g.motion[p] = Vector2.ZERO
	age += dt
	if phase==16:
		return age>1.93-.87*p
	if g.job!=g.Job.VILLAGE or not g.site or (p==1 and g.target.is_empty()):
		return false
	var s = g.site
	var car = s.rigs[2]
	var cab = car.controls_cab
	var pos: Vector2 = s.map_point(car.position)
	if age>24:
		print("FAIL rural ",phase," side ",p," car ",car.position," pilot ",car.pilot," fuel ",cab.fuel," goal ",s.goal," seat ",g.seat," here ",g.players[p].position," span ",high-low)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			# Stage the truck after the guest is already looking for it.
			if age<(.59 if p else 1.24):
				return false
			if p==0 and g.book.path.get_file().begins_with("test_"):
				car.transform = B.ground_pose(START,PI)
				car.target_pose = car.transform
				car.force_update_transform()
				cab.fuel = 0.
				cab.ignition = false
				s.mount_item(car,0,0)
				s.settling.clear()
				s.cargo_tick(dt)
				for i in 2:
					g.players[i].position = g.step_out(car.to_global(Vector3((2*i-1)*1.886,0.,-.3)))
					g.players[i].force_update_transform()
			advance(1)
		1:
			# Each side must see the actual empty cab before the guest
			# requests fuel. Time spent waiting for the other PC to load
			# is not time spent looking at the empty truck.
			if pos.distance_to(START)>=.05 or g.cockpit(p)!=cab or cab.fuel>.01:
				ready_since = -1.
				return false
			if ready_since<0.:
				ready_since = age
				print("Rural empty side ",p," fuel ",cab.fuel," distance ",pos.distance_to(START))
			if p:
				if age-ready_since<.4: return false
				send.call("dash/%d/2/0/rescue"%g.round_id)
			advance(2)
		2:
			if cab.fuel>.66 and cab.fuel<2.0 and (not p or s.goal.x< -1700):
				print("Rural reserve side ",p," fuel ",cab.fuel," map ",s.goal)
				if p:
					send.call("ride")
				advance(3)
		3:
			if car.pilot==1:
				if not p:
					send.call("ride")
				advance(4)
		4:
			if g.seat==[true,true] and car.rider==0 and car.pilot==1:
				print("Rural shared side ",p," pilot ",car.pilot," rider ",car.rider)
				if p:
					send.call("dash/%d/2/1/start"%g.round_id)
				advance(5)
		5:
			if cab.running():
				advance(6)
		6:
			if p and pos.y< -570.:
				g.motion[1] = Vector2(0,-.62)
			var valid: bool = absf(car.position.y-B.elevation(pos))<.17 and s.state[0]==s.CARGO
			if valid and g.seat==[true,true] and s.goods[0].position.distance_to(s.slot_pose(car,0,0).origin)<.24:
				high = maxf(high,car.position.y)
				low = minf(low,car.position.y)
				if absf(car.speed)>3.2:
					driven += 1
			if pos.y> -571. and absf(car.speed)<.21 and driven>30 and high-low>1.0 and cab.fuel>.04:
				print("Verified remote relief ",high-low," m, samples ",driven," reserve ",cab.fuel)
				advance(16)
	return false
