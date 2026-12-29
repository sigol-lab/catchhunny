extends RefCounted
var gap := .0
func step(g,dt: float) -> bool:
	var f = g.life.film
	if g.marker>35.: g.fail("film "+str([f.sheet(),f.nearest(g.my),f.here(g.my)]))
	match g.step_id:
		0:
			if g.my==0:
				for p in 2: g.set_actor(p,f.at(0,p)+Vector2(0,1.18))
			g.step_id = 1
		1:
			if not f.near(g.my,f.at(0,g.my),2.8): return false
			if g.my==0:
				gap += dt
				if gap<.8: return false
			if not g.life.intercept("grab"): g.fail("missing copy")
			f.request("inspect/%d/0"%g.my)
			g.step_id = 2
		2:
			if f.rev()<2: return false
			# The ordered stream can contain both the copies and the next
			# discovery by the time a slow guest processes its next frame.
			print("Receipts at clue handoff ",g.my," ",f.sheet())
			if int(f.sheet().bits)&3!=3: g.fail("concurrent clues "+str(f.sheet()))
			if g.my==0:
				g.set_actor(1,f.main(1)+Vector2(0,1.18))
				g.set_actor(0,f.main(0)+Vector2(0,1.18))
			g.step_id = 3
		3:
			if not f.near(g.my,f.main(g.my),2.73): return false
			f.request("inspect/%d/0"%(4+5*g.my))
			g.step_id = 4
		4:
			if not f.found(0) or not f.found(1): return false
			if f.rev()!=4 or f.sheet().bits!=531: g.fail("duplicate discovery")
			print("Receipt 44 role ",g.my," seen ",f.sheet().bits)
			return true
	return false
