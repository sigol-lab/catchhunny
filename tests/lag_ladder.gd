extends "res://tests/lag_lift.gd"
## Measure a single stop. Neither player retries or widens the contact.
## The two-process version also exercises the real mouse button in the HUD.
class Spotter:
	extends "res://tests/live_machines.gd"
	func click(game,_where:=Vector2.ZERO):
		game.decide(0,"grab")

func timed_ladder(delay: int):
	reset_network(delay)
	var first := Spotter.new()
	var second := Spotter.new()
	g.configure_work(g.Job.MACHINES,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var ladder_car: Rig = yard.rigs[0]
	var gap := INF
	var tip := Vector3.ZERO
	var stop_at := 0.
	var high_tip := Vector3.ZERO
	var high_angle := 0.
	var elapsed := 0.
	for tick in 3800:
		frames += 1
		await physics_frame
		pump_network()
		var done0 := first.step(g,0,DT,send_host)
		var done1 := false
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			done1 = second.step(peer,1,DT,send_guest)
		if first.phase in [5,6]: elapsed += DT
		if second.phase in [5,6] and not stop_at and peer.site.rigs[0].height>=.706:
			stop_at = peer.site.rigs[0].height
			tip = peer.site.rigs[0].bucket.global_position
		g.tick(DT)
		if ladder_car.operating and ladder_car.height>high_angle:
			high_angle = ladder_car.height
			high_tip = ladder_car.bucket.global_position
		if gap==INF and (first.phase==7 or (first.phase==6 and first.age>1.65)):
			gap = (ladder_car.bucket.global_position+Vector3.UP).distance_to(yard.plugs[0].global_position)
			check(gap<2.26 and yard.lamp_bits==1,"contact at first stop")
			if errors: return
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2: report("F",g.live_frame())
		if done0 and done1:
			var travel := high_tip.distance_to(tip)
			print("Ladder ",delay*2000/60,"ms, angle ",stop_at," to ",high_angle,", moved ",travel," m, lamp ",gap," m, time ",elapsed)
			check(stop_at>=.706 and travel<.82 and elapsed<20.,"controlled stop")
			check(gap<2.26 and yard.lamp_bits==1 and peer.site.lamp_bits==1,"one confirmed repair")
			check(ladder_car.pilot==0 and g.seat==[true,false] and g.seat==peer.seat,"seat swap and safe exit")
			check(not g.finished and g.book.data.rows.is_empty(),"no accidental credit")
			return
	check(false,"ladder timeout "+str([delay,first.phase,second.phase]))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for delay in [18,1,3,9,15,21,30]:
		await timed_ladder(delay)
		if errors: break
	if not errors: print("PASS 33 to 1000ms ladder, extension, lamp contact, blocked exit, seat swap and final release")
	quit(int(errors>0))
