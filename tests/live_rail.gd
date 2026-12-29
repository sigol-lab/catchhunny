extends RefCounted
var sent := false
var declared := false
var guard := false
var clock := .0
var start_distance := .0

func place(g,r,p: int,pos: Vector2,lift:=.14):
	g.set_actor(p,pos)
	g.players[p].position.y = r.Ground.elevation(pos)+lift

func step(g,dt: float) -> bool:
	var r = g.life.rail
	var guest: bool = g.my==1
	if g.marker>51.:
		g.fail("train "+str([r.sheet(),r.pack(),r.here(g.my),r.where(g.my),r.beside_bell(0),r.cue(g.my)]))
		return false
	match g.step_id:
		0,1,2:
			var stage: int = g.step_id
			var events: Array = [[[1,0],[1,1]],[[2,0],[2,1]],[[0,0],[0,1]]][stage]
			if not sent and not guest:
				for j in 2:
					var index: Array = events[j]
					var offset := Vector2(.0,.62) if stage!=1 else Vector2(.0,-1.17)
					place(g,r,j,r.contact(index[0],index[1])+offset,1.142 if stage==1 else .205)
				sent = true
			var action: String = "touch/%d/%d"%events[g.my]
			if not declared and r.local_action(g.my,"grab")==action:
				r.request(action)
				r.request(action)
				declared = true
			if r.repaired(events[0][0]):
				g.step_id += 1
				sent = false
				declared = false
		3:
			if not r.ready() or r.rev()!=6: return false
			if not guest:
				place(g,r,0,r.mid(0,r.Art.BELL)+Vector2(-1.12,0),1.134)
				place(g,r,1,r.Track.CROSS)
				r.request("trial/"+str(r.stamp))
			g.step_id = 4
		4:
			if not r.obstructed or r.speed>.04: return false
			if absf(r.meters-r.path.crossing+r.CLEAR)>.46:
				# Let interpolation settle to the last braking sample.
				return false
			if not guard:
				guard = true
				start_distance = r.meters
			clock += dt
			if clock<.582: return false
			if r.meters-start_distance>.47: g.fail("changed while blocked")
			if guest: g.mark(Vector2(-613,-1001))
			else:
				if g.life.cursor[1]!=Vector2(-613,-1001): return false
				place(g,r,1,r.Track.CROSS+Vector2(.0,9.16))
			g.step_id = 5
		5:
			if r.obstructed or r.meters<r.path.crossing+3.5: return false
			if not r.running or r.rev()!=6 or not guard: g.fail("trial")
			print("Receipt 48 role ",g.my," rail ",r.path.id," hold ",start_distance," after ",r.meters," deck ",r.sheet())
			return true
	return false
