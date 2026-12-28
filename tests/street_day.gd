extends SceneTree
## A full in-game day with the real physics server and both players. The
## lane-only soak in traffic.gd deliberately cannot catch a jam against a wall.
const Session = preload("res://net/session.gd")
const D = preload("res://tests/drive_steps.gd")
const DT := 1./60
const POINTS := [
	Vector2(0,5.81),Vector2(-65,0),Vector2(27,8),Vector2(107,-63),
	Vector2(-142,-60),Vector2(-109,110),Vector2(223,-34),Vector2(380,154),
	Vector2(-588,-430),Vector2(640,152),Vector2(-949,-1110),Vector2(1404,878)]
var g := Session.new()

func _initialize():
	call_deferred("run")

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = "res://.tests/road_day_%d_%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.started = true
	g.configure_work(41,true)
	g.on_packet("+",PackedByteArray())
	await physics_frame
	var s = g.street()
	var sim = s.traffic
	var distance := PackedFloat64Array()
	var stopped := PackedInt32Array()
	var longest := 0
	var peak := 0
	var errors := 0
	distance.resize(sim.N)
	stopped.resize(sim.N)
	var rush_checks := {120:24,248:28,1380:24,1550:28,2330:24}
	for tick in 144000:
		if tick%12000==0:
			for p in 2:
				var at: Vector2 = POINTS[(tick/12000+p*3)%POINTS.size()]
				var world := Vector3(at.x,g.floor_at(Vector3(at.x,0,at.y)),at.y)
				D.stand(g,p,world)
		# This probe calls tick directly, bypassing Session.simulate and
		# Calendar.run. Advance exactly once, without writing an account.
		g.calendar.advance(DT)
		g.tick(DT)
		await physics_frame
		if tick%6: continue
		if tick%60==0 and rush_checks.has(tick/60):
			print("Fleet ",tick/60," ",sim.circulating())
			if sim.circulating()!=rush_checks[tick/60]:
				print("FAIL unexpected commuter count ",sim.circulating())
				errors += 1
		var active := 0
		for b in s.contacts.users:
			if not b.active: continue
			active += 1
			if b.offset.length()>2.90 or not b.global_position.is_finite():
				if errors<5: print("FAIL off lane ",b.position," ",b.offset)
				errors += 1
		peak = maxi(peak,active)
		for i in sim.N:
			distance[i] += .1*sim.pace[i]
			# Only an intentional rest in the actual bay is exempt. Waiting
			# for the lane at departure still counts against the 30s guard.
			var rest: bool = sim.in_bay(i) and (sim.off_duty&(1<<i))!=0
			stopped[i] = stopped[i]+1 if sim.pace[i]<.07 and not rest else 0
			longest = maxi(longest,stopped[i])
			if stopped[i]==300:
				print("FAIL stalled 30s at ",tick/60,"s, road user ",i," at ",sim.centre[i])
				errors += 1
		for a in s.pets.animals:
			if not a.pos.is_finite() or not s.pets.clear_at(s,a.pos):
				if errors<5: print("FAIL trapped animal ",a.pos)
				errors += 1
		for r in s.residents:
			if r.position.distance_to(r.origin)>2.098:
				if errors<5: print("FAIL resident far from desk ",r.origin," ",r.position)
				errors += 1
	if not is_equal_approx(g.calendar.seconds,float(g.calendar.PERIOD)):
		print("FAIL farm clock ",g.calendar.seconds)
		errors += 1
	var km := 0.
	for trip in distance:
		if trip<1000. or not is_finite(trip):
			print("FAIL road trip length ",trip)
			errors += 1
		km += trip*.001
	if peak<4 or peak>=s.contacts.users.size():
		print("FAIL activation range ",peak)
		errors += 1
	g.online = false
	g.started = false
	g.free()
	await process_frame
	if not errors:
		print("PASS 144000 physics ticks, 12 observation points, %.1f km, longest wait %.1fs, peak %d nearby bodies"%[km,longest*.1,peak])
	quit(int(errors>0))
