extends "res://tests/split_shift.gd"
## A stationary camera on player one must not disable physical contact on
## player two's road. Fixtures only stage approaches. Production walking,
## braking, collisions, carrying and packets run on the physics clock.
const Body = preload("res://village/road_body.gd")
var s
var sim
var road
var passed := 0
var worst := 0.

func stand(p: int,at: Vector3):
	D.stand(g,p,at)
	g.players[p].velocity = Vector3.ZERO
	g.hit[p] = 0.

func stage(i: int,at: Vector2,speed: float):
	var b: Body = road.users[i]
	b.retire()
	sim.phase[i] = sim.paths[i].closest(at)
	sim.pace[i] = speed
	sim.locate(i)
	sim.elapsed = 0.
	road.step(s,DT)
	check(b.active,"active "+str(i))

func peer_setup():
	space.add_child(peer)
	peer.my = 1
	peer.create_game(false)
	peer.setup_work()
	peer.started = true
	peer.configure_work(41,true)
	peer.on_packet("+",PackedByteArray())

func sync(i: int):
	peer.on_packet("F",g.live_frame())
	peer.on_packet("Y",sim.packet())
	peer.on_packet("Z",s.pets.packet())
	var body: PackedByteArray = road.packet(s)
	if not check(not body.is_empty(),"contact sent for "+str(i)): return
	peer.on_packet("W",body)
	peer.view.render(peer,.75)
	peer.animate(DT)
	var other = peer.street()
	var b: Body = road.users[i]
	var copy: Body = other.contacts.users[i]
	var data = JSON.parse_string(body.get_string_from_utf8())
	check(copy.lean.distance_to(b.lean)<.01 and copy.offset.distance_to(b.offset)<.01,"remote lean and physical displacement")
	check(copy.active and copy.collision_layer==b.collision_layer,"guest preview collision")
	var delta: float = b.position.distance_to(copy.position)
	worst = maxf(worst,delta)
	check(delta<.38,"remote body difference "+str(delta))
	check(not other.contacts.receive(other,data),"reject replay")
	var old: Vector2 = copy.offset
	data.seq += 2
	data.rows[-1][1] = 1100.
	check(not other.contacts.receive(other,data) and copy.offset==old,"atomic bad correction")
	var before: int = road.serial
	g.on_packet("W",body)
	check(road.serial==before,"guest cannot move host traffic")

func late_crossing():
	stand(0,Vector3(-380.,0,290.))
	stand(1,Vector3(22.,0,-6.))
	stage(0,Vector2(18.,-10.28),6.4)
	var b: Body = road.users[0]
	var start: Vector3 = b.position
	await physics_frame
	stand(1,start+Vector3.RIGHT*2.22)
	await advance(5)
	check(sim.pace[0]==0 and b.brake>.1 and g.hit[1]>.2 and g.hit[0]==0.,"late crossing stops car and tips the correct player")
	check(g.impulses[1].x>1. and g.impulses[1].length()<8.,"bounded impulse in direction of travel")
	check(sim.visuals[0]==null or not sim.visuals[0].root.visible,"physical away from host camera")
	sync(0)
	stand(1,start+Vector3.BACK*4.)
	await advance(122)
	check(sim.pace[0]>1.6 and b.position.x>start.x+1. and b.offset.length()<.03,"road clears and suspension settles")
	var end: PackedByteArray = road.packet(s)
	check(not end.is_empty(),"last correction cleared")
	peer.on_packet("W",end)
	check(peer.street().contacts.users[0].offset.is_zero_approx(),"replica released")
	passed += 1

func fallen_cargo():
	stand(1,Vector3(31.,0,-6.))
	stage(0,Vector2(29.,-10.28),6.4)
	var b: Body = road.users[0]
	var cargo: RigidBody3D = s.goods[0]
	var start: Vector3 = b.position+Vector3(2.168,.38,0)
	s.pin(0,s.LOOSE,Transform3D(Basis.IDENTITY,start))
	await physics_frame
	var peak := 0.
	for tick in 24:
		await advance(1)
		peak = maxf(peak,cargo.linear_velocity.length())
	check(b.brake>0. and sim.pace[0]==0,"last-second case causes contact")
	check(peak>1. and peak<13. and cargo.position.x>start.x+.1 and s.state[0]==s.LOOSE,"box momentum %.2f"%peak)
	var delta := Vector3(230.,0.,-340.)
	s.rebase(delta)
	for p in g.players: p.position -= delta
	await physics_frame
	var state = PhysicsServer3D.body_get_direct_state(b.get_rid())
	check(state and state.linear_velocity.length()<12.,"origin change is not a collision")
	check(cargo.linear_velocity.length()<13.,"loose case retained")
	s.rebase(Vector3.ZERO)
	for p in g.players: p.position += delta
	s.return_item(0)
	await physics_frame
	passed += 1

func walker():
	var i := 28
	stand(1,Vector3(-70,0,-5.85))
	stage(i,Vector2(-70,-7.),0.)
	var b: Body = road.users[i]
	var start := b.position
	await physics_frame
	g.motion[1] = Vector2.UP
	await advance(11)
	g.motion[1] = Vector2.ZERO
	check(b.position.z<start.z-.04 and b.lean.length()>.08 and b.offset.length()>.04,"pedestrian gives way at actual capsule contact "+str(b.offset))
	check(g.players[1].position.distance_to(b.position)>.56,"cannot walk through a passer-by")
	sync(i)
	stand(1,start+Vector3.BACK*3.)
	await advance(111)
	check(b.offset.length()<.04 and sim.pace[i]>.3,"walker resumes original path "+str(b.offset))
	passed += 1

func porch_contact(i: int):
	var person = s.residents[i] if i>=0 else s.dealer
	var b: Body = road.users[road.residents+i] if i>=0 else road.users[-1]
	var origin: Vector3 = person.origin
	stand(1,origin+Vector3.BACK*1.65)
	await advance(4)
	var start: Vector3 = person.position
	var side := 1. if i>=0 else -1.
	stand(1,start+Vector3.BACK*1.093*side)
	g.motion[1] = Vector2.UP*side
	await advance(8)
	g.motion[1] = Vector2.ZERO
	check(b.active and b.lean.length()>.1 and (start.z-b.position.z)*side>.012,"soft interaction at doorstep "+str(i)+" "+str(b.position-start))
	check(b.position.distance_to(person.position)<.02 and b.position.distance_to(origin)<2.1,"dialogue anchor follows body")
	stand(1,person.position+Vector3.BACK*1.72)
	check(s.nearby_resident(1)==i if i>=0 else s.near_desk(1),"still able to talk "+str(i))
	sync(road.residents+i if i>=0 else road.users.size()-1)
	stand(1,origin+Vector3.BACK*6.)
	await advance(98)
	check(b.lean.length()<.01 and (i>=0 or person.position.distance_to(origin)<.025),"balance returns at desk")
	passed += 1

func pet_contact(k: int):
	var i: int = sim.N+k
	var b: Body = road.users[i]
	var a: Dictionary = s.pets.animals[k]
	var at := Vector3(-66.-k*4,0,-12)
	stand(1,at+Vector3.BACK*.982)
	a.pos = s.flat(at)
	a.home = a.pos
	a.pace = 0.
	a.left = 3.
	a.dir = Vector2.ZERO
	await advance(2)
	g.motion[1] = Vector2.UP
	await advance(10)
	g.motion[1] = Vector2.ZERO
	check(b.lean.length()>.09 and a.pos.y<at.z-.04 and s.flat(b.position).distance_to(a.pos)<.01,"paws pushed species "+str(k))
	sync(i)
	stand(1,b.position+Vector3.BACK*1.16)
	g.decide(1,"pet")
	check(s.pets.stroking[1]==k,"can pet after impact")
	g.decide(1,"liftpet")
	check(s.pets.carried[1]==k and not b.active and b.collision_layer==0,"no invisible pet while carried")
	await advance(4)
	g.decide(1,"liftpet")
	await advance(2)
	check(s.pets.carried[1]<0 and b.active and s.flat(b.position).distance_to(a.pos)<.01,"released companion collides again")
	passed += 1

func opposing_traffic(blocked: bool):
	var center := Vector2(42.,-10.28)
	var rig = s.rigs[3]
	var home: Transform3D = rig.transform
	var orig := Vector3(center.x,0,center.y)
	stand(0,orig+Vector3.BACK*4.)
	stand(1,orig+Vector3.LEFT*2.45 if blocked else orig+Vector3.FORWARD*4.)
	stage(0,center,0.)
	var b: Body = road.users[0]
	rig.transform = Transform3D(Basis(Vector3.UP,PI*.5),orig+Vector3.RIGHT*3.61)
	s.Space.place_vehicle(rig)
	await physics_frame
	rig.speed = 4.86
	await advance(6)
	check(b.backing>0. and b.lean.length()>.1 and rig.speed<=.1,"real front bump transfers impact")
	var nearest := INF
	for j in 96:
		await advance(1)
		nearest = minf(nearest,b.position.distance_to(g.players[1].position))
	if blocked:
		check(nearest>2. and absf(b.position.x-center.x)<.39 and g.hit[1]==0,"safe backing abort "+str(nearest))
	else:
		check(b.position.x<center.x-1.28,"unblock turn "+str(b.position))
	rig.transform = home
	rig.speed = 0.
	s.Space.place_vehicle(rig)
	stand(1,orig+Vector3.FORWARD*4.)
	await advance(185)
	check(sim.pace[0]>1.5,"lane released after crossing")
	passed += 1

func crossing_animal():
	var rig = s.rigs[3]
	var home: Transform3D = rig.transform
	var a: Dictionary = s.pets.animals[0]
	var b: Body = road.users[sim.N]
	var point := Vector3(-56,0,-12)
	stand(1,point+Vector3.BACK*4.)
	a.pos = s.flat(point)
	a.dir = Vector2.ZERO
	a.left = 3.
	a.pace = 0.
	road.step(s,DT)
	rig.transform = Transform3D(Basis(Vector3.UP,-PI*.5),point-Vector3.RIGHT*2.22)
	s.Space.place_vehicle(rig)
	await physics_frame
	var glass: int = rig.broken
	rig.speed = 7.14
	await advance(6)
	check(rig.speed<5. and b.lean.length()>.19 and rig.broken==glass,"brake for dog without breaking windows")
	await advance(60)
	check(a.pos.distance_to(s.flat(point))>.72 and s.pets.clear_at(s,a.pos),"dog escapes nose")
	rig.transform = home
	rig.speed = 0.
	s.Space.place_vehicle(rig)
	passed += 1

func corner_escape():
	# An animal at the edge of the plaza used to rotate against this wall
	# indefinitely, holding the car and everyone behind it in the intersection.
	var point := Vector2(-16.34369,-5.667292)
	var a: Dictionary = s.pets.animals[1]
	stand(1,Vector3(-12,0,1))
	stand(0,Vector3(-65,0,0))
	a.pos = point
	a.home = point
	a.dir = Vector2.RIGHT
	a.yaw = PI*.5
	a.pace = 0.
	a.left = 2.
	stage(1,Vector2(-17.76,-2.374321),0.)
	sim.player_blocks(s)
	check(not sim.shoo[1].is_zero_approx(),"cornered cat in car's path")
	await advance(130)
	check(a.pos.distance_to(point)>1. and s.pets.clear_at(s,a.pos),"escape around plaza wall")
	check(sim.pace[1]>1. and sim.centre[1].y< -3.5,"released queue after corner escape")
	passed += 1

func crowded_drop():
	var at := Vector3(-56,0,-12)
	var a: Dictionary = s.pets.animals[0]
	stand(1,at+Vector3.BACK*1.1)
	a.pos = s.flat(at)
	a.home = a.pos
	a.dir = Vector2.ZERO
	a.pace = 0.
	a.left = 2.
	await advance(2)
	g.decide(1,"liftpet")
	check(s.pets.carried[1]==0,"carrying dog for crowded release")
	var front := at+Vector3.BACK*.05
	stand(0,front)
	var second := at+Vector3.BACK*1.1+Vector3(sin(PI+2.4),0,cos(PI+2.4))*1.1
	s.pin(0,s.LOOSE,Transform3D(Basis.IDENTITY,second+Vector3.UP*.38))
	await advance(2)
	g.decide(1,"liftpet")
	check(s.pets.carried[1]<0,"found a safe alternative")
	check(a.pos.distance_to(s.flat(front))>.66 and a.pos.distance_to(s.flat(second))>.51,"release avoids player and crate "+str(a.pos))
	s.return_item(0)
	passed += 1

# A brush with the exact end of the taxi bumper on the road to no. 61
# used to report six flat floor contacts without moving, for either stick
# direction. A sideways input must still slide, never pass through the cab.
func bumper_edge():
	var car := Body.new()
	car.setup(s.scenery,Body.CAR,1.91,1.53)
	var pivot := Vector3(-68.99996,.025,-190.73)
	car.put(Transform3D(Basis(Vector3.UP,PI*.5),pivot))
	for clearance in [0.,.055]:
		await brush_bumper(car,clearance)
	car.free()
	passed += 1

func brush_bumper(car: Body,clearance: float):
	for who in 2:
		stand(1-who,Vector3(-60,.1,-181.))
		var edge := Vector3(-66.79592,-.019057,-189.8165)
		# D.stand adds 55 mm. Replay both the exact ground pose and a low landing.
		stand(who,edge+Vector3.UP*(clearance-.055))
		g.impulses[who] = Vector3.ZERO
		g.sprinting[who] = true
		var actor: CharacterBody3D = g.players[who]
		await physics_frame
		var side := 0.
		var inside := 0.
		for step in 80:
			g.motion[who] = Vector2(-.942571,-.334007) if step<32 else Vector2.LEFT if step<48 else Vector2(-.334007,.942571)
			g.walk(who,DT)
			var offset := actor.global_position-car.global_position
			var outside := (Vector2(offset.x,offset.z).abs()-Vector2(1.864,.912)).max(Vector2.ZERO)
			inside = maxf(inside,.34-outside.length())
			if step==31: side = edge.z-actor.position.z
			await physics_frame
		print("Bumper tangent ",who," lift ",clearance," side ",side," depth ",inside," end ",actor.position)
		check(side>.42 and inside<.005 and actor.position.z>edge.z+.81,"slide along stopped car with capsule kept outside "+str(who))
		g.motion[who] = Vector2.ZERO
		g.sprinting[who] = false

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	s = g.street()
	sim = s.traffic
	road = s.contacts
	peer_setup()
	await late_crossing()
	await fallen_cargo()
	await walker()
	await porch_contact(0)
	await porch_contact(-1)
	for k in 3:
		await pet_contact(k)
	await opposing_traffic(false)
	await opposing_traffic(true)
	await crossing_animal()
	await corner_escape()
	await crowded_drop()
	await bumper_edge()
	g.started = false
	g.online = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors:
		print("PASS %d street contacts, impacts, recovery, cargo, rebase and replica %.3f m"%[passed,worst])
	quit(int(errors>0))
