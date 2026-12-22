extends "res://tests/live_village.gd"
## Drive the ladder with a guest and extend it with the passenger.
func step(g,p: int,dt: float,send: Callable) -> bool:
	g.motion[p] = Vector2.ZERO
	age += dt
	if phase==16:
		return age>1.19-0.68*p
	if g.job!=g.Job.MACHINES or not g.site or (p==1 and g.target.is_empty()):
		return false
	var r = g.site.rigs[0]
	var c = r.controls_cab
	if age>22:
		print("FAIL ladder phase ",phase," actor ",p," pos ",g.players[p].position," crew ",r.pilot," + ",r.rider," op ",r.operating," arm ",r.height," ",r.reach," lamp ",g.site.lamp_bits," cab ",c.bits())
		g.get_tree().quit(1)
		return false
	var lane := -39.82 if p==1 else -35.13
	match phase:
		0:
			if age<0.31:
				return false
			if walk(g,-2.47+g.SIDES[p]*1.26,-11.22 if p==1 else -7.59):
				advance(1)
		1:
			if walk(g,lane,-11.22 if p==1 else -7.59):
				advance(2)
		2:
			if walk(g,lane,-18.89) and (p==1 or r.pilot==1):
				send.call("ride")
				advance(3)
		3:
			if r.pilot==1 and r.rider==0:
				if p==1:
					send.call("dash/%d/0/1/lights"%g.round_id)
					send.call("dash/%d/0/1/wipe"%g.round_id)
				else:
					send.call("dash/%d/0/1/glass1"%g.round_id)
					send.call("dash/%d/0/1/station"%g.round_id)
				advance(4)
		4:
			if c.down==2 and not c.lights and c.wipe==1 and c.channel==1:
				if p==1:
					send.call("strap")
				advance(5)
		5:
			if not r.operating:
				return false
			if p==1 and r.height<0.706 or p==0 and r.reach<7.27:
				g.motion[p] = Vector2.UP
				return false
			if r.reach>=7.27 and r.height>=0.706:
				advance(6)
		6:
			if age<0.451:
				return false
			if p==0 and not sent:
				send.call("ride")
				click(g)
				sent = true
			if g.site.lamp_bits==1 and g.seat==[true,true]:
				if p==1:
					send.call("strap")
				advance(7)
		7:
			if not r.operating and not r.tool.raised():
				if p==1:
					send.call("dash/%d/0/1/switch"%g.round_id)
				advance(8)
		8:
			if r.pilot==0 and r.rider==1:
				if p==0:
					g.motion[p] = Vector2.UP
				if r.position.z< -20.16:
					advance(9)
		9:
			if absf(r.speed)<0.05 and age>0.4:
				if p==1:
					send.call("ride")
				advance(10)
		10:
			if r.pilot==0 and r.rider==-1 and not g.seat[1]:
				print("Ladder confirmed on ",p," lamp ",g.site.lamp_bits," cab ",c.bits()," z ",r.position.z," ",g.quality)
				advance(16)
	return false
