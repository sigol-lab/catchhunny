extends "res://tests/contract_play.gd"
## Each through test accepts the resident's offer, then starts both players
## together at the lot entrance. From here on, drive pads and keys only.
## Monitor every motion step, all unique loads and the real signed receipt.
var previous := [Vector3.INF, Vector3.INF]
var metres := [0.,0.]
var peak := 0.
var touches := [0,0]
var moved := {}
var joined := 0
var alone := 0
var changes := 0
var first := -1
var last := -1
var leg_start := 0
var leg_origin := Vector3.INF
var walk_target := -1
var limit := .65
var reload_walk := "--reload" in OS.get_cmdline_user_args()
var stopped_mid_lift := false

var pilot
var no_switch := "--post" in OS.get_cmdline_user_args()
var alone_mode := "--one-stick" in OS.get_cmdline_user_args()

func _initialize():
	if alone_mode: pilot = preload("res://tests/shift_solo.gd").new()
	if "--crew-shift" not in OS.get_cmdline_user_args():
		super._initialize()
		return
	pilot = preload("res://tests/shift_link.gd").new()
	g = pilot.create(id())
	if not g:
		quit(1)
	elif "--guest" in OS.get_cmdline_user_args() and "--returning" not in OS.get_cmdline_user_args():
		# This process exits at the gate. Only the returning guest walks;
		# don't leave a suspended coroutine waiting for a launch here.
		root.add_child.call_deferred(g)
	else:
		call_deferred("start")

func step(a:=Vector2.ZERO,b:=Vector2.ZERO):
	if alone_mode:
		await physics_frame
		clock_ticks += 1
		g.motion[g.my] = (a if g.my==0 else b).limit_length()
		g.simulate(DT)
		if clock_ticks%10==0: g.animate(DT*10.)
	elif pilot:
		g.motion[g.my] = (a if g.my==0 else b).limit_length()
		clock_ticks += 1
		await physics_frame
		if errors: g.fail("scripted walk")
	else:
		await super.step(a,b)
	for p in 2:
		var now: Vector3 = g.players[p].position
		if previous[p].is_finite():
			var delta: float = previous[p].distance_to(now)
			metres[p] += delta
			if delta>limit and peak<=limit: check(false,"discontinuity "+str([clock_ticks,p,previous[p],now]))
			peak = maxf(peak,delta)
		previous[p] = now
	if clock_ticks%487==1 and (not pilot or g.my==0):
		if g.job!=active_id or (not alone_mode and not g.street_plot) or not g.visit.incoming_cars.is_empty() or g.seat.has(true) or g.live_frame().size()>1076:
			if not errors: check(false,"bad transition "+str([clock_ticks,g.job,g.seat]))
	if walk_target>=0 and s.hand[0]==walk_target:
		if s.hand[1]==walk_target: joined += 1
		else: alone += 1

func person(p: int) -> Vector2:
	return s.flat(g.players[p].position)

func stride(left: Vector2,right: Vector2,tolerance:=.078) -> bool:
	if pilot: return await pilot.stride(self,left,right)
	if errors: return false
	var best := INF
	var patience := 0
	var go0 := left.is_finite()
	var go1 := right.is_finite()
	for i in 3070:
		var a: Vector2 = left-person(0) if go0 else Vector2.ZERO
		var b: Vector2 = right-person(1) if go1 else Vector2.ZERO
		var gap := maxf(a.length(),b.length())
		if gap<tolerance: return true
		if gap<best-.062:
			best = gap
			patience = 0
		else: patience += 1
		if patience>147 or errors: break
		await step((a*4.13).limit_length(),(b*4.13).limit_length())
	check(false,"walk %d stuck %s to %s, %s to %s at %d"%[last,g.players[0].position,left,g.players[1].position,right,clock_ticks])
	return false

func via(points: Array,half:=1.07,who:=3) -> bool:
	if alone_mode and pilot.follow_route and who!=2:
		return await pilot.line(self,points,half,who)
	for goal in points:
		var x: Vector2 = goal
		if who==3:
			if not await stride(x-Vector2(half,0.),x+Vector2(half,0.)): return false
		elif not await stride(x if who==1 else Vector2.INF,x if who==2 else Vector2.INF): return false
	return true

func push(p: int,button: Key=KEY_NONE):
	if pilot:
		await pilot.press(self,p,button)
		return
	switch(p)
	if button==KEY_NONE: click()
	else: key(button)
	touches[p] += 1
	await step()
	switch(0)

func lift(j: int,side:=1.,skip_line:=false,free:=false) -> bool:
	if pilot:
		return await pilot.lift(self,j,side,skip_line)
	if errors: return false
	var src: Vector2 = s.flat(s.goods[j].position)
	var bulk: bool = s.heavy(j)
	var far: float = maxf(s.dims[j].z*.5+1.34,2.07)*side
	var arm: float = s.dims[j].x*.455+.758
	if bulk:
		if not skip_line:
			if not await stride(src+Vector2(-arm,far),src+Vector2(arm,far)): return false
		if not await stride(src+Vector2(-arm,0),src+Vector2(arm,0)): return false
	else:
		var off: Vector2 = Vector2.DOWN*side*1.119
		if not await stride(src+off,Vector2.INF): return false
	await run_for(8)
	leg_origin = s.goods[j].position
	leg_start = clock_ticks
	walk_target = j
	if bulk:
		await push(j%2)
		await push(1-j%2)
	else: await push(0)
	await run_for(30)
	if s.hand[0]!=j or (bulk and s.hand[1]!=j) or (not bulk and not free and s.hand[1]!=-1):
		check(false,"grasp "+str([j,s.hand,g.players[0].position,g.players[1].position,s.goods[j].position]))
		return false
	if reload_walk and not stopped_mid_lift and (bulk or moved.size()>=6):
		if not await preload("res://tests/reload_trade.gd").reopen(self,"lift",j): return false
		stopped_mid_lift = true
	return true

func convey(j: int,path: Array,to: Vector2,expect:=true,delay:=0) -> bool:
	if pilot:
		return await pilot.convey(self,j,path,to,expect,delay)
	if errors: return false
	for xy in path:
		if not await walk_leg(j,xy): return false
	if to.is_finite() and not await walk_leg(j,to): return false
	if moved.has(j) or walk_target!=j or leg_origin.distance_to(s.goods[j].position)<2.0 or clock_ticks-leg_start<66:
		check(false,"incomplete delivery "+str([j,leg_origin,s.goods[j].position]))
		return false
	for p in [j%2,1-j%2]:
		if s.hand[p]==j: await push(p)
	walk_target = -1
	await run_for(75+delay)
	if expect and s.state[j]!=s.FIXED:
		check(false,"miss "+str([j,s.goods[j].position,s.state[j],s.hand]))
		return false
	print("Carried ",j," t ",clock_ticks," position ",s.goods[j].position," actors ",g.players[0].position," / ",g.players[1].position)
	moved[j] = clock_ticks-leg_start
	last = j
	if reload_walk and moved.size()==mini(8,s.needed()-1):
		if not await preload("res://tests/reload_trade.gd").reopen(self,"placed",j): return false
	return true

func open(n: int):
	both_at_gate = true
	if pilot: return await pilot.open(self,n)
	await town()
	g.album.enabled = false
	g.solo.assist = false
	if "--from-square" in OS.get_cmdline_user_args():
		if not await preload("res://tests/from_square.gd").walk(self,n,n%2):
			check(false,"failed walk or acceptance "+str(n))
			return false
	elif not await arrive(n,n%2): return false
	for p in 2: previous[p] = g.players[p].position
	print("From gate ",n," both ",previous)
	return true

func finish(n: int):
	if pilot:
		await pilot.finish(self,n)
		return
	if not errors:
		await verify_reward()
		check(moved.size()==n and peak<=limit and metres[0]>210. and touches[0]>=n*2 and not g.street().supplied(),"continuity check")
	print("Audit ",active_id," distance ",metres," peak ",peak," clicks ",touches," joint ",joined," alone ",alone," legs ",moved.size()," ticks ",clock_ticks)
	await paid_return()
	await end("continuous paid walk "+str(active_id))

func id() -> int:
	for entry in OS.get_cmdline_user_args():
		if entry.begins_with("--job") and entry.trim_prefix("--job").is_valid_int(): return entry.trim_prefix("--job").to_int()
	return -1
