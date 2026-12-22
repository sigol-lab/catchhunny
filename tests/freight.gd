extends SceneTree
const Game = preload("res://net/session.gd")
var g := Game.new()
var failed := 0

func _initialize():
	call_deferred("start")

func check(ok: bool, why: String):
	if not ok:
		print("FAIL ",why)
		failed += 1

func prepare(items: Array, belt: bool):
	g.configure_work(3,false)
	g.truck.position = Vector3(0,0,-5)
	g.last_truck_z = -5
	var slot := 0
	for i in items:
		g.bay[i] = slot
		g.loads[i].freeze = true
		g.loads[i].position = g.truck.to_global(g.slot_at(i,slot))
		slot += 2 if g.Catalog.long_load(i) else 1
	g.straps_on = belt and items.size()>0
	g.players[0].position = g.truck.to_global(Vector3(-2.1,0,0.2))
	g.act(0,"ride")
	check(g.driver==0,"driver")

func stop_test(items: Array) -> Vector2:
	prepare(items,true)
	await physics_frame
	g.motion[0] = Vector2.UP
	for frame in 60:
		g.tick(1.0/60)
		await physics_frame
	var launch := g.speed
	g.motion[0] = Vector2.ZERO
	g.speed = 8
	var z := g.truck.position.z
	for frame in 72:
		g.tick(1.0/60)
		await physics_frame
	check(g.speed==0 and g.cab_damage==0,"full stop")
	return Vector2(launch,z-g.truck.position.z)

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	var empty := await stop_test([])
	var furniture := await stop_test([11,13,0])
	check(g.payload_kg()==145.0 and g.packed_count()==4,"mass is separate from the number of spaces")
	check(empty.x>furniture.x and furniture.y>empty.y+0.52,"laden brakes and acceleration")
	g.book.data.plot = g.home.Layout.initial()
	g.book.data.plot.rows.append([34,29,300,100,0,0,1,1])
	g.book.data.plot.rev = 1
	var garage := await stop_test([11,13,0])
	check(garage.y<furniture.y,"upgraded braking")
	g.book.data.plot.rows.back()[g.home.Layout.OUT] = 0
	print("Empty ",empty," supplied ",furniture," tires ",garage)
	for belt in [true,false]:
		prepare([0,7,19],belt)
		g.truck.position = Vector3(2.25,0,-17.82)
		g.last_truck_z = -17.82
		g.speed = 7.45
		g.motion[0] = Vector2.UP
		for frame in 18:
			g.tick(1.0/60)
			await physics_frame
			if g.speed==0:
				break
		check(g.cab_damage==4,"front glass")
		if belt:
			check(g.packed_count()==4 and g.loads[0].freeze,"belt survives impact")
		else:
			check(g.packed_count()==0 and not g.loads[0].freeze,"impact frees cargo")
			check(g.loads[19].linear_velocity.z< -2,"momentum carries loose cases")
	g.configure_work(3,false)
	await physics_frame
	g.players[0].position = Vector3(-7.1,0.03,5.9)
	g.players[1].position = Vector3(-5.6,0.03,5.9)
	g.act(0,"punch")
	g.act(0,"pull")
	check(g.hit[1]==0 and not g.pulling[0],"no punching or grabbing through a wall")
	if not failed:
		print("PASS mass and brakes, garage equipment, cabin impact, loose vs secured cargo and solid walls")
	quit(1 if failed else 0)
