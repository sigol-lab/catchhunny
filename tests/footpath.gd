extends "res://tests/street_contacts.gd"
## A parked pickup used to pin the walker against the bumper for minutes.
## Only the approaches are staged. Both the pedestrian and its visible
## replica must cross the parking spot, then return to their original lane.
var longest := 0.
var offsets := 0.
var mirrors := 0
var seen := 0
var widest_step := 0.
var last_copy := Vector3.ZERO
var dropped := 0

func observe(i: int,k: int) -> bool:
	# Use the live session's snapshot cadence. The street phase is sent
	# at 5 Hz, contact offsets at 10 Hz, ordinary positions at 30 Hz.
	if k%2==0: peer.on_packet("F",g.live_frame())
	if k%6==0:
		peer.on_packet("Z",s.pets.packet())
		var packet: PackedByteArray = road.packet(s)
		if not packet.is_empty(): peer.on_packet("W",packet)
		if k%12==0:
			if k%120==48:
				dropped += 1
			else:
				peer.on_packet("Y",sim.packet())
	peer.view.render(peer,DT)
	peer.animate(DT)
	if k<60: return true
	var copy: Body = peer.street().contacts.users[i]
	var actual: Body = road.users[i]
	if k>60: widest_step = maxf(widest_step,copy.position.distance_to(last_copy))
	last_copy = copy.position
	var gap := copy.position.distance_to(actual.position)
	worst = maxf(worst,gap)
	seen += 1
	return check(copy.active and gap<.38,"live replica "+str([i,k,copy.position,actual.position,gap]))


func approach(i: int,at: Vector2,alongside: float,angle: float,blocked:=false):
	var car = s.rigs[2]
	var b: Body = road.users[i]
	var lane = sim.paths[i]
	var own: float = lane.closest(at)
	var axis: Vector2 = lane.direction(own)
	var here: Vector2 = lane.sample(own)
	check(here.distance_to(at)<.03,"footpath fixture "+str([here,at]))
	stand(0,Vector3(-380.,0,290.))
	var horizontal := absf(axis.x)>.99
	var verge := Vector2.DOWN if horizontal else Vector2.RIGHT
	stand(1,Vector3(here.x-9.,0,here.y-8.))
	var center := here+alongside*verge
	car.transform = Transform3D(Basis(Vector3.UP,angle),Vector3(center.x,0,center.y))
	s.Space.place_vehicle(car)
	car.update_gear()
	var position: Vector3 = car.position
	stage(i,here-axis*7.,1.15)
	await physics_frame
	var last: Vector3 = b.position
	var deviation := 0.
	var sent := false
	var near := INF
	var waiting := false
	for k in 1100:
		g.tick(DT)
		await physics_frame
		if not observe(i,k): break
		if blocked and k==316:
			check(sim.pace[i]<.1 and axis.dot(s.flat(b.position)-here)< -2.4,"no passing through the chassis")
			waiting = true
			# The fixture leaves this lane after the pedestrian has waited.
			car.transform = Transform3D(Basis.IDENTITY,position-Vector3(0,0,8.))
			s.Space.place_vehicle(car)
			car.update_gear()
			position = car.position
		var now := b.position
		if not check(b.active and now.distance_to(last)<.086,"continuous footstep "+str([last,now,k])): break
		last = now
		near = minf(near,car.position.distance_to(now))
		var d: Vector2 = s.flat(now)-here
		deviation = maxf(deviation,absf(axis.cross(d)))
		if not sent and b.offset.length()>.26:
			sent = true
			mirrors += 1
		if d.dot(axis)>6.2 and b.offset.length()<.08:
			check(car.position.distance_to(position)<.025,"parked vehicle moved")
			check(deviation<2.19 and near>.88 and sim.pace[i]>.3,"kept clear "+str([near,deviation]))
			check(blocked==waiting and (blocked or sent),"required avoidance or waiting")
			print("WALK ",i," ",angle," ",alongside," seconds=",k*DT," sideways=",deviation," mirror=",sent)
			passed += 1
			longest = maxf(longest,k*DT)
			offsets = maxf(offsets,deviation)
			return
	check(false,"pedestrian still blocked "+str([i,alongside,angle,b.position,car.position,sim.pace[i],b.offset,axis,near]))

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	s = g.street()
	sim = s.traffic
	road = s.contacts
	peer_setup()
	var place := Vector2(-61.,-17.18)
	for args in [[2.18,0.],[1.82,-.21],[2.28,.49],[0.,PI*.5],[-.98,PI*.5],[1.18,PI]]:
		await approach(sim.CARS+7,place,args[0],args[1])
	await approach(sim.CARS+7,place,0.,0.,true)
	await approach(sim.CARS+7,Vector2(-25.15,-57.),2.2,PI*.5)
	await approach(sim.CARS+7,Vector2(-25.15,-57.),0.,0.)
	await approach(sim.CARS,Vector2(-62.,-7.),-2.15,.06)
	check(passed==10 and mirrors==9 and dropped>=50 and seen>5000,"walk coverage")
	check(widest_step<.1,"remote step "+str(widest_step))
	g.started = false
	g.online = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors:
		print("PASS %d parked approaches, %d replicas, peak %.2f m, slowest %.2f s, %d replicated frames within %.3f m, largest step %.3f m, %d lost lane updates"%[passed,mirrors,offsets,longest,seen,worst,widest_step,dropped])
	quit(int(errors>0))
