extends "res://tests/contract_play.gd"
## Real practice controller. Fixtures only for the meeting and approach.
## The partner must find the opposite handle, follow a turn, take over
## when F2 is pressed and let go when the new leader clicks.

func action(steer:=Vector2.ZERO):
	await physics_frame
	g.motion[g.my] = steer
	g.simulate(DT)
	if Engine.get_physics_frames()%6==0: g.animate(DT*6.)

func attempt(n: int):
	var item := -1
	for k in s.goods.size():
		if s.heavy(k) and s.can_carry(0,k) and s.state[k] in [s.RACK,s.RESTING,s.LOOSE]:
			item = k
			break
	if item<0:
		check(false,"no heavy item on "+str(n))
		return
	var leader: int = n%2
	var worker: int = 1-leader
	switch(leader)
	var box: RigidBody3D = s.goods[item]
	var origin := box.position
	var toward := Vector3.FORWARD
	if n in [57,58] or origin.z<0.: toward = Vector3.BACK
	var dir: Vector2 = s.flat(toward)
	for k in 2:
		var side := k*2-1
		var grip: Vector3 = s.grab_point(item,side)
		var spawn := grip+box.basis.x*(side*.784)
		spawn.y -= s.dims[item].y*.5
		if k==worker: spawn += toward*2.21
		here(k,spawn)
	await frames(7)
	# A field A/B switch must bind to that actor's hands immediately.
	if not g.solo.assist: key(KEY_F4)
	if not g.solo.assist:
		check(false,"could not enable F4 "+str(n))
		return
	var start0: Vector3 = g.players[worker].position
	click()
	var joined := 0
	for t in 360:
		await action()
		if s.hand[leader]!=item: break
		if s.hand[worker]==item and g.solo.coupled:
			joined = t+1
			break
	if joined==0:
		print("Blocked ",n," item ",item," initial ",origin," at ",box.position," sides ",s.grip_side," actors ",g.players[0].position," / ",g.players[1].position," offset ",g.solo.span)
		check(false,"assist "+str([n,g.solo.state,s.hand]))
		return
	var walk: float = start0.distance_to(g.players[worker].position)
	var before := box.position
	for tick in 124:
		if tick==59: key(KEY_F2)
		var move := dir if tick<65 else dir.rotated(.24)
		await action(move*.78)
		if not g.solo.coupled or s.hand!=[item,item]:
			check(false,"handoff "+str([n,tick,s.hand]))
			return
	for t in 7: await action()
	var length: float = s.flat(box.position-before).length()
	print("Trade ",n," #",item," lead ",leader," join ",joined," walked ",walk," m, carry ",length," m")
	check(g.my==worker and walk>.77 and length>1.37,"short lift "+str(n))
	click()
	for t in 12: await action()
	check(s.hand==[-1,-1] and not g.solo.coupled,"release "+str(n))
	check(not g.finished and g.book.data.rows.size()==start_entries and g.live_frame().size()<=1076,"unpaid partial "+str(n))
	switch(0)

func start():
	await town()
	var args := OS.get_cmdline_user_args()
	g.album.enabled = false
	both_at_gate = true
	var count := 0
	for n in range(50,65):
		if "--one" in args and not ("--job"+str(n)) in args: continue
		if not await arrive(n,n%2): break
		await attempt(n)
		count += 1
		if errors: break
		# Discard the practice room, just like changing a test scenario.
		if n!=64 and not "--one" in args:
			g.sound.stop_all()
			g.free()
			g = Game.new()
			await town()
			g.album.enabled = false
	check(count==(1 if "--one" in args else 15),"checked jobs "+str(count))
	await end("practice opposite handles, F2 handoffs and two-hand release on "+str(count)+" jobs")
