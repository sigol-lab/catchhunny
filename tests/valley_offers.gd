extends "res://tests/contract_play.gd"
## Full in-game NPC menu and the physical witness for each of the 61
## additional tickets. The long walk and complete original work are the
## separate full-route suites. Only the approach and release poses are set.
const T = preload("res://valley/ticket.gd")
var route
var haul
var checks0 := 0
var loads := 0
var seen := [{},{},{},{},{},{}]
var starting := 0

func take_job(id: int) -> Array:
	var p := id%2
	switch(p)
	var npc := D.resident(id)
	var pos: Vector3 = s.residents[npc].position
	Driver.stand(g,p,pos+Vector3.BACK*1.413)
	Driver.stand(g,1-p,pos+Vector3(4.794,.0,4.227))
	await frames(4)
	click()
	await frames(2)
	for _i in D.FOLK[npc][5].size():
		if g.dialogue.job==id or not g.board.visible: break
		click(g.dialogue.next.get_global_rect().get_center())
		await frames()
	check(g.board.visible and g.dialogue.job==id and g.dialogue.alternate.visible,"NPC route "+str([id,npc,g.dialogue.job,g.board.visible,s.ticket]))
	if errors: return []
	var quote := "routes/order/%d/%d"%[id,route.rev()]
	click(g.dialogue.alternate.get_global_rect().get_center())
	g.life.ask(quote)
	await frames(9)
	var slot: int = route.index_of(id)
	check(slot==0 and g.roster.count(g)==1 and s.ticket==id,"accepted once "+str([id,slot,s.ticket,g.shifts.cards.keys()]))
	if errors: return []
	var a: Array = route.sheet().runs[slot]
	check(T.feasible(a) and route.seen[slot]==a[T.SERIAL],"feasible "+str(a))
	for j in 5: seen[j][a[[T.SOURCE,T.TARGET,T.SKY,T.EVENT,T.WALL][j]]] = true
	seen[5][T.group(a)] = true
	return a

func unload_one(a: Array,j: int):
	var slot := T.start_id(0)+j
	var b: RigidBody3D = haul.body(slot)
	check(is_instance_valid(b),"cargo at origin "+str([slot,a]))
	if errors: return
	var h0: float = haul.units[slot].size.y*.5
	var pos := T.end_centre(a)
	var side := float(j%2*2-1)
	var lateral := T.frame(a,true).basis.x*side*1.26
	if T.group(a)==T.SORT:
		b.global_transform = s.scenery.global_transform*Transform3D(Basis.IDENTITY,pos-lateral+Vector3.UP*(h0+.034))
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.sleeping = false
		await run_for(76)
		check(is_instance_valid(haul.body(slot)),"opposite colour refused")
	if errors: return
	b.transform = Transform3D(Basis(Vector3.UP,-.276+.215*(j%3)),pos+lateral+Vector3.UP*(h0+.331))
	b.linear_velocity = Vector3(.191,-.463,-.087)
	b.angular_velocity = Vector3(.0,.09,.0)
	b.sleeping = false
	await run_for(13)
	check(is_instance_valid(haul.body(slot)),"not midair")
	for tick in 193:
		await step()
		if not haul.body(slot): break
	var reason := ""
	if is_instance_valid(haul.body(slot)): reason = str([b.position-pos,b.basis,b.linear_velocity,b.angular_velocity,route.ready_for])
	check(not is_instance_valid(haul.body(slot)),"release "+str([a,j,reason]))
	if errors: return
	g.life.ask("routes/return/0/%d/%d/%d"%[a[T.SERIAL],j,route.rev()])
	check(not haul.body(slot),"no duplicate recall")
	loads += 1

func start():
	await town()
	g.solo.assist = false
	s = g.street()
	starting = g.book.data.cash
	var count0: int = g.book.data.rows.size()
	route = g.life.routes
	haul = g.life.haul
	for id in 65:
		if not T.paid(id): continue
		var a: Array = await take_job(id)
		if errors: break
		for j in range(a[T.PACK].size()-1,-1,-1):
			await unload_one(a,j)
			if errors: break
		if errors: break
		var now: Array = route.sheet().runs[0]
		check(T.delivered(now) and not T.satisfied(now) and g.book.data.cash==starting and g.book.data.rows.size()==count0,"base still required")
		check(not g.book.record(0,-1,id,1.) and g.book.data.cash==starting,"no money for bypass")
		check(g.live_frame().size()<=1076 and not g.street().supplied(),"no rental")
		if errors: break
		g.request("vote41")
		await frames(4)
		check(s.ticket<0 and not g.roster.find_job(g,id),"close active trip without paying")
		g.life.ask("routes/cancel/0/%d/%d"%[a[T.SERIAL],route.rev()])
		await frames(4)
		check(route.index_of(id)<0 and route.seen[0]<0 and not g.save_error,"cancel after close")
		if errors: break
		checks0 += 1
		if checks0%10==0: print("CHECK completed ",checks0," releases ",loads," nodes ",get_node_count())
	check(checks0==61 and seen[2].size()==5 and seen[3].size()==3 and seen[4].size()==4 and seen[5].size()==8,"coverage "+str([checks0,seen]))
	print("CHECK complete cells ",seen.map(func(a): return a.size())," elapsed ",clock_ticks)
	await end("3.9 full 61 alternative offers by mouse, %d physical landings, sort errors, close and no unearned payout"%loads)
