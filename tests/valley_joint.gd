extends "res://tests/valley_arms.gd"
func start():
	await start0()
	if errors: return await end("")
	var pos: Vector2 = T.GEAR[3]
	at0(0,pos-Vector2(1.953,0.),PI*.5)
	at0(1,pos+Vector2(1.974,0.),-PI*.5)
	await run_for(23)
	click()
	switch(1)
	click()
	await run_for(81)
	var cot: RigidBody3D = haul.body(BASE+3)
	check(haul.grip==[BASE+3,BASE+3] and cot.position.y>.63,"joint cot "+str([haul.grip,cot.position]))
	if errors: return await end("")
	var before: Vector3 = cot.position
	var initial := cot.basis.y.x
	key(KEY_Q)
	await run_for(69)
	var tilt := absf(cot.basis.y.x-initial)
	print("CHECK stretcher ",[tilt,cot.position,cot.rotation,haul.high,haul.hands])
	check(tilt>.09 and cot.position.y-before.y>.12,"uneven lift")
	key(KEY_Q)
	await run_for(71)
	for t in 62: await step(Vector2.DOWN,Vector2.DOWN)
	check(haul.grip[0]==haul.grip[1] and haul.grip[0]>=0 and cot.position.z>before.z+2.04,"balanced travel")
	var dx := cot.position.z-before.z
	for t in 36: await step(Vector2.UP,Vector2.DOWN)
	check(absf(cot.rotation.y)>.13 or haul.grip[0]!=haul.grip[1],"opposite walking torque")
	await end("3.6 two-ended carry, partial lift slope %.3f, equal travel %.2fm, opposing yaw %.3f"%[tilt,dx,cot.rotation.y])
