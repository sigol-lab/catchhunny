extends "res://tests/field_replay.gd"
var r: Rig

func clear_tools():
	for j in range(0,s.SIDE,2):
		var a: Vector3 = s.debris(j)
		var b: Vector3 = s.debris(j+1)
		await walk(at(-8.01,a.z),at(8.01,b.z))
		if variant:
			await walk(a+at(-1.69,0),b+at(1.24,0))
			action(0,"punch")
			await advance(21)
			await one(0,a+at(-1.78,-1.74))
			await one(0,a+at(1.86,-1.74))
			await one(0,a+at(1.55,0),0.062)
			action(0,"punch")
			check(s.amount[j]==3,"trim")
		else:
			await walk(a+at(-1.19,0),b+at(1.19,0))
		action(0,"grab")
		action(1,"grab")
		check(s.hand==[j,j+1],"toys")
		await advance(19)
		await walk(a+at(0,2.2),b+at(0,2.2))
		await walk(at(-12.21,a.z+2.21),at(12.21,b.z+2.21))
		var bin0: Vector3 = s.deposit_pad(j)
		var bin1: Vector3 = s.deposit_pad(j+1)
		await walk(bin0+at(1.21,0),bin1+at(-1.21,0))
		await advance(24)
		action(0,"grab")
		action(1,"grab")
		check(s.state[j]==s.FIXED and s.state[j+1]==s.FIXED,"sorted")
		await advance(12)
	print("Cleared ",floori(g.elapsed))

func leaves():
	for j in range(s.SIDE-2,-1,-2):
		var a: Vector3 = s.waste[j]
		var b: Vector3 = s.waste[j+1]
		var aa: Vector3 = s.compost(j)
		var bb: Vector3 = s.compost(j+1)
		var v0 := (aa-a).normalized()
		var v1 := (bb-b).normalized()
		await walk(a-2.16*v0,b-2.16*v1)
		for k in 390:
			for pn in 2:
				var pos_leaf: Vector3 = s.waste[j+pn]
				if pos_leaf.y<0:
					stop(pn)
					continue
				var bin: Vector3 = s.compost(j+pn)
				var aim := (bin-pos_leaf).normalized()
				var target: Vector3 = pos_leaf-aim*1.92
				var go := aim.dot((pos_leaf-pos(pn)).normalized())
				if go<0.91:
					toward(pn,target,0.08)
					g.acting[pn] = false
				else:
					face(pn,aim+(target-pos(pn)).limit_length(0.37))
					g.acting[pn] = k>9 and s.distance(pos(pn),pos_leaf)<4.25
			if s.waste[j].y<0 and s.waste[j+1].y<0:
				break
			await advance()
		stop(0)
		stop(1)
		check(s.waste[j].y<0 and s.waste[j+1].y<0,"piles "+str(s.waste[j])+" "+str(s.waste[j+1]))
	print("Leaves ",floori(g.elapsed))

func run():
	await begin(30)
	if foot:
		await walk(at(-6.61,58.14),at(8.1,54))
		await clear_tools()
		await leaves()
		await walk(at(-8,51.-s.LENGTH),at(8,51.-s.LENGTH))
		for col in 6:
			var side := -1 if col%2==0 else 1
			var x := 5.5-col
			var start_z: float = 57. if side==1 else 51.-s.LENGTH
			var end_z: float = 57. if side==-1 else 51.-s.LENGTH
			await walk(at(-x,start_z),at(x,start_z))
			g.sprinting = [true,true]
			g.acting = [true,true]
			await walk(at(-x,end_z),at(x,end_z),.12,3500)
			g.sprinting = [false,false]
			stop(0)
			stop(1)
			check(s.clippings==0,"empty bag")
			if resume_walk and col==2: save_resume()
		await end()
		return
	r = s.mower
	await walk(at(-6.61,58.14),at(8.1,54))
	action(0,"ride")
	check(r.pilot==0,"ride")
	action(0,"strap")
	await straight(0,r,at(-5,49.96),false,0.17)
	check(not r.blade_down,"safety")
	await straight(0,r,at(-5,58.76),true)
	await advance(18)
	action(0,"grab")
	action(0,"ride")
	await clear_tools()
	await leaves()
	await walk(at(-6.52,r.position.z),at(8,56))
	action(0,"ride")
	check(r.pilot==0,"drive")
	for i in 6:
		var forward := i%2==0
		if not r.blade_down:
			action(0,"strap")
		await straight(0,r,at(-5.0+i*2.0,47.55-s.LENGTH if forward else 60.45),not forward,0.21,4500)
		await advance(12)
		action(0,"grab")
		check(not s.clippings,"dump")
		print("Lane ",i," cut ",s.mown," ",r.position," ",r.rotation.y," at ",floori(g.elapsed))
		if i in [2,4]:
			save_resume()
			r = s.mower
			check(s.fallen==s.SIDE,"leaf resume")
		if g.finished:
			break
	check(s.mown>=s.CUT,"area")
	await end()
