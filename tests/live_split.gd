extends "res://tests/live_delivery.gd"
## Ordinary inputs only. Take a public cart on ahead, handle the sofa
## while a partner leaves the depot, then make another round trip for a
## spare pickup. Continue with the shared delivery and payment.
var went_back := false
var active_hand := false
var stopped_for := 0.
var stuck_for := 0.
var reverse_for := 0.
var attempts := 0
var depot_side := 0.
var depot_corner := 0

# A single predicted zero can coincide with the last throttle sample.
# Let the replicated vehicle settle before sending one exit tap. Never
# retry F after a delayed response, which could put a worker back inside.
func stopped(g,r,dt: float) -> bool:
	if way!=5 or not g.motion[g.my].is_zero_approx() or absf(r.speed)>=.12:
		stopped_for = 0.
		return false
	stopped_for += dt
	return stopped_for>=.5

func where(g,b) -> Vector3:
	return b.position+g.visit.centre

func steer(g,r,x: float,z: float,speed: float):
	var fast: bool = g.sprinting[g.my]
	go(g,r,Vector2(x-g.visit.centre.x,z-g.visit.centre.z),21. if fast else speed)
	if fast:
		g.motion[g.my].y = maxf(g.motion[g.my].y,-.7)

# Use Shift on the straight stretch, releasing it well before either
# turn. The guest bases this on its own view, including after a rejoin.
func cruise(pos: Vector3,r) -> bool:
	return way==2 and pos.x>82. and pos.x<189. and absf(pos.z+12.)<.55 and absf(r.basis.z.z)<.085

# If the front corner catches a bridge post, backing up with a
# straight wheel and releasing the pedal gives the nose room to turn.
# Only look at the car's own displayed speed and map position.
func pull_back(g,r,pos: Vector3,dt: float) -> bool:
	if reverse_for>0.:
		reverse_for = maxf(0.,reverse_for-dt)
		g.motion[g.my] = Vector2(0,.39) if reverse_for>.65 else Vector2.ZERO
		return true
	if way!=2 or pos.x<42. or pos.x>75. or absf(r.speed)>.18 or attempts>=2:
		stuck_for = 0.
		return false
	stuck_for += dt
	if stuck_for<.74: return false
	attempts += 1
	stuck_for = 0.
	reverse_for = 1.82
	g.motion[g.my] = Vector2.ZERO
	print("Retry bridge approach ",attempts," at ",pos)
	return true

# The spare starts only 15 m before the bridge. Its longer wheelbase
# and latency make a late right turn cross the opposing traffic lane.
# Use the south (eastbound) lane through the first junction.
func east(g,r,x: float,spare:=false,dt:=1./60.):
	var pos := where(g,r)
	g.sprinting[g.my] = cruise(pos,r)
	if spare and pull_back(g,r,pos,dt): return
	if way==0:
		steer(g,r,pos.x,-12,4.254)
		if pos.z< (-5.57 if spare else -8.65):
			way = 1
	elif way==1:
		steer(g,r,pos.x+7.2,-9.68 if spare else -12.62,4.35)
		if absf(wrapf(r.rotation.y+PI*0.5,-PI,PI))<0.25:
			way = 2
	elif way==2:
		var lane := lerpf(-10.28,-12.,smoothstep(87.,110.,pos.x)) if spare else -12.
		var speed := 6.6 if spare and pos.x<56. else 13.6 if pos.x<x-30 else 5.0
		steer(g,r,pos.x+7.3,lane,speed)
		if pos.x>x-4.35:
			way = 3
	elif way==3:
		steer(g,r,x,-20,4.172)
		if pos.z< -17:
			way = 4
	elif way==4:
		steer(g,r,x,-31,4.24 if pos.z> -26 else 2.75)
		if pos.z< -28.73:
			way = 5

func west(g,r,dt: float):
	var pos := where(g,r)
	g.sprinting[g.my] = cruise(pos,r)
	if pull_back(g,r,pos,dt): return
	if way==0:
		g.motion[g.my] = Vector2(0,0.53)
		if pos.z> -11.3:
			way = 1
	elif way==1:
		steer(g,r,pos.x-7.3,-12.38,4.3)
		if absf(wrapf(r.rotation.y-PI*0.5,-PI,PI))<0.22:
			way = 2
	elif way==2:
		# Leave the centre line before meeting eastbound traffic on the
		# narrow bridge. A delayed correction can also clip its east post.
		var lane := lerpf(-13.58,-12.,smoothstep(86.,111.,pos.x))
		steer(g,r,pos.x-7.1,lane,13.31 if pos.x>86 else 5.17)
		if pos.x<46:
			way = 3
	elif way==3:
		steer(g,r,43.63,-4,4.3)
		if pos.z> -6.5:
			way = 4
	elif way==4:
		steer(g,r,43.72,1.77,3.01)
		if pos.z> -0.72:
			way = 5

# The cart can stop diagonally after a delayed brake. Walking straight
# to the counter then pushes against the driver's door. Follow the two
# front corners in the displayed cart frame, using ordinary movement.
func around_cart(g,cart) -> bool:
	var turn := Vector2(41.86,4.77)
	if depot_side==0.:
		var seat_offset: Vector3 = cart.basis.inverse()*(g.players[g.my].position-cart.position)
		depot_side = -1. if seat_offset.x<=0. else 1.
	var here := where(g,cart)
	if depot_corner<2:
		var side := depot_side if depot_corner==0 else -depot_side
		var corner := Vector3(side*(cart.spec[0]*.5+1.),0,-cart.spec[1]*.5-1.07)
		var goal: Vector3 = here+cart.basis*corner
		if goto(g,goal.x,goal.z):
			depot_corner += 1
			var counter: Vector3 = cart.basis.inverse()*(Vector3(turn.x,here.y,turn.y)-here)
			if counter.x*depot_side>0.: depot_corner = 2
		return false
	return goto(g,turn.x,turn.y)

func step(g,p: int,dt: float,send: Callable) -> bool:
	g.sprinting[p] = false
	if phase==0 and returning:
		if g.street_plot and g.job==0 and g.street() and g.street().ticket==0:
			if g.truck.visible or g.street().rigs.size()!=10 or not g.on_road(0) or g.on_road(1):
				print("FAIL guest respawned in another place")
				g.get_tree().quit(1)
				return false
			print("PASS 2PC rejoined on the job with partner at depot")
			advance(57)
		return false
	if phase<4 or phase==16 or phase in range(23,42):
		return super.step(g,p,dt,send)
	var s = g.street()
	var cart = s.rigs[0]
	if phase!=previous or int(age+dt)!=int(age) and int(age)%5==4:
		var model: int = 11 if phase>=79 and s.rigs.size()>11 else 10 if p==0 and s.rigs.size()>10 else 0
		var r = s.rigs[model]
		print("split ",report(g,p)," / ",model," at ",where(g,r)," angle ",r.rotation.y," v ",r.speed," grips ",g.carried," dose ",s.hand)
		previous = phase
	age += dt
	g.motion[p] = Vector2.ZERO
	if age>90:
		print("FAIL stalled ",report(g,p))
		g.get_tree().quit(1)
		return false
	if phase==4:
		advance(60 if p==0 else 50)
	match phase:
		50:
			if goto(g,5.08,4.588):
				send.call("ride")
				advance(51)
		51:
			if cart.pilot==p:
				east(g,cart,238.62)
				if stopped(g,cart,dt):
					send.call("ride")
					advance(52)
		52:
			if not g.seat[p] and goto(g,234.72,-35.58):
				advance(53)
		53:
			if g.street_plot and goto(g,235.924,-45.89):
				if g.truck.visible or not g.on_road(0) or g.on_road(1):
					print("FAIL early visitor did not find an empty site")
					g.get_tree().quit(1)
					return false
				print("PASS 2PC guest began on site before equipment")
				advance(16 if rejoin else 57)
		57:
			if age>0.43 and goto(g,235.924,-45.89,0.096):
				click(g)
				advance(58)
		58:
			if g.carried[1]==1:
				active_hand = true
				if s.rigs.size()>10 and s.rigs[10].speed>1.5:
					click(g)
					advance(59)
		59:
			if g.carried[1]==0 and goto(g,236.6,-34.2) and s.supplied():
				print("PASS 2PC worked while the first pickup was moving")
				advance(74)
		60:
			if goto(g,4.2,11.18): advance(61)
		61:
			if goto(g,25.55,11.4): advance(62)
		62:
			if goto(g,25.55,6.86): advance(63)
		63:
			if goto(g,34,7.24,0.187) and g.street_plot and g.carried[1]==1:
				click(g)
				advance(64)
		64:
			if s.rigs.size()==11 and goto(g,32.858,5.86):
				click(g)
				advance(65)
		65:
			if s.hand[p]==5 and goto(g,31.61,3.565):
				advance(66)
		66:
			if goto(g,31.324,1.047):
				click(g)
				advance(67)
		67:
			if s.owner_id[5]==10 and goto(g,31.42,-1.68):
				send.call("ride")
				advance(68)
		68:
			var r = s.rigs[10]
			if r.pilot==0:
				east(g,r,229.38)
				if way==5 and s.parked_at_gate(0) and s.travelled(0):
					send.call("ride")
					advance(69)
		69:
			if not g.seat[p] and goto(g,226.92,-25.43):
				advance(70)
		70:
			if goto(g,231.88,-25.43):
				advance(71)
		71:
			var r = s.rigs[10]
			if walk(g,r.position.x+2.337,r.position.z+1.296,0.24):
				click(g)
				advance(72)
		72:
			if s.hand[0]==5 and goto(g,233.147,-35.52):
				click(g)
				advance(73)
		73:
			if s.supplied() and g.truck.visible and goto(g,232.071,-45.9,0.087):
				click(g)
				advance(86)
		74:
			if goto(g,236.436,-30.26):
				send.call("ride")
				way = 0
				advance(75)
		75:
			if cart.pilot==p:
				west(g,cart,dt)
				if stopped(g,cart,dt):
					send.call("ride")
					advance(76)
		76:
			if not g.seat[p] and around_cart(g,cart):
				advance(77)
		77:
			if goto(g,34,7.24,0.178):
				if g.carried[0]!=-1 or not s.can_add_spare() or not s.clear_for_rental().is_empty():
					print("FAIL site stopped or truck unavailable ",s.clear_for_rental())
					g.get_tree().quit(1)
				click(g)
				went_back = true
				advance(78)
		78:
			if s.rigs.size()==12 and goto(g,36.53,3.79):
				advance(79)
		79:
			if goto(g,36.57,-1.54):
				send.call("ride")
				way = 0
				attempts = 0
				stuck_for = 0.
				reverse_for = 0.
				advance(80)
		80:
			if s.rigs[11].pilot==1:
				east(g,s.rigs[11],238.62,true,dt)
				if stopped(g,s.rigs[11],dt):
					send.call("ride")
					advance(81)
		81:
			if not g.seat[p] and goto(g,235.93,-35.33):
				if not went_back or not active_hand or not s.supplied() or s.rigs[10].visible or not s.rigs[11].visible:
					print("FAIL overlapping vehicles after second trip")
					g.get_tree().quit(1)
				print("PASS 2PC returned with relief pickup, no duplicate vehicles")
				advance(23)
		86:
			if g.carried[0]==-1 and s.rigs.size()==12:
				click(g)
				advance(87)
		87:
			if g.carried[0]==0 and s.rigs[11].pilot==1 and where(g,s.rigs[11]).x>220:
				print("PASS 2PC host remained at work throughout return trip")
				advance(23)
	return false
