extends "res://tests/starlight_barge.gd"
## Exercise a full 4.7 trip from each river office. No boat, load, goal or
## wallet injection. Both characters start on the pier and walk aboard.
var origin := 0
var shore := 1
var driver := 0
var deckhand := 1
var item := 1
var far_side := false

func command_pad(p: int,axis: Vector2):
	if p == 0:
		await step(axis)
	else:
		await step(Vector2.ZERO,axis)

func walk(p: int,target: Vector2):
	for j in 478:
		var delta: Vector2=target-b.here(p)
		if delta.length()<.134: break
		await command_pad(p,(delta*3.45).limit_length())
	await run_for(9)
	var drift: float=b.here(p).distance_to(target)
	check(drift<.362,"walk to "+str([p,target,b.where(p)]))

func touch(p: int,verb: String):
	switch(p)
	match verb:
		"grab": click()
		"strap": key(KEY_Q)
		"ride": key(KEY_F)
	await run_for(6)

func office_card(i: int,button: String):
	var journal=g.life.journal
	if not journal.visible:
		click()
		await run_for(6)
	check(journal.visible and journal.records.size()>i,"office menu "+str([i,b.cue(g.my),journal.records.size()]))
	if errors: return
	for page in 4:
		if i<journal.rows.size(): break
		click(journal.right.get_global_rect().get_center())
		await run_for(6)
		i-=journal.rows.size()
	var control=journal.rows[i][4]
	check(control.visible and not control.disabled and control.text.contains(button),"card "+str([control.text,button]))
	if errors: return
	click(control.get_global_rect().get_center())
	await run_for(11)
	if journal.visible: key(KEY_ESCAPE)
	await run_for(6)

func cast_from_here():
	place(deckhand,b.office(origin)+Vector2(-.302,-1.17),.68)
	place(driver,b.office(origin)+Vector2(1.11,-2.98),.68)
	await frames(31)
	switch(deckhand)
	if origin != b.dock:
		await office_card(3,"부르기")
		await run_for(40)
	check(b.dock==origin and b.ramp==1.0,"boat at starting pier")
	await office_card(item,"수락")
	await run_for(8)
	check(b.job()==item and b.object()!=null,"job accepted")
	if errors: return
	check(b.flat(b.object().position).distance_to(b.START[item])<1.0,"river start")
	await walk(driver,b.address(Vector3(-2.365,0,.03)))
	await walk(driver,b.address(Vector3(-2.365,0,1.24)))
	if errors: return
	await touch(driver,"ride")
	await walk(deckhand,b.address(Vector3(.687,0,-.125)))
	await walk(deckhand,b.address(Vector3(.687,0,-1.46)))
	print("Boarded ",b.where(driver)," and ",b.where(deckhand)," deck ",b.point0)
	check(b.deck.crew(g,deckhand) and b.pilot==driver,"crew reached stations")
	if errors: return
	await touch(driver,"strap")
	check(b.pilot==driver and b.dock<0,"take helm and cast off")

func haul_to_deck():
	var direction := 1.0 if origin==0 else -1.0
	for j in 1750:
		var dx: float=direction*(b.object().position.x-b.point0.x)
		if dx<11.13: break
		var steer:=clampf((-183.-b.point0.y)*.49,-.35,.35)
		await command_pad(driver,Vector2(steer,-direction))
	await touch(driver,"grab")
	await run_for(133)
	print("Approach ",b.point0," crew ",b.where(deckhand)," target ",b.object().position," action ",b.local_action(deckhand,"ride")," heel ",b.heel)
	check(b.anchor and b.winch_ok(deckhand),"reach from helm")
	if errors: return
	await touch(deckhand,"ride")
	check(b.line==deckhand,"operate the tackle")
	var peak := .0
	for j in 392:
		peak = maxf(peak,absf(b.heel))
		await step()
		if b.line<0: break
	await run_for(71)
	print("Retrieved ",b.object().position," local ",b.deck.to_local(b.object().global_position)," heel ",peak," hand ",b.where(deckhand))
	check(b.deck.contains(b.object().global_position,.1,2.36) and b.line<0 and peak>.03,"haul onto deck")
	if errors: return
	if item==2 and not far_side:
		await touch(deckhand,"ride")
		check(b.sheet().lit==1,"fix buoy aboard")
	if h.units[54].rig<0:
		await touch(deckhand,"strap")
	check(h.units[54].rig==62,"cargo lashed at winch")

func tie_up_and_deliver():
	var offset: Vector3=b.deck.to_local(b.object().global_position)
	var drift := .0
	await touch(driver,"grab")
	for j in 2132:
		var dir:=1. if shore==1 else -1.
		var axis:=Vector2(clampf((-183.-b.point0.y)*.54,-.3,.3),-dir)
		await command_pad(driver,axis)
		drift=maxf(drift,offset.distance_to(b.deck.to_local(b.object().global_position)))
		if dir*(b.Art.BERTH[shore].x-b.point0.x)<3.: break
	print("Arrived ",b.point0," attached ",h.units[54].rig," drift ",drift," hand ",b.where(deckhand))
	check(b.nearest_port()==shore and drift<.003 and b.deck.crew(g,deckhand),"crossing deck")
	if errors: return
	await touch(driver,"strap")
	await run_for(212)
	check(b.sheet().port==shore and b.ramp==1.,"lower gangway")
	await touch(driver,"ride")
	await run_for(10)
	await touch(deckhand,"grab")
	check(h.grip[deckhand]==54,"release latch and carry by hand")
	if errors: return
	for tick in 920:
		if not b.object(): break
		var delta: Vector2=b.Art.GOAL[shore]-b.flat(b.object().position)
		if delta.length()<.40: break
		await command_pad(deckhand,delta.limit_length())
	if not b.object():
		check(false,"no auto finish while held")
		return
	print("Carry ",b.where(deckhand)," load ",b.object().position," goal ",b.goal(shore,item))
	await touch(deckhand,"grab")
	await run_for(107)
	if item==2 and far_side:
		check(b.object()!=null and b.job()==2 and not b.sheet().lit,"unlit buoy stays unpaid")
		if errors: return
		await touch(deckhand,"ride")
		await run_for(133)

func start():
	await town()
	g.solo.assist=false
	g.solo.follow=false
	b=g.life.barge
	h=g.life.haul
	var args:=OS.get_cmdline_user_args()
	origin=1 if "--east" in args else 0
	shore=1-origin
	driver=origin
	deckhand=1-driver
	far_side=origin==1
	item=2 if "--buoy" in args else (0 if "--sign" in args else 1)
	if item==2: g.calendar.restore(2010.)
	var cash:int=g.book.data.cash
	var ledger:int=g.book.data.rows.size()
	await cast_from_here()
	if not errors: await haul_to_deck()
	if not errors: await tie_up_and_deliver()
	if not errors:
		check(not b.object() and b.job()==-1 and b.sheet().won==(1<<item) and b.sheet().runs==1,"single delivery "+str([b.sheet(),b.object().position if b.object() else "done"]))
		await run_for(157)
		check(g.book.data.cash==cash+b.PRICES[item] and g.book.data.rows.size()==ledger+1 and not b.object(),"one receipt and no cargo respawn")
	await end("4.7 office, pier walk, natural spawn %s from %d to %d, helm P%d, winch, lash, unload by hand, one payment +%d in %d physics ticks"%[b.JOB[item],origin,shore,driver+1,b.PRICES[item],clock_ticks])
