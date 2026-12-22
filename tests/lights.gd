extends "res://tests/field_replay.gd"

func joint(pn: int,param: String,value: float,rate: float):
	var r: Rig = s.vehicle(pn)
	var current: float = r.get(param)
	var offset := value-current
	var d := Vector2.LEFT if param=="yaw_arm" else Vector2.RIGHT if param=="reach" and r==s.rigs[1] else Vector2.UP
	g.motion[pn] = d*signf(offset)
	await advance(roundi(absf(offset)*60/rate))
	stop(pn)

func aim(r: Rig,i: int):
	var delta: Vector3 = s.lanterns[i].position-r.position
	if r.machine_id==0:
		delta -= at(0,1.523-0.39,1.893+1.106+0.125)
		await joint(0,"height",atan2(delta.y,s.flat(delta).length()),0.51)
		await joint(0,"yaw_arm",atan2(delta.x,delta.z),0.91)
		await joint(1,"reach",delta.length(),2.48)
	else:
		await joint(0,"height",delta.y-0.761-0.117-1.106,1.881)
		await joint(1,"reach",delta.z-0.86,1.17)
	check(s.nearest_lantern(r)==i,"socket "+str(i)+" hand "+str(r.bucket.global_position)+" goal "+str(s.lanterns[i].position))
	if i==0:
		action(1,"punch")
		g.acting[1] = true
		await advance(21)
		stop(1)
		check(s.fixes[0]==0 and s.flash[0]>0,"wrong color")
	while s.tool[1]!=s.lens(i):
		action(1,"punch")
		await advance(4)
	g.acting[1] = true
	await advance(108)
	check(s.fixes[i]>0.59 and s.fixes[i]<0.75,"waiting for power")
	g.acting[0] = true
	await advance(61)
	stop(0)
	stop(1)
	check(s.fixes[i]==1,"lamp "+str(i))

func run():
	await begin(45)
	for lane in 2:
		var r: Rig = s.rigs[lane]
		if lane:
			await walk(at(-10.36,-57.78),at(-5.27,-56.315))
			await walk(at(5.795,-57.78),at(8.926,-56.315))
		await walk(r.position+at(-2.365,0),r.position+(at(0.43,-2.921) if lane else at(2.358,0)))
		for pn in 2:
			action(pn,"ride")
		check(r.pilot==0 and r.rider==1,"ride "+str(lane))
		for station in s.SPANS:
			var k: int = s.SPANS-1-station if lane else station
			if station>0:
				await straight(0,r,s.curb(lane,k),lane>0,0.153)
			action(0,"strap")
			check(r.operating,"outriggers")
			for j in s.EACH:
				var i: int = lane*s.EACH*s.SPANS+k*s.EACH+j
				await aim(r,i)
				if not lane and i==16:
					save_resume()
					r = s.rigs[lane]
					check(r.rider==1 and s.lit[0]==17,"preserve cage position")
			print("Span ",lane," ",k," at ",roundi(g.elapsed)," s")
			action(0,"strap")
			for frame in 213:
				if not r.tool.raised(): break
				await advance()
		for pn in [1,0]:
			action(pn,"ride")
		check(not g.seat.has(true),"fold before stepping out")
	await end()
