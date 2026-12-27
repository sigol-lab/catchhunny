extends "res://tests/split_shift.gd"
## Optional long pass. Start a fresh host and a clean guest for every lot.
## Keep the old host wallet and a courier at the depot while the other
## player walks out, then close from two separate positions.

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	var count := 0
	for id in D.R.LOTS:
		if g.job!=41 or errors>0:
			break
		D.ask(g,id)
		var courier := count%2
		var p := 1-courier
		D.stand(g,courier,g.street().counter()-Vector3.BACK*0.77)
		D.stand(g,p,g.street().check_in())
		g.street().travel_tick(0.58)
		g.visit.message_time = 0
		g.visit.advance(g,DT)
		check(g.job==id and g.street_plot,"job opening "+str(id))
		g.motion[p] = Vector2.UP
		await advance(60)
		g.motion[p] = Vector2.ZERO
		check(not g.on_road(p) and g.on_road(courier),"separate job roles "+str(id))
		await reboot()
		check(g.street_plot and g.job==id and g.street().close_to_counter(courier),"separate reload "+str(id))
		if g.job!=id or not g.street_plot:
			break
		await advance(10)
		check(not g.street().supplied() or g.street().kits().is_empty(),"no phantom delivery")
		check(g.visit.incoming_cars.is_empty() and not g.finished,"no free reward while waiting")
		g.motion[p] = Vector2.DOWN
		await advance(81)
		g.motion[p] = Vector2.ZERO
		check(g.on_road(p) and g.on_road(courier),"can walk out after reopening "+str(id))
		g.decide(1,"vote41")
		g.decide(0,"vote41")
		check(g.job==41 and g.street().ticket<0 and g.book.data.cash==0,"close "+str(id))
		count += 1
		print("reload ",id," ",count," of ",preload("res://village/addresses.gd").LOTS.size())
	check(count==preload("res://village/addresses.gd").LOTS.size(),"every property restored")
	g.online = false
	g.started = false
	g.free()
	if peer.is_inside_tree():
		peer.free()
	space.free()
	await process_frame
	if not errors:
		print("PASS both game instances reopened on all ",count," jobs with courier still at the depot")
	quit(int(errors>0))
