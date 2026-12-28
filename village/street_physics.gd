extends RefCounted
## Small, host-driven collision island around BOTH players. The lane planner
## continues everywhere. No dependency on the host's camera or visible meshes.
const Body = preload("res://village/road_body.gd")
const Traffic = preload("res://village/traffic.gd")
const Art = Traffic.Models
const B = Traffic.B
const N := Traffic.N
const CARS := Traffic.CARS
var users: Array[Body] = []
var rear := KinematicCollision3D.new()
var residents := 0
var focus := [Vector2.ZERO,Vector2.ZERO]

func add(s,role: int,size: float,height:=1.56) -> Body:
	var body := Body.new()
	users.append(body)
	body.setup(s.scenery,role,size,height)
	return body

func build(s):
	for i in CARS:
		var model := Art.style(i)
		add(s,Body.CAR,Art.BODY[model],Art.ROOF[model])
	for i in N-CARS:
		add(s,Body.WALKER,Art.walker_scale(i))
	for a in s.pets.animals:
		add(s,Body.PET,a.node.natural)
	residents = users.size()
	for person in s.residents+[s.dealer]:
		add(s,Body.RESIDENT,1.)

func rebase():
	for b in users:
		if b.active:
			Body.Space.place_vehicle(b)

func nearby(p: Vector2,b: Body) -> bool:
	var range2 := 54.*54. if b.active else 46.*46.
	return p.distance_squared_to(focus[0])<range2 or p.distance_squared_to(focus[1])<range2

func step(s,dt: float):
	if users.is_empty(): return
	for p in 2:
		focus[p] = s.pets.point(s,p)
	for i in N:
		var b := users[i]
		if nearby(s.traffic.centre[i],b):
			drive(s,b,i,dt)
		elif b.active:
			b.retire()
	for i in s.pets.animals.size():
		var b := users[N+i]
		if i in s.pets.carried or not nearby(s.pets.animals[i].pos,b):
			if b.active: b.retire()
		else:
			paws(s,b,i,dt)
	for i in s.residents.size()+1:
		var person = s.residents[i] if i<s.residents.size() else s.dealer
		var b := users[residents+i]
		if nearby(s.flat(person.position),b):
			porch(s,b,person,dt)
		elif b.active:
			b.retire()
		if person.visible:
			person.sway(b.lean)

# Lane position stays in metres. Lateral and longitudinal displacement from
# contact is transient. Sweep the return too, so a parked rig still blocks it.
func can_reverse(b: Body,distance: float) -> bool:
	var axis := b.global_basis.z
	if not b.test_move(b.global_transform,-axis*(distance+.52),rear,.006): return true
	# A turning queue can leave the first car wedged between a ladder
	# truck and its follower. Request a little space in the SAME direction.
	# Every follower checks its own rear before it moves. A pedestrian, a
	# player vehicle or even a car facing the other way stops the request.
	var next := rear.get_collider()
	if next is Body and next.kind==Body.CAR and next.global_basis.z.dot(axis)>.52 and (b.global_position-next.global_position).dot(axis)>2.4:
		if next.retry<=0. and next.velocity.length_squared()<2.25:
			next.backing = minf(5.15,b.backing+.6)
			next.retry = 3.4
			next.brake = maxf(next.brake,.58)
		if b.retry>.18 and next.backing>0.:
			b.brake = maxf(b.brake,.41)
			return false
	b.backing = 0.
	return false

func drive(s,b: Body,i: int,dt: float):
	var sim: Traffic = s.traffic
	var lane := sim.paths[i]
	if b.backing>0. and b.retry<3.15 and b.active:
		var travel := minf(b.backing,dt*1.89)
		if can_reverse(b,travel):
			sim.phase[i] = fposmod(sim.phase[i]-travel,lane.length)
			sim.pace[i] = 0.
			sim.locate(i)
			b.backing -= travel
			b.brake = .6
	var at := fposmod(sim.phase[i]+sim.elapsed*sim.pace[i],lane.length)
	var home := sim.road_pose(s,i,at)
	var pos: Vector2 = s.flat(home.origin)
	var car := i<CARS
	var aim := sim.shoulder[i]
	var displacement := b.offset.move_toward(aim,dt*(1.12 if car else 1.54)) if b.recovery<=0 else b.offset
	displacement = (displacement+b.drift*dt).limit_length(.93 if car else 2.12)
	var target := home.translated(Vector3(displacement.x,0,displacement.y))
	if not b.active or target.origin.distance_squared_to(b.position)>maxf(2.,dt*dt*225.):
		b.retire()
		b.put(home)
		return
	var speed := sim.pace[i]
	var previous := b.position
	var hit := b.slide_to(target)
	b.velocity = ((b.position-previous)/dt).limit_length(16.)
	b.offset = s.flat(b.position)-pos
	if hit and speed>.01 and -home.basis.z.dot(hit.get_normal())>.035:
		contact(s,b,hit,home.basis.z,speed)
		b.brake = maxf(b.brake,.18)
	if b.brake>0. and speed>.0:
		# Freeze the continuous clock at this frame, not at the previous
		# five-Hz decision. Reverse the untravelled fraction on a blocked lane.
		var shortfall := clampf(-b.offset.dot(lane.direction(at)),0.,dt*speed)
		sim.phase[i] = fposmod(at-shortfall,lane.length)
		sim.pace[i] = 0.
		sim.locate(i)
		b.offset = s.flat(b.position-sim.road_pose(s,i,sim.phase[i]).origin)
	b.decay(dt)

func contact(s,b: Body,hit: KinematicCollision3D,axis: Vector3,speed: float):
	var other := hit.get_collider()
	var normal := hit.get_normal()
	var incoming := maxf(0.,-axis.dot(normal)*speed)
	var vehicle := b.kind==Body.CAR
	if vehicle:
		b.push(normal,incoming,true)
	if other is Body:
		other.push(-normal,incoming,vehicle)
	elif other is RigidBody3D:
		if not other.freeze and vehicle:
			var impulse := minf(incoming*.54,3.25)*minf(other.mass,60.)
			other.apply_central_impulse(-normal*impulse)
	elif vehicle and incoming>1.55:
		# Late crossing after the driver's last braking decision. Resolve
		# against the actual player, never the other job's invisible proxy.
		for p in 2:
			var unit = s.game.current(p)
			if unit.players[p]!=other or unit.seat[p] or unit.hit[p]>.0:
				continue
			unit.stumble(p)
			unit.impulses[p] = -normal*clampf(incoming*.72,1.8,5.6)+Vector3.UP*1.76

func paws(s,b: Body,i: int,dt: float):
	var a: Dictionary = s.pets.animals[i]
	var p: Vector2 = a.pos
	var extra: Vector3 = s.pets.jump(a.get("rise",0.))
	var target := Vector3(p.x,B.elevation(p)+.043,p.y)+extra
	if not b.active or target.distance_squared_to(b.position)>1.:
		b.retire()
		b.put(Transform3D(Basis.IDENTITY,target))
		return
	var pushed := p+b.drift*dt
	if not b.drift.is_zero_approx() and s.pets.clear_at(s,pushed):
		target = Vector3(pushed.x,B.elevation(pushed)+.043,pushed.y)+extra
	var hit := b.slide_to(Transform3D(Basis.IDENTITY,target))
	a.pos = s.flat(b.position-extra)
	if b.drift.length_squared()>.35:
		a.dir = b.drift.normalized()
		a.left = .76
	elif hit and a.pace>.1:
		var away: Vector2 = s.flat(hit.get_normal()).normalized()
		if not away.is_zero_approx() and a.dir.dot(away)<-.02:
			a.dir = away
			a.left = .85
			a.pace = 0.
	b.decay(dt)

func porch(s,b: Body,person,dt: float):
	var next: Vector3 = person.position
	if not b.active:
		b.put(Transform3D(Basis.IDENTITY,next))
		return
	if person==s.dealer:
		next = b.position.move_toward(person.origin,dt*.82)
	var shift: Vector3 = next-person.origin+Vector3(b.drift.x,0,b.drift.y)*dt
	# Stay inside the dialogue apron and the signed resident packet range.
	var edge := Vector3(1.85,0,.92) if person!=s.dealer else Vector3(.73,0,.39)
	next = person.origin+shift.clamp(-edge,edge)
	b.slide_to(Transform3D(Basis.IDENTITY,next))
	person.position = b.position
	if person==s.dealer:
		b.offset = s.flat(b.position-person.origin)
	b.decay(dt)

# Y carries the lane, Z the pets, and the town snapshot the residents.
# Only send deviations and balance on contact. End with an empty set to
# release the last offset. W is the existing ordered host-to-guest channel.
var serial := 0
var sending := false
var expiry := 0.

func packet(s) -> PackedByteArray:
	var rows := []
	var stops := []
	for i in users.size():
		var b := users[i]
		if not b.active: continue
		var d := b.offset
		if d.length_squared()<.0001 and b.lean.length_squared()<.0009:
			continue
		rows.append([i,roundi(d.x*100),roundi(d.y*100),roundi(b.lean.x*100),roundi(b.lean.y*100)])
		if i<CARS and b.brake>0. and s.traffic.pace[i]==0.:
			if stops.is_empty(): stops.append(s.traffic.serial)
			stops.append(i)
			stops.append(floori(s.traffic.phase[i]*1000.))
	if rows.is_empty() and not sending:
		return PackedByteArray()
	sending = not rows.is_empty()
	serial += 1
	var event := {"type":"contacts","round":s.game.round_id,"seq":serial,"rows":rows}
	if not stops.is_empty(): event.stops = stops
	return JSON.stringify(event).to_utf8_buffer()

# Optional [lane serial, car id, lane millimetres, ...]. An invalid final
# stop must not commit earlier positions, lean or either channel's serial.
func valid_stops(s,rows: Array,stops: Array) -> bool:
	if s.traffic.paths.size()!=N or stops.size()<3 or stops.size()>1+2*CARS or stops.size()%2==0: return false
	for value in stops:
		if not value is float or value<0. or value>4294967295. or value!=floorf(value): return false
	var prev := -1
	var k := 0
	for j in range(1,stops.size(),2):
		var i := int(stops[j])
		if i<=prev or i>=CARS or stops[j+1]>=s.traffic.paths[i].length*1000.: return false
		while k<rows.size() and rows[k][0]<i: k += 1
		if k==rows.size() or rows[k][0]!=i: return false
		prev = i
	return true

func receive(s,d: Dictionary) -> bool:
	if s.game.my!=1 or d.get("round")!=s.game.round_id or not d.get("seq") is float:
		return false
	if d.seq<=serial or d.seq>4294967295. or d.seq!=floorf(d.seq) or not d.get("rows") is Array or d.rows.size()>users.size():
		return false
	var prev := -1
	for row in d.rows:
		if not row is Array or row.size()!=5: return false
		for value in row:
			if not value is float or absf(value)>290. or value!=floorf(value): return false
		if row[0]<=prev or row[0]>=users.size() or absf(row[3])>100 or absf(row[4])>100:
			return false
		prev = int(row[0])
	if d.has("stops"):
		if not d.stops is Array or not valid_stops(s,d.rows,d.stops): return false
		for j in range(1,d.stops.size(),2):
			s.traffic.emergency(int(d.stops[0]),int(d.stops[j]),int(d.stops[j+1]))
	serial = int(d.seq)
	expiry = .5
	for b in users:
		b.offset = Vector2.ZERO
		b.lean = Vector2.ZERO
	for row in d.rows:
		var b := users[int(row[0])]
		b.offset = Vector2(row[1],row[2])*.01
		b.lean = Vector2(row[3],row[4])*.01
	return true

# Replicas only stop local motion preview at what the guest can see.
# They never solve impacts, move cargo, steer a vehicle or send impulses.
func preview(s,dt: float):
	if expiry>0.:
		expiry -= dt
		if expiry<=0.:
			for b in users:
				b.offset = Vector2.ZERO
				b.lean = Vector2.ZERO
	var viewer: Vector2 = s.pets.point(s,1)
	for i in users.size():
		var b := users[i]
		var node: Node3D
		if i<N:
			var model = s.traffic.visuals[i]
			if model: node = model.root
		elif i<residents:
			if i-N not in s.pets.carried:
				node = s.pets.animals[i-N].node
		elif i==users.size()-1:
			node = s.dealer
			node.position = s.dealer.origin+Vector3(b.offset.x,0,b.offset.y)
		else:
			node = s.residents[i-residents]
		if not node or not node.visible or viewer.distance_squared_to(s.flat(node.position))>48.*48.:
			b.retire()
			continue
		var pose := node.transform if i<CARS else Transform3D(Basis.IDENTITY,node.position)
		if not b.active or pose.origin.distance_squared_to(b.position)>1.:
			b.put(pose)
		else:
			b.transform = pose
