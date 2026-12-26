extends "res://tests/removal.gd"
## Final kitchen turn with the fridge and table delivered. Drop one grip,
## recover it using the same input, then get the washer past the door.
## This is a fixture; full_move.gd does the complete truck routes.
var delayed: Array[Vector2] = []
var second_stick := Vector2.ZERO
var late := 0
var cases := 0

func start():
	g = Game.new()
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/washer_%d.json"%OS.get_process_id()
	physics_frame.connect(run)
	for ticks in [0,2,4]:
		for who in 2:
			for gap in [3,9,15]:
				await kitchen(ticks,who,gap)
	print("PASS ",cases," washer regrips at the jamb, both roles, table and fridge retained")
	quit()

func stick(p: int,value: Vector2):
	if p==1: second_stick = value
	else: super.stick(p,value)

func run():
	delayed.append(second_stick)
	if delayed.size()>late: g.motion[1] = delayed.pop_front()
	super.run()

func set_piece(i: int,base: Vector3):
	var b: RigidBody3D = g.loads[i]
	b.position = base+Vector3.UP*(g.Catalog.DATA[i][2].y*0.5+.04)
	b.rotation = Vector3.ZERO
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.sleeping = false
	b.force_update_transform()

func kitchen(ticks: int,who: int,gap: int):
	print("Washer input lag ",ticks," hand ",who," away ",gap)
	late = ticks
	delayed.clear()
	second_stick = Vector2.ZERO
	g.configure_work(g.Job.BIG_MOVE,false)
	current = 13
	g.route.set_glass((1<<g.route.panels.size())-1,false)
	for i in [10,11]: set_piece(i,g.route.target_map[i])
	var gate := pt(g.route.gates[6])+Vector2(0,.38)
	var start_pos := Vector3(0,0,gate.y)
	set_piece(13,start_pos)
	for p in 2:
		g.players[p].position = start_pos+Vector3((2*p-1)*1.85,.01,0)
		g.players[p].velocity = Vector3.ZERO
		g.players[p].force_update_transform()
	await rest(48)
	await engage(0)
	await engage(1)
	await rest(40)
	await pair_at(Vector2(-5.32,gate.y-.39),1.45)
	await rest(12)
	await tap(who,"grab")
	await rest(gap)
	if g.bay[13]!=-1 or g.grabbing[who]!=-1 or g.grabbing[1-who]!=13 or g.work_done!=2:
		failed("one lost grip")
		return
	await engage(who)
	await rest(35)
	await pair_at(Vector2(-8.08,gate.y+.04),1.24,.49)
	await pair_at(Vector2(-8.54,gate.y+.82),1.34)
	await pair_at(pt(g.route.target_map[13]))
	await rest(16)
	await tap(1-who,"grab")
	await rest(8)
	await tap(who,"grab")
	await rest(142)
	if g.bay.count(-2)!=3 or g.work_done!=3 or g.grabbing!=[-1,-1] or not g.book.data.rows.is_empty():
		failed("washer credit")
		return
	for i in [10,11,13]:
		if g.bay[i]!=g.DONE:
			failed("wrong kitchen delivery")
			return
	cases += 1
