extends "res://tests/field_replay.gd"

func move_x(r: Rig,x: float):
	for tick in 1160:
		var diff := x-r.position.x
		if absf(diff)<0.137 and absf(r.speed)<0.21:
			break
		var throttle := signf(diff)*minf(1,sqrt(absf(diff)*13.8)/float(r.spec[2]))
		if absf(r.speed)>sqrt(absf(diff)*14) or absf(diff)<0.08:
			throttle = 0
		g.motion[0] = Vector2(0,-throttle)
		await advance()
	stop(0)
	check(absf(r.position.x-x)<0.21,"loader stop "+str(x)+" actual "+str(r.position))

func tool(pn: int,param: String,value: float,rate: float):
	var r: Rig = s.vehicle(pn)
	var current: float = r.get(param)
	var diff := value-current
	var n := roundi(absf(diff)/(DT*absf(rate)))
	var dir := Vector2.RIGHT if param=="tilt" else Vector2.LEFT if param=="yaw_arm" else Vector2.UP
	g.motion[pn] = dir*signf(diff)
	await advance(n)
	stop(pn)

func cargo(j: int):
	var picker: Rig = s.picker
	var loader: Rig = s.loader
	var dump: Rig = s.dump
	var offset: Vector3 = s.hopper(j+1)-picker.to_global(at(0,0.827))
	offset.y = 0.0
	if not picker.operating:
		action(1,"strap")
	await tool(1,"yaw_arm",atan2(offset.x,offset.z),1.123)
	action(1,"punch")
	await tool(1,"reach",offset.length(),1.826)
	action(1,"punch")
	await tool(1,"height",1.115,1.534)
	action(1,"grab")
	check(picker.snare==j+1,"pickup wood "+str(picker.tool.tip_position())+" log "+str(s.goods[j+1].position))
	await tool(1,"height",3.93,1.534)
	action(1,"punch")
	await tool(1,"reach",4.29,1.826)
	action(1,"punch")
	await tool(1,"yaw_arm",-PI/2,1.123)
	action(1,"grab")
	check(s.owner_id[j+1]==dump.machine_id,"wood transfer "+str(picker.tool.tip_position())+" bed "+str(dump.position))
	await tool(1,"yaw_arm",0.173,1.123)
	if loader.operating:
		action(0,"strap")
	await move_x(loader,s.hopper(j).x-4.272)
	action(0,"strap")
	await tool(0,"height",0.437,1.474)
	action(0,"grab")
	check(loader.snare==j,"engine in bucket "+str(loader.tool.tip_position()))
	await tool(0,"height",3.247,1.474)
	action(0,"strap")
	await move_x(loader,-4.025)
	action(0,"strap")
	await tool(0,"tilt",-1.038,1.317)
	check(s.cargo_count(dump)==2,"engine delivery "+str(loader.tool.tip_position()))
	await tool(0,"tilt",0,1.317)

func run():
	await begin(44)
	await walk(s.loader.position+at(0,2.462),s.picker.position+at(-2.04,4.3))
	await one(1,s.picker.position+at(-2.04,-1.3))
	action(0,"ride")
	action(1,"ride")
	check(s.loader.pilot==0 and s.picker.pilot==1,"two drivers")
	for i in s.PAIRS:
		await cargo(i*2)
		if i+1<s.PAIRS:
			check(s.state[2*i+2]==s.RACK,"prepare next pair while travelling")
		if i==4:
			save_resume()
		var dump: Rig = s.dump
		action(1,"ride")
		await one(1,dump.position+at(2.054,-1.071),0.156)
		action(1,"ride")
		check(dump.pilot==1,"tipper entry")
		var dest: Vector3 = s.mill(s.ticket(i))
		await straight(1,dump,at(0,-14.834),false)
		await straight(1,dump,at(dest.x,s.FINISH),false,0.32)
		action(1,"strap")
		await tool(1,"height",0.577,0.542)
		action(1,"grab")
		for frame in 180:
			await advance()
			if s.stage==i+1: break
		check(s.stage==i+1,"unloaded pair "+str(i)+" truck "+str(dump.position)+" actual "+str(s.goods[2*i].position)+" / "+str(s.goods[2*i+1].position))
		print("Pair ",i+1," time ",roundi(g.elapsed)," s")
		if i+1==s.PAIRS:
			break
		await tool(1,"height",0,0.542)
		action(1,"strap")
		await straight(1,dump,at(0,-14.12),true)
		await straight(1,dump,at(0,s.LOAD),true,0.17)
		action(1,"ride")
		if pos(1).x<0:
			await one(1,at(-2.44,s.LOAD-4.38))
			await one(1,at(2.243,s.LOAD-4.38))
		await one(1,at(2.287,s.LOAD-1.978))
		action(1,"ride")
		check(s.picker.pilot==1,"back to logger")
	await end()
