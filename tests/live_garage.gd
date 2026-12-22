extends RefCounted
# Move two rear tyres independently. Then change contracts and restore the
# saved salvage job, keeping the unbolted parts and the guest's held tyre.
var phase := 0
var age := 0.0
var sent := false

func change(n: int):
	phase = n
	age = 0
	sent = false

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	if age>13:
		print("FAIL garage peer ",p," phase ",phase," job ",g.job," votes ",g.votes," cards ",g.shifts.cards," state ",g.site.state if g.site else []," loc ",g.players[p].position)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if age>0.42:
				send.call("vote7")
				change(1)
		1:
			if g.job==7 and age>0.5:
				change(2)
		2:
			var loc: Vector3 = g.players[p].position
			var to := Vector2(2.51*g.SIDES[p]-loc.x,1.66-loc.z)
			g.motion[p] = (to*3.0).limit_length()
			if to.length()<0.19:
				g.motion[p] = Vector2.ZERO
				send.call("punch")
				change(3)
		3:
			if g.site.state[2]>=1 and g.site.state[3]>=1 and age>0.46:
				send.call("grab")
				change(4)
		4:
			if g.site.hand==[2,3]:
				change(5)
		5:
			g.motion[p] = Vector2(g.SIDES[p],0)
			if age>0.97:
				g.motion[p] = Vector2.ZERO
				if p==0:
					send.call("ride")
				change(6)
		6:
			if age>0.45 and g.site.hand==[-1,3]:
				send.call("vote8")
				change(7)
		7:
			if g.job==8 and g.shifts.cards.has(7) and g.site.state.count(2)==12:
				send.call("strap")
				change(8)
		8:
			if g.site.tool==[true,true]:
				send.call("vote107")
				change(9)
		9:
			if g.job==7 and g.site.hand==[-1,3] and g.site.state[2]!=0 and g.site.state[3]==2:
				if p==1:
					send.call("grab")
				change(10)
		10:
			if g.site.hand==[-1,-1]:
				change(16)
		16:
			return age>1.03-p*0.49
	return false
