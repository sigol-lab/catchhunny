extends "res://tests/field_replay.gd"

func run():
	await begin(43)
	var brush: Rig = s.brush
	var truck: Rig = s.freight
	await walk(brush.position+at(1.98,0),truck.position+at(-2.16,0))
	action(0,"ride")
	action(1,"ride")
	check(brush.pilot==0 and truck.pilot==1,"split crew")
	action(0,"strap")
	for here in [at(-6.54,3.1),at(-6.54,-53.54),at(-6.54,-61.47),at(-2.48,-19),at(-2.48,2.1),at(-2.48,59.91),at(-2.48,-1.29),at(-2.48,-57.216)]:
		await straight(0,brush,here,here.z>brush.position.z,0.267)
		action(0,"grab")
		await advance(3)
		print("Route ",brush.position," ",s.swept_total," + ",s.in_bin)
	for n in s.BITS:
		if s.swept[n]!=2:
			print("Missed ",n," ",s.debris[n].position)
	check(s.swept_total==s.BITS,"both kerbs "+str(s.swept.find(0)))
	action(0,"strap")
	action(0,"ride")
	await one(0,at(-5.41,52),0.51,2100)
	for i in s.STOPS:
		if i==3:
			save_resume()
			truck = s.freight
		var z: float = s.lane(i)
		if i:
			await one(0,at(-4.62,s.lane(i-1)+5.23))
			await one(0,at(-4.62,z+2.72))
			action(1,"strap")
			await straight(1,truck,at(3.82,z-3.823),false,0.19)
		action(1,"strap")
		check(truck.operating,"work press")
		for j in range(i*4,i*4+4):
			var original: Vector3 = s.goods[j].position
			var off := signf(original.x)
			var beside := at(off*13,z+1.31)
			await one(0,beside)
			await one(0,original,1.378)
			action(0,"grab")
			check(s.hand[0]==j,"take "+str(j))
			await one(0,beside)
			var tip: Vector3 = truck.tool.tip_position()
			await one(0,tip+at(off*1.274,0.31))
			await advance(14)
			action(0,"grab")
			check(truck.snare==j,"on hopper "+str(s.goods[j].position)+" tip "+str(tip))
			g.motion[1] = Vector2.UP
			await advance(67)
			stop(1)
			action(1,"punch")
			await advance(104)
			check(s.amount[j]>0.94,"compressed")
			await one(0,s.goods[j].position,1.394)
			action(0,"grab")
			check(s.hand[0]==j,"bale "+str(j))
			var end_pos: Vector3 = s.depot(i,s.band(j))
			await one(0,end_pos,0.693)
			await advance(8)
			action(0,"grab")
			check(s.state[j]==s.FIXED,"sorted "+str(j))
		print("Street ",i," time ",roundi(g.elapsed)," s")
	await end()
