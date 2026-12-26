extends "res://tests/field_replay.gd"

func run():
	await begin(46)
	await walk(at(-10.82,51),at(7,51))
	g.acting = [true,true]
	g.sprinting = [true,true]
	var steps := [0,0]
	for n in 54000:
		for p in 2:
			var j: int = steps[p]
			if p==1:
				if j>=s.PITS:
					continue
				if s.fill[j]>=1:
					steps[p] += 1
				toward(p,s.anchor(j))
			elif j<s.TILES:
				var lane: int = j/s.LENGTH
				var i: int = j%s.LENGTH
				if lane%2: i = s.LENGTH-1-i
				if s.road[lane*s.LENGTH+i]==2:
					steps[p] += 1
				toward(p,at(s.lane_x(lane),s.section_z(i)))
		await advance()
		if resume_walk and not checkpointed and g.work_done>=s.WORK/2:
			save_resume()
			g.acting = [true,true]
			g.sprinting = [true,true]
		if g.finished: break
	check(g.finished,"paving "+str(steps))
	await end()
