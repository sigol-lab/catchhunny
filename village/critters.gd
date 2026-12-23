extends RefCounted
## Host moves the animals in permanent town coordinates, independent of job origins.
const Pet = preload("res://village/pet.gd")
const HOMES := [Vector2(2,8),Vector2(-3,10),Vector2(5,12),Vector2(-32,33),Vector2(-84,70),Vector2(-114,-50),Vector2(83,25),Vector2(135,-63),Vector2(-48,-90),Vector2(19,57),Vector2(128,102),Vector2(-140,96),Vector2(-15,-25),Vector2(96,-28),Vector2(-86,12)]
var animals := []
var rng := RandomNumberGenerator.new()
var blocked := {}
var ready := false

func build(s):
	rng.seed = 3378
	for row in s.game.village.index.fixed:
		if row[3]:
			continue
		var rect := Rect2(row[0]-row[1],row[1]*2).grow(0.47)
		for x in range(floori(rect.position.x/8),floori(rect.end.x/8)+1):
			for z in range(floori(rect.position.y/8),floori(rect.end.y/8)+1):
				var key := Vector2i(x,z)
				if not blocked.has(key):
					blocked[key] = []
				blocked[key].append(rect)
	for i in HOMES.size():
		var pet := Pet.new()
		s.scenery.add_child(pet)
		pet.build(s.game,i%3)
		var p: Vector2 = HOMES[i]
		for j in 200:
			if clear_at(s,p):
				break
			p = HOMES[i]+Vector2.RIGHT.rotated(j*2.4)*sqrt(j)*2
		pet.position = Vector3(p.x,0.043,p.y)
		animals.append({node=pet,pos=p,yaw=0.0,pace=0.0,left=0.0,dir=Vector2.ZERO})
		pet.hide()
	ready = s.game.my==0

func clear_at(s,p: Vector2) -> bool:
	if absf(p.x)>178 or absf(p.y)>145 or absf(p.x-62)<9:
		return false
	for rect in blocked.get(Vector2i((p/8).floor()),[]):
		if rect.has_point(p):
			return false
	return s.game.village.index.cells.is_empty() or not s.game.village.index.covered(p,0.45)

func move(s,dt: float):
	var cars := []
	for car in s.rigs:
		if car.available:
			cars.append(s.flat(car.position+s.datum))
	cars.append(s.flat(s.game.truck.position+s.datum))
	for i in animals.size():
		var a: Dictionary = animals[i]
		var p: Vector2 = a.pos
		# A new player-built object can cover an animal while it rests.
		if not clear_at(s,p):
			for j in 96:
				var safe := p+Vector2.RIGHT.rotated(j*2.4)*sqrt(j+1)*1.25
				if clear_at(s,safe):
					p = safe
					a.pos = p
					break
		var away := Vector2.ZERO
		for other in animals:
			if other.node!=a.node and p.distance_squared_to(other.pos)<0.83:
				away += (p-other.pos).normalized()*0.28
		for pos in cars:
			if p.distance_squared_to(pos)<10:
				away += (p-pos).normalized()
		a.left -= dt
		if away.length_squared()>0.01:
			a.dir = away.normalized()
			a.left = 0.7
		elif a.left<=0:
			if a.dir!=Vector2.ZERO and rng.randf()<0.65:
				a.dir = Vector2.ZERO
				a.left = rng.randf_range(1.1,4.2)
			else:
				var home: Vector2 = HOMES[i]-p
				a.dir = home.normalized().rotated(rng.randf_range(-0.8,0.8)) if home.length()>24 else Vector2.RIGHT.rotated(rng.randf()*TAU)
				a.left = rng.randf_range(2.5,7.4)
		var speed := 2.62 if away.length_squared()>0.4 else 1.07+0.14*(i%3)
		if a.dir!=Vector2.ZERO:
			a.yaw = lerp_angle(a.yaw,atan2(a.dir.x,a.dir.y),1-exp(-7*dt))
		a.pace = move_toward(a.pace,speed if a.dir!=Vector2.ZERO else 0.0,dt*5)
		var dir := Vector2(sin(a.yaw),cos(a.yaw))
		var dest: Vector2 = p+dir*a.pace*dt
		if clear_at(s,dest+dir*0.19) and clear_at(s,dest):
			a.pos = dest
		else:
			a.dir = -dir.rotated(rng.randf_range(-0.91,0.91))
			a.left = 2.1
			a.pace = 0.0
			a.yaw = atan2(a.dir.x,a.dir.y)

func draw(s,dt: float):
	if not ready:
		return
	var observer: Vector2 = s.flat(s.game.players[s.game.my].position+s.datum)
	for i in animals.size():
		var a: Dictionary = animals[i]
		var pet: Node3D = a.node
		var delta: Vector2 = observer-a.pos
		var snap := not pet.visible
		pet.visible = delta.length_squared()<52*52
		if not pet.visible:
			continue
		var blend := 1.0 if snap or s.game.my==0 else 1-exp(-16*dt)
		pet.position = pet.position.lerp(Vector3(a.pos.x,0.043,a.pos.y),blend)
		pet.rotation.y = lerp_angle(pet.rotation.y,a.yaw,blend)
		var look := angle_difference(a.yaw,atan2(delta.x,delta.y)) if delta.length()<4.2 else 0.0
		pet.pose(dt,s.town_time()+i*1.97,a.pace,clampf(look,-0.73,0.73))

func packet() -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(animals.size()*7)
	for i in animals.size():
		var a: Dictionary = animals[i]
		data.encode_s16(i*7,roundi(a.pos.x*100))
		data.encode_s16(i*7+2,roundi(a.pos.y*100))
		data.encode_s16(i*7+4,roundi(wrapf(a.yaw,-PI,PI)*10000))
		data[i*7+6] = roundi(a.pace*80)
	return data

func receive(data: PackedByteArray):
	if data.size()!=animals.size()*7:
		return
	for i in animals.size():
		var a: Dictionary = animals[i]
		a.pos = Vector2(data.decode_s16(i*7),data.decode_s16(i*7+2))*0.01
		a.yaw = data.decode_s16(i*7+4)*0.0001
		a.pace = data[i*7+6]/80.0
	ready = true
