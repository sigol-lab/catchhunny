extends "res://tests/click.gd"

func stage(id: int):
	set_meta("practice_job",id)
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	await frames(30)
	check(g.solo and g.job==id and g.online and not g.guest_view,"local simulation")
	check(not g.cloud and not g.book.cloud and not g.album.remote and g.book.memory_only and not g.link.active,"isolated")
	check(g.book.data.cash==100000 and g.book.data.rows.is_empty(),"new balance")

func reset(id: int):
	g.sound.stop_all()
	g.free()
	g = Game.new()
	await stage(id)

func move(down: bool):
	var e := InputEventKey.new()
	e.keycode = KEY_W
	e.physical_keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func start():
	await stage(0)
	g.visit.prepare_fleet(g)
	key(KEY_F5)
	check(g.solo.chooser.visible and not g.hand_available(),"chooser")
	key(KEY_ESCAPE)
	click()
	await frames(20)
	check(g.carried==[-1,1],"auto sofa "+str(g.carried))
	key(KEY_F4)
	await frames(10)
	check(g.carried==[-1,0],"manual override "+str(g.carried))
	key(KEY_F4)
	await frames(28)
	check(g.carried==[-1,1],"resume")
	move(true)
	for i in 650:
		if i==80: key(KEY_F2)
		await frames()
		if g.sofa.position.z<g.RUG.z+.45: break
	move(false)
	await frames(8)
	check(g.my==1 and g.carried==[-1,1],"retain grips across switch "+str(g.carried))
	click()
	await frames(110)
	print("end sofa ",g.sofa.position," ",g.players[0].position," ",g.players[1].position," ",g.carried)
	check(g.carried==[0,0] and g.finished and g.book.data.rows.size()==1,"deliver once")
	await reset(0)
	# Reach the far handle starting behind the other player.
	g.players[1].position = g.players[0].position+Vector3.BACK*1.3
	click()
	await frames(190)
	print("far grip ",g.carried," ",g.players[1].position," sofa ",g.sofa.position)
	check(g.carried==[-1,1],"approach other end")
	move(true)
	for i in 220:
		await frames()
		if g.sofa.position.z< -1.83: break
	move(false)
	await frames(8)
	click()
	await frames(80)
	print("load ",g.sofa.position," rotation ",g.sofa.rotation," grips ",g.carried)
	check(g.belted,"truck load "+str(g.sofa.position))
	await reset(41)
	key(KEY_F2)
	key(KEY_F3)
	var before := g.players[0].position
	move(true)
	await frames(65)
	move(false)
	check(g.my==1 and g.players[0].position.distance_to(before)<.25,"wait")
	var dist := g.players[0].position.distance_to(g.players[1].position)
	key(KEY_F3)
	await frames(140)
	check(dist>3 and g.players[0].position.distance_to(g.players[1].position)<1.85,"follow "+str(dist))
	g.request("buy0")
	check(g.book.data.rows.size()==1 and g.book.data.cash==99880,"temporary purchase")
	await reset(3)
	for p in 2: g.players[p].position = g.grip_world(0,p*2-1)+Vector3.RIGHT*(p*2-1)*.62
	await frames(8)
	click()
	await frames(30)
	check(g.grabbing==[0,0],"furniture "+str(g.grabbing))
	click()
	await frames(5)
	check(g.grabbing==[-1,-1],"furniture release")
	await reset(44)
	for p in 2: g.players[p].position = g.site.hopper(0)+Vector3.RIGHT*(p*2-1)*1.76
	await frames(8)
	click()
	await frames(40)
	check(g.site.hand==[0,0],"depot "+str(g.site.hand))
	click()
	await frames(8)
	check(g.site.hand==[-1,-1],"depot release")
	await reset(42)
	var ladder = g.site.rigs[0]
	g.players[0].position = ladder.to_global(Vector3(ladder.spec[0]*.5+.76,.08,ladder.spec[5]))
	await frames(4)
	key(KEY_F)
	await frames(8)
	check(g.seat[0],"board")
	key(KEY_F2)
	await frames(8)
	check(g.my==1 and g.seat[0] and ladder.pilot==0,"keep driver")
	if not errors: print("PASS solo switch, wait/follow, 3 loads, seats, payment and isolation")
	quit(int(errors>0))
