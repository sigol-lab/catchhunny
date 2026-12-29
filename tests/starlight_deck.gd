extends "res://tests/contract_play.gd"
## Empty test car on a short track. Both avatars and one unstrapped
## rigid test parcel must follow a moving and turning floor in world space.
func start():
	await town()
	g.solo.assist = false
	var floor0 = preload("res://valley/rolling_floor.gd").new()
	var at := Vector3(-97,8,-150)
	floor0.install(g.street().scenery,Transform3D(Basis.IDENTITY,at),Vector2(4.,8.))
	for i in 2:
		place(i,Vector2(at.x-1.05+i*2.1,at.z),8.025)
	var b = RigidBody3D.new()
	b.mass = 13.
	b.collision_mask = 1|2|32
	b.position = at+Vector3(0,.29,-1.8)
	floor0.Shape.shape(b,Vector3.ZERO,Vector3.ONE*.55)
	floor0.get_parent().add_child(b)
	for j in 27: await step()
	var a := []
	for p in 2:
		a.append(floor0.to_local(g.players[p].global_position))
		check(floor0.crew(g,p),"standing "+str(a))
	var parcel: Vector3 = floor0.to_local(b.global_position)
	var peak := 0.
	var slip := 0.
	for j in 395:
		var u := (j+1)/395.
		var t := smoothstep(.0,1.,u)
		var tr := Transform3D(Basis(Vector3.UP,t*.68),at+Vector3(4.*t*t,0,16.*t))
		floor0.shift(tr,DT)
		floor0.slide_cargo(b,DT)
		await step()
		for p in 2:
			peak = maxf(peak,a[p].distance_to(floor0.to_local(g.players[p].global_position)))
		slip = maxf(slip,parcel.distance_to(floor0.to_local(b.global_position)))
	check(peak<.05 and slip<.49,"empty coach drift "+str([peak,slip]))
	floor0.jump(Transform3D(Basis.IDENTITY,at))
	check(floor0.pace==Vector3.ZERO and floor0.acceleration==Vector3.ZERO,"cold station")
	await end("4.3 platform 395 steps, foot slip %.4fm, loose box %.4fm"%[peak,slip])
