extends "res://tests/starlight_changes.gd"
## Approach fixtures end at the actual marks. Both users hold their own
## trigger. No progress, targets, material, or invoice are written here.
func deck(p: int,where: Vector3):
	var q: Vector3 = g.truck.transform*where
	q.y = .0
	here(p,q)

func start():
	await town()
	g.solo.follow = false
	g.solo.assist = false
	var original: Vector3 = g.spots[4].p
	var money: int = g.book.data.cash
	var count: int = g.book.data.rows.size()
	await accept_change(1,true)
	if errors: return await end("")
	var h = g.life.heirloom
	for tick in 43: await step(Vector2.UP,Vector2.UP)
	var brace := "--brace" in OS.get_cmdline_user_args()
	check(g.canopy_closed and not g.on_road(0) and not g.on_road(1) and original!=g.spots[4].p,"covered cargo in both views "+str([g.canopy_closed,g.on_road(0),g.on_road(1),original,g.spots[4].p]))
	for p in 2:
		deck(p,Vector3(g.SIDES[p]*2.23,.0,1.42))
		g.acting[p] = true
		g.sprinting[p] = true
	await run_for(68)
	check(g.spots[4].value==.0 and g.spots[16].value==.0,"no firing through the cover")
	g.acting.fill(false)
	if brace:
		deck(0,Vector3(-1.82,.0,2.32))
		await run_for(2)
		key(KEY_Q)
		await run_for(35)
		check(not g.canopy_closed and h.sheet().flap==1,"host braces cover")
	if errors: return await end("")
	# In the other visit the lid stays shut. Aim from behind the tailgate.
	var used := [0,0]
	for pass0 in 32:
		for p in 2:
			var index := -1
			for k in 12:
				var i := k+p*12
				if g.spots[i].value<2.:
					index = i
					break
			if index<0: continue
			var spot: Dictionary = g.spots[index]
			var pos: Vector3 = spot.p+spot.normal*(1.32 if index in [11,23] else 1.02)
			if not brace and index in [4,16]: pos = Vector3(g.SIDES[p]*2.32,0,2.26)
			deck(p,pos)
			g.sprinting[p] = true
			g.acting[p] = true
			used[p] += 1
		await run_for(76)
		g.acting.fill(false)
		if g.finished: break
	check(g.finished and g.work_done==24,"all 24, remaining "+str(g.spots.filter(func(k):return k.value<2.))+" "+str([g.work_done,g.aiming,g.job]))
	if errors: return await end("")
	check(g.canopy_closed!=brace and used.min()>0,"different methods survive")
	for p in 2: g.acting[p] = true
	await run_for(65)
	check(g.book.data.rows.size()==count+1 and g.book.data.cash>money,"pay only once")
	for p in 2:
		here(p,g.street().check_in()-g.road_origin()+Vector3(p*2.,0,23))
	g.acting.fill(false)
	await run_for(90)
	check(g.job==41 and not h.variants.live.has(1) and not is_instance_valid(h.variants.lid) and h.sheet().variant==0,"no stale canopy after exit "+str([g.job,h.sheet()]))
	check(g.spots[4].p==original and not g.canopy_closed,"ordinary layout restored")
	await end("4.2 two washers, cover blocked, brace "+str(brace)+", real streams and 24 marks, one payout, clean exit")
