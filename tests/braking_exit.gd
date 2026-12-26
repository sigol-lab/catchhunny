extends "res://tests/lag_lift.gd"
## An exit tap based on the last stationary frame can arrive as the end of
## an acceleration pulse, with neutral motion on a different, lossy channel.
func input_tick(axis: Vector2):
	peer.motion[1] = axis
	g.on_packet("M",peer.view.motion_frame(peer,DT))
	await physics_frame
	g.tick(DT)

func stop_at_door(index: int,mode: String):
	var car: Rig = yard.rigs[index]
	line(car,Vector3(-61,0,-15))
	car.speed = 0.
	g.motion[1] = Vector2.ZERO
	if g.seat[1]: g.decide(1,"ride")
	await board(car,1)
	sync()
	var copy: Rig = peer.site.rigs[index]
	for t in (51 if mode=="fast" else 20):
		await input_tick(Vector2.UP)
	var v := car.speed
	var leave := peer.intent("ride")
	check(copy.speed==0 and car.speed>.66 and car.pilot==1 and leave==g.intent("ride"),"different speed, same car, "+mode)
	if mode=="before": await input_tick(Vector2.ZERO)
	g.on_packet("A",leave.to_ascii_buffer())
	g.on_packet("A",leave.to_ascii_buffer())
	check(g.seat[1],"no doors during motion")
	if mode=="rejoin":
		g.start_play()
		peer.start_play()
		sync()
	for t in 49:
		if mode=="silent":
			g.motion[1] = Vector2.ZERO
			await physics_frame
			g.tick(DT)
		else:
			var moving := (mode=="after" and t<4) or (mode=="again" and t in range(2,13))
			await input_tick(Vector2.UP if moving else Vector2.ZERO)
		if not g.seat[1]:
			check(car.speed==0 and car.pilot==-1 and not g.players[1].position.is_equal_approx(car.position),"safe dismount")
			break
	sync()
	print("stop ",car.kind," ",mode," from ",v," m/s, note ",car.site.denial(1)," seated ",g.seat)
	if mode in ["before","after"]:
		check(not g.seat[1] and peer.seat==g.seat,"single exit after stop "+mode)
		g.decide(1,leave)
		check(not g.seat[1],"old exit never boards")
	else:
		check(g.seat[1] and peer.seat==g.seat,"discarded exit "+mode)
		g.decide(1,"ride")
		check(not g.seat[1],"manual exit after cancellation")
	line(car,car.starting.origin,car.starting.basis.get_euler().y)
	peer.view.new_session()
	g.start_play()
	peer.start_play()

func start():
	setup_pair()
	g.legacy_test = true
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	g.configure_work(g.Job.VILLAGE,false)
	g.start_play()
	peer.start_play()
	await physics_frame
	yard = g.site
	for model in [2,0]:
		for profile in ["after","before","again","silent","fast","rejoin"]:
			await stop_at_door(model,profile)
			if errors: break
		if errors: break
	check(g.book.data.rows.is_empty() and peer.book.data.rows.is_empty(),"no financial changes")
	if not errors: print("PASS 12 guest cart and pickup stopping races, stale speed, double tap, reorder, acceleration, timeout and reconnect")
	quit(int(errors>0))
