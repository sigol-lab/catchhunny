extends SceneTree
const Game := preload("res://net/session.gd")
var errors := 0

func _initialize():
	call_deferred("start")

func check(test: bool, message: String):
	if not test:
		print("FAIL ",message)
		errors += 1

func start():
	var g := Game.new()
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.configure_work(3,false)
	var wall := StaticBody3D.new()
	g.add_child(wall)
	g.solid(wall,Vector3(-2.23,1.4,-3),Vector3(1.1,2.8,6))
	await physics_frame
	for i in 2:
		g.players[i].position = g.truck.to_global(Vector3(2.11,0.04,i-0.2))
		g.act(i,"ride")
	check(g.driver==0 and g.seat==[true,true],"enter")
	g.act(1,"punch")
	g.acting[1] = true
	g.act(0,"jump")
	g.tick(1.0/60)
	g.animate(1.0/60)
	check(g.cab_damage==2 and g.panes[0].visible and not g.panes[1].visible,"passenger window")
	check(g.dolls[1].root.global_position.distance_to(g.truck.to_global(Vector3(1.28,0.86,-1.16)))<0.16 and g.horn>0.0,"wave and honk")
	var state := g.encode_state()
	g.cab_damage = 0
	g.receive_state(state)
	check(g.cab_damage==2 and not g.parked,"glass bitfield survives replication")
	g.act(0,"ride")
	check(not g.seat[0] and g.players[0].position.x>1.8 and g.driver==1,"blocked exit and driver swap")
	g.players[0].position = g.truck.to_global(Vector3(0.63,0,-3.04))
	g.speed = 6.9
	g.motion[1] = Vector2.UP
	await physics_frame
	g.tick(1.0/60)
	check(g.hit[0]>0.4 and g.impulses[0].y>0.7 and g.speed<4.5,"soft bumper")
	g.truck.position = Vector3(1.86,0,-17.87)
	g.speed = 7.0
	for f in 24:
		await physics_frame
		g.tick(1.0/60)
	check(g.cab_damage==6,"road impact")
	g.configure_work(4,false)
	g.act(0,"ride")
	g.act(0,"punch")
	g.animate(1.0/60)
	check(g.cab_damage==0 and g.panes[0].visible,"next job clear and customer cab protected")
	if not errors:
		print("PASS crew, passenger window, network, alternate exit, handover, bumper, damage and new truck")
	quit(mini(errors,1))
