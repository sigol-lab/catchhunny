extends "res://tests/field_replay.gd"

func run():
	await begin(24)
	for j in range(0,s.COUNT,2):
		var a := at(2.76,s.mark(j))
		var b := at(2.76,s.mark(j+1))
		await walk(at(-1,a.z),at(1,b.z))
		await walk(a,b)
		for p in 2: action(p,"punch")
		for k in 2:
			await walk(s.peg(j,k),s.peg(j+1,1-k))
			for p in 2: action(p,"grab")
		await walk(a,b)
		check(s.amount[j]==7 and s.amount[j+1]==7,"lines")
		g.sprinting = [true,true]
		g.acting = [true,true]
		await advance(445)
		for i in range(1,9):
			await walk(a.lerp(s.berth(j),i/8.),b.lerp(s.berth(j+1),i/8.))
			await advance(80)
		g.sprinting = [false,false]
		g.acting = [false,false]
		check(s.state[j]==s.FIXED and s.state[j+1]==s.FIXED,"shore "+str(s.goods[j].position))
		if resume_walk and j==int(s.COUNT/4)*2: save_resume()
	await end()
