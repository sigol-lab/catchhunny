extends "res://tests/field_replay.gd"

func arc(i: int,k: int):
	var edge: int = s.edge_at(i,0)
	var count := posmod(k-edge+8,16)-8
	while absi(count)>2:
		edge = posmod(edge+signi(count)*2,16)
		count -= signi(count)*2
		await walk(s.contact(i,edge),s.contact(i,(edge+8)%16),0.17)
	await walk(s.contact(i,posmod(k,16)),s.contact(i,posmod(k+8,16)),0.095)

func circle(i: int):
	var edge: int = s.mask_edge(i)
	await arc(i,edge)
	action(0,"punch")
	check(s.marked(i),"engraving")
	for j in 2:
		await arc(i,s.bolt(i,j))
		for p in 2:
			action(1-p,"grab")
			g.acting[1-p] = true
			await advance(7)
			action(p,"punch")
			await advance(13)
			stop(1-p)
	check(int(s.amount[i])==31,"legs")
	await arc(i,1)
	for grade in 3:
		for p in 2:
			g.sprinting[p] = foot
			while not foot and s.tool[p]!=grade:
				action(p,"strap")
				await advance(5)
			action(p,"grab")
			g.acting[p] = true
		var first := 1+grade*10
		for step in range(1,11):
			await arc(i,first+step)
			if i==(1 if s.COUNT==2 else 2) and grade==1 and step==5:
				save_resume()
				for p in 2:
					g.acting[p] = true
		for p in 2:
			stop(p)
			g.sprinting[p] = false
		for j in 16:
			check(s.ring[i*16+j]>=grade+1,"coat %d  "%grade+str(s.ring.slice(i*16,i*16+16)))
	check(s.ready(i),"ready")
	await arc(i,12)

func move_load(i: int,from: Vector3,to: Vector3):
	var left := at(-1.89,0)
	var right := at(1.89,0)
	await walk(from+left,from+right)
	action(0,"grab")
	action(1,"grab")
	check(s.hand==[i,i],"lift")
	await advance(21)
	await walk(to+left,to+right,0.23)
	await advance(31)
	action(0,"grab")
	await advance(14)
	check(s.hand==[-1,-1],"put down")

func run():
	await begin(36)
	for i in ([0,1] if s.COUNT==2 else [0,2,1]):
		var from: Vector3 = s.stock(i)
		var work: Vector3 = s.bench(i)
		var to: Vector3 = s.display(i)
		var via := at(from.x,from.z+4.51)
		if i>0:
			await walk(at(-2.41,via.z),at(2.41,via.z))
		await walk(via+at(-2.21,0),via+at(2.21,0))
		await move_load(i,from,work)
		check(s.state[i]==s.RESTING,"on bench")
		var pn: int = i%2
		var sp: Vector3 = s.supply(i)
		var side := 2*pn-1
		await one(pn,sp+at(-side*1.47,0))
		action(pn,"grab")
		check(s.hand[pn]==i+s.COUNT,"spare")
		await advance(24)
		await one(pn,work+at(2.29*side,0))
		await advance(23)
		action(pn,"grab")
		check(s.state[i+s.COUNT]==s.STOWED,"attach")
		await advance(13)
		await circle(i)
		await move_load(i,work,to)
		check(s.state[i]==s.FIXED,"delivery")
		print("Finish ",i," ",floori(g.elapsed))
	await end()
