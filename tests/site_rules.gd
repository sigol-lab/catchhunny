extends SceneTree
const Game = preload("res://net/session.gd")
var g := Game.new()
var errors := 0

func _initialize():
	call_deferred("start")

func check(value: bool, message: String):
	if not value:
		print("FAIL ",message)
		errors += 1

func step(n: int):
	for k in n:
		await physics_frame
		g.tick(1.0/60)
		g.animate(1.0/60)

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/site_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.configure_work(7,false)
	var car := g.garage
	var worker := g.players[0]
	var partner := g.players[1]
	await step(6)
	partner.position = car.SWITCH
	g.act(1,"strap")
	check(car.machine==0,"press requires every item")
	check(not car.can_reach(10) and not car.can_reach(11),"bonnet blocks electrical parts")
	worker.position = Vector3(-2.36,0.08,-1.63)
	g.act(0,"grab")
	check(car.hand[0]==0 and car.state[0]==car.FIXED,"tyre attached")
	g.motion[0] = Vector2.LEFT
	await step(44)
	check(car.state[0]==car.LOOSE and car.hand[0]==0,"pulling a fixed tyre pops clips")
	g.motion[0] = Vector2.ZERO
	g.act(0,"grab")
	car.ware[0].position = car.TARGETS[1]+Vector3.UP*0.7
	car.ware[0].linear_velocity = Vector3.DOWN
	await step(3)
	check(car.ware[0].linear_velocity.y>0.0 and car.ready_count()==0,"wrong bay must bounce")
	car.state[6] = car.BANKED
	check(car.can_reach(10) and not car.can_reach(11),"battery before engine")
	car.state[10] = car.BANKED
	check(car.can_reach(11),"disconnect power")
	for i in car.ware.size():
		car.state[i] = car.BANKED
		car.ware[i].freeze = true
		car.ware[i].collision_layer = 0
	worker.position = Vector3(0,0,3.16)
	g.act(1,"strap")
	await step(22)
	check(car.machine==0 and car.pressed==0,"no crushing with a person inside")
	worker.position.x = 3.15
	g.act(1,"strap")
	await step(23)
	check(car.machine==1 and car.pressed>0.1,"press starts outside stripe")
	worker.position.x = 0
	await step(30)
	check(car.machine==0 and car.pressed==0 and car.stage==0,"entry backs press away")
	g.configure_work(8,false)
	await step(3)
	check(not car.seat_ready(6),"bonnet cannot trap missing parts")
	g.act(0,"ride")
	check(g.driver<0,"no early delivery")
	g.configure_work(9,false)
	var motel := g.inn
	await step(5)
	check(car.ground.collision_layer==0 and car.ware[0].freeze,"unload previous site")
	worker.position = Vector3(-3.05,0.03,4.61)
	g.act(0,"punch")
	await step(36)
	g.act(0,"punch")
	await step(43)
	check(motel.available()==0 and motel.stock.has(motel.SCRAP),"no lumber until debris collected")
	motel.assign(0,motel.ABSENT)
	worker.position = Vector3(-1.49,0.02,4.61)
	worker.rotation.y = -PI/2
	g.act(0,"grab")
	check(motel.stock[0]==motel.TIMBER and motel.available()==0,"single plank taken")
	partner.position = Vector3(-3.42,0.02,4.62)
	g.act(1,"grab")
	check(motel.hand==[0,0],"can share a new board")
	motel.planks[0].position = motel.panel_bodies[14].position+Vector3.UP
	partner.position = motel.panel_bodies[14].position
	g.act(0,"grab")
	check(motel.state[14]==motel.OPEN,"never build through partner")
	g.configure_work(6,false)
	check(g.truck.visible and g.truck.collision_layer==2 and not g.site and motel.ground.collision_layer==0,"home vehicle and map restored")
	if not errors:
		print("PASS tyre clips, wrong bay rejection, engine and press interlocks, installation safety and home reset")
	quit(mini(1,errors))
