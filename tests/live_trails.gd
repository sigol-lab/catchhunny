extends RefCounted
const M = preload("res://valley/range_map.gd")
var carried := 0
var gap := 0.
var highest := 0.
var boarding := ""
var bad := 0
var middle := false

func prepare(g):
	var mire = g.life.roam.mire
	mire.cut(M.SPOTS[M.BOG],38.)

func step(g,dt: float) -> bool:
	var tour = g.life.roam
	var guest: bool = g.my==1
	var first := M.visit(M.VALLEY)
	if g.marker>57.:
		print("Field QA lift ",[g.step_id,tour.ride_state(),tour.here(0),tour.here(1),tour.sites.keys(),tour.mire.seen,tour.mire.sample(M.SPOTS[M.BOG],true),tour.book(),g.life.cursor,carried,gap,highest])
		g.fail("tour deadline")
		return false
	match g.step_id:
		0:
			if not guest:
				for p in 2:
					g.set_actor(p,first+Vector2((p*2.-1.)*2.218,.0))
					g.players[p].position.y = M.LEVEL[M.VALLEY]+.38
				g.mark(first.round())
			g.step_id = 1
		1:
			if not tour.sites.has(M.VALLEY) or g.life.cursor[0]!=first.round() or not tour.near(1,first,3.1): return false
			if tour.mire.sample(M.SPOTS[M.BOG],true)<.074: return false
			boarding = tour.local_action(g.my,"ride")
			if not boarding.begins_with("board/1"): return false
			tour.request(boarding)
			tour.request(boarding)
			g.step_id = 2
		2:
			if tour.riders!=[1,1] or tour.cable.is_empty() or not tour.dir: return false
			if tour.sides[0]==tour.sides[1]:
				g.fail("overlapping cable seats")
				return false
			var car: Vector3 = tour.cable.car.global_position
			carried += 1
			highest = maxf(highest,car.y)
			for p in 2:
				var target: Vector3 = car+Vector3((tour.sides[p]*2.-1.)*.952,.041,0.)
				var d := target.distance_to(g.players[p].global_position)
				gap = maxf(gap,d)
				if d>.25: bad += 1
			if tour.t>.36 and not middle:
				middle = true
				if guest:
					g.life.intercept("ride")
					g.life.intercept("punch")
				else:
					tour.mire.cut(M.SPOTS[M.BOG],25.)
			if tour.t>.967: g.step_id = 3
		3:
			if tour.active(0) or tour.active(1) or tour.t<.999 or tour.book().visits&96!=96: return false
			if not tour.near(0,M.visit(M.RIDGE),3.4) or not tour.near(1,M.visit(M.RIDGE),3.4): return false
			if guest: tour.request(boarding)
			g.step_id = 4
			g.marker = 0.
		4:
			if g.marker<1.3: return false
			print("Receipt 37 side ",g.my," clear ",[carried,bad,gap,highest,tour.mire.sample(M.SPOTS[M.BOG],true),tour.book(),g.life.packed_at])
			if carried<240 or bad>2 or not middle or highest<132. or tour.mire.sample(M.SPOTS[M.BOG],true)<.125 or g.book.data.cash!=130 or tour.riders!=[0,0]:
				g.fail("lift or terrain skew")
				return false
			return true
	return false
