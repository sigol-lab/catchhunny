extends "res://tests/contract_play.gd"
const K = preload("res://valley/build_kit.gd")

func info() -> String:
	return str([g.truck.position,g.seat,g.speed,g.players[0].position,g.players[1].position,s.gear.pack(),g.life.notice_line.text])

func exercise_lift(lift: Dictionary):
	# Off-axis wheels may not descend. The same stale command cannot
	# reverse the elevator after the driver has left the panel.
	var where: Vector3 = g.truck.position
	place(0,Vector2(10.841,-6.021))
	await run_for(6)
	check(not s.gear.local_action(g,0,"strap").is_empty(),"reachable "+info())
	g.truck.position.x += .7
	key(KEY_Q)
	await run_for(2)
	check(lift.goal==0,"off centre")
	g.truck.position = where
	place(1,Vector2(8,-6),-4.16)
	await run_for(4)
	key(KEY_Q)
	check(lift.goal==0,"person underneath")
	place(1,Vector2(-1.,3.4))
	await run_for(4)
	key(KEY_F)
	check(g.driver==0,"can enter at top "+info())
	var prev: String = s.gear.local_action(g,0,"strap")
	key(KEY_Q)
	await run_for(7)
	check(lift.goal==1 and s.gear.lock==1,"lift engages "+info())
	if lift.goal!=1: return
	# A late step into the shaft trips the travel interlock.
	place(1,Vector2(8.,-5.88),-4.15)
	await run_for(4)
	var stuck: float = lift.y
	await run_for(10)
	check(lift.get("paused",false) and is_equal_approx(lift.y,stuck),"pause "+info())
	place(1,Vector2(-1.,3.4))
	await run_for(5)
	key(KEY_F)
	check(g.driver==0,"don't open moving cab")
	var before: Dictionary = s.plan().duplicate(true)
	s.act(1,("undo/%d"%s.rev()).split("/"))
	check(s.plan()==before,"occupied lift cannot be undone")
	for n in 200:
		await step(Vector2.UP)
		if absf(g.truck.position.y+4.25*lift.y)>.0003 or absf(g.truck.position.y+1.1-g.players[0].position.y)>.04:
			check(false,"cab registration "+info())
			break
		if s.gear.lock<0: break
	s.act(0,prev.split("/"))
	await run_for(6)
	check(lift.y==1. and lift.goal==1 and s.gear.lock<0 and g.truck.position.y< -4.2 and g.driver==0,"arrive underground "+info())
	g._process(DT)
	check(s.cut,"camera reveals garage")
	await shot("38-underground",Vector3(4.1,-3.25,-3.41),Vector3(9.,4.,7.93))
	if lift.goal!=1: return
	# Drive out in reverse through the original garage space.
	for n in 120:
		await step(Vector2.DOWN)
		if g.truck.position.z>1.8: break
	for n in 100:
		await step(Vector2.ZERO)
		if absf(g.speed)<.15: break
	check(g.truck.position.z>1.31 and g.truck.position.y< -4.18,"drive into bay "+info())
	key(KEY_F)
	await run_for(6)
	check(not g.seat[0] and g.players[0].position.y< -3.921,"step out on correct level "+info())
	place(1,Vector2(g.truck.position.x,g.truck.position.z+2.9),.08)
	check(not g.near_truck(1),"no cross floor entry")
	# Two avatars ride an empty deck. A vehicle cannot drive into the hole.
	place(0,Vector2(8.,-6.),-4.15)
	place(1,Vector2(7.,-6.),-4.15)
	await run_for(5)
	key(KEY_Q)
	await run_for(6)
	check(lift.held.size()==2 and not lift.cargo,"riders "+info())
	if lift.held.size()!=2: return
	await run_for(202)
	g._process(DT)
	check(lift.held.is_empty() and absf(g.players[1].position.y)<.14 and absf(g.players[0].position.y)<.14 and not s.cut,"riders return "+info())
	check(g.truck.position.y< -4.2,"pickup remains below "+info())
	s.act(0,("erase/%d/1"%s.rev()).split("/"))
	check(s.pieces.has(1),"preserve return access")
	await shot("38-deck",Vector3(8.,.941,-5.3),Vector3(4.5,6.91,2.38))

func workshop():
	place(1,Vector2(1.,3.36))
	g.truck.transform = Transform3D(Basis.IDENTITY,Vector3(-1.,-4.25,1.78))
	g.speed = 0.
	place(0,Vector2(-.67,-1.93),-4.16)
	await run_for(4)
	var tool: Dictionary = s.gear.tools[4]
	key(KEY_Q)
	await run_for(110)
	check(tool.cargo and tool.y==1. and s.gear.lock==4 and g.truck.position.y> -3.,"service lift "+info())
	if not tool.cargo: return
	key(KEY_Q)
	await run_for(109)
	check(not tool.cargo and g.truck.position.y< -4.157,"release after service "+info())
	g.truck.transform = Transform3D(Basis.IDENTITY,Vector3(-7.15,-4.25,1.33))
	place(0,Vector2(-9.69,1.95),-4.175)
	await run_for(6)
	var crane: Dictionary = s.gear.tools[5]
	key(KEY_Q)
	await run_for(3)
	check(crane.pilot==0 and s.gear.driving==0,"take controls "+info())
	click()
	await run_for(115)
	check(crane.cargo and crane.y==1. and s.gear.lock==5,"hook "+info())
	if not crane.cargo: return
	for j in 41: await step(Vector2.RIGHT)
	await run_for(30)
	check(g.truck.position.x> -6.64 and g.truck.position.y> -3.391,"traverse "+info())
	g._process(DT)
	await shot("38-hoist",Vector3(-7.,-2.44,1.31),Vector3(-12.37,.52,8.822))
	click()
	await run_for(107)
	key(KEY_Q)
	await run_for(3)
	check(s.gear.lock==-1 and s.gear.driving==-1 and g.truck.position.y< -4.18,"lower and exit "+info())

func start():
	await town(6)
	s = g.life.studio
	g.life.ask("studio/example/0")
	await run_for(18)
	check(s.gear.tools.size()==3,"three machines")
	if s.gear.tools.size()==3:
		await exercise_lift(s.gear.tools[1])
		if not errors: await workshop()
	check(s.burst<=8 and g.live_frame().size()<=1076,"bounded scene work and datagrams")
	await end("3.8 truck with driver and 2-person lift, obstructions, drive and exit basement, repair lift and load-bearing crane")
