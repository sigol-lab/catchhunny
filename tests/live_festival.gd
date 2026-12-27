extends RefCounted
## A shared stamp must survive reconnection. An invitation must still be
## accepted by the other person in range, never by retransmitting either verb.
func prepare(g):
	var q = g.life.roadtrip
	var at: Vector2 = q.target(q.BATH)
	g.set_actor(0,at)
	g.players[0].position.y = q.B.elevation(at)+.09
	g.life.ask("fair/go/17/0")
	if q.level[q.BATH]!=8: g.fail("spring closed")

func step(g,_dt: float) -> bool:
	var q = g.life.roadtrip
	var point: Vector2 = q.target(q.VOW)
	var check := Vector2(roundf(point.x),roundf(point.y))
	var with_guest := check+Vector2(3,0)
	if g.marker>25.:
		print(q.pack()," ",q.closest(1)," ",q.here(1))
		g.fail("festival time")
	if g.my==0:
		match g.step_id:
			0:
				if g.marker<.83: return false
				g.set_actor(0,point-Vector2.RIGHT*.83)
				g.set_actor(1,point+Vector2.RIGHT*.83)
				g.life.ask("fair/go/5/0")
				g.life.ask("fair/go/5/0")
				if q.level[q.VOW]!=1: g.fail("promised twice")
				g.mark(check)
				g.step_id = 1
			1:
				if q.level[q.VOW]!=8 or g.life.cursor[1]!=with_guest: return false
				if q.points[5]!=1 or int(g.life.state().travel)!=131104: g.fail("double credit")
				g.mark(with_guest)
				g.step_id = 2
			2:
				return g.marker>5.
	else:
		match g.step_id:
			0:
				if g.life.cursor[0]!=check or q.closest(1)!=q.VOW or q.level[q.VOW]!=1: return false
				if not int(g.life.state().get("travel",0))&131072: g.fail("missing stamp")
				if not g.life.intercept("grab") or not g.life.intercept("grab"): g.fail("no action")
				g.life.ask("fair/go/20/0")
				g.step_id = 1
			1:
				if q.level[q.VOW]!=8 or int(g.life.state().get("travel",0))!=131104: return false
				if q.points[5]!=1 or q.level[20]!=0: g.fail("bad remote echo")
				g.mark(with_guest)
				g.step_id = 2
			2: return g.life.cursor[0]==with_guest
	return false
