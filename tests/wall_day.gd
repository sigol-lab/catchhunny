extends SceneTree
## Opt-in real-time check. No time scale, calendar writes or abbreviated phases.
## See tools/check_day.py, which starts both clients with isolated saves.
class Observer:
	extends "res://yard.gd"
	var base := -1.0
	var stage := -1
	var milestone := 0
	var errors := 0
	const RoadUserBody = preload("res://village/road_body.gd")
	const PARK := Vector3(-61,0,-15)
	var limit := 2402
	var final_phase := 2
	var ride_goal := 0
	var done := 0
	var braking := false
	var direction := Vector2.ZERO
	var start_at := Vector3.ZERO
	var travel := 0.
	var queued := 0
	var move_ticks := 0
	var high_speed := 0.
	var obstacles := {}
	var drive_start := 0.
	var drive_wall := 0
	var next_board := 2.
	var step_id := 0
	var until := 0.
	var warmed := 0
	var peak := 0
	var baseline_orphans := -1
	var peak_orphans := 0

	func prepare_run(t: float):
		braking = "--braking" in args
		if "--marathon" in args or "--rehearse" in args or braking:
			var long_run := "--marathon" in args
			limit = 10802 if long_run else 66
			final_phase = 8 if long_run else 0
			ride_goal = 1000 if long_run else 15
			if braking:
				limit = 66 if "--rehearse" in args else 2402
				final_phase = 0 if limit==66 else 2
				ride_goal = 8 if limit==66 else 200
				next_board = 5.
			# Start on the verge. The nose overlaps a walking path. No
			# further pose, seating or clock corrections from the harness.
			if my==0:
				if not book.path.get_file().begins_with("test_") or cloud or t>8.:
					print("FAIL expected a fresh test session")
					get_tree().quit(1)
					return
				var car = site.rigs[2]
				car.transform = Transform3D(Basis.IDENTITY,PARK)
				car.target_pose = car.transform
				car.update_gear()
				car.contacts.sync_guard()
				Space.place_vehicle(car)
				for i in 2:
					site.mount_item(car,i,i)
					players[i].position = car.to_global(Vector3((i*2-1)*1.88,.08,car.spec[5]))
					players[i].force_update_transform()
				site.settling.clear()
				site.follow_cargo()
		elif "--quick" in args:
			limit = 7
			final_phase = 0

	# Place both workers once, then use real actions. Seat 1 releases the
	# throttle and taps F in the same frame. The host must inherit the cab
	# on the ground, exit and be able to board again with both cases intact.
	func manoeuvre(t: float):
		motion[my] = Vector2.ZERO
		if done>=ride_goal or not site or (my and target.is_empty()): return
		var car = site.rigs[2]
		if t>next_board+6.75 or car.position.distance_to(PARK)>1.6 and t>3.:
			print("FAIL handoff ",done," step ",step_id," t ",t," seats ",seat," car ",car.position," v ",car.speed," crew ",players[0].position," ",players[1].position)
			get_tree().quit(1)
			return
		match step_id:
			0:
				if t>=next_board and (not seat.has(true) or car.pilot==1):
					if my==1: request("ride")
					step_id = 1
			1:
				if car.pilot==1 and seat[1]:
					if my==0: request("ride")
					step_id = 2
			2:
				if seat==[true,true] and car.pilot==1 and car.rider==0:
					start_at = car.position
					until = t+.42
					direction = Vector2.UP if car.position.z>PARK.z else Vector2.DOWN
					step_id = 3
			3:
				if t>=until:
					obstacles.clear()
					high_speed = 0.
					move_ticks = 0
					drive_start = t
					drive_wall = Time.get_ticks_msec()
					step_id = 4
			4:
				high_speed = maxf(high_speed,absf(car.speed))
				if my==0:
					if motion[1]!=Vector2.ZERO:
						move_ticks += 1
						var hit := KinematicCollision3D.new()
						if car.test_move(car.global_transform,car.basis.z*motion[1].y*.045,hit,.001,true):
							var other = hit.get_collider()
							var kind := str(other.kind) if other is RoadUserBody else "solid"
							obstacles[kind] = obstacles.get(kind,0)+1
					if not braking_exit.is_empty():
						queued += 1
						step_id = 5
					elif not seat[1]: step_id = 5
				elif t<drive_start+.35:
					motion[1] = direction
					move_ticks += 1
				else:
					request("ride")
					step_id = 5
			5:
				if car.pilot==0 and seat==[true,false]:
					var stride := start_at.distance_to(car.position)
					print("BRAKE role=",my," n=",done+1," ticks=",move_ticks," peak=",high_speed," stride=",stride," t=",t-drive_start," ms=",Time.get_ticks_msec()-drive_wall," at=",car.position," fuel=",car.controls_cab.reserve()," cases=",site.tie_down.count(car)," near=",obstacles)
					verify(stride>.05 and stride<1.2 and absf(car.speed)<.01 and site.tie_down.count(car)==2,"stopped with both cases "+str([stride,car.speed]))
					travel += stride
					until = t+.5
					step_id = 6
			6:
				if t>=until:
					if my==0: request("ride")
					step_id = 7
			7:
				if not seat.has(true) and car.pilot==-1 and car.rider==-1:
					done += 1
					next_board += 7.4 if limit==66 else 11.8
					step_id = 0
					if done%10==0 or limit==66:
						print("BOTH OUT ",my," rides=",done," time=",t," metres=",travel," queued=",queued)

	func ride(t: float):
		if done>=ride_goal or not site or (my and target.is_empty()): return
		var car = site.rigs[2]
		if t>next_board+5.9 or car.position.distance_to(PARK)>.65 and t>1.5:
			print("FAIL boarding ",done," phase ",step_id," seats ",seat," driver ",car.pilot," rider ",car.rider," positions ",players[0].position," ",players[1].position," truck ",car.position)
			get_tree().quit(1)
			return
		var driver_id := done%2
		match step_id:
			0:
				if t>=next_board and car.rider==-1 and (not seat.has(true) or (my!=driver_id and car.pilot==driver_id)):
					if my==driver_id: request("ride")
					step_id = 1
			1:
				if car.pilot==driver_id and seat[driver_id]:
					if my!=driver_id: request("ride")
					step_id = 2
			2:
				if seat==[true,true] and car.pilot==driver_id and car.rider==1-driver_id:
					verify(site.tie_down.count(car)==2,"load lost while boarding")
					until = t+.65
					step_id = 3
			3:
				if t>=until:
					if my!=driver_id: request("ride")
					step_id = 4
			4:
				# The passenger can receive both exits in one state frame.
				if not seat[1-driver_id] and car.rider==-1 and (my!=driver_id or (seat[driver_id] and car.pilot==driver_id)):
					if my==driver_id: request("ride")
					step_id = 5
			5:
				if not seat.has(true) and car.pilot==-1 and car.rider==-1:
					done += 1
					next_board += 10. if ride_goal>=1000 else 4.
					step_id = 0
					if done%100==0 or done==ride_goal:
						print("BOTH OUT ",my," rides=",done," time=",t)

	func sample(t: float,elapsed: float):
		var used := OS.get_static_memory_usage()
		var lost := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		if t>=(300 if limit>300 else 8):
			if not warmed:
				warmed = used
				baseline_orphans = lost
			peak = maxi(peak,used)
			peak_orphans = maxi(peak_orphans,lost)
		print("Sample %d t=%.3f elapsed=%.3f mem=%.2fMB nodes=%d orphans=%d rides=%d"%[my,t,elapsed,used*0.000001,Performance.get_monitor(Performance.OBJECT_NODE_COUNT),lost,done])

	func verify(ok: bool,problem: String):
		if not ok:
			print("FAIL ",problem)
			errors += 1

	func smoke(_dt: float) -> void:
		if not online or (my==1 and not calendar.synced):
			if base>=0 and not online:
				if my==0 and stage==final_phase and calendar.seconds>=limit-1.:
					# A guest exiting leaves the host waiting for the same invitation.
					finish()
				else:
					print("FAIL unexpected stop in stage ",stage)
					get_tree().quit(1)
			return
		var wall := Time.get_ticks_usec()*0.000001
		var t := calendar.seconds
		if base<0.0:
			base = wall-t
			prepare_run(t)
			verify(t<8.0 and calendar.date_text()=="1월 1일","fresh clock")
		var phase := calendar.phase_id()
		if phase!=stage:
			verify(phase==stage+1,"skipped phase")
			stage = phase
			verify(calendar.night()==(phase%2==1),"wrong phase")
			verify(calendar.date_text()==("1월 %d일"%(1+floori(phase*.5))),"wrong day")
			verify(absf(wall-base-t)<6.0,"time drift "+str(wall-base-t))
			verify(my or calendar.seconds<0.1 or book.data.get(calendar.KEY,-1)>=t-0.1,"phase checkpoint")
			print("PHASE %d t=%.3f elapsed=%.3f %s %s"%[phase,t,wall-base,calendar.date_text(),calendar.countdown()])
		if braking: manoeuvre(t)
		elif ride_goal>0: ride(t)
		if t>=milestone:
			sample(t,wall-base)
			milestone += 300 if limit>300 else 10
		if t>=limit+(0 if my else 3):
			finish()

	func finish():
		test = false
		verify(stage==final_phase,"all phases")
		verify(done==ride_goal,"all boarding cycles")
		if braking:
			verify(travel>ride_goal*.1 and (my or queued*10>=ride_goal*9),"braking before transfer")
			print("Guest parking ",my," travel=",travel," queued=",queued," transfers=",done)
		var elapsed := Time.get_ticks_usec()*0.000001-base
		verify(absf(elapsed-calendar.seconds)<6.,"clock drift")
		sample(calendar.seconds,elapsed)
		if warmed>0:
			print("Static bytes ",warmed," peak ",peak," growth %.3f%%"%((peak-warmed)*100./warmed)," extra orphans ",peak_orphans-baseline_orphans)
			verify(peak<=warmed*1.10 and peak_orphans<=baseline_orphans+1,"growth since warmup")
		if ride_goal:
			verify(not seat.has(true) and site.tie_down.count(site.rigs[2])==2,"final vehicle")
		if my==0:
			verify(calendar.flush(self) and not calendar.failed,"save")
			verify(book.data.rows.is_empty(),"calendar ledger noise")
		if not errors:
			print("PASS realtime room ",my," at %.3f"%calendar.seconds)
		get_tree().quit(mini(1,errors))

func _initialize():
	var args := OS.get_cmdline_user_args()
	if not "--smoke" in args or not OS.get_environment("CH_TEST_INVITE").is_absolute_path():
		printerr("Use tools/check_day.py")
		quit(1)
		return
	root.add_child.call_deferred(Observer.new())
