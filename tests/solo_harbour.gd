extends "res://tests/contract_play.gd"
## A complete single-controller shift. Give only the active player a stick.
## The other worker is driven entirely by the shipping F3 and F4 behaviours.
var carried := 0
var joint_frames := 0
var moves := [0.,0.]
var prev := [Vector3.INF,Vector3.INF]
var peak := .0

func step(a:=Vector2.ZERO,_ignored:=Vector2.ZERO):
	await physics_frame
	clock_ticks += 1
	g.motion[g.my] = a.limit_length()
	g.simulate(DT)
	if clock_ticks%6==0: g.animate(DT*6.)
	if g.solo.coupled: joint_frames += 1
	for p in 2:
		var point: Vector3 = g.players[p].position
		if prev[p].is_finite():
			var x: float = point.distance_to(prev[p])
			peak = maxf(peak,x)
			moves[p] += x
		prev[p] = point

func warn(why: String) -> bool:
	print("Trace ",why," tick ",clock_ticks," me ",g.my," at ",g.players[0].position," & ",g.players[1].position," status ",g.solo.state," team ",g.solo.coupled)
	if s: print("Hands ",s.hand," by ",s.grip_side," aims ",s.aims," complete ",g.work_done)
	check(false,why)
	return false

func walk0(goal: Vector2,fast:=true) -> bool:
	var ahead := INF
	var stopped := 0
	for t in 2450:
		var dx: Vector2 = goal-s.flat(g.players[g.my].position)
		if dx.length()<.119:
			g.sprinting[g.my] = false
			return true
		if dx.length()<ahead-.062:
			ahead = dx.length()
			stopped = 0
		else:
			stopped += 1
			if stopped>130: return warn("walk "+str(goal))
		g.sprinting[g.my] = fast and dx.length()>3.1
		await step(dx*3.1)
	return warn("far "+str(goal))

func lift_piece(j: int) -> bool:
	var at: Vector2 = s.flat(s.goods[j].position)
	var want := at+Vector2(-s.dims[j].x*.455-.766,0.) if s.heavy(j) else at+Vector2.DOWN*1.18
	if not await walk0(Vector2(at.x-2.57,at.y+2.18)): return false
	if not await walk0(want,false): return false
	await run_for(8)
	click()
	var total := 0
	for t in 690:
		await step()
		if s.hand[g.my]!=j: return warn("take "+str(j))
		if not s.heavy(j) or (s.hand[1-g.my]==j and g.solo.coupled):
			total = t+1
			break
	if total<1: return warn("second grip "+str([j,s.goods[j].position]))
	print("Assisted ",j," delay ",total," origin ",s.goods[j].position," handles ",s.grip_side)
	await run_for(20)
	var dest: Vector2 = s.flat(s.goals[j])
	var best := INF
	var stall := 0
	for tick in 4100:
		var gap: Vector2 = dest-s.flat(s.goods[j].position)
		var dist := gap.length()
		if dist<.27: break
		if dist<best-.095:
			stall = 0
			best = dist
		else: stall += 1
		if stall>140 or s.hand[g.my]!=j or (s.heavy(j) and s.hand[1-g.my]!=j):
			return warn("carry "+str([j,dest,s.goods[j].position]))
		await step(gap*1.38)
	click()
	await run_for(81)
	if s.hand!=[-1,-1] or s.state[j]!=s.FIXED: return warn("release "+str([j,s.goods[j].position]))
	carried += 1
	print("Solo dock ",j," t ",clock_ticks," metres ",moves," auto ",joint_frames)
	return true

func house(i: int) -> bool:
	var x: float = s.LINES[i]
	if i and not await walk0(Vector2(x-2.57,-13.2)): return false
	if not await walk0(Vector2(x-2.57,54.)): return false
	for j in range(5*i,5*i+5):
		if not await lift_piece(j): return false
	if not await walk0(Vector2(x-1.,-54.1)): return false
	for t in 9:
		if s.aims[i]==s.TURNS[i]: break
		await run_for(33)
		click()
	await run_for(91)
	if not s.found&(1<<i): return warn("beacon "+str(i))
	if not await walk0(Vector2(x-1.,-13.2)): return false
	return true

func journey() -> bool:
	var street = g.street()
	if not await preload("res://tests/from_square.gd").meet(self,64,0,true): return false
	var gate := preload("res://village/addresses.gd").gate(64)
	var goal := gate+Vector2.UP*5.15
	var near := false
	var steer := Vector2.ZERO
	var last := [street.map_point(g.players[0].position),street.map_point(g.players[1].position)]
	var taken := [0.,0.]
	var radius := .0
	var stop := 0
	var lost := 0
	var evade := 0
	var along := Vector2.ZERO
	var marker: Vector2 = last[0]
	for t in 25300:
		var here0: Vector2 = street.map_point(g.players[0].position)
		for p in 2:
			var current0: Vector2 = street.map_point(g.players[p].position)
			var d := current0.distance_to(last[p])
			if d>.56: return warn("jump "+str([p,last[p],current0]))
			taken[p] += d
			if p==0: stop = stop+1 if d<.009 else 0
			last[p] = current0
		var gap: float = last[0].distance_to(last[1])
		radius = maxf(gap,radius)
		if gap>18.: lost += 1
		else: lost = 0
		if lost>600: return warn("separated "+str([here0,last,radius,street.path.step]))
		if not near and here0.distance_to(gate)<14.: near = true
		if near:
			steer = goal
			if here0.distance_to(goal)<.32 and g.job==64 and not g.on_road(1):
				g.sprinting[0] = false
				g.motion[0] = Vector2.ZERO
				await frames(12)
				s = g.site
				print("Led from plaza ",taken," t ",t," peak gap ",radius," entered ",g.players[0].position," / ",g.players[1].position)
				return g.job==64 and taken.min()>1100 and not street.supplied() and not g.seat.has(true) and g.visit.incoming_cars.is_empty()
		elif t%4==0 or here0.distance_to(steer)<.42:
			street.path.update(street,0)
			steer = street.path.step
		if stop>22 and evade==0 and not near:
			along = here0.direction_to(steer)
			evade = 57
		await physics_frame
		if evade>0:
			g.motion[0] = along.orthogonal() if evade>31 else along
			evade -= 1
		else: g.motion[0] = ((steer-here0)*1.89).limit_length()
		g.sprinting[0] = not near and gap<7.8
		g.simulate(DT)
		if t%8==0: g.animate(DT*8.)
		if t%620==619:
			if here0.distance_to(marker)<1.4: return warn("solo stopped "+str([here0,last,steer]))
			marker = here0
		if t%2999==2998: print("Team ",t," distance ",taken," at ",last," gap ",gap)
	return warn("bridge limit")

func start():
	both_at_gate = true
	var local_only := "--one-stick" in OS.get_cmdline_user_args()
	await town(64 if local_only else 41)
	g.album.enabled = false
	if local_only:
		active_id = 64
		start_cash = int(g.book.data.cash)
		start_entries = g.book.data.rows.size()
		s = g.site
	elif "--from-square" in OS.get_cmdline_user_args():
		if not await journey():
			check(false,"route to island")
			return await end("bridge")
	elif not await arrive(64,0): return await end("gate")
	if not g.solo.follow: key(KEY_F3)
	if not g.solo.assist: key(KEY_F4)
	if not g.solo.follow or not g.solo.assist:
		warn("enable helper")
		return await end("controls")
	for i in 3:
		if not await house(i): break
	if not errors:
		await verify_reward()
		print("Single controller ",clock_ticks," peak ",peak," travel ",moves," auto ",joint_frames," pieces ",carried)
		check(s.found==7 and carried==15 and joint_frames>12000 and moves.min()>1810 and peak<.40,"autonomous movement")
	await end("single stick, F3 following, F4 joint carries and paid island shift")
