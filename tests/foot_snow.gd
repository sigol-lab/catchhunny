extends "res://tests/field_replay.gd"

func run():
	await begin(26)
	for row in int(s.STOPS/2):
		for porch in [false,true]:
			for trip in 30:
				var next := [HOLD,HOLD]
				for p in 2:
					if s.tool[p]>=2: continue
					for k in (8 if porch else 12):
						var j: int = s.ROAD+(2*row+p)*8+k if porch else (12*row+k)*8+3+p
						if s.layer[j]:
							next[p] = s.point(j)
							break
				if not next[0].is_finite() and not next[1].is_finite():
					if s.tool==[0,0]: break
					await walk(s.pile(2*row),s.pile(2*row+1))
					for p in 2: action(p,"strap")
					continue
				await walk(next[0],next[1],.12)
				await advance(12)
				for p in 2:
					if not next[p].is_finite(): continue
					var j: int = s.target(p)
					check(j>=0,"snow target")
					action(p,"punch" if s.layer[j]==2 else "grab")
				await advance(34)
		if resume_walk and row==int(s.STOPS/4)-1: save_resume()
		print("cleared ",row," ",s.cached_path," ",s.scraped)
	await advance(10)
	await end()
