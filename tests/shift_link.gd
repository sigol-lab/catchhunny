extends "res://tests/live_shift.gd"
## Optional network backend for the same routes as through_shift.gd.
## Two players run separate copies of the itinerary. Like saying "ready"
## over voice, an empty marker synchronizes endpoints. Markers never
## contain positions, input, progress, payloads, decisions or rewards.
## The only game channel is the regular invite and delayed Python link.
const Observer = preload("res://tests/road_pair.gd").Pair
var folder := ""
var launched := false
var done := false
var step_index := 0
var speaker := ""
var clicks := 0
var last_report := 0
var both_moving := 0

func create(n: int):
	var args := OS.get_cmdline_user_args()
	var ticket := OS.get_environment("CH_TEST_INVITE")
	var drawn := "--draw-shift" in args
	if drawn and (n not in [50,54,58,62] or "--internet" in args or "--inspect-art" not in args): return null
	if n<50 or n>63 or "--smoke" not in args or "--rejoin" not in args or not ticket.is_absolute_path() or ticket.get_file()!="invite" or drawn==(DisplayServer.get_name()=="headless"):
		printerr("Run via tests/two_pcs.py --scenario chapterjobNN --rtt 500 --rejoin")
		return null
	target_job = n
	folder = ticket.get_base_dir()
	var game = load("res://tests/drawn_shift.gd").new() if drawn else Observer.new()
	if drawn: game.watch()
	for bit in args:
		if bit.begins_with("--rtt="): game.lag_ms = int(bit.get_slice("=",1))/2
		if bit.begins_with("--jitter="): game.jitter_ms = int(bit.get_slice("=",1))
		if bit.begins_with("--loss="): game.loss_percent = int(bit.get_slice("=",1))
	game.lag_rng.seed = 7101 if "--host" in args else 8231
	game.check_name = "chapterjob"+str(n)
	game.extension = self
	return game

func seating(g,dt: float) -> bool:
	side = g.my
	since_click += dt
	elapsed += dt
	if not g.restarted:
		if phase<0:
			setup(g,dt)
		elif side and elapsed>1.1 and g.job==target_job:
			g.ok("interrupted at an empty gate "+str(target_job))
		if elapsed>55.: g.fail("could not enter job "+str([target_job,phase]))
		return false
	if not launched:
		if g.job==target_job and g.marker>1.75 and g.street_plot and g.site and g.book.data.cash==130:
			launched = true
			print("Checkpoint gate again ",target_job," role ",side," at ",g.players[side].position," hands ",g.site.hand)
		elif g.marker>31.: g.fail("missing job after rejoin")
	return done

func problem(t,why: String) -> bool:
	var desc := str([target_job,side,step_index,speaker,why,t.clock_ticks,t.g.my])
	print("FAIL pilot ",desc," actors ",t.g.players[0].position," / ",t.g.players[1].position," hands ",t.s.hand," done ",t.g.work_done)
	t.check(false,why)
	t.g.fail(desc)
	return false

func signal_other(t,word: String) -> bool:
	if t.errors: return false
	t.g.motion[side] = Vector2.ZERO
	step_index += 1
	speaker = word
	var file := folder.path_join("ready-%04d-%s-"%[step_index,word])
	var mine := FileAccess.open(file+str(side),FileAccess.WRITE)
	if not mine: return problem(t,"cannot mark ready")
	mine.close()
	for i in 3210:
		if i%5==0 and FileAccess.file_exists(file+str(1-side)):
			return true
		await t.step()
	return problem(t,"partner did not arrive")

func open(t,n: int) -> bool:
	t.active_id = n
	t.root.add_child(t.g)
	while not launched: await t.physics_frame
	t.s = t.g.site
	t.start_cash = t.g.book.data.cash
	t.start_entries = t.g.book.data.rows.size()
	t.limit = 3.6 if side else .65
	if t.g.solo or t.g.seat.has(true) or not t.g.visit.incoming_cars.is_empty() or t.g.street().supplied() or t.start_entries!=1 or t.start_cash!=130 or t.s.hand!=[-1,-1]:
		return problem(t,"starting condition")
	for p in 2: t.previous[p] = t.g.players[p].position
	return await signal_other(t,"enter")

func stamp(t,n: int,gap: float,at: Vector2):
	if t.clock_ticks-last_report<810: return
	last_report = t.clock_ticks
	print("Shift pilot ",side," job ",target_job," t ",t.clock_ticks," j ",n," step ",step_index," ",speaker," gap ",snappedf(gap,.01)," goal ",at," actor ",t.g.players[side].position," held ",t.s.hand," done ",t.g.work_done)

func stride(t,l: Vector2,r: Vector2) -> bool:
	var point := r if side else l
	if point.is_finite():
		var best := INF
		var last_tick: int = t.clock_ticks
		var still := 0
		var sidestepped := false
		while true:
			var aim: Vector2 = point-t.person(side)
			var gap := aim.length()
			if gap<best-.04:
				last_tick = t.clock_ticks
				best = gap
			if t.clock_ticks-last_tick>278: return problem(t,"walk to "+str(point))
			stamp(t,-1,gap,point)
			# After walking across an aisle the trailing player can catch
			# the other one at the inside of a corner. Walk around a
			# stationary partner using the stick, never skip the bend.
			var block: Vector2 = t.person(1-side)-t.person(side)
			if not sidestepped and t.clock_ticks-last_tick>39 and gap>1.18 and block.length()<1.4 and block.dot(aim)>0. and t.s.hand[side]<0:
				sidestepped = true
				var forward := aim.normalized()
				var across := forward.orthogonal()*(1. if side else -1.)
				print("Walking around partner ",side," at ",t.person(side)," other ",t.person(1-side)," goal ",point)
				for k in 21: await t.step(across,across)
				for k in 22: await t.step(forward,forward)
				continue
			# The guest sees local prediction while walking. Wait a moment
			# for collision corrections before using a switch or handle.
			var settled := gap<(.142 if side else .096)
			still = still+1 if settled else 0
			if still>=(11 if side else 3): break
			var v := Vector2.ZERO if settled else (aim*(.62 if side else 2.71)).limit_length()
			await t.step(v,v)
	return await signal_other(t,"step")

func press(t,p: int,button: Key):
	if not await signal_other(t,"press"+str(p)): return
	if side==p:
		if button==KEY_NONE: t.click()
		else: t.key(button)
		t.touches[side] += 1
		clicks += 1
	await t.run_for(48 if p else 27)

func lift(t,j: int,sign0: float,skip_line: bool) -> bool:
	var s = t.s
	var at: Vector2 = s.flat(s.goods[j].position)
	var pair: bool = s.heavy(j)
	var far := maxf(s.dims[j].z*.5+1.34,2.07)*sign0
	var width: float = s.dims[j].x*.455+.758
	if pair:
		if not skip_line:
			if not await stride(t,at+Vector2(-width,far),at+Vector2(width,far)): return false
		if not await stride(t,at+Vector2(-width,0),at+Vector2(width,0)): return false
	else:
		if not await stride(t,at+Vector2.DOWN*sign0*1.119,Vector2.INF): return false
	await t.run_for(25)
	t.leg_origin = s.goods[j].position
	t.leg_start = t.clock_ticks
	t.walk_target = j
	if not await signal_other(t,"grab"+str(j)): return false
	if pair or side==0:
		if s.nearest(side)!=j: return problem(t,"nearest %d instead of %d at %s"%[s.nearest(side),j,at])
		t.click()
		clicks += 1
		t.touches[side] += 1
	for i in 190:
		await t.step()
		if s.hand[0]==j and ((pair and s.hand[1]==j) or (not pair and s.hand[1]==-1)):
			return await signal_other(t,"caught"+str(j))
	return problem(t,"both catching "+str([j,s.goods[j].position,at]))

func leg(t,j: int,dest: Vector2) -> bool:
	var s = t.s
	var pair: bool = s.heavy(j)
	var best := INF
	var last_tick: int = t.clock_ticks
	var settled := 0
	for ticks in 7050:
		if s.hand[0]!=j or (pair and s.hand[1]!=j): return problem(t,"grip broke "+str(j))
		var pos: Vector2 = s.flat(s.goods[j].position)
		var delta := dest-pos
		var gap := delta.length()
		stamp(t,j,gap,dest)
		if gap<best-.05:
			best = gap
			last_tick = t.clock_ticks
		if t.clock_ticks-last_tick>303: break
		# Only the carrier steers a one-person load. A turn of the
		# carrier's torso swings it through a 1.09 m arc between two
		# snapshots. The idle partner need only see that same bend
		# in the route. The carrier still stops within .31 m, and
		# both clients must observe the actual delivery and receipt.
		if side and not pair and gap<1.26:
			return await signal_other(t,"carry"+str(j))
		settled = settled+1 if gap<.31 else 0
		if settled>=3: return await signal_other(t,"carry"+str(j))
		var cmd := (delta*(.45 if side else 1.16)).limit_length()
		if pair:
			var space := Vector2(s.dims[j].x*.91+1.46,0.)
			var off: Vector2 = t.person(1)-t.person(0)-space
			cmd += off*(-.36 if side else .86)
			# With delayed turns, the water cans at either end of the
			# first gap can catch one ankle. Face down the aisle, line up
			# on our own side and take short steps between them.
			if target_job==50 and is_zero_approx(dest.x) and dest.y<0. and pos.y>13.5:
				var lane_error: float = space.x*(.5 if side else -.5)-t.person(side).x
				cmd.x = clampf(lane_error*(.52 if side else 1.2),-.74,.74)
				cmd.y = clampf(cmd.y,-.47,.47) if absf(lane_error)<.34 else 0.
			both_moving += 1
		elif side: cmd = Vector2.ZERO
		if settled: cmd = Vector2.ZERO
		await t.step(cmd,cmd)
	return problem(t,"cargo %d at %s to %s best %.3f, hands %s"%[j,s.goods[j].position,dest,best,s.hand])

func convey(t,j: int,path: Array,to: Vector2,expect: bool,delay: int) -> bool:
	# A common route joins the central aisle at a.x and at 0. On the
	# middle pickup those are the same point. Synchronize it only once:
	# an older snapshot of arrival must not count as the next bend.
	var waypoints := path.duplicate()
	if to.is_finite(): waypoints.append(to)
	for i in waypoints.size():
		if i>0 and waypoints[i]==waypoints[i-1]: continue
		if not await leg(t,j,waypoints[i]): return false
		if target_job==50 and t.s.heavy(j) and waypoints[i]==Vector2(0.,19.51):
			# Let the partner come to a full stop before this right-angle turn.
			await t.run_for(ceili((t.g.lag_ms+t.g.jitter_ms)*.06)+4)
	var s = t.s
	if t.moved.has(j) or t.walk_target!=j or t.leg_origin.distance_to(s.goods[j].position)<2. or t.clock_ticks-t.leg_start<66:
		return problem(t,"incomplete leg "+str(j))
	await t.run_for(4)
	if s.hand[side]==j:
		t.click()
		clicks += 1
		t.touches[side] += 1
	t.walk_target = -1
	await t.run_for(102+delay)
	# Physical settling takes place on the host, after the second hand
	# actually lets go. A delayed guest may still be looking at the last
	# loose snapshot when the host has already printed its receipt.
	# Only wait for a real state change, never issue another drop or snap
	# an object into place. Allow the simulated in-flight packet time.
	var one_way := ceili((t.g.lag_ms+t.g.jitter_ms)*.06)
	var budget := maxi(0,one_way-24)+(one_way if side else 0)
	# A damaged tier takes time to set on the turntable. through_events
	# allows an extra 370 ticks to chill before it asserts FIXED. Do
	# that here, before exporting a landing, not after comparing a
	# pre-chill position on one client to a cooled cake on the other.
	if target_job==54:
		if s.state[j]!=s.FIXED:
			print("Cooling ",j," side ",side," before ",s.goods[j].position," done ",t.g.work_done)
		budget += 370
		expect = true
	var waited := 0
	while waited<budget and (s.hand.has(j) or (expect and s.state[j]!=s.FIXED)):
		await t.step()
		waited += 1
	if waited:
		print("Waited on delivery ",j," side ",side," extra ticks ",waited," budget ",budget," state ",s.state[j])
	if s.hand.has(j) or (expect and s.state[j]!=s.FIXED):
		return problem(t,"drop "+str([j,s.goods[j].position,to,s.state[j],s.tally(side)]))
	t.moved[j] = t.clock_ticks-t.leg_start
	t.last = j
	print("Delivered ",j," client ",side," ticks ",t.clock_ticks," target ",s.goods[j].position," done ",t.g.work_done)
	return await signal_other(t,"delivered"+str(j))

func finish(t,n: int):
	var g = t.g
	g.motion[side] = Vector2.ZERO
	if t.errors: return false # the first failed invariant already stopped the room
	for tries in 160:
		if g.finished and g.book.data.rows.size()==2: break
		await t.step()
	if not g.finished or g.work_done<=0 or g.book.data.rows.size()!=2 or t.moved.size()!=n or t.metres.min()<210. or t.peak>t.limit or clicks<2 or both_moving<500:
		return problem(t,"incomplete walk "+str([g.finished,g.work_done,t.moved.size(),t.metres,t.peak,clicks,both_moving,g.book.data.rows.size()]))
	var line: Array = g.book.data.rows[0]
	if line[3]<g.Atlas.REWARD[target_job] or line[4]!=g.book.data.cash or line[3]+130!=line[4] or not line[2].begins_with(g.Atlas.TITLE[target_job]):
		return problem(t,"incorrect payment")
	if not side and line[3]!=g.Atlas.payment(target_job,g.elapsed): return problem(t,"wrong speed tier")
	if not await signal_other(t,"settled"): return false
	if target_job==54:
		if t.s.complete_bits!=15 or t.s.count_fixed()!=n: return problem(t,"unfinished cake")
		for j in n:
			print("Plated ",j," side ",side," at ",t.s.goods[j].position)
	if g.has_method("verify_display"):
		await t.run_for(83)
		if not g.verify_display(n): return problem(t,"settled cargo mesh differs from delivery")
	print("Receipt co-op ",target_job," side ",side," legs ",n," clicks ",clicks," joint ",both_moving," moved ",t.metres," peak ",t.peak," earned ",line[3]," balance ",line[4])
	done = true
	return true
