extends SceneTree
const Game = preload("res://net/session.gd")
var g := Game.new()
var other := Game.new()
var screen := SubViewport.new()
var failures := 0

func _initialize():
	call_deferred("start")

func check(ok: bool, detail: String):
	if not ok:
		print("FAIL ",detail)
		failures += 1

func advance(frames: int):
	for i in frames:
		await physics_frame
		g.tick(1.0/60.0)

func start():
	screen.own_world_3d = true
	root.add_child(screen)
	root.add_child(g)
	screen.add_child(other)
	other.my = 1
	for game in [g,other]:
		game.create_game(game==g)
		game.setup_work()
		game.book.path = "res://.tests/hills_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
		game.online = true
	g.started = true
	for id in [g.Job.IVY_MOVE,g.Job.HILL_MOVE,g.Job.BIG_MOVE,g.Job.HILL_MOVE]:
		await process_frame
		g.configure_work(id,false)
		await advance(32)
		for i in 20:
			if not g.move_required(i):
				check(g.bay[i]==g.OMITTED and g.loads[i].freeze and not g.loads[i].collision_layer,"inactive floor slot")
				continue
			var standing: Vector3 = g.loads[i].position-g.route.start_map[g.origin_slot(i)]
			check(absf(standing.y-g.Catalog.DATA[i][2].y*0.5)<0.08,"floor on new contract %d, %d"%[id,i])
	for gate in g.route.gates:
		for x in [3.21,4.43,5.68,7.1]:
			var point := Vector3(x*signf(gate.x),0,gate.z)
			var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point+Vector3.DOWN,1)
			var contact := g.get_world_3d().direct_space_state.intersect_ray(ray)
			check(not contact.is_empty() and absf(contact.position.y-g.floor_at(point))<0.018,"ramp profile")
	var floor_y := g.floor_at(g.players[0].position)
	g.act(0,"jump")
	await advance(19)
	check(g.players[0].position.y>floor_y+0.83,"jump on upper level")
	await advance(75)
	g.act(0,"grab")
	g.act(1,"grab")
	await advance(115)
	var sofa := g.loads[0]
	var low := sofa.position.y
	var pace := g.walk_speed(1)
	g.act(1,"ride")
	await advance(100)
	var angle := rad_to_deg(asin(sofa.basis.x.y))
	check(angle>8 and angle<22 and g.walk_speed(1)<pace and g.grabbing==[0,0],"one high grip")
	check(g.raised==[false,true] and not g.seat.has(true),"E in hands only")
	other.on_packet("F",g.live_frame())
	check(other.job==g.Job.HILL_MOVE and other.raised==g.raised and not other.straps_on and other.grabbing==[0,0],"guest shoulder state")
	g.act(0,"ride")
	await advance(90)
	g.animate(1.0/60.0)
	for p in 2:
		var avatar: Dictionary = g.dolls[p]
		for k in 2:
			var sleeve: Node3D = avatar.sleeves[k]
			var glove: Node3D = sleeve.get_child(8)
			check(sleeve.visible and not avatar.hands[k].visible,"one sleeve per arm")
			check(glove.global_position.distance_to(g.hand_task(p,k))<0.01,"mitt stays on grip")
			check(glove.position.x*g.SIDES[k]>0.08 and glove.position.z>0.34,"each hand on its own side")
	var height := sofa.position.y-low
	check(absf(sofa.basis.x.y)<0.02 and absf(height-0.68)<0.035,"same height again")
	g.shifts.agree(g,g.Job.HOME)
	g.shifts.agree(g,g.Job.HILL_MOVE+100)
	await advance(48)
	check(g.raised==[true,true] and g.grabbing==[0,0] and absf(sofa.position.y-low-height)<0.02,"resume shoulder hold")
	for p in 2:
		g.act(p,"grab")
	await advance(70)
	check(g.raised==[false,false] and g.grabbing==[-1,-1],"release clears height")
	g.animate(1.0/60)
	for avatar in g.dolls:
		check(avatar.hands[0].visible and not avatar.sleeves[0].visible,"relax hands after letting go")
	# Release the small wheeled cabinet from rest on a ramp. There is no
	# input, velocity nudge or scripted slide after the initial placement.
	var cabinet := g.loads[7]
	var gate: Vector3 = g.route.gates[5]
	var slope := atan2(gate.y,g.Route.Hillside.RUN)
	var wood := Vector3(5.31,0,gate.z)
	wood.y = g.floor_at(wood)
	cabinet.rotation.z = slope
	cabinet.position = wood+cabinet.basis.y*0.50
	cabinet.sleeping = false
	cabinet.linear_velocity = Vector3.ZERO
	cabinet.angular_velocity = Vector3.ZERO
	var before := cabinet.position
	await advance(96)
	var slide := before.x-cabinet.position.x
	print("Shoulder tilt ",angle," deg, rise ",height," m. Cabinet moved ",slide," m along X in 1.6 s")
	check(slide>1.15 and cabinet.position.y<before.y-0.35,"loose cabinet rolls downhill")
	if not failures:
		print("PASS elevated moves, deck changes, jumps, shoulder toggle, sync, saved grips and gravity")
	quit(mini(1,failures))
