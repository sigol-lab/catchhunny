extends "res://tests/contract_play.gd"
const M = preload("res://valley/motor.gd")
var r
var a
var motor

func near_car():
	here(0,r.to_global(Vector3(-1.83,.085,r.spec[5])))
	await run_for(7)

func stop_at(location: Vector2):
	r.position = Chapter.point(location,.05)
	r.rotation = Vector3(0,PI*.5,0)
	r.speed = 0.
	r.dynamics.kick = Vector3.ZERO
	r.lateral = 0.
	r.force_update_transform()
	r.update_gear()
	a.sample = 0.
	await near_car()
	if r.pilot<0:
		key(KEY_F)
		await run_for(13)
	check(r.pilot==0,"board near trial "+str(location))

func start():
	await town()
	s = g.street()
	motor = g.life.motor
	for car in s.rigs:
		if car.pickup and car.visible and car.available: r = car
	a = r.axles
	await stop_at(M.MUD)
	for j in 105: await step(Vector2.UP)
	await shot("32-mud",r.global_position+Vector3.UP,r.to_global(Vector3(7.89,3.52,6.62)))
	var original: float = a.grip
	var jam: float = a.bog
	check(a.bog>.64 and a.grip<.57 and not motor.tracks.is_empty(),"mud and tracks %s %s %d"%[a.bog,a.grip,motor.tracks.size()])
	var profile: Array = r.tuning.spec.duplicate()
	profile[1] = 1
	r.tuning.adjust(r,profile)
	for j in 4: a.adjust(r,j,-84)
	await run_for(68)
	check(a.bog<jam and a.grip>original,"trail tyre improvement %.3f from %.3f"%[a.grip,original])
	await stop_at(M.POOL)
	await run_for(146)
	check(a.water>=45. and not r.controls_cab.running() and not r.controls_cab.ignition,"submerged starter locked %.2f"%a.water)
	g.request("dash/%d/%d/1/start"%[g.round_id,r.machine_id])
	check(not r.controls_cab.ignition,"cannot restart submerged")
	key(KEY_F)
	await run_for(8)
	check(not g.seat[0],"leave in water")
	await near_car()
	motor.request(motor.stamp(r,"hood"))
	motor.request(motor.stamp(r,"dry"))
	check(a.water>44.,"must move to dry ground")
	r.position += Vector3.RIGHT*11.24
	r.force_update_transform()
	await near_car()
	motor.request(motor.stamp(r,"dry"))
	motor.request(motor.stamp(r,"dry"))
	motor.request(motor.stamp(r,"hood"))
	check(not a.failed(),"dry restart ready")
	await stop_at(Vector2(594,-12))
	g.request("dash/%d/%d/1/start"%[g.round_id,r.machine_id])
	# Start near the red line, drive at boost until shutoff, cool naturally.
	var speed0: float = r.speed
	r.speed = 6.32
	for _j in 14400: a.hot(r,DT,1.,0.)
	check(a.temp<101. and a.temp>60. and r.controls_cab.running(),"normal cruise stable %.2f"%a.temp)
	r.speed = speed0
	a.temp = 119.75
	g.sprinting[0] = true
	for n in 172:
		await step(Vector2.UP)
		if a.overheating: break
	g.sprinting[0] = false
	check(a.overheating and not r.controls_cab.running(),"overheat after sustained high demand %.1f"%a.temp)
	await run_for(360)
	check(not a.overheating and not r.controls_cab.ignition,"must explicitly restart after cooldown")
	g.request("dash/%d/%d/1/start"%[g.round_id,r.machine_id])
	check(r.controls_cab.running(),"restart after cool")
	for k in 4: a.adjust(r,k,0)
	r.tuning.adjust(r,preload("res://village/motor_book.gd").TRIM)
	# Compare balanced and outboard loads with unchanged mass.
	var max_load := 0.
	var summary := []
	for x in [0.,.85,-.85]:
		r.dynamics.clear_payload()
		r.dynamics.add_mass(r,980.,r.transform*Vector3(x,1.9,1.2))
		for n in 50: r.body_response(DT)
		var side := 0.
		var total := 0.
		for j in a.wheel_count:
			side += a.wheel_load[j]*signf(r.springs[j][1].x)
			total += a.wheel_load[j]
		summary.append(side)
		check(absf(total-r.dynamics.mass(r))<1.,"each axle bears its share")
		max_load = maxf(max_load,absf(side))
	check(max_load>106. and summary[1]>summary[0] and summary[2]<summary[0],"centre of mass %s"%[summary])
	# Real high-speed impact with a collision body, rather than a call to
	# the damage handler. Wheels can puncture without losing a whole door.
	var wall := StaticBody3D.new()
	g.add_child(wall)
	wall.position = r.position-r.basis.z*11.+Vector3.UP
	g.solid(wall,Vector3.ZERO,Vector3(.55,2.3,6.))
	for i in 136: await step(Vector2.UP)
	check(r.controls_cab.flat or a.missing!=0,"road contact puncture "+str(a.row()))
	await end("3.2 mud %.2f grip, trail tyre, intake flooding, cooldown and restart, distribution, actual wall impact"%original)
