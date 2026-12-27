extends "res://tests/road.gd"
## New professions use the normal NPC menu, two active houses, street entry,
## freight checks, final ledger and save codec. Approach coordinates are
## fixtures. The game (not the test driver) performs all objective checks.
const Driver = preload("res://tests/drive_steps.gd")
const Names = preload("res://jobs/manifest.gd")
const D = preload("res://village/directory.gd")
var s
var clock_ticks := 0
var start_cash := 0
var start_entries := 0
var active_id := -1
var full_walk := "--full-walk" in OS.get_cmdline_user_args()
var images := "--pictures" in OS.get_cmdline_user_args()

func arrive(id: int,who:=0) -> bool:
	active_id = id
	g.solo.assist = false
	g.solo.follow = false
	switch(who)
	start_cash = int(g.book.data.cash)
	start_entries = g.book.data.rows.size()
	var friend := D.resident(id)
	var actor_node = g.street().residents[friend]
	Driver.stand(g,who,actor_node.position+Vector3.BACK*1.51)
	await frames(3)
	click()
	await frames()
	for i in D.FOLK[friend][5].size():
		if g.dialogue.job==id or not g.board.visible: break
		click(g.dialogue.next.get_global_rect().get_center())
		await frames()
	if g.dialogue.job!=id or not g.board.visible:
		check(false,"NPC offer %d got %d"%[id,g.dialogue.job])
		return false
	click(g.dialogue.instant.get_global_rect().get_center())
	await frames(4)
	if g.street().ticket!=id:
		check(false,"NPC accept %d got %d"%[id,g.street().ticket])
		return false
	var street = g.street()
	check(g.job==41 and not street.supplied() and not g.street_plot,"no forced transition")
	Driver.stand(g,1-who,street.counter()+Vector3.BACK*.75)
	Driver.stand(g,who,street.check_in()-Vector3.BACK*.53)
	for n in 90:
		await frames()
		if g.job==id and g.street_plot: break
	if g.job!=id:
		check(false,"gate %d"%id)
		return false
	s = g.site
	await frames(5)
	check(g.visit.incoming_cars.is_empty() and not street.supplied() and not g.finished,"empty-handed arrival "+str(id))
	for rig in g.visit.fleet:
		if rig: check(not rig[0].visible and rig[0].collision_layer==0,"unissued transport")
	check(g.live_frame().size()<=1076,"packet")
	switch(0)
	return true

func here(p: int,at: Vector3):
	Driver.stand(g,p,at)
	g.players[p].velocity = Vector3.ZERO
	g.players[p].reset_physics_interpolation()

func picture(tag: String,target: Vector3,eye: Vector3):
	if not images: return
	await shot(tag,s.to_global(target),s.to_global(eye))

func step(a:=Vector2.ZERO,b:=Vector2.ZERO):
	# Both pads are independent. Tick the same host movement and contact
	# passes as the network session instead of the solo follow driver.
	await physics_frame
	clock_ticks += 1
	var was: int = g.my
	g.my = 0
	g.motion[0] = a.limit_length()
	g.motion[1] = b.limit_length()
	g.life.tick(DT)
	g.calendar.run(g,DT)
	g.tick(DT)
	g.shifts.advance(g,DT)
	g.my = was
	if clock_ticks%8==0: g.animate(8.*DT)

func run_for(ticks: int):
	for tick in ticks: await step()

func drop_near(j: int,loc: Vector3,vel:=Vector3.ZERO,basis:=Basis.IDENTITY):
	# Scenario injection only. No FIXED state, goal flags, progress or payout.
	s.pin(j,s.LOOSE,Transform3D(basis,loc))
	s.goods[j].linear_velocity = vel

func stage_hand(j: int) -> bool:
	var pair: bool = s.heavy(j)
	for p in 2:
		var side := -1 if p==0 else 1
		var grip: Vector3 = s.grab_point(j,side)
		var goal: Vector3 = grip-Vector3.UP*s.dims[j].y*.5
		goal += s.goods[j].basis.x*(side*.751) if pair else Vector3.BACK*1.08
		here(p,goal if pair or p==0 else s.at(15.,13.9))
		g.players[p].rotation.y = -.5*PI*side if pair else PI
	await run_for(12)
	for p in (2 if pair else 1):
		switch(p)
		click()
		await step()
	switch(0)
	await run_for(30)
	var ok: bool = s.hand[0]==j and (not pair or s.hand[1]==j)
	if not ok: check(false,"grip %d at %s got %s"%[j,s.goods[j].position,s.hand])
	return ok

func walk_leg(j: int,dest: Vector2,patience:=2300) -> bool:
	var pair: bool = s.heavy(j)
	var best := INF
	var lag := 0
	for i in patience:
		var body := s.goods[j] as RigidBody3D
		if s.hand[0]!=j or (pair and s.hand[1]!=j): break
		var seg: Vector2 = dest-s.flat(body.position)
		var gap := seg.length()
		if gap<.28: return true
		var axis := seg.normalized()
		var throttle := clampf(gap*1.45,.16,1.)
		if pair:
			# Move both ends along the route. A small correction preserves
			# space for the partner when one shoe contacts a railing.
			var spread: Vector2 = (s.flat(g.players[1].position-g.players[0].position)-Vector2(s.dims[j].x*.91+1.46,0.))*.67
			await step(axis*throttle+spread,axis*throttle-spread)
		else:
			await step(axis*throttle)
		if gap<best-.048:
			best = gap
			lag = 0
		else: lag += 1
		if lag>188: break
	check(false,"walk %d to %s got %s hands %s actors %s/%s"%[j,dest,s.goods[j].position,s.hand,g.players[0].position,g.players[1].position])
	return false

func lay_down():
	for p in 2:
		if s.hand[p]>=0:
			switch(p)
			click()
	switch(0)
	await run_for(76)

func verify_reward():
	await run_for(9)
	check(g.finished and g.work_done==s.total and s.total>0,"settled payout %s/%s on %d"%[g.work_done,s.total,active_id])
	if g.book.data.rows.size()!=start_entries+1:
		check(false,"receipt count "+str(g.book.data.rows.size()))
	else:
		var row: Array = g.book.data.rows[0]
		check(row[2].begins_with(g.Atlas.TITLE[active_id]) and row[3]>=g.Atlas.REWARD[active_id] and row[4]==start_cash+row[3],"signed receipt")
		g.decide(0,"grab")
		await step()
		check(g.book.data.rows.size()==start_entries+1 and g.book.data.cash==row[4],"no extra payout")
	check(g.live_frame().size()<=1076,"final frame")
	print("Job ",active_id," physics=",clock_ticks," paid=",int(g.book.data.cash)-start_cash)

func leave_site():
	if g.job==41: return
	var street = g.street()
	for p in 2: here(p,street.check_in()+Vector3.RIGHT*(2*p-1))
	await run_for(10)
	g.request("vote41")
	await run_for(5)
	check(g.job==41 and street.ticket<0,"close %d"%active_id)
	s = null
