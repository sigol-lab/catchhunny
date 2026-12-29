extends "res://tests/field_replay.gd"

func swing(i: int):
	var r: Rig = s.dig
	var goal: Vector3 = s.goods[i].position-r.position
	var d: float = s.flat(goal).length()
	var yaw := -atan2(goal.x,-goal.z)+asin(0.54/d)
	var ext := sqrt(d*d-0.54*0.54)-0.15
	for j in 320:
		var delta: float = wrapf(yaw-r.yaw_arm,-PI,PI)
		if absf(delta)<0.04 and absf(ext-r.reach)<0.084:
			break
		g.motion[0] = Vector2(-delta*6.5,(r.reach-ext)*4.7).limit_length()
		await advance()
	stop(0)
	g.acting[0] = true
	await advance(26)
	stop(0)
	check(s.state[i]==s.LOOSE,"bucket %s vs %s"%( [r.bucket.global_position,s.goods[i].position] ))
	await advance(16)

func run():
	await begin(14)
	for k in s.SECTIONS:
		var base: Vector3 = s.center(k)
		var r: Rig = s.dig
		if foot:
			await walk(base+at(-2.4,1.91),base+at(8.34,3.88))
		elif k>0:
			await walk(r.position+at(-2.14,0),base+at(8.34,3.88))
		if not foot:
			action(0,"ride")
			if k>0:
				if r.operating:
					action(0,"strap")
				await straight(0,r,base,false,0.18)
				await advance(7)
			action(0,"strap")
			check(r.operating and r.pilot==0,"mode")
			check("수동 유압" in s.keys(0),"hydraulic control discoverable in both demolition sites")
		await one(1,base+at(6.98,2.1),1.23)
		action(1,"grab")
		check(s.hand[1]==6,"sign")
		await one(1,s.pile(k,2))
		action(1,"grab")
		await one(1,s.support(k,1))
		action(1,"strap")
		await one(1,base+at(2.99,0.14))
		for j in range(5,-1,-1):
			var dir: Vector2 = s.flat(s.goods[j].position-base).normalized()
			await one(1,base+at(dir.x,dir.y)*(3.61 if (j+k)%3==0 else 3.02),0.072)
			action(1,"punch")
			check((s.diagram&(1<<j))!=0,"mark "+str(j))
		await one(1,base+at(-3.15,0.56))
		if variant:
			await one(1,s.support(k,-1))
			action(1,"strap")
		await one(1,base+at(-7.22,1.36))
		if foot:
			await one(1,base+at(-1.5,1.11))
			for j in range(5,-1,-1):
				var point: Vector3 = s.goods[j].position
				var dir := (point-base).normalized()
				dir.y = 0
				var mid := point-dir*1.51
				var cross := dir.cross(Vector3.UP)*.61
				await walk(mid+cross,mid-cross,.09)
				g.acting[1] = true
				action(0,"punch")
				g.acting[1] = false
				check(s.state[j]==s.LOOSE,"two-person pry "+str(j))
				await advance(32)
		else:
			for j in range(5,-1,-1):
				await swing(j)
		await advance(81)
		if k==s.SECTIONS-1:
			save_resume()
			r = s.dig
		if not foot: action(0,"ride")
		if foot:
			await one(1,base+at(-6.7,3.25))
		await one(0,base+at(-2.62,2.91))
		await one(0,base+at(7.58,2.94))
		for j in 3:
			var a := 5-j
			var b := j
			var goal_a: Vector3 = s.goods[a].position
			var goal_b: Vector3 = s.goods[b].position
			if j==0:
				await walk(base+at(8,-8.26),base+at(-8,-8.26))
			else:
				await walk(at(pos(0).x,base.z-10.41),at(pos(1).x,base.z-8.62))
				await walk(at(6.1,base.z-10.41),at(-6.1,base.z-8.62))
			var outside_a := (goal_a-base).normalized()
			var outside_b := (goal_b-base).normalized()
			await walk(goal_a+outside_a*3.12,goal_b+outside_b*3.12)
			await walk(goal_a,goal_b,1.65)
			for p in 2:
				action(p,"grab")
			check(s.hand==[a,b],"panels %d,%d"%[a,b])
			await walk(at(goal_a.x,base.z-8.54),at(goal_b.x,base.z-8.54))
			var pa: Vector3 = s.pile(k,s.kind_for(k,a))
			var pb: Vector3 = s.pile(k,s.kind_for(k,b))
			if pa.x<0:
				await one(0,at(pos(0).x,base.z-10.57))
			await walk(at(pa.x,pos(0).z),at(pb.x,pos(1).z))
			await walk(pa,pb)
			action(0,"grab")
			action(1,"grab")
			await advance(16)
			check(g.work_done==(k*7+3+j*2),"pile sorting")
		print("Wing ",k," t=",floori(g.elapsed))
		if k+1<s.SECTIONS:
			if pos(0).x>0:
				await one(0,base+at(7.1,3.25))
				await one(0,base+at(-2.12,3.31))
			else:
				await one(1,base+at(-6.8,-7.26))
	await end()
