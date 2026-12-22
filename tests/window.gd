extends "res://tests/field_replay.gd"

func run():
	await begin(20)
	for face_index in s.FACADES:
		var base: Vector3 = s.base(face_index)
		await walk(base+at(-2.33,2.13),base+at(2.23,2.13))
		action(0,"ride")
		action(1,"ride")
		check(s.aboard==[true,true],"mount")
		if face_index==0:
			g.motion[0] = Vector2.UP
			await advance(140)
			stop(0)
			check(s.cable[0]>1.71 and s.cable[0]<1.85 and s.cable[1]<0.01,"limited slope")
			action(1,"recover")
			await advance(72)
			check(s.cable.max()<0.01,"rescue")
		for y in s.ROWS:
			if y>0:
				for frame in 160:
					var ready_at_height := true
					for p in 2:
						var remain: float = y*s.GAP-s.cable[p]
						g.motion[p] = Vector2(0,-clampf(remain*3.0-s.drift[p]*0.47,-1,1))
						if absf(remain)>0.042:
							ready_at_height = false
					await advance()
					if ready_at_height:
						break
			stop(0)
			stop(1)
			if face_index==1 and y==4:
				save_resume()
				check(s.aboard.has(true) and s.cable[0]>5.82,"high deck reload")
			for segment in 6:
				var col := segment if y%2==0 else 5-segment
				var left: int = face_index*s.PANES+y*12+col
				var right := left+6
				for j in 412:
					if g.finished or s.rescue or s.stage!=face_index or (s.water[left]>=2 and s.water[right]>=2):
						break
					for pn in 2:
						var index := left+6*pn
						var local: float = pos(pn).x-base.x
						var offset := 0.0
						if s.water[index]>=1:
							for band in [0,1,2] if (index+pn)%2 else [2,1,0]:
								if s.wiped[index*3+band]<1:
									offset = (band-1)*0.28
									break
						var gap: float = index%12-5.5-local+offset
						g.motion[pn] = Vector2(clampf(gap*3.1,-1,1),0)
						g.acting[pn] = false
						if absf(gap)>0.35 or s.water[index]>=2 or s.pick(pn)!=index:
							continue
						if s.flags_leaf[index] or s.blocked(index):
							action(pn,"punch")
						if s.tool[pn]!=int(s.water[index]>=1):
							action(pn,"strap")
						g.acting[pn] = true
					await advance()
				stop(0)
				stop(1)
				if g.finished or s.rescue:
					break
				check(s.water[left]>=2 and s.water[right]>=2,"clean "+str(left)+" levels "+str(s.cable)+" wind "+str(s.wind))
			if g.finished or s.rescue:
				break
		await advance(338)
		check(s.swept[face_index]>=s.NEED,"threshold")
		check(s.cable.max()<0.05,"land")
		if face_index+1<s.FACADES:
			check(s.stage==face_index+1,"next face")
		print("Face ",face_index+1," ",s.swept," t=",int(g.elapsed))
	await end()
