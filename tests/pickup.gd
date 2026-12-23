extends "res://tests/showcase.gd"
## Only starting positions are staged. Input actions go through the room.
const D = preload("res://tests/drive_steps.gd")
var origin := Vector3(28,0,-12.0)
var miles := 0.0
var initial_load := [0,1]
func start():
	super.start()
	g.started = true
	scene(41)
	caption.hide()
	frame = -129
	r = g.site.rigs[2]
	check(r.pickup!=null,"runtime GLB")
	r.transform = Transform3D(Basis(Vector3.UP,-PI/2),origin)
	r.target_pose = r.transform
	r.force_update_transform()
	for p in 2:
		var side := 2*p-1
		D.stand(g,p,r.to_global(Vector3(side*1.84,0,3.52)))
		g.players[p].rotation.y = PI/2
		var j: int = initial_load[p]
		g.site.pin(j,g.site.RACK,Transform3D(Basis(Vector3.UP,PI/2),r.to_global(Vector3(side*0.72,0.395,5.68))))
	check(r.pickup.sockets.size()==4 and r.glass.size()==3 and r.wheels.size()==4,"moving parts")

func walk(p: int,x: float,z: float):
	var gap: Vector3 = r.to_global(Vector3(x,0,z))-g.players[p].position
	g.motion[p] = Vector2(gap.x,gap.z).limit_length(0.89) if Vector2(gap.x,gap.z).length()>0.05 else Vector2.ZERO

func probe(x: float) -> float:
	var space := g.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(r.to_global(Vector3(x,3,1.57)),r.to_global(Vector3(x,0,1.57)),2)
	var contact := space.intersect_ray(ray)
	if contact.get("collider")!=r:
		return -1
	return r.to_local(contact.position).y

func step():
	if out:
		return
	var s = g.site
	if frame==-118:
		check(absf(probe(0)-1.51)<0.005,"deck collision")
		check(absf(probe(1.03)-2.116)<0.005,"side collision")
		check(probe(1.45)<0,"clear of side")
	if frame==-32:
		check(r.pickup.gate.position.z>2.7,"gate collider follows")
	if frame==1066:
		check(r.pickup.fit(r,2)==2,"remaining cargo space")
		check(r.pickup.fit(r,3)<0,"no room for large pallet")
	g.motion.fill(Vector2.ZERO)
	for p in 2:
		var side := 2*p-1
		var f := frame-p*33
		if p==0 and frame==-114:
			g.decide(0,"dash/%d/%d/0/tail"%[g.round_id,r.controls_cab.id()])
			check(r.open,"open tail")
		if frame>=-82 and frame< -24:
			walk(p,side*1.84,6.91)
		if frame>=-24 and frame<18:
			walk(p,side*0.72,6.91)
		if frame>=18 and frame<35:
			walk(p,side*0.72,6.74)
		if f==36:
			g.decide(p,"grab")
			check(s.hand[p]==initial_load[p],"picked "+str(p))
		if f==78:
			g.decide(p,"ride")
			check(s.high[p],"raised")
		if f>=94 and f<211:
			walk(p,side*0.655,3.39)
		if f==211:
			g.decide(p,"grab")
			check(s.owner_id[initial_load[p]]==r.machine_id,"cargo "+str(p))
		if f>=226 and f<280:
			walk(p,side*2.17,3.35)
		if f>=280 and f<371:
			walk(p,side*2.17,0.08)
		if f==372:
			g.decide(p,"ride")
			check(g.seat[p] and r.mounted(p),"board "+str(p))
	if frame==400 or frame==453:
		g.decide(0,"dash/%d/%d/1/door1"%[g.round_id,r.controls_cab.id()])
	if frame==441:
		check(r.controls_cab.doors[1].rotation.y>1 and r.pickup.door_shapes[1].position.x>1.5,"door and collider")
		g.decide(0,"dash/%d/%d/1/glass1"%[g.round_id,r.controls_cab.id()])
	if frame==492:
		check(not r.open and r.tail.rotation.x<0.01 and r.glass[1].scale.y<0.1,"gate and side window")
	if frame==420:
		g.decide(0,"strap")
	if frame>=493 and frame<988:
		g.motion[0] = Vector2(0.13 if frame>=589 and frame<621 else -0.13 if frame>=621 and frame<653 else 0.0,-0.765)
	var dt := 1.0/60
	g.tick(dt)
	g.animate(dt)
	g.sound.hear(g)
	if frame%480==0:
		print(frame," ",r.to_local(g.players[0].position)," ",r.to_local(s.goods[0].position)," hands ",s.hand," load ",s.owner_id.slice(0,2)," riders ",r.pilot," ",r.rider," pos ",r.position)
	var focus: Vector3 = r.position+Vector3.UP*1.27
	if frame< -20:
		view(focus+Vector3.LEFT*2.54,Vector3(-5.71,2.67,4.81))
	elif frame<280:
		var t := smoothstep(0.0,239.0,frame)
		view(focus+Vector3.LEFT*lerpf(3.69,2.35,t),Vector3(-4.81,3.31,5.21))
	elif frame<488:
		var a := smoothstep(280,486,frame)
		view(focus+Vector3.LEFT*0.36,Vector3(4.63-8.29*a,2.42,5.79))
	elif frame<675:
		view(focus,Vector3(5.37,1.46,4.06))
	elif frame<844:
		view(focus+Vector3.LEFT*0.58,Vector3(-5.43,2.56,3.48))
	else:
		view(focus,Vector3(6.23,2.38,5.11))
	frame += 1
	if frame>=1110:
		out = true
		g.sound.stop_all()
		miles = r.position.distance_to(origin)
		check(miles>58 and absf(r.speed)<0.1,"road and stop")
		for j in initial_load:
			check(s.state[j]==s.CARGO and s.owner_id[j]==r.machine_id,"secured")
			var bottom: Vector3 = r.to_local(s.goods[j].position)-Vector3.UP*s.dims[j].y/2
			check(absf(bottom.y-1.51)<0.035 and absf(bottom.x)<0.52 and bottom.z>1,"on boards")
		if not errors:
			print("PASS imported pickup: two carries, two seats, cargo and braking after ",miles,"m")
		quit(mini(1,errors))
