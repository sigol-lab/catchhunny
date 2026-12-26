extends "res://tests/field_replay.gd"

func tandem(pt: Vector3):
	await walk(pt+at(-1.76,0),pt+at(1.76,0),.2,3400)

func run():
	await begin(44)
	for k in s.PAIRS:
		for side in ([0,1] if detour else [1,0]):
			var j: int = 2*k+side
			var from: Vector3 = s.hopper(j)
			await tandem(at(from.x,34))
			await tandem(from)
			action(0,"grab")
			action(1,"grab")
			check(s.hand==[j,j],"load "+str(j))
			await advance(28)
			await tandem(at(from.x,20))
			var goal: Vector3 = s.mill(s.ticket(k))
			await tandem(at(0,20))
			if detour:
				await tandem(at(0,0))
				action(0,"grab")
				action(1,"grab")
				await advance(60)
				check(s.hand==[-1,-1] and s.state[j]==s.LOOSE,"mid-route drop")
				await tandem(s.goods[j].position)
				action(1,"grab")
				action(0,"grab")
				check(s.hand==[j,j],"opposite pickup order")
				await advance(25)
			await tandem(at(0,-22))
			await tandem(goal)
			await advance(30)
			action(side,"grab")
			# Drop one end and fling the other over the grate. The mill
			# must wait for impact and settling before booking the batch.
			action(1-side,"punch" if k%2==0 else "grab")
			if k%2==0:
				check(s.state[j]==s.LOOSE and s.goods[j].linear_velocity.length()>2.0,"ballistic release")
			await advance(105)
			check(s.state[j]==s.FIXED,"mill "+str(s.goods[j].position))
			if not g.finished:
				await tandem(at(0,-22))
				await tandem(at(0,34))
		if resume_walk and k+1==s.PAIRS/2: save_resume()
	await end()
