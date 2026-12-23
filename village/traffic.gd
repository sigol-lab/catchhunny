extends RefCounted
## Background actors do not consume a machine, save slot or physics body.
## Five decisions per second, continuous drawing, host arbitration on both
## sides of the world. No scene references back to the town are retained.
const Routes = preload("res://village/traffic_routes.gd")
const Models = preload("res://village/passers.gd")
const B = Routes.B
const L = preload("res://village/layout.gd")
const R = L.Town.Roads
const N := Routes.COUNT
const CARS := Routes.CARS
const STEP := .2
const BYTES := 4+5*N
var paths: Array[Routes.Lane] = []
var phase := PackedFloat64Array()
var pace := PackedFloat32Array()
var centre := PackedVector2Array()
var forward := PackedVector2Array()
var visuals := []
var shown := PackedFloat64Array()
var art: Models
var elapsed := 0.
var serial := 0
var received := false
var blockers := PackedVector3Array()
var shoo := PackedVector2Array()

func build():
	Routes.prepare()
	phase.resize(N)
	shown.resize(N)
	centre.resize(N)
	forward.resize(N)
	pace = Routes.cruise.duplicate()
	visuals.resize(N)
	for i in N:
		paths.append(Routes.lanes[Routes.order[i]])
		phase[i] = Routes.start[i]
		shown[i] = phase[i]
		locate(i)

func locate(i: int):
	centre[i] = paths[i].sample(phase[i])
	forward[i] = paths[i].direction(phase[i])

func player_blocks(s):
	blockers.clear()
	var origin: Vector3 = s.scenery.global_position
	for pn in 2:
		var unit = s.game.current(pn)
		var p: Vector2 = s.flat(unit.players[pn].global_position-origin)
		blockers.append(Vector3(p.x,p.y,1.51 if unit.seat[pn] else .55))
	for car in s.rigs:
		if car.available:
			var p: Vector2 = s.flat(car.global_position-origin)
			blockers.append(Vector3(p.x,p.y,1.65))
			if car.trail:
				p = s.flat(car.trail.global_position-origin)
				blockers.append(Vector3(p.x,p.y,1.79))
	if s.game.truck.visible:
		var truck: Vector2 = s.flat(s.game.truck.global_position-origin)
		blockers.append(Vector3(truck.x,truck.y,1.81))
	shoo.resize(s.pets.animals.size())
	shoo.fill(Vector2.ZERO)
	for k in s.pets.animals.size():
		if k in s.pets.carried:
			continue
		var p: Vector2 = s.pets.animals[k].pos
		blockers.append(Vector3(p.x,p.y,.43))
		for i in CARS:
			var d := p-centre[i]
			if d.length_squared()>112:
				continue
			var along := d.dot(forward[i])
			var side := d.dot(forward[i].orthogonal())
			if along>-.4 and absf(side)<2.4:
				shoo[k] = forward[i].orthogonal()*(1. if side>=0 else -1.)

func advance(s,dt: float):
	elapsed += dt
	while elapsed+.000001>=STEP:
		elapsed = maxf(0.,elapsed-STEP)
		serial = (serial+1)&0xffffffff
		player_blocks(s)
		step()

func step():
	for i in N:
		if pace[i]>.001:
			phase[i] = fposmod(phase[i]+pace[i]*STEP,paths[i].length)
			locate(i)
	var next := pace.duplicate()
	for i in N:
		var target := limit(i)
		next[i] = minf(target,pace[i]+STEP*(2.44 if i<CARS else 1.88))
	reserve_turns(next)
	pace = next

# Reserve the first common part of two approaches, including bends and merges.
# Look ahead along the actual lanes. Opposing traffic in its own lane keeps
# moving. The closer car proceeds first and the other brakes before the join.
func reserve_turns(next: PackedFloat32Array):
	var approach := {}
	for i in CARS:
		for j in range(i+1,CARS):
			if paths[i]==paths[j] or centre[i].distance_squared_to(centre[j])>34.*34.:
				continue
			for slot in [i,j]:
				if slot not in approach:
					var line := PackedVector2Array()
					for k in 15:
						line.append(paths[slot].sample(phase[slot]+k*1.85))
					approach[slot] = line
			var a: PackedVector2Array = approach[i]
			var b: PackedVector2Array = approach[j]
			var best := 30
			var who := -1
			var gap := 0.
			for u in a.size():
				if u>=best:
					break
				for v in mini(b.size(),best-u):
					if a[u].distance_squared_to(b[v])<2.88*2.88:
						best = u+v
						who = j if u<=v else i
						gap = maxi(u,v)*1.85-4.32
						break
			if who>=0:
				next[who] = minf(next[who],0. if gap<=.08 else minf(gap/STEP,sqrt(7.08*gap)))

func limit(i: int) -> float:
	var cap := Routes.cruise[i]
	var car := i<CARS
	var facing := forward[i]
	var place := centre[i]
	var nose := 2.29 if car else .52
	var width := 1.12 if car else .51
	var reach := 22. if car else 4.7
	var decel := 3.54 if car else 1.72
	var reach2 := reach*reach
	var path := paths[i]
	if car and not path.rural:
		var turn := facing.dot(path.direction(phase[i]+6.))
		if turn<.959:
			cap = minf(cap,4.14+maxf(0.,turn-.56)*4.5)
	for obj in blockers:
		var d := Vector2(obj.x,obj.y)-place
		if d.length_squared()>reach2:
			continue
		var along := d.dot(facing)
		var gap := absf(d.cross(facing))
		if along<-.1 or gap>width+obj.z+.24:
			continue
		# Avoid braking for somebody safely beyond a bend or in a side road.
		if along>nose+2.75 and path.sample(phase[i]+along).distance_to(place+d)>width+obj.z+.93:
			continue
		var room := along-(nose+obj.z+.63+(.84 if obj.z>1.3 else 0.))
		if room<=.06:
			return 0.
		cap = minf(cap,minf(sqrt(2.*decel*room),room/STEP))
	for j in N:
		if i==j:
			continue
		var relative := centre[j]-place
		if relative.length_squared()>reach2:
			continue
		var ahead := relative.dot(facing)
		var side := absf(relative.cross(facing))
		var stream := facing.dot(forward[j])
		var other_car := j<CARS
		if car and other_car and paths[i]!=paths[j]:
			continue # Handled together by reserve_turns.
		if car and not other_car:
			# The pedestrian may be in the swept arc of the nose even when
			# neither current heading intersects. Yield before the whole bend.
			cap = minf(cap,crosswalk(i,j))
			continue
		if not car and other_car and pace[j]<.01:
			continue
		var length := 2.27 if other_car else .49
		var beam := 1.044 if other_car else .49
		# Vehicles following one another, including through the curved lane.
		if paths[i]==paths[j] or stream>.78:
			if paths[i]==paths[j]:
				ahead = fposmod(phase[j]-phase[i],path.length)
				if ahead>reach:
					continue
			elif ahead<.01 or side>width+beam:
				continue
			var room := ahead-(nose+length+.53)
			if room<=.03:
				return 0.
			cap = minf(cap,minf(sqrt(2.*decel*room),room/STEP)+pace[j]*.43)
			continue
		if absf(stream)>.78:
			continue
		# Predict the common point before entering an intersection. A traveller
		# already on it has right of way, then pedestrians, then the nearer car.
		var cross_dir := facing.cross(forward[j])
		var us := relative.cross(forward[j])/cross_dir
		var them := relative.cross(facing)/cross_dir
		var gate := nose+beam+.73
		var other_gate := length+width+.73
		if us<gate-.46 or us>reach or them < -other_gate or them>22.:
			continue
		if us>gate and path.sample(phase[i]+us).distance_to(place+facing*us)>2.12:
			continue
		if them>other_gate and paths[j].sample(phase[j]+them).distance_to(centre[j]+forward[j]*them)>2.12:
			continue
		var arrival := (us-gate)/maxf(pace[i],1.)
		var competing := (them-other_gate)/maxf(pace[j],1.)
		if them>=other_gate-.46:
			if car!=other_car:
				if not car or competing>arrival+1.12:
					continue
			elif arrival<competing-.12 or (absf(arrival-competing)<=.12 and i<j):
				continue
		var room := us-gate
		if room<.04:
			return 0.
		cap = minf(cap,minf(sqrt(2.*decel*room),room/STEP))
	return cap

func crosswalk(i: int,j: int) -> float:
	var path := paths[i]
	var speed := Routes.cruise[i]
	var horizon := maxf(pace[i],3.2)
	for k in 8:
		var t := k*.43
		var on_foot := paths[j].sample(phase[j]+t*pace[j])
		var d := (on_foot-centre[i]).dot(forward[i])
		if d < -1.0:
			continue
		var tangent := path.direction(phase[i]+d)
		var residual := on_foot-path.sample(phase[i]+d)
		d += residual.dot(tangent)
		if d<=0. or absf(residual.cross(tangent))>1.963:
			continue
		# Already past the crossing when they arrive.
		if t*horizon>d+3.45:
			continue
		var room := d-3.92
		if room<=.04:
			return 0.
		speed = minf(speed,minf(sqrt(7.08*room),room/STEP))
	return speed

# 244-byte independent datagram. The 1076-byte world snapshot remains unchanged.
# Millimetres fit even the 14 km loop. Speed is quantized in 5 cm/s increments.
func packet() -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(BYTES)
	data.encode_u32(0,serial)
	for i in N:
		data.encode_u32(4+5*i,floori(phase[i]*1000.))
		data[8+5*i] = roundi(pace[i]*20.)
	return data

func receive(data: PackedByteArray) -> bool:
	if data.size()!=BYTES or paths.size()!=N:
		return false
	var n := data.decode_u32(0)
	var delta := (n-serial)&0xffffffff
	if received and (delta==0 or delta>=0x80000000):
		return false
	# Validate all records before modifying any state.
	for i in N:
		if data.decode_u32(4+5*i)>=paths[i].length*1000. or data[8+5*i]>roundi(Routes.cruise[i]*20.):
			return false
	for i in N:
		phase[i] = data.decode_u32(4+5*i)*.001
		pace[i] = data[8+5*i]*.05
		if not received:
			shown[i] = phase[i]
		locate(i)
	serial = n
	received = true
	elapsed = 0.
	return true

# Players can landscape the verge, including an old walking path. Ease onto
# the protected road edge around solid additions. Painted tiles stay walkable.
func skirt(index: L,p: Vector2,axis: Vector2) -> Vector2:
	if index.cells.is_empty():
		return p
	var closest := 1.68
	for row in index.nearby(p):
		if L.C.DATA[row[L.KIND]][L.C.LAYER]<L.C.SOLID:
			continue
		var relative := (p-L.point(row)).rotated(L.yaw(row)).abs()-L.extent(row)
		closest = minf(closest,relative.max(Vector2.ZERO).length())
	if closest>=1.68:
		return p
	var amount := 1.-smoothstep(.51,1.68,closest)
	var across := absf(axis.x)>absf(axis.y)
	var normal := Vector2.DOWN if across else Vector2.RIGHT
	for line in (R.CROSSINGS if across else R.MERIDIANS+R.CENTRAL):
		var gap: float = normal.dot(p)-line
		if absf(gap)<6.7 and absf(gap)>3.7:
			var safe := 3.69 if line in R.CENTRAL or line in L.Town.BRIDGES else 4.68
			return p-normal*signf(gap)*maxf(0.,absf(gap)-safe)*amount
	return p

func draw(s,dt: float):
	var g = s.game
	var guest: bool = g.my==1
	if guest:
		if not received:
			return
		elapsed = minf(elapsed+dt,.36)
	var viewer: Vector2 = s.pets.point(s,g.my)
	var t: float = g.calendar.seconds
	var night: bool = g.calendar.darkness()>.33
	for i in N:
		var gap := viewer.distance_squared_to(centre[i])
		var car := i<CARS
		if gap>(48400. if car else 6400.):
			if visuals[i] and visuals[i].root.visible:
				visuals[i].root.hide()
			continue
		var path := paths[i]
		var at := fposmod(phase[i]+elapsed*pace[i],path.length)
		if not art:
			art = Models.new()
			art.init(g)
		if not visuals[i]:
			visuals[i] = art.roadster(g,s.scenery,i) if car else {"root":art.pedestrian(s,i-CARS)}
			shown[i] = at
		var model: Dictionary = visuals[i]
		var node: Node3D = model.root
		if guest and node.visible:
			# Correct along the lane, across the loop seam, without cutting a corner.
			var predicted := shown[i]+pace[i]*dt
			var error := wrapf(at-predicted,-path.length*.5,path.length*.5)
			if absf(error)<4.1:
				at = fposmod(predicted+error*(1.-exp(-13.*dt)),path.length)
		shown[i] = at
		var p := path.sample(at)
		var axis := path.direction(at)
		var yaw := atan2(axis.x,axis.y)
		if not car:
			p = skirt(g.village.index,p,axis)
		node.show()
		if path.rural:
			node.transform = B.ground_pose(p,yaw)
			node.position.y += .033
		else:
			node.rotation.y = yaw
			node.position = Vector3(p.x,.025,p.y)
		if car:
			var bend := -axis.cross(path.direction(at+6.4))
			art.running(g,model,at,pace[i],bend,pace[i]<Routes.cruise[i]*.69,t,night,gap<4900)
		else:
			node.stroll_by(t,dt,pace[i],sqrt(gap),at)
