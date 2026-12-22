extends RefCounted
var phase := 0
var age := 0.0
var did := false

func change(n: int):
	phase = n
	age = 0
	did = false

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	if age>12:
		print("FAIL inn peer ",p," phase ",phase," pos ",g.players[p].position," site ",g.inn.complete if g.inn else []," hand ",g.inn.hand if g.inn else []," stock ",g.inn.stock if g.inn else [])
		g.get_tree().quit(1)
		return false
	var sign_dir: int = g.SIDES[p]
	var pos: Vector3 = g.players[p].position
	match phase:
		0:
			if age>0.39:
				send.call("vote9")
				change(1)
		1:
			if g.job==9 and age>0.62:
				change(2)
		2:
			var gap := Vector2(sign_dir*3.09-pos.x,4.61-pos.z)
			g.motion[p] = (gap*3.18).limit_length()
			if gap.length()<0.22:
				g.motion[p] = Vector2.ZERO
				send.call("punch")
				change(3)
		3:
			if age>0.68:
				send.call("punch")
				change(4)
		4:
			if age>0.61 and g.inn.complete[0]>=2:
				send.call("grab")
				change(5)
		5:
			if g.inn.hand.min()>=0:
				change(6)
		6:
			var gap := Vector2(sign_dir*1.42-pos.x,1.83-pos.z)
			g.motion[p] = (gap*2.6).limit_length()
			if gap.length()<0.24 or age>2.8:
				g.motion[p] = Vector2.ZERO
				change(7)
		7:
			if age>0.63 and not did:
				send.call("grab")
				did = true
			if g.inn.available()==2:
				send.call("vote6")
				change(8)
		8:
			if g.job==6 and g.shifts.cards.has(9) and age>0.41:
				send.call("vote109")
				change(9)
		9:
			if g.job==9 and g.inn.available()==2 and g.work_done==4:
				send.call("strap")
				change(10)
		10:
			if g.inn.roller==[0,0]:
				change(16)
		16:
			return age>1.0-p*0.44
	return false
