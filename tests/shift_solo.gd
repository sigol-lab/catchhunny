extends RefCounted
## Use one movement stick and F2 in the new practice venues. Approach each
## end separately when needed, but leave every partner grip and release to
## the actual F4 helper. No kit, special hand setter or partner move input.
var follow_route := "--follower" in OS.get_cmdline_user_args()
var stationary := "--post" in OS.get_cmdline_user_args()
var sent := 0
var trails := 0
var changes := 0
var assists := 0
var one_hand := 0
var leader := 0

func select(t,p: int):
	if t.g.my==p: return
	if stationary:
		t.check(false,"F2 during stay trial")
		return
	t.switch(p)
	changes += 1

func open(t,n: int) -> bool:
	await t.town(n)
	t.g.album.enabled = false
	t.active_id = n
	t.s = t.g.site
	t.start_cash = t.g.book.data.cash
	t.start_entries = t.g.book.data.rows.size()
	if not t.g.solo.assist or t.start_cash!=100000 or t.start_entries or t.g.solo.follow or t.g.street_plot: return false
	for p in 2: t.previous[p] = t.g.players[p].position
	print("Practice site ",n," ",t.previous)
	return true

func problem(t,why: String) -> bool:
	print("Trace ",why," at ",t.clock_ticks," from ",t.person(0)," / ",t.person(1)," holding ",t.s.hand," grips ",t.s.grip_side," me ",t.g.my," status ",t.g.solo.state," parts ",t.g.work_done)
	t.check(false,why)
	return false

func approach(t,p: int,point: Vector2) -> bool:
	if not point.is_finite(): return true
	select(t,p)
	var best := INF
	var tick := 0
	var evasions := 0
	for i in 3700:
		var v: Vector2 = point-t.person(p)
		if v.length()<.097:
			t.g.sprinting[p] = false
			return true
		if v.length()<best-.065:
			best = v.length()
			tick = i
		if i-tick>32:
			if evasions>=3: break
			# A real pail or another player can stop the straight-line
			# approach. Take a step to the side and regain the target.
			var turn := v.normalized().orthogonal()*(1. if evasions==0 else -1.)
			t.g.sprinting[p] = false
			for k in (19 if not evasions else 37): await t.step(turn,turn)
			print("Sidestep ",t.active_id," by ",p," towards ",point," now ",t.person(p))
			evasions += 1
			tick = i
			continue
		t.g.sprinting[p] = v.length()>3.4
		await t.step(v*3.81,v*3.81)
	return problem(t,"actor "+str(p)+" approaching "+str(point))

func follow(t,on: bool):
	if t.g.solo.follow!=on: t.key(KEY_F3)
	t.check(t.g.solo.follow==on,"F3 mode")

func line(t,points: Array,half: float,who: int) -> bool:
	if t.errors: return false
	select(t,0)
	follow(t,true)
	for point in points:
		var left: Vector2 = point-Vector2(half,0.) if who==3 else point
		if not await approach(t,0,left): return false
		trails += 1
	return true

func stride(t,l: Vector2,r: Vector2) -> bool:
	if t.errors: return false
	if stationary:
		follow(t,true)
		return await approach(t,0,l)
	if follow_route: follow(t,false)
	# The person ahead goes first, so the second can use the same aisle.
	var targets := [l,r]
	var order := [0,1]
	if l.is_finite() and r.is_finite():
		var advance: Vector2 = (l+r-t.person(0)-t.person(1))*.5
		if (t.person(1)-t.person(0)).dot(advance)>.0: order.reverse()
	for p in order:
		if not await approach(t,p,targets[p]): return false
	return true

func assign(t,point: Vector2,exit_via: Array) -> bool:
	follow(t,true)
	if not await approach(t,0,point): return false
	# Wait until our partner has seen the turn before asking to wait.
	for i in 380:
		if t.person(1).distance_to(point)<2.2: break
		await t.step()
	await t.run_for(8)
	t.key(KEY_F3,true)
	if not t.g.solo.post.is_finite() or t.g.solo.follow: return problem(t,"no post "+str(point))
	sent += 1
	for where in exit_via:
		if not await approach(t,0,where): return false
	for i in 315:
		if t.person(1).distance_to(point)<.26: break
		await t.step()
	var dist: float = t.person(1).distance_to(point)
	print("Station ",sent," in ",t.active_id," actor ",t.person(0)," helper ",t.person(1)," off ",dist)
	if dist>.26 or t.g.my!=0 or t.g.solo.follow: return problem(t,"missed switch "+str(point))
	return true

func press(t,p: int,button: Key):
	select(t,p)
	if button==KEY_NONE: t.click()
	else: t.key(button)
	t.touches[p] += 1
	await t.step()

func lift(t,j: int,sign0: float,skip_line: bool) -> bool:
	var s = t.s
	var pair: bool = s.heavy(j)
	var at: Vector2 = s.flat(s.goods[j].position)
	var arm: float = s.dims[j].x*.455+.758
	var far := maxf(s.dims[j].z*.5+1.34,2.07)*sign0
	leader = j%2 if pair and not follow_route else 0
	if follow_route:
		select(t,0)
		follow(t,true)
		if pair and not skip_line:
			if not await approach(t,0,at+Vector2(-arm,far)): return false
		if not await approach(t,0,at+Vector2(-arm if pair else 0.,0. if pair else sign0*1.119)): return false
	elif pair:
		if not skip_line and not await stride(t,at+Vector2(-arm,far),at+Vector2(arm,far)): return false
		if not await stride(t,at+Vector2(-arm,0.),at+Vector2(arm,0.)): return false
	elif not await approach(t,0,at+Vector2.DOWN*sign0*1.119): return false
	select(t,leader)
	await t.run_for(9)
	t.leg_origin = s.goods[j].position
	t.leg_start = t.clock_ticks
	t.walk_target = j
	t.click()
	t.touches[leader] += 1
	for tick in 513:
		await t.step()
		if tick>52 and tick%16 in [1,2,3] and "--foot-steps" in OS.get_cmdline_user_args():
			var mate := 1-leader
			var actor: CharacterBody3D = t.g.players[mate]
			var trail = t.g.solo.detour
			var shape := str([actor.velocity,actor.get_real_velocity(),actor.get_slide_collision_count(),t.g.hit[mate],actor.position.y,t.g.footing[mate].display_tag])
			for k in actor.get_slide_collision_count():
				var hit := actor.get_slide_collision(k)
				shape += str([hit.get_normal(),hit.get_collider()])
			print("Near ",tick," ",j," mate ",t.person(mate)," dest ",s.grab_point(j,-s.grip_side[leader])," c ",s.goods[j].position," mass ",s.dims[j]," motion ",t.g.motion[mate]," state ",t.g.solo.state," next ",trail.points.slice(trail.cursor,trail.cursor+3)," wait ",trail.wait," actor ",shape)
		if s.hand[leader]!=j: return problem(t,"grip "+str([j,at,s.goods[j].position]))
		if not pair or (s.hand[1-leader]==j and t.g.solo.coupled):
			if pair: assists += 1
			else: one_hand += 1
			await t.run_for(28)
			return true
	return problem(t,"no assist "+str([j,at,s.goods[j].position]))

func carry_to(t,j: int,point: Vector2) -> bool:
	var best := INF
	var tick := 0
	var s = t.s
	var pair: bool = s.heavy(j)
	for i in 5610:
		if s.hand[leader]!=j or (pair and s.hand[1-leader]!=j):
			return problem(t,"lost item "+str(j))
		var delta: Vector2 = point-s.flat(s.goods[j].position)
		var gap := delta.length()
		if gap<.28: return true
		if gap<best-.067:
			tick = i
			best = gap
		if i-tick>158: break
		var stick := delta*1.43
		await t.step(stick,stick)
	return problem(t,"carry "+str([j,s.goods[j].position,point]))

func convey(t,j: int,path: Array,to: Vector2,expect: bool,delay: int) -> bool:
	for point in path:
		if not await carry_to(t,j,point): return false
	if to.is_finite() and not await carry_to(t,j,to): return false
	var s = t.s
	if t.moved.has(j) or t.walk_target!=j or t.leg_origin.distance_to(s.goods[j].position)<2. or t.clock_ticks-t.leg_start<65:
		return problem(t,"short carry "+str(j))
	t.click()
	t.touches[leader] += 1
	t.walk_target = -1
	await t.run_for(80+delay)
	if s.hand!=[-1,-1] or (expect and s.state[j]!=s.FIXED):
		return problem(t,"drop "+str([j,s.goods[j].position,to,s.state[j],s.tally(t.g.my)]))
	t.moved[j] = t.clock_ticks-t.leg_start
	t.last = j
	print("Carried ",j," solo by ",leader," ticks ",t.clock_ticks," assists ",assists," dest ",s.goods[j].position)
	return true

func finish(t,n: int):
	if not t.errors:
		if stationary:
			t.check(t.g.my==0 and changes==0,"no F2")
			print("Stayed as leader ",t.active_id," posts ",sent)
		await t.verify_reward()
		t.check(t.g.solo and t.g.book.memory_only and t.moved.size()==n and t.peak<=t.limit and t.metres.min()>210. and t.joined>500 and (trails>10 if follow_route else changes>0) and assists>0 and assists+one_hand==n,"solo result "+str(n))
		t.check("F5" in t.g.prompt(),"return to practice")
	print("Controller ",t.active_id," changes ",changes," assists ",assists," singles ",one_hand," distance ",t.metres," peak ",t.peak," joint ",t.joined," follow ",trails)
	await t.end("one controller practice shift "+str(t.active_id))
