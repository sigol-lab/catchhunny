extends SceneTree
# Full-length control replay. Act and walk/steer are the only game inputs.
const Journey = preload("res://tests/town_walk.gd")
var from_town := "--from-town" in OS.get_cmdline_user_args()
const Game = preload("res://net/session.gd")
const Pilot = preload("res://tests/pilot.gd")
const Grid = preload("res://tests/walk_grid.gd")
var g: Game
var frames := 0
var current := -1
var pilot := -1
var trace := false
var overnight := false
var ivy := false
var hill := false
var start_at := 0
var through := 20
var trips := 0
var dist := 0.0

var foot := "--foot" in OS.get_cmdline_user_args()
func _initialize():
	call_deferred("start")

func start():
	g = Game.new()
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/delivery_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	ivy = "--ivy" in OS.get_cmdline_user_args()
	hill = "--hill" in OS.get_cmdline_user_args()
	if from_town:
		if not await Journey.approach(g,g.Job.HILL_MOVE if hill else g.Job.IVY_MOVE if ivy else g.Job.BIG_MOVE):
			quit(1)
			return
	else:
		g.configure_work(g.Job.HILL_MOVE if hill else g.Job.IVY_MOVE if ivy else g.Job.BIG_MOVE,false)
	for arg in OS.get_cmdline_user_args():
		if arg=="--overnight":
			overnight = true
			g.started = true
		if arg=="--trace":
			trace = true
		if arg.begins_with("--from="):
			start_at = int(arg.get_slice("=",1))
		if arg.begins_with("--to="):
			through = int(arg.get_slice("=",1))
	if start_at>0:
		# Debugging only. Full runs never alter item transforms.
		print("Fixture for trip ",start_at)
		var batches := [[0,1],[5,6],[2,3,7,8],[4,9,12,19],[10,11],[15,16],[14,17,13,18]]
		for j in start_at:
			for i in batches[j]:
				g.loads[i].position = g.route.target_map[i]+Vector3.UP*(g.Catalog.DATA[i][2].y*0.5+0.07)
	physics_frame.connect(run)
	await replay()

func replay():
	await rest(30)
	if foot:
		if not from_town: g.visit.prepare_fleet(g)
		for i in [0,1,5,6,10,15,11,16,13]:
			if not g.move_required(i): continue
			if i==10 and g.move_required(14): await shift_stool()
			if i==11 and g.move_required(12):
				if hill and g.light_order:
					# Walk back down the centre of the ramp, one at a time.
					var landing: Vector2 = pt(g.route.gates[7])
					for walker in 2:
						var target := [body(0),body(1)]
						target[walker] = Vector2(1.58,landing.y)
						await approach(target,[walker])
						target[walker] = Vector2(-1.64 if walker==0 else 1.64,-47.)
						await approach(target,[walker])
				for other in [12,19]:
					current = other
					await clear_pane(pt(g.route.gates[other/5+4]))
				await solo_load([12,19],0)
				await solo_deliver([12,19])
			current = i
			await clear_pane(pt(g.route.gates[i/5+4]))
			await load_heavy(i,0)
			await deliver_heavy(i)
			if i==11 and "--resume" in OS.get_cmdline_user_args():
				await rest(16)
				if not preload("res://tests/shift_break.gd").resume(g):
					failed("foot shift")
					return
		for pair in [[3,8],[2,7],[4,9],[14,17],[-1,18]]:
			if g.light_order and pair[0] in [4,14,-1]: continue
			for i in pair:
				if i>=0:
					current = i
					await clear_pane(pt(g.route.gates[i/5+4]))
			if pair[0]==14: await place_aside()
			await solo_load(pair,0)
			await solo_deliver(pair)
			if pair[0]==14: await put_back()
		await rest(50)
		if g.work_done!=g.moving_count() or not g.finished or g.book.data.rows.size()!=1 or g.book.data.cash!=g.Atlas.payment(g.job,g.elapsed) or g.truck.visible:
			failed("foot payment")
			return
		print("PASS %d on foot, one receipt, "%g.moving_count(),g.elapsed," s")
		if "--round-trip" in OS.get_cmdline_user_args():
			physics_frame.disconnect(run)
			if not await preload("res://tests/homeward.gd").check_trip(g,walking_grid()):
				quit(1)
				return
		quit()
		return
	if active_trip(0):
		await load_heavy(0,0)
		await load_heavy(1,2)
		await drive(true,-59.1)
		await deliver_heavy(1)
		await deliver_heavy(0)
		await drive(false,-2.78)
	if active_trip(1) and g.move_required(5):
		await load_heavy(5,0)
		await load_heavy(6,2)
		await drive(true,-59.1)
		await deliver_heavy(6)
		await deliver_heavy(5)
		await drive(false,-2.78)
	if active_trip(2):
		await solo_load([2,7],0)
		await solo_load([3,8],2)
		await drive(true,-59.1)
		await solo_deliver([3,8])
		await solo_deliver([2,7])
		await drive(false,-2.78)
	if active_trip(3):
		if g.move_required(4): await solo_load([4,9],0)
		await solo_load([12,19],2)
		await drive(true,-59.1 if ivy else -70.7)
		if overnight:
			await reload_after_shift()
		await solo_deliver([12,19])
		if g.move_required(4): await solo_deliver([4,9])
		await drive(false,-2.78)
	if active_trip(4):
		if g.move_required(14): await shift_stool()
		await load_heavy(11,0)
		await load_heavy(10,2)
		await drive(true,-70.7)
		await deliver_heavy(10)
		await deliver_heavy(11)
		await drive(false,-2.78)
	if active_trip(5):
		await load_heavy(15,0)
		await load_heavy(16,2)
		await drive(true,-70.7)
		await deliver_heavy(16)
		await place_aside()
		await deliver_heavy(15)
		await put_back()
		if g.move_required(14): await drive(false,-2.78)
	if active_trip(6) and g.move_required(14):
		await solo_load([14,17],0)
		await load_heavy(13,2)
		await solo_load([-1,18],2)
		await drive(true,-70.7)
		await solo_deliver([-1,18])
		await deliver_heavy(13)
		await place_aside()
		await solo_deliver([14,17])
		await put_back()
	await rest(50)
	print("Replay delivered ",g.work_done," items over ",trips," trips in ",int(g.elapsed)," s. Distance ",int(dist)," m")
	if start_at==0 and through>=6:
		if g.work_done!=g.moving_count() or not g.finished or g.book.data.cash!=g.Atlas.payment(g.job,g.elapsed) or g.book.data.rows.size()!=1:
			failed("payment after full delivery")
			return
		await paid()
		print("PASS complete %d-item household, %d journeys, paid once"%[g.moving_count(),trips])
	quit(0)

func reload_after_shift() -> void:
	await rest(16)
	await tap(0,"strap")
	await rest(35)
	var at := g.truck.position
	var bays := g.bay.duplicate()
	var when := g.elapsed
	var panes := g.route.shattered
	g.decide(0,"vote6")
	g.decide(1,"vote6")
	await rest(16)
	var saved := g.book.path
	g.book = g.Wallet.new()
	g.book.path = saved
	g.book.load_book()
	g.shifts = g.Shifts.new()
	g.shifts.refresh(g)
	var job := g.Job.HILL_MOVE if hill else g.Job.IVY_MOVE if ivy else g.Job.BIG_MOVE
	for p in 2:
		g.decide(p,"vote"+str(job+g.Shifts.RESUME))
	if g.job!=job or g.bay!=bays or not g.straps_on or g.route.shattered!=panes or not at.is_equal_approx(g.truck.position) or absf(when-g.elapsed)>0.01:
		failed("bad saved truck or load")
		return
	print("Restored fully loaded truck at ",at," with ",g.work_done," delivered, t=",int(g.elapsed))
	await rest(36)
	await tap(1,"strap")

func active_trip(n: int) -> bool:
	return n>=start_at and n<=through

func run():
	frames += 1
	g.tick(1.0/60)
	dist += absf(g.speed)/60.0
	if frames>(295000 if foot else 115000):
		failed("overrun")

func failed(why: String):
	print("FAIL t=",int(g.elapsed)," cargo ",current," ",why)
	print("P ",g.players[0].position," ",g.players[1].position," hands ",g.grabbing," truck ",g.truck.position," yaw ",g.truck.rotation.y," driver ",g.driver)
	if current>=0:
		var b := g.loads[current]
		print("item ",b.position," rotation ",b.rotation," holds ",g.grip_side," free slot ",g.available_slot(current)," bay ",g.bay[current])
	quit(1)

# Shared inputs for the deterministic replay and its connected driver.
func stick(p: int,value: Vector2):
	g.motion[p] = value

func release_keys():
	for p in 2: stick(p,Vector2.ZERO)

func tap(p: int,action: String):
	g.act(p,action)

func paid():
	pass

func wait_on_floor(_item: int):
	pass

func rest(n: int):
	release_keys()
	for k in n:
		await physics_frame

func pt(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func body(p: int) -> Vector2:
	return pt(g.players[p].position)

func pos3(v: Vector2) -> Vector3:
	return Vector3(v.x,0,v.y)

func engage(p: int):
	if g.nearest(p)!=current:
		failed("cannot grab: nearest to %d is %d"%[p,g.nearest(p)])
		return
	await tap(p,"grab")
	if g.grabbing[p]!=current:
		failed("grip refused %d"%p)

func walking_grid() -> RefCounted:
	var nav := Grid.new()
	nav.init(g,0.38)
	if g.light_order and g.moving_job() and foot and current==11:
		# With fewer furnishings A* may choose the narrow gap between
		# rooms. Two adults cannot walk abreast there. Approach via the
		# room doors (or the ramp centre on Mill Hill) when empty-handed.
		if ivy:
			for z in [9.5,-59.5]:
				for x in [-12.6,12.6]:
					nav.grid.fill_solid_region(Rect2i(nav.at(Vector3(x,0,z))-Vector2i(6,1),Vector2i(13,3)),true)
	if ivy:
		for panel in g.route.screens.leaves:
			nav.block(panel,0.36)
	for i in g.loads.size():
		if g.bay[i] in [g.FREE,g.DONE]:
			nav.block(g.loads[i],0.356)
	return nav

func approach(targets: Array, occupants := [0,1]) -> void:
	var nav := walking_grid()
	var paths := [[],[]]
	for p in occupants:
		var endpoint: Vector2 = targets[p]
		paths[p] = nav.path(g.players[p].position,pos3(endpoint))
		paths[p].append(pos3(endpoint))
	if trace:
		print("approach ",current," ",paths)
	for frame in (2300 if foot else 980):
		var there := true
		for p in occupants:
			stick(p,Vector2.ZERO)
			if paths[p].is_empty():
				continue
			there = false
			var delta := pt(paths[p].front())-body(p)
			if delta.length()<(0.209 if paths[p].size()==1 else 0.125):
				paths[p].pop_front()
				continue
			stick(p,(delta*4.6).limit_length())
			if g.punch[p]<=0 and g.route.shattered < (1<<g.route.panels.size())-1:
				for j in g.route.panels.size():
					var pane: Vector3 = g.route.panels[j].position
					if not (g.route.shattered&(1<<j)) and pt(pane).distance_to(body(p))<1.24 and body(p).distance_to(body(1-p))>2.12:
						await tap(p,"punch")
		if there:
			await rest(3)
			return
		if frame>0 and frame%135==0 and body(0).distance_to(body(1))<1.12:
			await tap(0,"jump")
			stick(0,Vector2(0,1))
			stick(1,Vector2(0,-1))
			for k in 8:
				await physics_frame
		await physics_frame
	failed("walking to %s paths %s"%[targets,paths])

func span(i: int) -> float:
	if ivy and i in [0,1]:
		return 1.62
	return g.Catalog.DATA[i][2].x*0.49+0.69

func ends(c: Vector2,width: float) -> Array:
	return [c-Vector2.RIGHT*width,c+Vector2.RIGHT*width]

func pair_at(to: Vector2,width := 0.0,close := 0.36) -> void:
	var i := current
	if not width:
		width = span(i)
	var goal := ends(to,width)
	if trace:
		print("pair ",i," to ",to," width ",width)
	for frame in (3000 if foot else 850):
		var ready := true
		if g.grabbing!=[i,i]:
			failed("dropped on way to "+str(to))
			await physics_frame
			return
		for p in 2:
			var delta: Vector2 = goal[p]-body(p)
			stick(p,(delta*4.5).limit_length())
			if delta.length()>0.211:
				ready = false
		if not foot and i==13 and to.y> -4.0 and g.available_slot(i)==2 and g.truck.to_local(g.loads[i].position).z<2.1:
			release_keys()
			return
		if ready and pt(g.loads[i].position).distance_to(to)<close:
			release_keys()
			return
		await physics_frame
	failed("carrying toward "+str(goal))

func clear_pane(gate: Vector2):
	var p := 1 if gate.x>0 else 0
	if ivy:
		var screens := g.route.screens
		for j in screens.leaves.size():
			var base := pt(screens.starts[j])
			if absf(base.y-gate.y)>0.5 or base.x*gate.x<0:
				continue
			if screens.shift(j)>1.88:
				return
			var stops := [body(0),body(1)]
			var side := signf(base.x)
			var inside := current==0 and gate.y>0
			if inside:
				p = 1
			stops[p] = base+Vector2(side*(0.91 if inside else -0.94),0)
			await approach(stops,[p])
			await rest(9)
			await tap(p,"punch")
			await rest(80)
			print("Shoved ",j," now ",screens.shift(j)," from ",body(p))
			if screens.shift(j)<1.83:
				failed("divider "+str(j))
			return
	for j in g.route.panels.size():
		if g.route.shattered&(1<<j):
			continue
		var point := pt(g.route.panels[j].position)
		if absf(point.y-gate.y)<0.67 and point.x*gate.x>0:
			var stops := [body(0),body(1)]
			stops[p] = Vector2(signf(point.x)*2.44,point.y)
			await approach(stops,[p])
			if not (g.route.shattered&(1<<j)):
				await tap(p,"punch")
			await rest(6)

func load_heavy(i: int, slot: int):
	current = i
	var start_pos := pt(g.loads[i].position)
	var gate := pt(g.route.gates[i/5])
	await clear_pane(gate)
	if hill and not foot and i==15:
		# The wardrobe leaves a one-person landing. The worker going
		# around the back must enter before the near worker takes a grip.
		await approach([body(0),Vector2(9.73,13.37)],[1])
	if not foot and i==16:
		# Both routes go through a second narrow doorway. Let the
		# person heading for the far end of the bed through first.
		for person in [1,0]: await approach(ends(start_pos,span(i)),[person])
	elif g.nearest(0)!=i or g.nearest(1)!=i:
		await approach(ends(start_pos,span(i)),[1] if ivy and i==0 and g.nearest(0)==0 else [0,1])
	await engage(0)
	await engage(1)
	await rest(39)
	if ivy and i==1:
		await pair_at(Vector2(-13.26,3.39))
		await pair_at(Vector2(-8.87,3.39))
		start_pos.x = -8.87
	if i==13:
		await pair_at(Vector2(-13.26,14.63))
		await pair_at(Vector2(-8.61,14.63))
		start_pos.x = -8.61
	if i==16:
		await pair_at(Vector2(13.26,14.5))
		await pair_at(Vector2(8.56,14.5))
		start_pos.x = 8.56
	if i==10:
		start_pos.x = -8.54
		await pair_at(start_pos,1.64)
	if i==11:
		await pair_at(Vector2(-13.24,14.59),1.42,0.15)
		await rest(25)
		await pair_at(Vector2(-8.86,14.59))
		start_pos.x = -8.86
	if i==6:
		await pair_at(Vector2(start_pos.x,3.54))
		await pair_at(Vector2(8.86,3.54))
		start_pos.x = 8.86
	await pair_at(Vector2(start_pos.x,gate.y))
	var final := pt(g.truck.to_global(g.slot_at(i,slot)))
	var width := maxf(1.84,span(i))
	await pair_at(Vector2(0,gate.y),width)
	if i==11 or i==13:
		await pair_at(Vector2(0,1.15),1.84)
		await rest(15)
	if foot:
		await pair_at(Vector2(0,-10),1.8)
		for z in [-21,-32,-41]:
			var x := 3.0 if z==-32 else -3.0
			await pair_at(Vector2(x,z+3.7),1.84)
			await pair_at(Vector2(x,z-3.7),1.84)
		await pair_at(Vector2(0,-48),1.84)
		return
	await pair_at(Vector2(-0.075 if i==13 else 0.0,final.y),2.04 if i==13 else width,0.29)
	await rest(1 if i==13 else 20)
	await tap(0,"grab")
	await wait_for_bed([i])
	if g.bay[i]<0:
		failed("load did not register")
	print("Loaded ",i," in ",g.bay[i]," t=",int(g.elapsed))

func carry(p: int,goal: Vector2, limit := 0.14):
	for frame in 520:
		var delta := goal-body(p)
		stick(p,(delta*4.4).limit_length())
		# The kitchen table sometimes stops the walker half a step
		# early. A stool already past its edge can be put down there.
		if current==14 and goal.y==11.04 and frame>120 and delta.length()<0.72 and g.grabbing[p]==14 and pt(g.loads[14].position).y<10.61:
			print("Set stool down beyond the table at ",g.loads[14].position)
			stick(p,Vector2.ZERO)
			return
		if delta.length()<limit:
			stick(p,Vector2.ZERO)
			return
		if g.grabbing[p]!=current:
			failed("dropped on way to %s"%goal)
			return
		await physics_frame
	failed("single going to %s"%goal)

func dst(z: float) -> float:
	return -119.0-z if ivy else z

func shift_stool():
	current = 14
	await approach([Vector2(-10.23,14.61),body(1)],[0])
	await engage(0)
	await rest(24)
	await carry(0,Vector2(-10.23,13.77))
	await carry(0,Vector2(-10.23,11.04))
	await rest(23)
	await tap(0,"grab")
	await rest(38)

func place_aside():
	current = 19
	await approach([body(0),Vector2(10.32,dst(-64.23))],[1])
	await engage(1)
	await rest(20)
	await carry(1,Vector2(10.03,dst(-63.88)))
	await carry(1,Vector2(10.03,dst(-61.48)))
	await rest(24)
	await tap(1,"grab")
	await rest(32)
	print("Set suitcase aside to clear partition ",g.loads[19].position)

func put_back():
	current = 19
	var at := pt(g.loads[19].position)
	await approach([body(0),at-Vector2(0.78,0.16)],[1])
	await engage(1)
	await rest(16)
	await carry(1,Vector2(10.04,dst(-64.31)))
	await carry(1,Vector2(10.25,dst(-64.31)))
	await rest(18)
	await tap(1,"grab")
	await rest(58)
	if g.bay[19]!=-2:
		await wait_on_floor(19)
	if g.bay[19]!=-2:
		failed("suitcase")
		return
	print("Replaced suitcase ",g.loads[19].position)

func deliver_heavy(i: int):
	current = i
	var gate := pt(g.route.gates[i/5+4])
	if i==13:
		gate.y += -0.38 if ivy else 0.38
	var dest := pt(g.route.target_map[i])
	await clear_pane(gate)
	var width := maxf(1.85,span(i))
	if not foot:
		var shelf := pt(g.loads[i].position)
		await approach(ends(Vector2(0,shelf.y),width))
		await engage(0)
		await engage(1)
		await rest(38)
	await pair_at(Vector2(0,gate.y),width)
	if hill:
		for p in 2:
			await tap(p,"ride")
		await rest(34)
	if i==10:
		await pair_at(Vector2(-8.57,gate.y),1.65)
		await pair_at(Vector2(-8.57,dst(-64.46)),1.65)
		await pair_at(Vector2(dest.x,dst(-64.46)))
	elif i==16:
		await pair_at(Vector2(8.56,gate.y))
		dest.x = 8.56
	elif i==15:
		await pair_at(Vector2(8.86,gate.y))
		await pair_at(Vector2(8.86,dst(-64.41)))
		await pair_at(Vector2(dest.x,dst(-64.41)))
	elif i==5:
		await pair_at(Vector2(8.86,gate.y))
		await pair_at(Vector2(8.86,dst(-54.61)))
		await pair_at(Vector2(dest.x,dst(-54.61)))
	# A direct diagonal run wedges the washer behind the jamb if
	# the trailing worker lags. Line up and shorten the grip span first.
	elif not ivy and i==13:
		await pair_at(Vector2(-5.32,gate.y-0.39),1.45)
		await pair_at(Vector2(-8.08,gate.y+0.04),1.24,0.49)
		await pair_at(Vector2(-8.54,gate.y+0.82),1.34)
	elif ivy and i==13:
		await pair_at(Vector2(-6.28,gate.y))
		await pair_at(Vector2(-8.62,gate.y-0.56))
	elif ivy and i==0:
		await pair_at(Vector2(-8.86,gate.y))
		await pair_at(Vector2(-8.86,-64.48))
		await pair_at(Vector2(dest.x,-64.48))
	else:
		await pair_at(Vector2(dest.x,gate.y))
	if hill:
		for p in 2:
			await tap(p,"ride")
		await rest(33)
	await pair_at(dest,1.66 if i==16 else 0.0)
	await rest(12)
	await tap(0,"grab")
	await tap(1,"grab")
	await rest(65)
	if g.bay[i]!=-2:
		await wait_on_floor(i)
	if g.bay[i]!=-2:
		failed("unsettled "+str(dest))
		return
	print("Delivered ",i," t=",int(g.elapsed))

func drive(forward: bool,z: float):
	current = -1
	if ivy and forward:
		z = -59.1 if z < -65 else -70.7
	var base := pt(g.truck.position)+Vector2(0,1.12)
	if not g.near_truck(0) or not g.near_truck(1):
		await approach(ends(base,2.09))
	if forward:
		await tap(0,"strap")
		trips += 1
	await tap(0,"ride")
	await tap(1,"ride")
	if not g.seat[0] or not g.seat[1]:
		failed("not seated")
	var points := Pilot.WAYPOINTS.duplicate()
	points.pop_back()
	if not forward:
		points.reverse()
		points.append(Vector2(0,-8.85))
	points.append(Vector2(0,z))
	var sign_dir := 1 if forward else -1
	for j in points.size():
		var last := j==points.size()-1
		var point: Vector2 = points[j]
		var passed := false
		for frame in 580:
			var delta := point-pt(g.truck.position)
			if not last and (delta.length()<1.42 or delta.y*sign_dir>0):
				passed = true
				break
			if last and -delta.y*sign_dir<=maxf(0.23,g.speed*g.speed*(1.0+g.payload_kg()/535.0)/24.0):
				stick(0,Vector2.ZERO)
				if absf(g.speed)<0.01:
					passed = true
					break
			else:
				var facing := -g.truck.basis.z*sign_dir
				var error := facing.signed_angle_to(pos3(delta).normalized(),Vector3.UP)
				stick(0,Vector2(clampf(-error*3.45*sign_dir,-1,1),-sign_dir*minf(0.68,delta.length()*0.19 if last else 0.68)))
			await physics_frame
		if not passed:
			failed("truck stalled before "+str(point))
			return
	if forward:
		await tap(0,"strap")
	for p in 2:
		await tap(p,"ride")
	await rest(16)
	if trace:
		print("parked ",g.truck.position)

func move_paths(routes: Array, cargoes: Array, pace := 1.0):
	var commands := [routes[0].duplicate(),routes[1].duplicate()]
	if trace:
		print("Moving ",cargoes," along ",commands)
	for frame in (2600 if foot else 1320):
		var complete := true
		for p in 2:
			stick(p,Vector2.ZERO)
			var i: int = cargoes[p]
			if i<0:
				continue
			if g.grabbing[p]!=i:
				current = i
				failed("single grip lost on way to %s"%[commands[p]])
				return
			if not commands[p].is_empty():
				complete = false
				var delta: Vector2 = commands[p][0]-body(p)
				var near_bed: bool = commands[p].size()==1 and absf(commands[p][0].x)<2.0
				if delta.length()<(0.054 if near_bed else 0.14):
					commands[p].pop_front()
				else:
					stick(p,(delta*4.2).limit_length(pace))
		if complete:
			await rest(42)
			return
		await physics_frame
	failed("failed to complete single carry %s"%[commands])

func wait_for_bed(ids: Array):
	for frame in 76:
		var full := true
		for id in ids:
			if id>=0 and g.bay[id]<0:
				full = false
		if full:
			return
		await rest(1)

func solo_load(ids: Array,row: int):
	var pickup := [body(0),body(1)]
	var occupants := []
	var paths := [[],[]]
	for p in 2:
		var i: int = ids[p]
		if i<0:
			continue
		current = i
		occupants.append(p)
		var side: int = g.SIDES[p]
		var item := pt(g.loads[i].position)
		pickup[p] = item+(Vector2(0,1.04) if i==14 and item.y<12.0 else Vector2(side*0.98,0))
		var door := pt(g.route.gates[i/5])
		await clear_pane(door)
		var slot := pt(g.truck.to_global(g.slot_at(i,row+p)))
		if row==0:
			slot.y += 0.203
		var path := []
		if i in [3,8]:
			path.append(Vector2(side*8.56,item.y))
		if i in [18,19]:
			path.append(Vector2(13.31,14.58))
			path.append(Vector2(8.85,14.58))
		if i==14 or i==19:
			path.append(Vector2(side*8.66,item.y if i==14 else 14.58))
		path.append(Vector2(side*8.68,door.y))
		path.append(Vector2(side*(1.9 if hill else 2.72),door.y))
		if (ivy or hill) and i in [12,14,17,18,19]:
			path.append(Vector2(side*1.73,door.y))
			path.append(Vector2(side*1.69,0.74))
		elif i in [14,17,18]:
			path.append(Vector2(side*2.14,1.15))
		if foot:
			path.append(Vector2(side*1.72,-10))
			for z in [-21,-32,-41]:
				var x := 2.9 if z==-32 else -2.9
				path.append(Vector2(x+side*1.47,z+3.22))
				path.append(Vector2(x+side*1.47,z-3.22))
			path.append(Vector2(side*1.68,-48))
		else:
			path.append(Vector2(side*3.19,slot.y))
			path.append(Vector2(side*1.79,slot.y))
		paths[p] = path
	await approach(pickup,occupants)
	for p in occupants:
		current = ids[p]
		await engage(p)
	await rest(27)
	await move_paths(paths,ids)
	if foot: return
	for p in occupants:
		await tap(p,"grab")
	await wait_for_bed(ids)
	for p in occupants:
		current = ids[p]
		if g.bay[current]!=row+p:
			failed("single load to %d"%(row+p))
			return
	await rest(9)
	print("Loaded ",ids," t=",int(g.elapsed))

func solo_deliver(ids: Array):
	var pickup := [body(0),body(1)]
	var occupants := []
	var paths := [[],[]]
	for p in 2:
		var i: int = ids[p]
		if i<0:
			continue
		current = i
		occupants.append(p)
		var side: int = g.SIDES[p]
		var item := pt(g.loads[i].position)
		pickup[p] = Vector2(side*1.98,item.y)
		var door := pt(g.route.gates[i/5+4])
		if i==14:
			door.y += -0.44 if ivy else 0.44
		await clear_pane(door)
		var dest := pt(g.route.target_map[i])
		var path := [Vector2(side*2.31,door.y),Vector2(side*8.22,door.y)]
		if i in [7,9,12,17,19,14]:
			var clear := dst(-54.48) if i in [7,9] else dst(-64.35)
			path.append(Vector2(side*8.33,clear))
		if i in [9,19,4,14]:
			path.append(Vector2(dest.x-side*1.16,dest.y))
		else:
			var z: float = path.back().y
			path.append(Vector2(dest.x,z))
			if absf(z-dest.y)>0.9:
				path.append(Vector2(dest.x,dest.y+signf(z-dest.y)*0.97))
			else:
				path.pop_back()
				if absf(door.y-dest.y)<0.9:
					path = [Vector2(side*2.31,door.y),Vector2(dest.x-side*1.14,door.y)]
				else:
					path.append(Vector2(dest.x-side*1.14,dest.y))
		paths[p] = path
	if not foot:
		await approach(pickup,occupants)
		for p in occupants:
			current = ids[p]
			await engage(p)
	await rest(23)
	await move_paths(paths,ids)
	for p in occupants:
		await tap(p,"grab")
	await rest(85)
	for p in occupants:
		current = ids[p]
		if g.bay[current]!=-2:
			await wait_on_floor(current)
			if g.bay[current]!=-2:
				failed("single not settled at %s"%g.route.target_map[current])
				return
	print("Delivered ",ids," t=",int(g.elapsed))
