extends "res://tests/contract_play.gd"
## Choose real click targets and walk a piano from its rear rest to a
## courtyard outside the apartment. The service ramp is never teleported.
const T = preload("res://valley/ticket.gd")
var h
var routes
var tr: Transform3D
var a: Array

func walk(target: Vector2,ticks: int):
	var best := INF
	for j in ticks:
		var delta := []
		for p in 2:
			var desired := tr*Vector3(target.x+(p*2.-1.)*1.144,.0,target.y)
			var at: Vector3 = routes.where(p)
			var gap := Chapter.point(Vector2(desired.x-at.x,desired.z-at.z))
			delta.append(Vector2(gap.x,gap.z))
		best = minf(best,maxf(delta[0].length(),delta[1].length()))
		if best<.156: return
		await step(delta[0]*2.2,delta[1]*2.2)
		if h.grip!=[29,29]: break
	check(false,"ramp blocked "+str([target,best,h.grip,tr.affine_inverse()*h.body(29).position,tr.affine_inverse()*routes.where(0),tr.affine_inverse()*routes.where(1),g.hit]))

func start():
	await town()
	g.solo.assist = false
	s = g.street()
	routes = g.life.routes
	h = g.life.haul
	a = T.variation(3,1,312,0,6)
	a[T.PACK] = [[0,0,0,0,0]]
	a[T.PACK][0] = T.pose_row(0,T.beginning(a,0),T.direction(a))
	a[T.WALL] = T.BROKEN
	a[T.OPENING] = 153
	a[T.EVENT] = T.BLOCK
	a[T.SIGN0] = 1
	a[T.SKY] = T.NIGHT
	check(routes.save(0,{"n":1,"wins":0,"runs":[a,[]]}),"test plan")
	tr = T.frame(a)
	for p in 2:
		var world := tr*Vector3((p*2.-1.)*1.213,T.source_height(a)+.06,-8.322)
		place(p,routes.flat(world),world.y)
	await run_for(39)
	check(g.calendar.after_hours and not g.calendar.night(),"night local only")
	var p0 = routes.lots[0][0]
	check(p0.wall.collision_layer==1 and p0.broken.visible,"locked gate")
	for p in [1,0]:
		switch(p)
		check(h.locate(p)==29,"palm "+str([p,h.locate(p),routes.where(p)]))
		click()
		await run_for(4)
	check(h.grip==[29,29],"both hands "+str(h.grip))
	if errors: return await end("")
	await walk(Vector2(4.949,-7.642),376)
	await walk(Vector2(4.949,-3.27),274)
	if errors: return await end("")
	await walk(Vector2(4.949,4.51),457)
	var center = s.scenery.to_global(h.body(29).position)
	await shot("39_ramp",center,center+Vector3(-6.,3.15,-6.374))
	await walk(Vector2(4.949,12.169),495)
	if errors: return await end("")
	for p in 2:
		switch(p)
		click()
		await run_for(3)
	await run_for(55)
	var at: Vector3 = tr.affine_inverse()*h.body(29).position
	check(h.grip==[-1,-1] and at.z>11. and at.y<1.17,"carried down "+str([h.grip,at]))
	routes.checkpoint_now()
	check(T.unpack(routes.sheet().runs[0][T.PACK][0]).distance_to(h.body(29).position)<.126,"checkpoint")
	var point0 := tr*Vector3(-2.717,3.41,-2.7)
	place(1,routes.flat(point0),point0.y)
	await run_for(12)
	var clear: String = routes.local_action(1,"grab")
	click()
	await run_for(6)
	check(not clear.is_empty() and p0.wall.collision_layer==0 and not p0.broken.visible,"manual lift recovery "+str(clear))
	routes.request(clear)
	await run_for(3)
	var n: int = routes.rev()
	var k: String = "return/0/1/0/%d"%n
	routes.request(k)
	routes.request(k)
	await run_for(5)
	check(routes.rev()==n+1 and h.body(29).position.distance_to(T.beginning(a,0))<.196,"duplicate return")
	print("CHECK outdoor ",at," time ",clock_ticks*DT," grip ",h.grip," lifts ",routes.rev())
	await end("3.9 piano down the long way, manual gate, save and one recall")
