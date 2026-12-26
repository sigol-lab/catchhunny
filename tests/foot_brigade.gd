extends "res://tests/field_replay.gd"

func run():
	await begin(48)
	for lot in s.LOTS:
		var z: float = s.dock(lot)
		await walk(at(-2,z+1.5),s.pump(lot))
		action(1,"grab")
		check(s.flowing&(1<<lot)!=0,"hydrant")
		for high in ([false,true] if detour else [true,false]):
			for k in ([0,1,2,6] if detour else [2,1,0,6]):
				var j: int = lot*s.HOT+k
				var twin: bool = k==6
				var mate: int = j if twin else j+3
				var a: Vector3 = s.vent_pos(j) if high else s.hotspot(j)
				var b: Vector3 = s.vent_pos(mate) if high else s.hotspot(mate)
				# The last vent is directly above the rescue crate.
				var spread := 2.05 if detour and twin and high else .64
				await walk(a+at(-spread,0),b+at(spread,0),.27)
				g.acting = [true,true]
				g.sprinting = [true,true]
				if detour:
					await advance(90)
					g.acting = [false,false]
					await advance(45)
					g.acting = [true,true]
				await advance(351)
				if s.spray_time[j+(s.FIRES if high else 0)]<1 or s.spray_time[mate+(s.FIRES if high else 0)]<1:
					await advance(350)
				g.acting = [false,false]
				g.sprinting = [false,false]
				check(s.spray_time[j+(s.FIRES if high else 0)]>=1,"extinguish "+str([j,high,s.hit_by]))
		var c: Vector3 = s.crate_spot(lot)
		await walk(c+at(-2.077,0),c+at(2.077,0))
		for pn in 2: action(pn,"grab")
		check(s.hand==[lot,lot],"crew")
		await advance(25)
		var goal: Vector3 = s.safe_at(lot)
		await walk(goal+at(-1.963,0),goal+at(1.963,0),.22)
		await advance(30)
		action(lot%2,"grab")
		await advance(14)
		check(s.state[lot]==s.FIXED,"safe")
		if resume_walk and lot+1==s.LOTS/2: save_resume()
	await end()
