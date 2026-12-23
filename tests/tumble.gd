extends "res://tests/showcase.gd"

var peer = preload("res://village/critters.gd").new()
var low := 4.0
var start_car := Vector3.ZERO
var pet_id := -1
var dragged := false

func start():
	super.start()
	g.started = true
	scene(41)
	caption.hide()
	place(0,7.5,1.48)
	for a in g.site.pets.animals:
		peer.animals.append({})

func step():
	if out:
		return
	var dt := 1.0/60
	var town = g.site
	var pets = town.pets
	var hero: Node3D = g.players[0]
	var friend: Node3D = g.players[1]
	var car = town.rigs[0]
	var head: Node3D = g.dolls[1].head
	g.motion.fill(Vector2.ZERO)
	match frame:
		20:
			g.decide(0,"punch")
			check(g.hit[1]>1.5,"punch")
		150:
			check(low<0.77 and head.global_position.y>1.05 and g.hit[1]<=0,"fall and recover "+str(low))
			place(0,8,1.45)
			g.decide(0,"pull")
			check(g.pulling[0],"grab")
		360:
			check(dragged and g.hit[1]<=0,"tug then recover")
			place(2,8,3.4)
			var a: Dictionary = pets.animals[0]
			a.pos = Vector2(hero.position.x,hero.position.z+1.29)
			a.dir = Vector2.ZERO
			a.left = 2.0
			g.decide(0,"pet")
			pet_id = pets.stroking[0]
			check(pet_id==0,"stroke")
		390:
			check(pets.animals[0].node.heart.visible,"heart")
		450:
			g.decide(0,"liftpet")
			check(pets.carried[0]==0,"hold")
			g.decide(1,"liftpet")
			check(pets.carried[1]!=0,"exclusive")
		552:
			hero.position = car.to_global(Vector3(-car.spec[0]*0.5-0.71,0.052,0))
			hero.force_update_transform()
			start_car = car.position
		582:
			g.decide(0,"ride")
			check(g.seat[0] and car.pilot==0,"board")
		786:
			check(car.position.distance_to(start_car)>0.2,"drive")
			g.decide(0,"ride")
			check(not g.seat[0] and pets.carried[0]==0,"exit holding")
		837:
			g.decide(0,"liftpet")
			check(pets.carried[0]==-1,"release")
	if frame>165 and frame<227:
		g.motion[0] = Vector2.LEFT
	if frame>473 and frame<531:
		g.motion[0] = Vector2(0.67,0.36)
	if frame>595 and frame<652:
		g.motion[0] = Vector2.UP
	g.tick(dt)
	g.animate(dt)
	if frame<150:
		low = minf(low,head.global_position.y)
	elif frame<360:
		dragged = dragged or g.hit[1]>1
	if frame%6==0:
		peer.receive(pets.packet())
		check(peer.carried==pets.carried and peer.stroking==pets.stroking,"pet replication")
	if frame>=450 and frame<837:
		var anchor: Vector3 = car.seat_frame(1).origin if g.seat[0] else g.dolls[0].root.global_position
		check(pets.animals[0].node.global_position.distance_to(anchor)<(0.48 if g.seat[0] else 1.15),"companion follows")
	for bone in g.dolls[1].rig.local:
		check(bone.is_finite(),"finite joint")
	if frame<360:
		view(hero.position.lerp(friend.position,0.52)+Vector3.UP*0.75,Vector3(0.5,1.27,5.4))
	elif frame<552:
		view(hero.position+Vector3(0,0.78,0.24),Vector3(-2.62,0.71,1.63) if frame<450 else Vector3(2.62,0.71,1.63))
	elif frame<786:
		if frame>=590 and frame<750:
			view(car.position+Vector3.UP*1.38,Vector3(-0.6,0.12,-3.6))
		else:
			view(car.position+Vector3.UP*1.11,Vector3(-4.2,1.79,-4.05))
	else:
		view(hero.position+Vector3.UP*0.71,Vector3(-3.53,1.07,1.82))
	g.sound.hear(g)
	frame += 1
	if frame>=912:
		out = true
		g.sound.stop_all()
		if not errors:
			print("PASS punch, pull, recover, pet, pickup, drive, exit, put down, remote state")
		quit(mini(1,errors))
