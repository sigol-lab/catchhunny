extends "res://tests/live_village.gd"
## Only set the initial encounter. One player jumps over the rail,
## rides without occupying a seat and jumps back to solid ground.
var who := 0
var elevation := 0.

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	if phase==16: return age>1.65-.61*p
	if g.job!=g.Job.MACHINES or not g.site or (p==1 and g.target.is_empty()): return false
	var r = g.site.rigs[1]
	var foot: CharacterBody3D = g.players[who]
	var pos: Vector3 = g.target[who].origin if p==1 else foot.position
	if age>13.5:
		print("FAIL basket phase ",phase," p ",p," rider ",who," pos ",pos," cage ",r.bucket.global_position," seat ",g.seat," high ",r.height," slide ",r.reach," pilot ",r.pilot," hit ",g.hit[who])
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if p==0 and not sent:
				g.players[1-who].position = r.to_global(Vector3(-1.88,.055,r.spec[5]))
				foot.position = r.bucket.to_global(Vector3(1.86,0,0))
				foot.position.y = .055
				sent = true
			if age>.72 and absf(pos.x+20.64)<.07:
				if p!=who: send.call("ride")
				advance(1)
		1:
			if r.pilot==1-who:
				if p!=who: send.call("strap")
				advance(2)
		2:
			if not r.operating: return false
			if p==who:
				g.motion[p] = Vector2.LEFT
				send.call("jump")
			advance(3)
		3:
			if p==who and age<.6:
				g.motion[p] = Vector2.LEFT
			# A slow display might skip the departure height entirely.
			# Both peers must see the correct support and deck-relative feet.
			var caught: bool = g.footing[who].on(r.contacts.guard) if p==0 else g.footing[who].display_tag==r.machine_id+1
			if caught and absf(pos.y-r.bucket.global_position.y-.056)<.03 and absf(pos.x+22.5)<.56 and age>1.35:
				advance(4)
		4:
			if p!=who and r.height<4.16: g.motion[p] = Vector2.UP
			if r.height>=4.16 and pos.y>4.95 and not g.seat[who]:
				elevation = pos.y
				advance(5)
		5:
			if p!=who and r.reach<1.07: g.motion[p] = Vector2.RIGHT
			if r.reach>1.05 and pos.z> -16.11 and g.hit[who]<=0. and age>1.27:
				advance(6)
		6:
			if age<.61: return false
			if p==who:
				g.motion[p] = Vector2.RIGHT
				send.call("jump")
			advance(7)
		7:
			if p==who and age<1.04: g.motion[p] = Vector2.RIGHT
			if age>1.5 and pos.y<.09 and pos.x> -21.06 and g.hit[who]<=0. and not g.seat[who]:
				if p!=who: send.call("strap")
				advance(8)
		8:
			if not r.operating and not r.tool.raised() and r.pilot==1-who and g.seat[1-who] and not g.seat[who]:
				print("Basket ",p," free rider ",who," rise ",elevation," exit ",pos)
				advance(16)
	return false
