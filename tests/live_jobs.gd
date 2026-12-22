extends RefCounted
var phase := 0
var age := 0.0
var used := false
var wet := false

func change(n: int):
	phase = n
	age = 0
	used = false

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	g.acting[p] = false
	match phase:
		0:
			if age>0.36:
				send.call("vote4")
				change(1)
		1:
			if g.job==4:
				change(2)
		2:
			if not used and age>0.54+0.55*p:
				used = true
				send.call("ride")
			if g.seat[0] and g.seat[1]:
				change(3)
		3:
			if g.truck.position.z> -6.7 and g.driver==p:
				g.motion[p] = Vector2.UP
			elif g.in_pad():
				send.call("ride")
				change(4)
		4:
			if not g.seat[p] and age>0.35:
				if p==1 and g.nozzle[1]==2 and not used:
					send.call("strap")
					used = true
				g.acting[p] = true
			if g.spots[3].value>=1.0 and g.spots[15].value>=1.0:
				wet = true
				change(5)
		5:
			if age>0.44:
				send.call("vote5")
				change(6)
		6:
			if g.job==5 and g.litter.size()==60:
				change(7)
		7:
			# Host goes through the red living-room doorway. The guest observes
			# the same free-flying box and presses G near the veranda.
			if p==0:
				var delta := Vector2(-4.67,3.66)-Vector2(g.players[p].position.x,g.players[p].position.z)
				g.motion[p] = (delta*2.1).limit_length()
				if delta.length()<0.17:
					change(8)
			else:
				var delta := Vector2(2.47,2.56)-Vector2(g.players[p].position.x,g.players[p].position.z)
				g.motion[p] = (delta*2.1).limit_length()
				if delta.length()<0.32:
					send.call("punch")
					change(8)
		8:
			if p==0 and g.held[0]<0:
				g.motion[0] = Vector2.LEFT
				if g.players[0].position.x< -7.38 and not used:
					send.call("grab")
					used = true
			if g.held[0]>=0 and g.route.shattered&1:
				change(9)
		9:
			if p==0 and age>0.46 and not used:
				send.call("ride")
				used = true
			if g.held[0]<0 and wet and g.shifts.cards.has(4):
				change(10)
		10:
			if age>0.34:
				send.call("vote6")
				change(11)
		11:
			if g.job==6 and g.shifts.cards.has(5) and g.shifts.cards.has(4):
				change(12)
		12:
			if age>0.3:
				send.call("vote104")
				change(13)
		13:
			if g.job==4 and g.spots[3].value>=1.0 and g.spots[15].value>=1.0 and g.in_pad() and g.nozzle[1]==0:
				change(14)
		14:
			if age>0.3:
				send.call("vote105")
				change(15)
		15:
			if g.job==5 and g.route.shattered&1 and g.held==[-1,-1]:
				change(16)
		16:
			return age>0.9-0.47*p
	if age>11 and phase!=16:
		print("stalled job ",g.job," phase ",phase," hold ",g.held," panes ",g.route.shattered if g.route else 0," p ",g.players[p].position," truck ",g.truck.position," spots ",g.spots[3].value," ",g.spots[15].value)
		g.get_tree().quit(1)
	return false
