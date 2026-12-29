extends "res://tests/valley_trails.gd"
var pickup

func vehicle(i: int,v: Vector2,yaw: float):
	var p: Vector2 = M.SPOTS[i]+v
	pickup.position = Chapter.point(p,B.elevation(p))
	pickup.rotation = Vector3(0,yaw,0)
	pickup.speed = 0.
	pickup.dynamics.kick = Vector3.ZERO
	pickup.lateral = 0.
	pickup.axles.sample = .0
	pickup.force_update_transform()
	pickup.update_gear()
	here(0,pickup.to_global(Vector3(-1.92,.095,pickup.spec[5])))
	await run_for(31)
	if pickup.pilot<0:
		key(KEY_F)
		await run_for(15)
	check(pickup.pilot==0,"pickup seat "+str([g.players[0].position,pickup.position]))

func start():
	await setup()
	for car in s.rigs:
		if car.pickup and car.visible and car.available: pickup = car
	check(pickup!=null,"pickup")
	var a = pickup.axles
	await vehicle(M.FORD,Vector2(29.12,0),PI*.5)
	var wet := 0.
	var water := 0.
	var maxlean := 0.
	var first := false
	for i in 573:
		await step(Vector2.UP)
		wet = maxf(wet,a.wet)
		water = maxf(water,a.water)
		maxlean = maxf(maxlean,absf(pickup.basis.z.y))
		if not first and pickup.position.x<=M.SPOTS[M.FORD].x:
			await scene(M.FORD,Vector3(-5.,3.622,-7.),Vector3(0,0,0))
			first = true
		if pickup.position.x<M.SPOTS[M.FORD].x-19.1: break
	print("CHECK creek ",[pickup.position,a.wet,a.water,wet,water,maxlean,trail.book()])
	check(wet>.61 and water<45. and water>2. and maxlean>.081,"river physics and rolling entry")
	check(trail.book().visits&2!=0 and pickup.pilot==0,"drive through creek")
	await vehicle(M.WORKS,Vector2(.0,-37.4),PI)
	var low := INF
	for i in 588:
		await step(Vector2.UP)
		low = minf(low,pickup.position.y)
		if pickup.position.z>=M.SPOTS[M.WORKS].y+9.771: break
	print("CHECK underground ",[pickup.position,low,pickup.speed,trail.book()])
	check(low<3.52 and pickup.position.z>=M.SPOTS[M.WORKS].y+8. and pickup.pilot==0,"underground ramp")
	await vehicle(M.BOG,Vector2(30.25,.0),PI*.5)
	var mire = trail.mire
	var peak := .0
	var failures := 0
	var bog := .0
	var rut := .0
	var top := .0
	for i in 1670:
		if not pickup.controls_cab.running():
			if not a.failed(): g.request("dash/%d/%d/1/start"%[g.round_id,pickup.machine_id])
			if failures%90==0: print("CHECK heat ",[a.temp,a.failed(),pickup.pilot,pickup.controls_cab.ignition,pickup.controls_cab.gear,pickup.controls_cab.service,a.row()])
			failures += 1
			await step()
			continue
		peak = maxf(peak,a.temp)
		await step(Vector2.UP)
		bog = maxf(bog,a.bog)
		top = maxf(top,pickup.position.y)
		if i%8==2 and absf(pickup.position.x-M.SPOTS[M.BOG].x)<15.:
			var pos: Vector2 = s.map_point(pickup.transform*pickup.springs[0][1])
			rut = maxf(rut,mire.sample(pos,true))
		if pickup.position.x<M.SPOTS[M.BOG].x-19.7: break
	print("CHECK ruts outbound ",[pickup.position,pickup.speed,a.label(),a.temp,a.need,pickup.controls_cab.fuel,bog,rut,failures,peak,mire.lowest,mire.rebuilds,top,trail.book()])
	check(mire.lowest>.041 and rut>.01 and bog>.33 and top>4.052 and mire.sent>=2,"tracks on bog")
	check(trail.book().visits&1!=0 and pickup.pilot==0 and not failures,"mud crossing")
	var depth0: float = mire.lowest
	var start0: int = mire.rebuilds
	for i in 2378:
		if not pickup.controls_cab.running():
			if not a.failed(): g.request("dash/%d/%d/1/start"%[g.round_id,pickup.machine_id])
			await step()
			continue
		await step(Vector2.DOWN)
		if pickup.position.x>M.SPOTS[M.BOG].x+16.47: break
	print("CHECK reverse ",[pickup.position,pickup.speed,a.label(),a.temp,a.need,pickup.controls_cab.fuel,depth0,mire.lowest,mire.rebuilds,trail.book()])
	check(pickup.position.x>M.SPOTS[M.BOG].x+15.87,"return crossing in reverse")
	check(mire.lowest>depth0+.012 and mire.rebuilds>start0 and mire.rebuilds-start0<180,"deeper on repeat, capped frequency")
	await scene(M.BOG,Vector3(-9,3.,-4.),Vector3(3.,.2,0.))
	var mirror = preload("res://valley/trails.gd").new()
	mirror.read(JSON.parse_string(JSON.stringify(mire.snapshot())))
	check(mirror.mire.depth==mire.depth and mire.age>1,"rejoin mud")
	var sample0 = mirror.mire.depth.duplicate()
	for packet in [{"mud":0,"rows":[[991,11]]},{"mud":mire.age+1,"rows":[[-1,0]]},{"mud":mire.age+2,"rows":[[3184,999]]},{"mud":-1,"map":true},{"mud":mire.age+1,"rows":[[3,1],[3,2]]}]: mirror.read(packet)
	check(mirror.mire.depth==sample0,"invalid/stale tracks")
	await end("3.7 ford %.3f m, garage %.3f m, %d mm grooves on two passes. %d ground changes"%[wet,low,roundi(mire.lowest*1000.),mire.rebuilds])
