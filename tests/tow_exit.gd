extends "res://tests/click.gd"
## Enter from the village and keep both roles in a stopped tow truck.
## A collision can use the full 22 cm of clearance under the chassis.
const Trip = preload("res://tests/drive_steps.gd")
const LOW := Vector3(0.64,-0.219,-60.02)

func board_low(r,driver: int):
	r.transform = Transform3D(Basis(Vector3.UP,-.029),LOW)
	r.speed = 0.
	r.force_update_transform()
	check(r.board(driver) and r.board(1-driver),"two occupants")
	g.site.reseat()
	await frames(2)
	if not r.operating:
		key(KEY_Q)
	await frames(2)
	check(r.operating and g.seat==[true,true],"deck down with both seats in use")

func exercise(job: int):
	Trip.ask(g,job)
	var issue := Trip.approach(g)
	check(issue.is_empty(),"entry "+issue)
	if issue:
		return
	await frames(3)
	var r = g.site.winch
	await board_low(r,1)
	# A server-side guest tap must promote the other player to driver.
	g.decide(1,"ride")
	check(g.seat==[true,false] and r.pilot==0,"guest driver out")
	key(KEY_F)
	check(g.seat==[false,false] and r.pilot<0,"promoted passenger out")
	if g.seat.has(true):
		return
	for actor in g.players:
		check(actor.position.y>0. and not g.visit.off_property(g,actor.position),"safe exit location")
	check(g.players[0].position.distance_to(g.players[1].position)>.93,"distinct exits")
	await board_low(r,0)
	key(KEY_R)
	await frames(2)
	check(not r.operating and is_zero_approx(r.position.y),"recover restores road height")
	key(KEY_F)
	g.decide(1,"ride")
	check(g.seat==[false,false],"both out after recovery")
	r.position.y = LOW.y
	r.speed = 1.0
	g.site.reseat()
	r.steer(DT,Vector2.ZERO)
	check(is_zero_approx(r.position.y),"travel restores road height")
	r.speed = 0.
	for p in 2:
		Trip.stand(g,p,g.street().check_in()+Vector3(1.6*p-.8,0,2.))
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	await frames(3)
	check(g.job==41 and not g.roster.busy(g),"normal close after dismount")
	check(g.shifts.cards.has(job) and not g.book.data.has("visit"),"can start fresh or resume")
	check(g.book.data.rows.is_empty() and g.book.data.cash==0,"no payout on cancellation")

func start():
	g.args.append("--tour")
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/tow_exit_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.enabled = false
	g.online = true
	g.started = true
	g.enter()
	g.configure_work(41,false)
	await frames(3)
	for job in [12,13]:
		await exercise(job)
		if errors:
			break
	g.sound.stop_all()
	g.online = false
	g.started = false
	g.queue_free()
	await process_frame
	await process_frame
	if not errors:
		print("PASS both tows, low chassis, two exits, driver swap, recovery, close and saved retry")
	quit(int(errors!=0))
