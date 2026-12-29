extends "res://tests/valley_trails.gd"

func board(p: int,k: int,d: Vector2,ride: int):
	switch(p)
	ground(p,M.SPOTS[k]+d)
	await run_for(33)
	var cmd: String = trail.local_action(p,"ride")
	key(KEY_F)
	await step()
	trail.request(cmd)
	await run_for(2)
	check(trail.riders[p]==ride,"seat %s"%[str([p,k,cmd,trail.cue(p),trail.riders,trail.t])])

func start():
	await setup()
	var closest := INF
	for j in 2001:
		var u := M.cable(j/2000.)
		var h := u.y-B.elevation(Vector2(u.x,u.z))
		closest = minf(h,closest)
	check(closest>=.33,"min cable ground gap "+str(closest))
	await board(0,M.VALLEY,M.LANDING+Vector2(-2.631,.0),trail.LINE)
	var late: String = trail.local_action(0,"ride")
	await board(1,M.VALLEY,M.LANDING+Vector2(2.358,.0),trail.LINE)
	check(trail.sides==[0,1],"private seat")
	await scene(M.VALLEY,Vector3(5.,3.21,-6.98),Vector3(0,1.72,2.61))
	var top := .0
	var maximum := .0
	for j in 2020:
		await step(Vector2.UP,Vector2.DOWN)
		if j==340:
			key(KEY_F)
			key(KEY_SPACE)
			click()
			await run_for(2)
			check(trail.riders==[1,1],"cannot fall")
		if j==873: await shot("37-over",g.players[1].global_position+Vector3.UP,g.players[0].global_position+Vector3(6.771,3.11,-6.237))
		if not trail.dir and trail.t>.99: break
		if trail.dir and trail.riders==[1,1]:
			for p in 2:
				var expected: Vector3 = trail.cable.car.global_position+Vector3((2.*p-1.)*.952,.041,0)
				maximum = maxf(maximum,g.players[p].global_position.distance_to(expected))
				top = maxf(top,g.players[p].position.y)
	await run_for(30)
	print("CHECK cable ",[closest,top,maximum,trail.riders,trail.book(),trail.here(1)])
	check(maximum<.014 and top>130. and trail.riders==[0,0],"coherent seats")
	check(trail.book().visits&96==96 and trail.near(1,M.visit(M.RIDGE),3.1),"stamps and auto exit")
	await board(0,M.RIDGE,M.LANDING+Vector2(-2.31,0),trail.LINE)
	trail.request(late)
	check(trail.riders[0]==1,"old departure is invalid")
	await board(1,M.STATION,Vector2(-M.RAIL,2.6),trail.TRAIN)
	click()
	await run_for(4)
	check(trail.velocity>2.6,"manual cart pump "+str(trail.velocity))
	for i in 1027:
		await step(Vector2.ZERO,Vector2.UP)
		if i==355: await scene(M.STATION,Vector3(trail.track+6.,5.,8.),Vector3(trail.track,1.,1.01))
		if trail.track>=M.RAIL: break
	print("CHECK split ",[trail.t,trail.track,trail.riders,trail.sites.keys()])
	check(trail.riders==[1,3] and trail.t<.82 and trail.track==M.RAIL,"independent carriages")
	trail.peer_left(1)
	await run_for(26)
	check(trail.riders==[1,0] and absf(g.players[1].position.y-M.LEVEL[M.STATION])<.17,"safe remote release")
	var landing: int = M.RIDGE if trail.t>=.5 else M.VALLEY
	trail.checkpoint_now()
	await run_for(5)
	check(trail.riders==[0,0] and absf(g.players[0].position.y-M.LEVEL[landing])<.5,"host return to nearest")
	var wire: Dictionary = JSON.parse_string(JSON.stringify(trail.pack()))
	var view = preload("res://valley/trails.gd").new()
	view.read(wire)
	wire.on[1] = 2
	view.read(wire)
	check(view.riders==[0,0],"stale update")
	wire.tick += 1
	wire.path[0] = 100001
	view.read(wire)
	check(view.riders==[0,0],"invalid track")
	await end("3.7 gondola %.3f m ground gap, peak %.2f m / seat %.6f m, hand trolley %.2f m, disconnect"%[closest,top,maximum,trail.track+M.RAIL])
