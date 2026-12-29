extends "res://tests/contract_play.gd"
## Exactly one entry fixture after the NPC. Two continuous sticks from the
## lot entrance to the receipt. No skips between targets, turns or signals.
var previous := [Vector3.INF,Vector3.INF]
var metres := [0.,0.]
var biggest := 0.
var clicks := [0,0]
var crossings := 0
var reload_walk := "--reload" in OS.get_cmdline_user_args()

func step(a:=Vector2.ZERO,b:=Vector2.ZERO):
	await super.step(a,b)
	for p in 2:
		var where: Vector3 = g.players[p].position
		if previous[p].is_finite():
			var d: float = previous[p].distance_to(where)
			biggest = maxf(biggest,d)
			metres[p] += d
		previous[p] = where
	if clock_ticks%601==0:
		check(g.live_frame().size()<=1076 and g.job==64 and not g.seat.has(true),"on foot, same shift")

func walk(a: Vector2,b: Vector2) -> bool:
	var shortest := INF
	var wait := 0
	for i in 2140:
		var x: Vector2 = a-s.flat(g.players[0].position)
		var y: Vector2 = b-s.flat(g.players[1].position)
		var total := x.length()+y.length()
		if total<.064: return true
		if shortest-total>.074:
			wait = 0
			shortest = total
		else: wait += 1
		if wait>114: break
		await step((x*3.7).limit_length(),(y*3.7).limit_length())
	check(false,"walk %s %s to %s %s"%[g.players[0].position,g.players[1].position,a,b])
	return false

func touch(p: int):
	switch(p)
	click()
	clicks[p] += 1
	await step()
	switch(0)

func load_piece(j: int) -> bool:
	var xz: Vector2 = s.flat(s.goods[j].position)
	var pair: bool = s.heavy(j)
	var offset := 2.49
	var width: float = s.dims[j].x*.455+.77
	if not await walk(xz-Vector2(offset,-2.31),xz+Vector2(offset,2.31)): return false
	if pair:
		if not await walk(xz-Vector2(width,0),xz+Vector2(width,0)): return false
	else:
		if not await walk(xz+Vector2.DOWN*1.19,xz+Vector2(offset,2.31)): return false
	await run_for(8)
	if pair:
		await touch(j%2)
		await touch(1-j%2)
	else: await touch(0)
	await run_for(29)
	if s.hand[0]!=j or (pair and s.hand[1]!=j):
		check(false,"pickup %d got %s at %s/%s"%[j,s.hand,g.players[0].position,g.players[1].position])
		return false
	if reload_walk and j==0:
		if not await preload("res://tests/reload_trade.gd").reopen(self,"lift",j): return false
	if not await walk_leg(j,s.flat(s.goals[j])): return false
	await lay_down()
	if s.state[j]!=s.FIXED:
		check(false,"delivery %d at %s"%[j,s.goods[j].position])
		return false
	print("Dock ",j," at ",clock_ticks," steps",metres)
	crossings += 1
	if reload_walk and crossings==8:
		if not await preload("res://tests/reload_trade.gd").reopen(self,"placed",j): return false
	return true

func load_house(i: int) -> bool:
	var x: float = s.LINES[i]
	if not await walk(Vector2(x-2.52,55.17),Vector2(x+2.52,55.17)): return false
	for j in range(i*5,i*5+5):
		if j in s.onsite: continue
		if not await load_piece(j): return false
	if not await walk(Vector2(x-1.,-54.11),Vector2(x+1.,-54.11)): return false
	if i==2: before_last_machine()
	for k in 9:
		if s.aims[i]==s.TURNS[i]: break
		await run_for(31)
		await touch((i+k)%2)
	await run_for(95)
	if not s.found&(1<<i):
		check(false,"lens "+str([i,s.aims,s.current,s.found]))
		return false
	# Keep relative positions on the long return trip.
	return await walk(Vector2(x-1.,-13.26),Vector2(x+1.,-13.26))

func start():
	both_at_gate = true
	await town()
	g.album.enabled = false
	if "--from-square" in OS.get_cmdline_user_args():
		if not await preload("res://tests/from_square.gd").walk(self,64,1):
			check(false,"full route from plaza to harbour")
			return await end("gate")
	elif not await arrive(64,1): return await end("gate")
	print("Starting both at ",g.players[0].position," / ",g.players[1].position)
	# Count the actual pieces requested, not supplies already on site.
	# Every heavy lift uses both hands and every lens click changes the
	# angle one notch. Fail on an extra retry as well as a skipped input.
	var expected := [s.needed(),0]
	for j in s.goals.size():
		if j not in s.onsite and s.heavy(j): expected[1] += 1
	for i in 3:
		for j in posmod(s.TURNS[i]-s.aims[i],8): expected[(i+j)%2] += 1
	for i in 3:
		if not await load_house(i): break
		if i<2:
			var x: float = s.LINES[i+1]
			if not await walk(Vector2(x-2.46,-12.14),Vector2(x+2.46,-12.14)): break
	if not errors:
		await verify_reward()
		check(crossings==s.needed() and s.found==7 and metres.min()>1420.*s.needed()/15. and biggest<.42 and clicks==expected,"continuous movement audit "+str([clicks,expected]))
	print("Distance ",metres," peak step ",biggest," clicks ",clicks," legs ",crossings," elapsed ",clock_ticks/60.)
	await paid_return()
	await end("two characters from gate to all requested loads and three lights without resets or any equipment")
