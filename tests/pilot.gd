extends RefCounted
# Control playback uses the same walk, turn, grab and brake inputs as two players.
# No object transforms, cargo slots or progress counters are edited here.
var phase := 0
var age := 0.0
var towards := 0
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
	if not last and (here.distance_to(goal)<1.43 or here.y<goal.y):
		towards += 1
		goal = WAYPOINTS[towards]
	if last and (here.y-goal.y<maxf(0.23,g.speed*g.speed/24.0) or here.y<goal.y):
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
	if p==0 and (traced!=phase or int((age-dt)*0.4)!=int(age*0.4)):
		print("%02d   %.1f s   "%[phase,g.elapsed],pos," 2P ",g.players[1].position," load ",b.position," ",g.grabbing," bay ",g.bay[0]," truck ",g.truck.position," turn ",towards)
		traced = phase
	match phase:
		0:
			if age>0.55+1.25*p:
				send.call("grab")
				change(1)
		1:
			if g.grabbing[0]==0 and g.grabbing[1]<0:
				solo_angle = maxf(solo_angle,absf(b.basis.x.y))
			if g.grabbing==[0,0] and b.position.y>1.01:
				pair_height = b.position.y
				change(2)
		2,3,4,11,12,13:
			var goal: Vector2 = {
				2:Vector2(-8.86,3.66),3:Vector2(0,3.66),4:Vector2(0,-1.29),
				11:Vector2(0,-53.66),12:Vector2(-13.26,-53.66),13:Vector2(-13.26,-56.81)
			}[phase]
			var d := goal+Vector2(side*1.87,0)-pos
			g.motion[p] = (d*3).limit_length()
			if d.length()<0.14 and at.distance_to(goal)<0.41 and (phase!=4 or g.available_slot(0)>=0):
				change(phase+1)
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
			if age>0.26+p*0.34 and not g.seat[p]:
				send.call("ride")
				change(8)
		8:
			if g.seat[0] and g.seat[1]:
				if g.driver==p:
					g.motion[p] = steer(g)
				if g.truck.position.z < -58.55 and absf(g.speed)<0.01:
					change(9)
		9:
			if p==0 and g.straps_on and age>0.16:
				send.call("strap")
			if not g.straps_on and age>0.41:
				send.call("ride")
				change(10)
		10:
			if age>0.61 and not g.seat[p] and g.grabbing[p]<0:
				send.call("grab")
				age = 0.31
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
