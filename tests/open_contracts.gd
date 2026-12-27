extends "res://tests/independent.gd"
# Contract boundary test. The callback stands in for the job's final
# objective except for the sofa and the legacy pending receipt.
func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = "res://.tests/open_%d.json"%Time.get_ticks_usec()
	g.started = true
	g.online = true
	g.configure_work(41,false)
	await physics_frame
	for id in [0,1,2]+g.Atlas.SITES:
		var town = g.street()
		D.ask(g,id)
		var p := seen%2
		D.stand(g,1-p,town.counter())
		D.stand(g,p,town.check_in()-Vector3.BACK*0.51)
		await frames(35)
		if g.job!=id or not g.street_plot:
			check(false,"arrival "+str(id))
			break
		check(not town.supplied() and not g.finished and g.visit.incoming_cars.is_empty(),"no equipment or early award")
		var cash: int = g.book.data.cash
		var rows: int = g.book.data.rows.size()
		if id==0:
			g.sofa.position = g.RUG+Vector3.UP*0.59
			g.sofa.linear_velocity = Vector3.ZERO
			await frames(108)
			check(not g.parked and not g.belted,"never used truck")
		elif id==1:
			g.visit.waiting_for = p
			await frames(3)
		else:
			g.pay_work(p)
		check(g.finished and g.visit.waiting_for<0,"unconditional receipt")
		g.pay_work(1-p)
		check(g.book.data.cash==cash+g.Atlas.payment(id,g.elapsed) and g.book.data.rows.size()==rows+1,"one payment")
		D.stand(g,p,town.check_in()+Vector3.BACK*4)
		g.decide(1,"vote41")
		g.decide(0,"vote41")
		await frames(3)
		if g.job!=41:
			check(false,"return")
			break
		seen += 1
	check(seen==g.Atlas.SITES.size()+3,"all paying jobs")
	# Empty matching rental enters under power, with both boxes at the depot.
	if g.job==41:
		D.ask(g,12)
		var town = g.street()
		D.stand(g,1,town.depot_point()+Vector3(9,0,2))
		D.stand(g,0,town.counter()-Vector3.BACK*0.774)
		g.decide(0,"grab")
		if town.rigs.size()>town.HIRES:
			var ride = town.rigs[town.HIRES]
			ride.transform = Transform3D(Basis.IDENTITY,town.gate()+Vector3(2.72,0,8.5))
			ride.force_update_transform()
			D.stand(g,0,ride.to_global(Vector3(-1.83,0,0)))
			g.decide(0,"ride")
			g.motion[0] = Vector2.UP
			for tick in 260:
				await frames(1)
				if g.street_plot and not g.visit.incoming_cars.is_empty():
					break
			check(g.job==12 and g.street_plot and g.visit.incoming_cars.size()==1 and g.seat[0] and not town.supplied() and g.mounted_body(0)==g.site.winch,"empty rental crosses gate")
		else:
			check(false,"empty rental")
	g.free()
	await process_frame
	if not errors:
		print("PASS all ",seen," no-kit payout callbacks, duplicates, sofa physics, RC2 migration")
	quit(int(errors>0))
