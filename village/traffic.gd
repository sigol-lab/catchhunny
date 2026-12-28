extends RefCounted
## Travellers have their own shapes, independent of the hire fleet and art.
## Five decisions per second, continuous drawing, host arbitration on both
## sides of the world. No scene references back to the town are retained.
const Routes = preload("res://village/traffic_routes.gd")
const Models = preload("res://village/passers.gd")
const B = Routes.B
const L = preload("res://village/layout.gd")
const R = L.Town.Roads
const STREETS := R.MERIDIANS+R.CENTRAL
const N := Routes.COUNT
const CARS := Routes.CARS
const STEP := .2
const RAIN_WALK := 1.12
const BYTES := 4+5*N
var paths: Array[Routes.Lane] = []
var phase := PackedFloat64Array()
var pace := PackedFloat32Array()
var centre := PackedVector2Array()
var forward := PackedVector2Array()
var visuals := []
var shown := PackedFloat64Array()
var sampled_at := PackedFloat64Array()
var pose_cache: Array[Transform3D] = []
var heading := PackedVector2Array()
var art: Models
var elapsed := 0.
var serial := 0
var received := false
# Only the car that braked gets a barrier. Do not throw away movement
# for the rest of the village if a lane report crosses the contact.
var brake_stamp := {}
var blockers := PackedVector3Array()
var shoo := PackedVector2Array()
var parallel := PackedVector2Array()
var vehicles := PackedVector2Array()
var shoulder := PackedVector2Array()
var parked := {}

func build():
	Routes.prepare()
	phase.resize(N)
	shown.resize(N)
	sampled_at.resize(N)
	sampled_at.fill(-INF)
	pose_cache.resize(N)
	heading.resize(N)
	centre.resize(N)
	forward.resize(N)
	shoulder.resize(N)
	pace = Routes.cruise.duplicate()
	visuals.resize(N)
	for i in N:
		paths.append(Routes.commutes.get(i,Routes.lanes[Routes.order[i]]))
		phase[i] = Routes.start[i]
		if paths[i].bay>=0.:
			phase[i] = paths[i].bay
			pace[i] = 0.
		shown[i] = phase[i]
		locate(i)

func locate(i: int):
	centre[i] = paths[i].sample(phase[i])
	forward[i] = paths[i].direction(phase[i])

func obstacle(body: Node3D,origin: Vector3,radius: float):
	# A detached tractor trailer is a standalone visual obstacle.
	if body is CollisionObject3D and not body.collision_layer: return
	var p := body.global_position-origin
	blockers.append(Vector3(p.x,p.z,radius))
	if radius>1.3:
		vehicles.append(Vector2(p.x,p.z))

func loads(bodies,origin: Vector3):
	for b in bodies:
		if not b.freeze and b.collision_layer:
			obstacle(b,origin,.64)

func work_traffic(unit,origin: Vector3):
	var groups := [unit.street()]
	if unit.street_plot and unit.field_job():
		groups.append(unit.site)
	for site in groups:
		for car in site.rigs:
			if not car.available: continue
			var n := blockers.size()
			obstacle(car,origin,1.65)
			if blockers.size()>n and absf(car.speed)<.28:
				# A narrow car across the sidewalk can block much more of it
				# than one parallel to it. Keep the projected chassis extent.
				var span: Vector3 = (car.global_basis.x.abs()*car.spec[0]+car.global_basis.z.abs()*car.spec[1])*.5
				parked[blockers[-1]] = Vector2(span.x,span.z)
			if car.trail:
				obstacle(car.trail,origin,1.79)
		loads(site.goods,origin)
	if unit.truck.visible:
		obstacle(unit.truck,origin,1.81)
	if unit.moving_job():
		loads(unit.loads,origin)
	elif unit.job==unit.Job.MOVE:
		obstacle(unit.sofa,origin,1.07)

func player_blocks(s):
	blockers.clear()
	var origin: Vector3 = s.scenery.global_position
	for pn in 2:
		var unit = s.game.current(pn)
		# The chassis below already covers occupied seats. Counting a driver
		# as a second car beside it can hold the through lane after its
		# centre has passed the crossing, depending on the steering side.
		if unit.seat[pn]: continue
		var p: Vector2 = s.flat(unit.players[pn].global_position-origin)
		blockers.append(Vector3(p.x,p.y,.55))
	# Secondary and on-site chassis share this World3D but not a local origin.
	vehicles.clear()
	parked.clear()
	work_traffic(s.game,origin)
	if s.game.roster.second:
		work_traffic(s.game.roster.second,origin)
	# Leave room for a wide cab straddling the centre line. Never turn
	# across the opposite lane. The body still sweeps against the shoulder.
	shoulder.fill(Vector2.ZERO)
	for i in CARS:
		var right := -forward[i].orthogonal()
		var width := 0.
		for pos in vehicles:
			var d := pos-centre[i]
			if d.length_squared()>21.*21.: continue
			var across := -d.dot(right)
			if across<.67 or across>2.95 or d.dot(forward[i])< -6.8: continue
			width = maxf(width,minf(.89,2.93-across))
		shoulder[i] = right*width
	for resident in s.residents:
		blockers.append(Vector3(resident.position.x,resident.position.z,.55))
	parallel.resize(s.pets.animals.size())
	parallel.fill(Vector2.ZERO)
	shoo.resize(s.pets.animals.size())
	shoo.fill(Vector2.ZERO)
	for k in s.pets.animals.size():
		if k in s.pets.carried:
			continue
		var p: Vector2 = s.pets.animals[k].pos
		var dog: bool = s.pets.species(k)==0
		blockers.append(Vector3(p.x,p.y,.43))
		for i in CARS:
			var d := p-centre[i]
			if d.length_squared()>112:
				continue
			var along := d.dot(forward[i])
			var side := d.dot(forward[i].orthogonal())
			# Dogs follow a passing car from the verge. No movement toward
			# the lane, and the original vehicle avoidance always takes priority.
			if dog and pace[i]>3.6 and along<-.6 and absf(side)>3.42 and absf(side)<6.72 and forward[i].dot(paths[i].direction(phase[i]+10.))>.98:
				parallel[k] = forward[i]
			if along>-.4 and absf(side)<2.4:
				# An animal beside a fence needs a forward escape route as
				# well as the normal pointing away from the road.
				shoo[k] = forward[i].orthogonal()*(1. if side>=0 else -1.)+forward[i]*.36

# The host alone schedules departures. Only lane metres and the existing
# quantized speed go over the wire. Guests deduce parked lamps from both.
var off_duty := 0

static func schedule(clock: float) -> int:
	var mask := 0
	var delta := 0.
	for i in Routes.STOPS:
		var t := clock-delta
		if not ((t>=180. and t<420.) or (t>=1470. and t<1710.)): mask |= 1<<i
		delta += 4.
	return mask

func in_bay(i: int) -> bool:
	return paths[i].bay>=0. and pace[i]<.01 and absf(phase[i]-paths[i].bay)<.09

func circulating() -> int:
	var count := CARS
	for i in Routes.STOPS:
		if in_bay(i): count -= 1
	return count

var road_factor := 1.
var foot_factor := 1.

static func pace_factor(clock: float,grip: float) -> float:
	var rush := (clock>=180 and clock<420) or (clock>=1470 and clock<1710)
	return (.78 if rush else .88 if clock>=1800 else 1.)*sqrt(grip)

func advance(s,dt: float):
	elapsed += dt
	while elapsed+.000001>=STEP:
		elapsed = maxf(0.,elapsed-STEP)
		serial = (serial+1)&0xffffffff
		var cal = s.game.calendar
		off_duty = schedule(cal.offset())
		road_factor = pace_factor(cal.offset(),cal.grip())
		foot_factor = .74 if cal.night() else RAIN_WALK if cal.grip()<.95 else 1.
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
			# A car parked clear of the through lane can't reserve its
			# departure in advance. Check both swept paths when it sets off.
			if ((off_duty&(1<<i)) and in_bay(i)) or ((off_duty&(1<<j)) and in_bay(j)): continue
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

# Plan a walk around a parked chassis on a straight stretch. Reserve the
# full width of the capsule and return gradually. Keep pedestrians off the
# through lanes. Moving traffic, walls and people still meet the real body.
func walk_past(i: int,delta: Vector2,extent: Vector2,along: float) -> bool:
	var axis := forward[i].abs()
	if maxf(axis.x,axis.y)<.999: return false
	var side := Vector2.DOWN if axis.x>.99 else Vector2.RIGHT
	var width := side.dot(extent)+.62
	var offset := delta.dot(side)
	if absf(offset)>=width: return true
	var length := axis.dot(extent)
	if along>length+3.5 or along< -length-1.4: return true
	var road := 8.
	for line in (R.CROSSINGS if side.y else STREETS):
		var dist: float = centre[i].dot(side)-line
		if absf(dist)<absf(road): road = dist
	if absf(road)<4.08 or absf(road)>6.9: return false
	var outward := signf(road)
	var shift := offset+outward*width
	if absf(road)+offset*outward-width>=4.08 and offset*outward>.04:
		shift = offset-outward*width
	var last := shoulder[i].dot(side)
	if absf(shift)>2.08 or last*shift<0.: return false
	if absf(shift)>absf(last): shoulder[i] = side*shift
	return true

func limit(i: int) -> float:
	var cap := Routes.cruise[i]*(road_factor if i<CARS else foot_factor)
	var car := i<CARS
	var dock := paths[i].bay
	if dock>=0.:
		var to_stop := dock-phase[i]
		if off_duty&(1<<i):
			if absf(to_stop)<.06: return 0.
			if to_stop>0. and to_stop<26.:
				cap = minf(cap,minf(sqrt(5.74*to_stop),to_stop/STEP))
		if absf(to_stop)<18.: cap = minf(cap,5.25)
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
		if not car and obj.z>1.3 and d.length_squared()<60. and parked.has(obj):
			if walk_past(i,d,parked[obj],d.dot(facing)): continue
		if d.length_squared()>reach2:
			continue
		var along := d.dot(facing)
		var gap := absf(d.cross(facing))
		if along<=0. or gap>width+obj.z+.24:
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

# Contact packets arrive independently of the five-Hz traffic reports.
# The same lane serial may still describe the instant before the impact.
func emergency(n: int,i: int,mm: int):
	if received and ((n-serial)&0xffffffff)>=0x80000000: return
	if brake_stamp.has(i) and ((n-int(brake_stamp[i]))&0xffffffff)>=0x80000000: return
	brake_stamp[i] = n
	phase[i] = float(mm)*.001
	pace[i] = 0.
	if not received: shown[i] = phase[i]
	locate(i)

func receive(data: PackedByteArray) -> bool:
	if data.size()!=BYTES or paths.size()!=N:
		return false
	var n := data.decode_u32(0)
	var delta := (n-serial)&0xffffffff
	if received and (delta==0 or delta>=0x80000000):
		return false
	# Validate all records before modifying any state.
	for i in N:
		# Rain speeds up pedestrians. A single brisk walker must never
		# freeze all 48 travellers on guests with a slightly older clock.
		var factor := 1. if i<CARS else RAIN_WALK
		if data.decode_u32(4+5*i)>=paths[i].length*1000. or data[8+5*i]>roundi(Routes.cruise[i]*20.*factor):
			return false
	var held := not brake_stamp.is_empty()
	for i in N:
		if held and brake_stamp.has(i):
			var after := (n-int(brake_stamp[i]))&0xffffffff
			if after==0 or after>=0x80000000: continue
			brake_stamp.erase(i)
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
	for line in (R.CROSSINGS if across else STREETS):
		var gap: float = normal.dot(p)-line
		if absf(gap)<6.7 and absf(gap)>3.7:
			var safe := 3.69 if line in R.CENTRAL or line in L.Town.BRIDGES else 4.68
			return p-normal*signf(gap)*maxf(0.,absf(gap)-safe)*amount
	return p

# Host contacts and rendering usually ask for the exact same lane pose.
# Only share the road transform. Drift and guest corrections are per frame.
# A walker can have new scenery to skirt even when stopped on the spot.
func road_pose(s,i: int,at: float) -> Transform3D:
	if sampled_at[i]==at and (i<CARS or s.game.village.index.cells.is_empty()):
		return pose_cache[i]
	var path := paths[i]
	var p := path.sample(at)
	var axis := path.direction(at)
	var yaw := atan2(axis.x,axis.y)
	if i>=CARS:
		p = skirt(s.game.village.index,p,axis)
	heading[i] = axis
	sampled_at[i] = at if i<CARS or s.game.village.index.cells.is_empty() else -INF
	if path.rural:
		pose_cache[i] = B.ground_pose(p,yaw).translated(Vector3.UP*.033)
	else:
		pose_cache[i] = Transform3D(Basis(Vector3.UP,yaw),Vector3(p.x,.025,p.y))
	return pose_cache[i]

func make_visual(s,i: int):
	if not art:
		art = Models.new()
		art.init(s.game)
	visuals[i] = art.roadster(s.game,s.scenery,i) if i<CARS else {"root":art.pedestrian(s,i-CARS)}

# A guest reconnecting at home does not get traffic until walking outside.
# Prepare the nearby meshes behind the connection panel. Don't advance the
# clock, expose guessed positions or create a second set of contact bodies.
func prepare_return(s):
	if not s.art.collection.enabled or received or paths.size()!=N: return
	var viewer: Vector2 = s.pets.point(s,s.game.my)
	var pref = s.pets.settings
	var cars: float = pref.CARS[pref.distance] if pref else 220.
	var people: float = pref.PEOPLE[pref.distance] if pref else 80.
	for i in N:
		if visuals[i] or viewer.distance_squared_to(centre[i])>(cars*cars if i<CARS else people*people): continue
		make_visual(s,i)
		visuals[i].root.hide()

func draw(s,dt: float):
	var g = s.game
	var guest: bool = g.my==1 and not g.solo
	if guest:
		if not received:
			return
		elapsed = minf(elapsed+dt,.36)
	var viewer: Vector2 = s.pets.point(s,g.my)
	var pref = s.pets.settings
	var car_view: float = pref.CARS[pref.distance] if pref else 220.
	var walker_view: float = pref.PEOPLE[pref.distance] if pref else 80.
	var wheel: float = [43.,70.,96.][pref.detail] if pref else 70.
	var t: float = g.calendar.seconds
	var night: bool = g.calendar.darkness()>.33
	for i in N:
		var gap := viewer.distance_squared_to(centre[i])
		var car := i<CARS
		if gap>(car_view*car_view if car else walker_view*walker_view):
			if visuals[i] and visuals[i].root.visible:
				visuals[i].root.hide()
			continue
		var path := paths[i]
		var at := fposmod(phase[i]+elapsed*pace[i],path.length)
		if not visuals[i]:
			make_visual(s,i)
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
		var b = s.contacts.users[i]
		var pose := road_pose(s,i,at)
		if car and model.get("lane_at",-1.)!=at:
			model.lane_at = at
			model.bend = -heading[i].cross(path.direction(at+6.4))
		var shift: Vector2 = b.offset
		if guest and not car:
			# The 5 Hz path is already smoothed along the street. Ease the
			# 10 Hz side steps too, keeping fresh impacts and big jumps direct.
			var prior: Vector2 = model.get("side_step",shift)
			if node.visible and b.lean.length_squared()<.0001 and prior.distance_squared_to(shift)<.16:
				shift = prior.lerp(shift,1.-exp(-23.*dt))
			model.side_step = shift
		pose.origin += Vector3(shift.x,0,shift.y)
		if not node.visible: node.show()
		if not car: pose = pose.scaled_local(Vector3.ONE*Models.walker_scale(i-CARS))
		if node.transform!=pose: node.transform = pose
		if car:
			var bend: float = model.bend
			var parked_here := in_bay(i)
			var tilt: Vector2 = b.lean.rotated(node.rotation.y) if b.lean!=Vector2.ZERO else Vector2.ZERO
			art.running(g,model,at,pace[i],.0 if parked_here else bend,not parked_here and pace[i]<Routes.cruise[i]*.69,t,night and not parked_here,gap<wheel*wheel,tilt)
		else:
			node.stroll_by(t,dt,pace[i],sqrt(gap),at)
			node.sway(b.lean)
