extends "res://tests/field_replay.gd"

func valve(i: int):
	var v: Vector3 = s.valve(i)
	await walk(v+at(-0.32,-0.83),v+at(0.41,1.01))
	action(0,"grab")
	await advance(12)

func lights(i: int):
	if foot:
		for q in [1,0]:
			var target: Vector3 = s.platform(i,q)
			await walk(target+at(-.82,0),target+at(.82,0))
			g.acting = [true,true]
			g.sprinting[q] = true
			await advance(155)
			g.sprinting[q] = false
			stop(0)
			stop(1)
			check(s.lamps[i]&(1<<q)!=0,"partner boost")
			if resume_walk and i==1 and q==1:
				save_resume()
				check(s.lamps[i]==2,"partner boost saved before the second lamp")
		return
	var start: Vector3 = s.storage(i)
	var x := at(2.24,0)
	await walk(start-x+at(0,1.64),start+x+at(0,1.64))
	await walk(start-x,start+x)
	for q in [1,0]:
		var dest: Vector3 = s.platform(i,q)
		if q==0:
			var high: Vector3 = s.platform(i,1)
			await walk(high-x,high+x)
		action(0,"grab")
		action(1,"grab")
		check(s.hand==[i,i],"ladder")
		await advance(17)
		if q==1:
			var lane := at(dest.x,start.z)
			await walk(lane-x,lane+x,0.24,2200)
		await walk(dest-x,dest+x,0.24)
		await advance(27)
		action(0,"grab")
		check(s.state[i]==s.RESTING,"lean")
		await walk(dest+at(-1.22,0),dest+at(1.22,0))
		action(q,"ride")
		check(s.climber[q]==i,"climb")
		await advance(58)
		action(q,"punch")
		check(s.lamps[i]&(1<<q)==0,"needs support")
		g.acting[1-q] = true
		action(1-q,"grab")
		await advance(13)
		if i==1 and q==1:
			save_resume()
			check(s.climber[q]==1,"resume rung")
			g.acting[1-q] = true
		action(q,"punch")
		check(s.lamps[i]&(1<<q)!=0,"light on")
		await advance(13)
		stop(1-q)
		action(q,"ride")
		await advance(15)
		await walk(dest+at(-2.26,0.79),dest+at(2.26,0.79))

func replace_parts(i: int):
	for n in [0,2]:
		var a: Vector3 = s.spares(i,n)
		var b: Vector3 = s.spares(i,1)
		await walk(a+at(1.39,0),b+at(1.39,0) if n==0 else s.valve(i)+at(0,0.81))
		action(0,"grab")
		if n==0:
			action(1,"grab")
		check(s.hand[0]==s.BAYS+i*3+n,"spare")
		await advance(14)
		var ta: Vector3 = s.socket(i,s.damaged(i,n))
		var tb: Vector3 = s.socket(i,s.damaged(i,1))
		await walk(ta-at(1.16,0),tb-at(1.16,0) if n==0 else HOLD)
		await advance(21)
		action(0,"grab")
		if n==0:
			action(1,"grab")
		await advance(12)
		check(s.state[s.BAYS+i*3+n]==s.STOWED,"joint replaced")
	check(s.state[s.BAYS+i*3+1]==s.STOWED,"second part")

func run():
	await begin(38)
	for i in s.BAYS:
		var mid: Vector3 = s.centre(i)
		if i>0:
			await walk(mid+at(-1.35,6.8),mid+at(1.35,6.8))
			await walk(mid+at(-11.68,4.01),mid+at(-10,4.01))
		check(not s.sound(i),"leaking")
		await valve(i)
		check(not s.mains[i],"close tap")
		await replace_parts(i)
		for n in s.TILES:
			var j: int = n if n/5!=1 else 14-n
			var point: Vector3 = s.socket(i,j)
			await walk(point+at(0,-0.88),point+at(0,0.88))
			var player: int = n%2
			for t in 3:
				if s.actual(i*s.TILES+j)!=s.form(i,j):
					action(player,"strap")
					await advance(10)
			check(s.actual(i*s.TILES+j)==s.form(i,j),"joint")
			g.acting[player] = true
			action(player,"grab")
			await advance(7)
			action(1-player,"punch")
			stop(player)
			await advance(11)
			check(s.nuts[i*s.TILES+j]!=0,"locked joint")
		await valve(i)
		for k in 5:
			if s.required_head(i)!=s.head[i]:
				action(1,"strap")
				await advance(13)
		await advance(8)
		check(s.sound(i),"no leaks at "+str(s.leak.slice(i*15,i*15+15)))
		await walk(mid+at(-14.91,8.44),mid+at(-11.81,8.44))
		await lights(i)
		check(s.volume[i]>=1 and s.lamps[i]==3,"basins and lamps")
		print("Kitchen ",i," at ",floori(g.elapsed))
		if i<s.BAYS-1:
			await walk(mid+at(15.11,-9.71),mid+at(16.89,-7.79))
			await walk(mid+at(-1.98,-9.71),mid+at(1.98,-7.79))
	await end()
