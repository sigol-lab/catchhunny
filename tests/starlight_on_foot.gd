extends "res://tests/contract_play.gd"
## Walk the actual village. Only the empty-handed approach to the resident
## is staged. No tools, cargo transforms, paid flags or task calls.
## The long route stays on the village roads and includes live traffic.
var h
var haul
var which := 0
var unit0: RigidBody3D
var goal0: Vector2
var home: Vector2
var length0 := .0
var furthest := .0

func position2() -> Vector2:
	return h.flat(unit0.position)

func tandem(target: Vector2,rate:=.86,radius:=.368):
	if errors: return
	var n:=0
	var prior: Vector2=position2()
	var idle:=0
	var gap_last:=9000.
	for j in 45000:
		var diff: Vector2=target-position2()
		if diff.length()<radius: break
		var axis: Vector2=(diff*1.26).limit_length(rate)
		if which==0 and target==goal0:
			# The clock is narrower than two people at full arm span.
			var a:=clampf((target.x-1.141-h.here(0).x)*2.87,-.69,.69)
			var b:=clampf((target.x+1.141-h.here(1).x)*2.87,-.69,.69)
			var mismatch:=clampf((h.here(1).y-h.here(0).y)*.68,-.173,.173)
			await step(Vector2(a,axis.y+mismatch),Vector2(b,axis.y-mismatch))
		else: await step(axis,axis)
		n+=1
		if not is_instance_valid(unit0) or haul.grip!=[50,50]:
			check(false,"lost grip "+str([which,haul.grip,h.here(0),h.here(1),target,clock_ticks]))
			return
		var shift: float=prior.distance_to(position2())
		length0+=shift
		furthest=maxf(shift,furthest)
		if j%3600==0 and diff.length()>100.: print("Long haul ",j," cargo ",unit0.position," goal ",target," ticks ",clock_ticks)
		if j%180==0:
			if diff.length()>gap_last-.7: idle+=1
			else: idle=0
			gap_last=diff.length()
		if shift>.683 or idle>=2:break
		prior=position2()
	await run_for(29)
	if not is_instance_valid(unit0):
		check(false,"missing before release")
		return
	var gap: float=position2().distance_to(target)
	print("Tandem ",[n,rate,target,unit0.position,unit0.rotation,h.here(0),h.here(1),haul.grip,h.fault,h.water,snappedf(gap,.001)])
	check(gap<maxf(radius+.56,.91) and haul.grip==[50,50] and furthest<.683,"reach shared waypoint")

func route():
	if which==0:
		await tandem(Vector2(home.x,-467.))
		await tandem(Vector2(goal0.x+15.,-467.))
		await tandem(Vector2(goal0.x+15.,goal0.y-14.))
		await tandem(goal0+Vector2(0.,-14.))
		await tandem(goal0+Vector2(0.,-6.5),.71)
	elif which==2:
		await tandem(Vector2(home.x,-467.))
		await tandem(Vector2(goal0.x,-467.))
		await tandem(goal0+Vector2(0.,4.1),.743)
	else:
		await tandem(Vector2(home.x,168.))
		await tandem(Vector2(395.,168.))
		await tandem(Vector2(395.,-450.))
		await tandem(Vector2(goal0.x,-450.))
		await tandem(goal0+Vector2(0.,4.1),.84)
	await tandem(goal0,.563,.20)

func start():
	await town()
	g.solo.assist=false
	g.solo.follow=false
	h=g.life.heirloom
	haul=g.life.haul
	var args:=OS.get_cmdline_user_args()
	which=2 if "--tank" in args else (1 if "--pinwheel" in args else 0)
	goal0=h.flat(h.goal(which))
	home=h.flat(h.source(which))
	print("Positions ",h.site," ",[h.source(0),h.source(1),h.source(2)]," targets ",[h.goal(0),h.goal(1),h.goal(2)])
	var cash:int=g.book.data.cash
	var count:int=g.book.data.rows.size()
	# Come from the street, before any district is unlocked.
	var front:=1. if which!=1 else -1.
	var aside:=1.72 if which!=2 else 1.49
	var direction:=Vector2.UP*front
	for p in 2:
		var begin:=home+Vector2(aside*(2*p-1),front*7.34)
		place(p,begin,h.world(begin).y+.068)
	await run_for(23)
	for n in 169:
		var dz: float=(h.here(0).y-home.y)*front
		if dz<1.33: break
		await step(direction,direction)
	await run_for(10)
	switch(0)
	check(h.here(0).distance_to(h.flat(h.patron(which)))<2.46,"public approach on foot")
	click()
	await run_for(14)
	unit0=haul.body(50)
	check(h.task()==which and unit0 and position2().distance_to(home)<.72,"natural order "+str([h.here(0),h.here(1),h.patron(which),h.task()]))
	if errors: return await end("")
	for n in 76:
		var dz: float=(h.here(0).y-home.y)*front
		if dz<.135: break
		await step(direction*.61,direction*.61)
	await run_for(9)
	for p in 2:
		switch(p)
		click()
		await run_for(3)
	await run_for(21)
	for p in 2:
		switch(p)
		key(KEY_Q)
		await run_for(4)
	await run_for(39)
	print("Load ",unit0.position," grip ",haul.grip," high ",haul.high," players ",h.here(0)," ",h.here(1))
	check(haul.grip==[50,50] and haul.high[0] and haul.high[1],"two natural upper grips")
	if errors: return await end("")
	await route()
	if errors: return await end("")
	for p in 2:
		switch(p)
		click()
	await run_for(125)
	for n in 4:
		if not is_instance_valid(unit0): break
		print("Rest ",unit0.position-h.goal(which)," tilt ",unit0.rotation," fault ",h.fault," flow ",h.flow," room ",h.in_place(unit0,which)," notice ",h.cue(g.my))
		if h.fault or (which==2 and not h.flow):
			key(KEY_F)
		await run_for(71)
	var elapsed: float=clock_ticks/60.
	print("Route ",which," seconds ",elapsed," meters ",length0," largest step ",furthest," ledger ",g.book.data.cash-cash)
	check(h.task()==-1 and not haul.body(50) and g.book.data.rows.size()==count+1 and g.book.data.cash-cash==h.FEES[which]+80,"one real payment including the timely delivery bonus")
	await end("4.2 %s full distance on foot, tandem, single payout from a resident"%h.NAMES[which])
