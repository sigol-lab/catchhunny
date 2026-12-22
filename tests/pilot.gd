extends RefCounted
# Control playback uses the same walk, turn, grab and brake inputs as two players.
# No object transforms, cargo slots or progress counters are edited here.
var phase := 0
var age := 0.0
var towards := 0
var first_driver := 0
var test_shoulder := false
var solo_angle := 0.0
var pair_height := 0.0
var traced := -1
const WAYPOINTS := [Vector2(-2.05,-15.0),Vector2(-2.0,-22.6),Vector2(1.95,-29.0),
	Vector2(2.0,-33.4),Vector2(-1.85,-38.45),Vector2(-1.85,-43.0),
	Vector2(0.0,-51.7),Vector2.ZERO+Vector2(0,-59.1)]

func change(next: int):
	phase = next
	age = 0

func steer(g) -> Vector2:
	var truck: Node3D = g.truck
	var here := Vector2(truck.position.x,truck.position.z)
	var goal: Vector2 = WAYPOINTS[towards]
	var last := towards==WAYPOINTS.size()-1
	if last and g.job==10:
		goal.y = -70.7
	if not last and (here.distance_to(goal)<1.43 or here.y<goal.y):
		towards += 1
		goal = WAYPOINTS[towards]
	if last and (here.y-goal.y<maxf(0.23,g.speed*g.speed*(1.0+g.payload_kg()/535.0)/24.0) or here.y<goal.y):
		return Vector2.ZERO
	var heading := Vector3(goal.x-here.x,0,goal.y-here.y)
	var error := -truck.basis.z.signed_angle_to(-heading.normalized(),Vector3.UP)
	return Vector2(clampf(error*3.45,-1,1),-minf(0.66,heading.length()*0.19 if last else 0.66))

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	var body: Node3D = g.players[p]
	var pos := Vector2(body.position.x,body.position.z)
	var side: int = g.SIDES[p]
	var b: Node3D = g.loads[0]
	var at := Vector2(b.position.x,b.position.z)
	var ivy: bool = g.job==10
	if p==1 and ivy and (traced!=phase or int(age)!=int(age-dt)):
		print("Partner ",phase," at ",pos," dividers ",g.route.screens.shift(0)," ",g.route.screens.shift(3)," hand ",g.punch[p])
		traced = phase
	if p==0 and (traced!=phase or int((age-dt)*0.4)!=int(age*0.4)):
		print("%02d   %.1f s   "%[phase,g.elapsed],pos," 2P ",g.players[1].position," load ",b.position," ",g.grabbing," bay ",g.bay[0]," truck ",g.truck.position," turn ",towards)
		traced = phase
	match phase:
		0:
			if ivy:
				change(20)
			elif age>0.55+1.25*p:
				send.call("grab")
				change(1)
		20,21,22,23:
			if g.route.screens.shift(0)>1.63 and phase<22:
				if p==0:
					send.call("grab")
					change(1)
				else:
					change(22)
				return false
			if p==1:
				var dst: Vector2 = [Vector2(-7.21,3.66),Vector2(-4.15,3.66),Vector2(-7.23,3.66),Vector2(-7.21,2.2)][phase-20]
				var delta := dst-pos
				g.motion[p] = (delta*3.5).limit_length()
				if delta.length()<0.16:
					g.motion[p] = Vector2.ZERO
					if phase==21:
						if age>0.75 and g.route.screens.shift(0)<0.02:
							send.call("punch")
							age = 0.0
					elif phase==23:
						send.call("grab")
						change(1)
					else:
						change(phase+1)
		1:
			if g.grabbing[0]==0 and g.grabbing[1]<0:
				solo_angle = maxf(solo_angle,absf(b.basis.x.y))
			if g.grabbing==[0,0] and b.position.y>1.01:
				pair_height = b.position.y
				if test_shoulder:
					send.call("ride")
					change(29)
				else:
					change(2)
		29:
			if g.raised==[true,true] and b.position.y>g.route.start_map[0].y+1.64:
				change(30)
		30:
			if age>0.72:
				send.call("ride")
				change(31)
		31:
			if g.raised==[false,false] and b.position.y<g.route.start_map[0].y+1.19:
				change(2)
		2,3,4,11,12,13,17,18:
			var goal: Vector2 = {
				2:Vector2(-8.86,3.66),3:Vector2(0,3.66),4:Vector2(0,-1.29),
				11:Vector2(0,-53.66),12:Vector2(-13.26,-53.66),13:Vector2(-13.26,-56.81),
				17:Vector2(-8.86,-64.42),18:Vector2(-13.26,-64.42)
			}[phase]
			if ivy and phase in [11,12,13]:
				goal = [Vector2(0,-65.34),Vector2(-8.86,-65.34),Vector2(-13.26,-62.19)][phase-11]
			var width := 1.62 if ivy and phase in [2,12,13,17,18] else 1.87
			var d := goal+Vector2(side*width,0)-pos
			g.motion[p] = (d*3).limit_length()
			# In a narrow corridor, allow both ends to settle before the
			# turn and steer back to the centreline if one player lags.
			if ivy and phase in [3,12,18]:
				g.motion[p] = Vector2(clampf(d.x*3.0,-0.91,0.91),d.y*3.0).limit_length()
			var tolerance := 0.15 if ivy and phase in [2,11,17] else 0.41
			if d.length()<0.14 and at.distance_to(goal)<tolerance and (phase!=4 or g.available_slot(0)>=0):
				change(17 if phase==12 and ivy else 13 if phase==18 else phase+1)
		5:
			if p==0 and age>0.32:
				send.call("grab")
				change(6)
			elif g.bay[0]>=0:
				change(6)
		6:
			if g.bay[0]>=0 and age>0.45 and p==0 and not g.straps_on:
				send.call("strap")
			if g.straps_on:
				change(7)
		7:
			if age>0.26+float(p!=first_driver)*0.55 and not g.seat[p]:
				send.call("ride")
				change(8)
		8:
			if g.seat[0] and g.seat[1]:
				if g.driver==p:
					g.motion[p] = steer(g)
				if g.truck.position.z < (-70.1 if ivy else -58.55) and absf(g.speed)<0.01:
					change(9)
		9:
			if p==0 and g.straps_on and age>0.16:
				send.call("strap")
			if not g.straps_on and age>0.41:
				send.call("ride")
				change(26 if ivy else 10)
		26:
			if g.route.screens.shift(3)>1.63:
				change(27)
			elif p==0 and not g.seat[p]:
				var delta := Vector2(-2.22,-65.34)-pos
				g.motion[p] = (delta*3.8).limit_length()
				if delta.length()<0.15:
					g.motion[p] = Vector2.ZERO
					if age>0.7 and g.route.screens.shift(3)<0.02:
						send.call("punch")
						age = 0
		27:
			var delta := at+Vector2(side*1.91,0)-pos
			g.motion[p] = (delta*4).limit_length()
			if delta.length()<0.17:
				change(10)
		10:
			if age>0.61 and not g.seat[p] and g.grabbing[p]<0:
				send.call("grab")
				age = 0.0
			elif g.grabbing==[0,0] and b.position.y>1.75:
				change(11)
		14:
			if age>0.27+p*0.11:
				send.call("grab")
				change(15)
		15:
			if g.work_done==1 and g.bay[0]==-2:
				change(16)
		16:
			return age>0.85-0.4*p
	return false
