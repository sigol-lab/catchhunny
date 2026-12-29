extends "res://tests/field_replay.gd"

func pair_route(point0: Vector3,point1: Vector3):
	if point0.x>point1.x:
		var z: float = minf(pos(0).z,pos(1).z)
		await walk(at(pos(0).x,z-5.8),at(pos(1).x,z-3.7))
		await walk(at(point0.x,z-5.8),at(point1.x,z-3.7))
	await walk(point0,point1)

func run():
	await begin(16)
	var legs: int = s.BOXES/6
	for leg in legs*s.DEPARTURES:
		var r: Rig = s.van
		if leg==0:
			await one(0,r.position+at(-2.16,1.14))
			action(0,"ride")
			action(0,"strap")
			action(0,"ride")
		if leg>0:
			await walk(r.position+at(-2.41,0.55),r.position+at(2.41,0.55))
			action(0,"ride")
			action(1,"ride")
			await straight(0,r,at(0,s.DOCK),true,0.188)
			await advance(12)
			action(0,"strap")
			for p in 2:
				action(p,"ride")
		check(r.open,"lower lift")
		# A straight line to the outermost pair runs through the parked scooter.
		if creative and leg>0:
			await walk(at(-2.46,35.56),at(2.46,35.56))
		for pair in 3:
			var j: int = (leg%legs)*6+(2-pair if creative else pair)*2
			var home: Vector3 = s.home_spot(j)
			await walk(home, s.home_spot(j+1),1.06)
			for p in 2:
				action(p,"grab")
				if variant and creative: action(p,"strap")
				action(p,"punch")
				if variant and not creative: action(p,"strap")
			check(s.hand==[j,j+1],"collect pair")
			await walk(at(-1.23,home.z-1.06),at(1.23,home.z-1.06))
			await walk(r.position+at(-1.11,4.86),r.position+at(1.11,4.86),0.062)
			await advance(19)
			action(0,"grab")
			action(1,"grab")
			check(s.cargo_count(r)==2*(pair+1),"load pair %d positions %s / %s"%[pair,s.goods[j].position,s.goods[j+1].position])
			await advance(12)
		action(0,"ride")
		action(1,"ride")
		check(r.pilot==0 and r.rider==1,"both ride")
		action(0,"strap")
		await straight(0,r,at(0,s.STOP),false,0.22)
		await advance(16)
		if leg==legs-1:
			save_resume()
			r = s.van
		for pn in 2:
			action(pn,"ride")
		for pair in 3:
			var z := r.position.z+0.47+pair*0.97
			await walk(at(-2.15,z),at(2.15,z),0.094)
			action(0,"grab")
			action(1,"grab")
			var a: int = s.hand[0]
			var b: int = s.hand[1]
			check(a>=0 and b>=0,"unload")
			for p in 2:
				if s.upper(s.hand[p]):
					action(p,"ride")
			await walk(r.position+at(-3.31,-4.91),r.position+at(3.31,-4.91))
			var aa: Vector3 = s.doorstep(s.address(a))
			var bb: Vector3 = s.doorstep(s.address(b))
			if variant:
				await pair_route(aa+at(0,8.02),bb+at(0,8.02))
			else:
				await pair_route(aa+at(0,4.63),bb+at(0,4.63))
			await walk(aa+at(0,1.2),bb+at(0,1.2))
			await advance(19)
			action(int(creative),"grab")
			action(1-int(creative),"grab")
			await advance(13)
			check(g.work_done==leg*6+2*(pair+1),"hand over %d and %d"%[a,b])
			await walk(aa+at(0,7.43),bb+at(0,7.43))
			if aa.x>bb.x:
				await one(0,aa+at(0,5.86))
				await walk(at(-3.1,aa.z+5.86),at(3.1,bb.z+7.43))
			await walk(r.position+at(-2.31,-4.55),r.position+at(2.31,-4.55))
		print("Trip ",leg+1," time ",floori(g.elapsed))
	await end()
