extends "res://tests/loaded_gate.gd"
## Keep both drivers aboard. Back out past the close threshold and cancel
## in the street, then replay a stale property frame on the replica.

func after_stop():
	g.motion[0] = Vector2.DOWN
	for step in 540:
		await advance(1)
		if fork.position.z>yard.gate().z+10.5: break
	g.motion[0] = Vector2.ZERO
	await advance(105)
	keep("retreat")
	observe()
	check(g.visit.gate_ready(g),"closing in seats on street")
	var seconds: float = g.elapsed
	await advance(14)
	check(not g.counting_time() and g.elapsed==seconds,"both outside pauses bonus while still loaded")
	var start: Vector3 = car.position+yard.datum
	var site_packet := g.live_frame()
	var road := g.visit.live_packet(g)
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	await advance(4)
	print("Return job ",g.job," seats ",g.seat," fork ",fork.available," height ",car.position.y," old ",start," new ",car.position," driver ",yard.pilot_id)
	check(g.job==g.Job.VILLAGE and not g.street_plot and yard.ticket<0,"left contract")
	if errors: return
	keep("town")
	check(car.position.distance_to(start)<.12,"no pop on world rebase")
	sync()
	peer.on_packet("T",road)
	peer.on_packet("F",site_packet)
	check(peer.job==g.Job.VILLAGE and not peer.street_plot,"ignore old lot")
	check(peer.seat==[true,true] and peer.mounted_body(1)==peer.site.rigs[3],"driver in raised car after close")
	verify_lift("cancelled")
	g.decide(0,"strap")
	await drive(Vector2.DOWN,150)
	await advance(44)
	check(car.dynamics.mode==D.ROAD and not fork.dynamics.engaged() and car.position.y<.03,"outdoor landing")
	g.decide(1,"ride")
	g.decide(0,"ride")
	await advance(8)
	check(not g.seat.has(true) and g.book.data.rows.is_empty() and not g.book.data.has("visit"),"drop and exit after cancellation")

func success_text() -> String:
	return "PASS occupied load reverses out of lot, cancels in cab, lands in town, old site packets ignored"
