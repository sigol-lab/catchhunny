extends "res://tests/starlight_changes.gd"
## The approach to each car, and placing the walkers behind the bumper,
## are fixtures. Never touch a car or a progress variable. Work from the
## residents' referral to a single receipt by pushing all the way on foot.
func approach(car: RigidBody3D,v: Vector3):
	var p := car.transform*v
	p.y = .54 if car.position.z>24. and absf(car.position.x)<3. else .09
	return p

func push(j: int) -> bool:
	var car: RigidBody3D = s.goods[j]
	var target: Vector3 = s.destination(j)
	var origin := car.position
	if not j:
		if images:
			g.ui.hide()
			await shot("starlight_slope",g.to_global(origin),g.to_global(origin+Vector3(5.2,3.9,8.3)))
			g.ui.show()
		check(absf(car.rotation.y)>.95 and car.position.y>1.,"original tilted car")
	for p in 2: here(p,approach(car,Vector3((p*2-1)*2.15,0,1.05)))
	await run_for(12)
	for p in 2: g.decide(p,"punch")
	g.decide(0,"strap")
	await run_for(4)
	check(s.brakes[j]==0 and s.neutral[j],"released at two sides "+str([j,s.brakes,s.neutral]))
	if errors: return false
	for p in 2:
		here(p,origin+Vector3(1.02*(2*p-1),-.52,3.58))
	await run_for(18)
	var moved := 0.
	var last := car.position
	var start := clock_ticks
	var interrupted := false
	for k in 4850:
		var d := target-car.position
		d.y = .0
		if d.length()<1. or s.state[j]==s.FIXED: break
		if not j and k==159:
			g.acting.fill(false)
			g.sprinting.fill(false)
			await run_for(62)
			interrupted = true
		var dir := d.normalized()
		var side := dir.cross(Vector3.UP)
		var pads := [Vector2.ZERO,Vector2.ZERO]
		for p in 2:
			var goal: Vector3 = car.position-dir*(1.43+absf(dir.dot(car.basis.z))*.84)+side*(p*2-1)*.56
			pads[p] = (s.flat(goal-g.players[p].position)*4.75).limit_length(1.)
			g.sprinting[p] = true
			g.acting[p] = d.length()>3.6 or car.linear_velocity.length()<1.3
		await step(pads[0],pads[1])
		moved += car.position.distance_to(last)
		last = car.position
		if k==220 and car.position.distance_to(origin)<.3: break
	g.sprinting.fill(false)
	g.acting.fill(false)
	await run_for(190)
	print("Shove ",j," ticks ",clock_ticks-start," m ",moved," origin ",origin," destination ",target," actual ",car.position," state ",s.state[j]," seats ",g.seat," actors ",g.players[0].position," ",g.players[1].position)
	check(moved>79. and s.state[j]==s.FIXED and not g.seat.has(true) and (j!=0 or interrupted),"cross the lot by hand "+str(j))
	return errors==0

func start():
	await town()
	g.solo.assist = false
	start_cash = int(g.book.data.cash)
	start_entries = g.book.data.rows.size()
	active_id = 12
	await accept_change(active_id,true)
	if errors: return await end("")
	s = g.site
	await run_for(16)
	var manifest := 3 if "--full-orders" in OS.get_cmdline_user_args() else 2
	check(s.COUNT==manifest and not g.street().supplied() and not s.winch.available,"no truck "+str([s.COUNT,g.street().supplied(),s.winch.available]))
	if errors: return await end("")
	for j in ([0,2,1] if manifest==3 else [0,1]):
		if not await push(j): return await end("")
	await verify_reward()
	var h = g.life.heirloom
	for p in 2: here(p,g.street().check_in()-g.road_origin()+Vector3(p*2.,0,23))
	await run_for(97)
	check(g.job==41 and not h.variants.live.has(12) and h.sheet().variant==0,"slope removed after return")
	await end("4.2 side slope, interrupt, "+str(manifest)+" cars pushed by two people, no rig or towline, paid once")
