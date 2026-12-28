extends "res://tests/road.gd"
const Traffic = preload("res://village/traffic.gd")
const Animals = preload("res://village/critters.gd")
var art: bool
var s
var daily

func set_time(day: int,hour: float,kind: int):
	var cal = g.calendar
	for n in 24:
		cal.seconds = (day+n)*cal.PERIOD+hour
		if cal.weather()==kind: break
	check(cal.weather()==kind,"select weather "+str(kind))
	cal.needs_render = true
	daily.tick = .0
	daily.roof.wait = .0
	g.animate(.031)

func start():
	await town()
	art = "--inspect-art" in g.args or DisplayServer.get_name()!="headless"
	s = g.site
	daily = s.neighbourhood
	var cal = g.calendar
	var traffic: Traffic = s.traffic
	var peer := Traffic.new()
	peer.build()
	var animal_peer := Animals.new()
	for i in s.pets.animals.size(): animal_peer.animals.append({})
	place(0,Vector2(-10.,2.8))
	place(1,Vector2(4.,2.))
	set_time(80,304.,cal.CLEAR)
	await frames(3)
	if art:
		check(daily.houses.size()==14 and daily.window_band.size()==28 and daily.labels.size()==8,"mapped facades")
		check(daily.roof.swifts.visible_instance_count>0 and daily.roof.butterflies.visible_instance_count>0 and not daily.roof.lights.visible_instance_count,"day flight")
		check(daily.dry and daily.laundry[0].visible and daily.market[0].visible==(floori(cal.seconds/cal.PERIOD)%7 in [5,6]),"dry washing and weekend lights")
		g.ui.hide()
		await shot("28-linen",Vector3(-9.4,1.86,-4.5),Vector3(-1.8,3.91,-.6))
	set_time(80,304.,cal.RAIN)
	await frames(36)
	if art:
		check(not daily.dry and not daily.laundry[0].visible and daily.roof.butterflies.visible_instance_count==0 and daily.roof.swifts.visible_instance_count==0,"rain shelter")
		check(s.residents[1].parasol and s.residents[1].parasol.visible,"resident rain cover")
		var walkers := 0
		for i in range(traffic.CARS,traffic.N):
			if traffic.visuals[i] and traffic.visuals[i].root.visible:
				var person = traffic.visuals[i].root
				if person.parasol and person.parasol.visible and person.carry_bag and person.carry_bag.visible: walkers += 1
		check(walkers>0,"commuting walkers with rain cover and bags")
		g.ui.hide()
		var focus: Vector3 = s.residents[1].global_position+Vector3.UP*1.43
		await shot("28-rain",focus,focus+Vector3(1.281,1.213,4.54))
	check(traffic.foot_factor>1.,"brisk pedestrians")
	var fast := 0
	for i in range(traffic.CARS,traffic.N):
		if traffic.pace[i]>Traffic.Routes.cruise[i]: fast += 1
	check(fast>0,"wet speeds reproduced")
	var packet := traffic.packet()
	check(peer.receive(packet) and not peer.receive(packet),"rain positions arrive once")
	var keep := peer.phase
	var bad := packet.duplicate()
	bad.encode_u32(0,traffic.serial+1)
	bad[8+5*(traffic.N-1)] = 255
	check(not peer.receive(bad) and peer.phase==keep,"malformed walker cannot partially update cars")
	bad = packet.duplicate()
	bad.encode_u32(0,traffic.serial+2)
	bad[8] = roundi(Traffic.Routes.cruise[0]*20.)+1
	check(not peer.receive(bad),"rain never permits fast traffic")
	# A dog chooses the same heading as a passing car only from the verge.
	var dog: Dictionary = s.pets.animals[0]
	var centre := Vector2(34.,-14.)
	var car_direction := Vector2.RIGHT
	traffic.centre[0] = centre
	traffic.forward[0] = car_direction
	traffic.pace[0] = 6.
	dog.pos = centre+Vector2(-3.2,-4.23)
	dog.home = dog.pos
	dog.yaw = PI*.5
	traffic.player_blocks(s)
	s.pets.move(s,DT)
	check(dog.racing and dog.dir.dot(car_direction)>.99,"dog stays parallel")
	dog.pos = centre+Vector2(2.4,-.7)
	traffic.player_blocks(s)
	s.pets.move(s,DT)
	check(not dog.racing and dog.dir.y<0.,"get out of lane")
	traffic.locate(0)
	# A cat naps on the existing plaza wall. Physics and guest use the
	# same flight pose, with no change to the byte count of an animal.
	set_time(78,325.,cal.CLEAR)
	var cat: Dictionary = s.pets.animals[1]
	var stop := Vector2(-11.,9.47)
	place(0,stop+Vector2(2.57,.11))
	cat.pos = stop
	cat.home = stop
	cat.dir = Vector2.ZERO
	cat.rest_after = -.1
	await frames(52)
	var solid: Node3D = s.contacts.users[traffic.N+1]
	check(cat.rise>.98 and cat.node.global_position.y>1.2 and solid.position.distance_to(Animals.anchor(cat))<.11,"cat on wall and collider")
	var animals: PackedByteArray = s.pets.packet()
	animal_peer.receive(animals)
	check(animals.size()==204 and absf(animal_peer.animals[1].rise-cat.rise)<.02,"guest reconstructs wall jump")
	if art:
		g.ui.hide()
		await shot("28-cat",cat.node.global_position+Vector3.UP*.356,cat.node.global_position+Vector3(1.173,.991,2.33))
	place(0,stop+Vector2(.092,.22))
	await physics_frame
	s.pets.interact(s,0,"liftpet",1)
	check(s.pets.carried[0]==1 and not solid.active and not cat.rise,"can still lift napping cat")
	s.pets.release_pet(s,0)
	check(s.pets.carried[0]<0,"return cat to safe ground")
	place(0,Vector2(0,4.9))
	set_time(173,2096.,cal.CLEAR)
	await frames(2)
	if art:
		check(daily.roof.lights.visible_instance_count>0 and daily.roof.swifts.visible_instance_count==0 and daily.market[0].visible,"summer night")
		check(daily.labels[0][0].text=="시간 외 접수" and daily.labels[-2][0].text=="영업 중","different closing times")
		g.ui.hide()
		await shot("28-lights",Vector3(.5,2.39,-3.),Vector3(2.73,3.04,7.56))
	set_time(344,367.,cal.SNOW)
	await frames(2)
	if art:
		check(daily.holiday and daily.active_smoke>=1 and daily.parts[0].visible and not daily.roof.lights.visible_instance_count,"winter smoke and wreaths")
		g.ui.hide()
		await shot("28-frost",Vector3(-10.,2.54,-4.),Vector3(-15.33,5.36,6.04))
	for key in ["swifts","butterflies","lights"]:
		if art: check(daily.roof[key].visible_instance_count<=daily.roof[key].instance_count,"bounded flight "+key)
	await end("day routines, rain traffic and guest playback, cat jump, dog avoidance, seasonal lights and shelter")
