extends "res://tests/valley_arms.gd"
## Use the actual solo driver's simulation and keys. No second movement pad.
func solo_walk(n: int,v:=Vector2.ZERO):
	for i in n:
		await physics_frame
		g.motion[g.my] = v
		g.simulate(DT)
		if i%5==0: g.animate(DT*5)

func start():
	await start0()
	if errors: return await end("")
	var pos: Vector2 = T.GEAR[3]
	at0(0,pos-Vector2(1.953,0.),PI*.5)
	at0(1,pos+Vector2(4.86,.213),-PI*.5)
	await solo_walk(16)
	check(not g.solo.assist,"F4 off")
	click()
	await solo_walk(3)
	check(haul.grip==[28,-1],"single hand")
	var before: Vector3 = g.players[1].position
	key(KEY_F4)
	var jump := .0
	for i in 208:
		var other: Vector3 = g.players[1].position
		await solo_walk(1)
		jump = maxf(jump,g.players[1].position.distance_to(other))
		if g.solo.street_help.paired==28: break
	var dist := before.distance_to(g.players[1].position)
	var cot: RigidBody3D = haul.body(28)
	print("CHECK assist ",[haul.grip,dist,jump,g.solo.state,cot.position,g.players[0].position,g.players[1].position])
	check(jump<.3 and dist>.95 and haul.grip==[28,28],"helper walks, no warp")
	if errors: return await end("")
	key(KEY_Q)
	await solo_walk(64)
	check(haul.high==[true,true] and cot.position.y>1.16,"follows height")
	var from := cot.position
	await solo_walk(41,Vector2.DOWN)
	key(KEY_F2)
	await solo_walk(30,Vector2.DOWN)
	check(haul.grip==[28,28] and cot.position.z-from.z>2.13,"switch carrier and travel")
	key(KEY_F4)
	await solo_walk(5)
	check(haul.grip==[-1,28],"F4 releases only partner")
	key(KEY_F4)
	await solo_walk(63)
	check(haul.grip==[28,28],"rejoin")
	click()
	await solo_walk(4)
	check(haul.grip==[-1,-1],"release both")
	at0(0,Vector2(-2.07,3.51))
	at0(1,Vector2(-4.73,3.48))
	await solo_walk(23)
	click()
	await solo_walk(32)
	check(haul.grip==[-1,25],"independent small parcel")
	check(g.book.data.cash==sss and g.book.memory_only,"sandbox")
	await end("F4 heavy freight, walk to opposite handle, lift, F2 under load, release, preserve light hand")
