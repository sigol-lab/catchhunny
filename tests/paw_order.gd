extends "res://tests/street_contacts.gd"
## The guest sees one dog near its hands. Only the host moves the animal.
## Prove what a late gesture can do before checking a full road crossing.
const ORIGIN := Vector3(-66.,0.,-12.)

func dog(gap: float, cat:=7.):
	for j in 2:
		var a: Dictionary = s.pets.animals[j]
		a.pos = s.flat(ORIGIN+Vector3.BACK*gap if j==0 else ORIGIN+Vector3.RIGHT*cat)
		a.home = a.pos
		a.yaw = 0.
		a.pace = 0.
		a.left = 6.
		a.dir = Vector2.ZERO

func see(action: String) -> String:
	peer.on_packet("Z",s.pets.packet())
	return peer.intent(action)

func fresh():
	s.pets.carried.fill(-1)
	s.pets.stroking.fill(-1)
	s.pets.affection.fill(0.)
	stand(1,ORIGIN)
	D.stand(peer,1,ORIGIN)
	g.input_delay = .7
	dog(1.06)

func order():
	fresh()
	var grab := see("liftpet")
	g.decide(1,grab)
	check(s.pets.carried==[-1,0],"guest picked the intended animal")
	g.decide(1,grab)
	check(s.pets.carried==[-1,0],"duplicate lift during lag must not put the dog down")
	var drop := see("liftpet")
	g.decide(1,drop)
	check(s.pets.carried==[-1,-1],"observed release")
	g.decide(1,drop)
	check(s.pets.carried==[-1,-1],"duplicate release must not pick it back up")
	fresh()
	grab = see("liftpet")
	dog(1.39,.97)
	g.decide(1,grab)
	check(s.pets.carried==[-1,0],"cat crossing hand must not change the target")
	fresh()
	var stroke := see("pet")
	dog(1.39,.97)
	g.decide(1,stroke)
	check(s.pets.stroking==[-1,0] and s.pets.carried==[-1,-1],"stroke still targets dog")
	fresh()
	s.pets.carried[0] = 0
	dog(1.1,.97)
	g.decide(1,grab)
	check(s.pets.carried==[0,-1],"no substitute when the other player is carrying it")
	fresh()
	dog(1.69)
	g.decide(1,grab)
	check(s.pets.carried[1]<0,"guest has no remote grab")
	dog(1.34)
	await advance(3)
	check(s.pets.carried[1]==0,"same dog returned to reach just after request")
	fresh()
	grab = see("liftpet")
	dog(1.8)
	g.decide(1,grab)
	g.decide(1,"gentle")
	dog(1.34)
	await advance(3)
	check(s.pets.carried[1]<0,"new input cancels the delayed lift")

func boundaries():
	fresh()
	var grab := see("liftpet")
	for bad in ["paw/","paw/drop/41/0/1/-1/0",grab+"/0",grab+"8",grab+"0",grab.repeat(8),grab.replace("/liftpet/","/other/")]:
		g.decide(1,bad)
	check(s.pets.carried[1]<0 and g.pending_pet.is_empty(),"bad identity and stale gestures rejected")
	g.round_id += 1
	g.decide(1,grab)
	check(g.pending_pet.is_empty() and s.pets.carried[1]<0,"old visit cannot target a new round")
	g.round_id -= 1
	dog(2.8)
	g.decide(1,grab)
	check(g.pending_pet.is_empty(),"far dog is not followed")
	dog(1.85)
	g.decide(1,grab)
	check(not g.pending_pet.is_empty(),"short wait while dog dodges")
	for j in 32:
		if j==16: g.decide(1,grab)
		if not g.pending_pet.is_empty(): g.finish_pet(DT)
	check(g.pending_pet.is_empty() and s.pets.carried[1]<0,"duplicates cannot extend the half-second buffer")
	dog(1.34)
	await advance(2)
	check(s.pets.carried[1]<0,"return after timeout cannot change hands")
	dog(1.86)
	g.decide(1,grab)
	g.hit[1] = .4
	dog(1.34)
	await advance(2)
	check(g.pending_pet.is_empty() and s.pets.carried[1]<0,"impact cancels reach")
	fresh()
	dog(1.9)
	g.decide(1,grab)
	s.pets.stroking[0] = 0
	s.pets.affection[0] = 1.2
	dog(1.08)
	g.finish_pet(DT)
	check(g.pending_pet.is_empty() and s.pets.carried[1]<0,"cannot take the other player's pet")
	fresh()
	dog(1.84)
	g.decide(1,grab)
	dog(1.12)
	g.seat[1] = true
	g.finish_pet(DT)
	check(g.pending_pet.is_empty() and s.pets.carried[1]<0,"passenger seat cancels the reach")
	g.seat[1] = false
	fresh()
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(2.,3.,.08)
	wall.add_child(shape)
	g.add_child(wall)
	wall.position = ORIGIN+Vector3(0.,1.2,.54)
	await physics_frame
	g.decide(1,grab)
	check(g.pending_pet.is_empty() and s.pets.carried[1]<0 and s.pets.nearest(s,1)<0,"no reaching through walls")
	wall.free()
	await physics_frame
	fresh()
	g.players[1].position.y += 1.2
	g.decide(1,grab)
	check(g.pending_pet.is_empty() and s.pets.carried[1]<0,"no reaching across floors")
	fresh()
	dog(1.88)
	g.decide(1,grab)
	check(not g.pending_pet.is_empty(),"wait exists before disconnect")
	g.on_packet("-",PackedByteArray())
	check(g.pending_pet.is_empty(),"disconnect cancels the gesture")
	g.on_packet("+",PackedByteArray())
	dog(.94)
	await advance(2)
	check(s.pets.carried[1]<0,"rejoining does not resume the old input")

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	s = g.street()
	sim = s.traffic
	road = s.contacts
	peer_setup()
	stand(0,Vector3(-380.,0,290.))
	peer.on_packet("F",g.live_frame())
	await physics_frame
	await order()
	await boundaries()
	g.started = false
	g.online = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors: print("PASS guest pet intent, duplicate presses, exact animal and bounded reacquisition")
	quit(int(errors>0))
