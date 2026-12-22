extends "res://tests/field_replay.gd"

var tandem := -1

func advance(n:=1):
	if tandem<0:
		await super.advance(n)
		return
	for tick in n:
		# Keep the roller on the freshly graded strip. The second operator
		# watches the surface independently of the driver's throttle.
		var r: Rig = s.roller
		var target_z: float = r.tool.contact.z-0.12
		var cell := clampi(roundi((s.section_z(0)-target_z)/1.93),0,s.LENGTH-1)
		if s.hard(tandem,cell)!=r.magnetic:
			action(1,"grab")
		if s.dozer.position.z> -56.9:
			var dir := Vector2(s.lane_x(tandem)-r.position.x,-3.15)
			var err := wrapf(atan2(-dir.x,-dir.y)-r.rotation.y,-PI,PI)
			g.motion[1] = Vector2(-err*1.82+r.wheel_input*0.21,-1).limit_length()
		await super.advance()

func pave():
	await walk(at(-8.624,51.44),at(-8.64,56.787))
	for pn in 2:
		action(pn,"ride")
		action(pn,"strap")
	check(s.dozer.pilot==0 and s.roller.pilot==1,"road machines")
	for lane in s.LANES:
		var x: float = s.lane_x(lane)
		if lane>0:
			await straight(1,s.roller,at(x,59.539),true,0.205,3000)
			await straight(0,s.dozer,at(x,51.734),true,0.205,3000)
		tandem = lane
		await straight(0,s.dozer,at(x,-58.011),false)
		check(s.grading==s.LENGTH*(lane+1),"graded "+str(s.grading)+" first at "+str(s.road.find(0)))
		await straight(1,s.roller,at(x,-50.641),false)
		tandem = -1
		check(s.rolling==s.LENGTH*(lane+1),"surface "+str(s.rolling)+" first at "+str(s.road.find(1)))
		print("Lane ",lane," done at ",roundi(g.elapsed)," s")
	for pn in 2:
		action(pn,"strap")
		action(pn,"ride")
	await walk(at(-6.258,-54.435),at(-6.261,-47.388))
	await walk(at(4.573,-54.435),at(5.262,-47.563))
	await walk(at(5.11,44.483),at(3.654,49.328),0.279,1813)
	await walk(s.auger.position+at(-2.186,-0.621),s.mixer.position+at(-2.296,0.953))
	for pn in 2:
		action(pn,"ride")
	check(s.auger.pilot==0 and s.mixer.pilot==1,"reach foundation line")

func rotate(pn: int,r: Rig,theta: float,rate: float):
	var diff := theta-r.yaw_arm
	g.motion[pn] = Vector2.LEFT*signf(diff)
	await advance(roundi(absf(diff)*60/rate))
	stop(pn)

func bore():
	var r: Rig = s.auger
	for row in s.ROWS:
		var p: Vector3 = s.anchor(row*2)
		var z := p.z-0.973-sqrt(r.reach*r.reach-pow(p.x-s.line_x(),2))
		await straight(0,r,at(s.line_x(),z),false,0.176)
		action(0,"strap")
		for k in 2:
			var j: int = 2*row+k
			var v: Vector3 = s.anchor(j)-r.to_global(at(0,0.973))
			await rotate(0,r,atan2(v.x,v.z),0.862)
			check(s.aim_hole==j,"aim drill "+str(j)+" tip "+str(r.tool.tip_position()))
			g.acting[0] = true
			g.motion[0] = Vector2.DOWN
			for tick in 242:
				if s.depths[j]>=1: break
				await advance()
			check(s.depths[j]>=1,"depth "+str(j))
			g.acting[0] = false
			g.motion[0] = Vector2.UP
			for tick in 227:
				if r.height>0.218: break
				await advance()
			stop(0)
		action(0,"strap")
		if row==s.ROWS/2:
			save_resume()
			r = s.auger
		if row%4==3:
			print("Boring ",s.bored," at ",roundi(g.elapsed)," s")
	await straight(0,r,at(s.line_x(),-61.721),false)
	check(s.bored==s.PITS and not s.cured,"all drilled")

func cast_piers():
	var r: Rig = s.mixer
	var point: Vector3 = r.tool.liquid_point(r.tool.range_time())-r.tail.global_position
	var radius: float = s.flat(point).length()
	for row in s.ROWS:
		var p: Vector3 = s.anchor(row*2)
		var z := p.z-3.134-sqrt(radius*radius-pow(p.x-s.line_x(),2))
		await straight(1,r,at(s.line_x(),z),false,0.177)
		action(1,"strap")
		if r.sway.x<0.23:
			action(1,"punch")
		for k in 2:
			var j: int = 2*row+k
			var v: Vector3 = s.anchor(j)-r.tail.global_position
			await rotate(1,r,atan2(v.x,v.z),1.3)
			check(s.aim_fill==j,"mixer aim "+str(j)+" point "+str(r.tool.contact))
			g.acting[1] = true
			await advance(127 if variant else 116)
			stop(1)
			check(s.fill[j]>=1,"filled "+str(j))
		action(1,"strap")
		if row%4==3:
			print("Pour ",s.cured," at ",roundi(g.elapsed)," s")
	check(s.cured==s.PITS,"all filled")

func run():
	await begin(46)
	await pave()
	await bore()
	await cast_piers()
	await end()
