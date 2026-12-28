extends RefCounted
## Permanent map coordinates. Keep phase in metres, including through a shift of
## the active job origin. Only the host changes a traveller's speed or route.
const B = preload("res://village/backroads.gd")
const CARS := 28
const PEOPLE := 20
const COUNT := CARS+PEOPLE
const ROAD_OFFSET := 2.24
const TRAIL_OFFSET := 1.67

class Lane:
	var points := PackedVector2Array()
	var knots := PackedFloat32Array([0.0])
	var length := 0.0
	var walk := false
	var rural := false
	var bay := -1.0

	func push(p: Vector2):
		if points:
			var gap := points[-1].distance_to(p)
			if gap<.001:
				return
			length += gap
			knots.append(length)
		points.append(p)

	func sample(at: float) -> Vector2:
		at = fposmod(at,length)
		var i := clampi(knots.bsearch(at),1,points.size()-1)
		return points[i-1].lerp(points[i],(at-knots[i-1])/(knots[i]-knots[i-1]))

	func direction(at: float) -> Vector2:
		var span := 2.65 if rural else (.39 if walk else .97)
		return (sample(at+span)-sample(at-span)).normalized()

	func closest(p: Vector2) -> float:
		var best := INF
		var phase := 0.
		for j in range(1,points.size()):
			var near := Geometry2D.get_closest_point_to_segment(p,points[j-1],points[j])
			var d := near.distance_squared_to(p)
			if best>d:
				best = d
				phase = knots[j-1]+near.distance_to(points[j-1])
		return fposmod(phase,length)

static var lanes: Array[Lane] = []
static var order := PackedInt32Array()
static var start := PackedFloat32Array()
static var cruise := PackedFloat32Array()

static func assign(lane: Lane,num: int,anchor: Vector2,speed: float):
	var idx := lanes.size()
	lanes.append(lane)
	var phase := lane.closest(anchor)
	for j in num:
		order.append(idx)
		start.append(fposmod(phase+j*lane.length/num,lane.length))
		cruise.append(speed*(1.0+float((idx+j*11)%5-2)*.027))

# Rounded bends connect parallel lanes with continuous tangents. The right
# lane is on the inside going clockwise (eastbound traffic is south of the dash).
static func block(left: float,top: float,right: float,bottom: float,clockwise: bool,num: int,anchor: Vector2,speed: float):
	var trim := ROAD_OFFSET if clockwise else -ROAD_OFFSET
	# The rear of the home office projects onto the shoulder at the plaza.
	var market := left==-20 and top==-12
	var radius := 5.32 if market else 8.45-trim
	var lane := rectangle(left+trim,top+(1.72 if market else trim),right-trim,bottom-trim,radius,clockwise)
	assign(lane,num,anchor,speed)

static func rectangle(left: float,top: float,right: float,bottom: float,radius: float,clockwise: bool) -> Lane:
	var lane := Lane.new()
	var pivots := [Vector2(right-radius,top+radius),Vector2(right-radius,bottom-radius),Vector2(left+radius,bottom-radius),Vector2(left+radius,top+radius)]
	var turns := PackedVector2Array()
	for j in 4:
		for n in 11:
			turns.append(pivots[j]+Vector2.UP.rotated(PI*.5*(j+n*.1))*radius)
	if not clockwise:
		turns.reverse()
	for v in turns:
		lane.push(v)
	lane.push(turns[0])
	return lane

static func country(clockwise: bool,num: int,anchor: Vector2):
	var path: PackedVector2Array = B.roads[0].duplicate()
	path.resize(path.size()-1)
	if not clockwise:
		path.reverse()
	var loop := Lane.new()
	loop.rural = true
	for i in path.size():
		var tangent := (path[(i+1)%path.size()]-path[i-1]).normalized()
		loop.push(path[i]-tangent.orthogonal()*TRAIL_OFFSET)
	loop.push(loop.points[0])
	assign(loop,num,anchor,9.8)

static func foot(left: float,top: float,right: float,bottom: float,clockwise: bool,num: int,anchor: Vector2):
	var lane := rectangle(left,top,right,bottom,1.63,clockwise)
	if left<54 and right>70:
		var bridge := Lane.new()
		for i in lane.points.size():
			var p := lane.points[i]
			if i and minf(p.x,lane.points[i-1].x)<54 and maxf(p.x,lane.points[i-1].x)>70:
				var z := -101.95 if is_equal_approx(p.y,top) else -16.05
				var side := signf(p.x-lane.points[i-1].x)
				for gap in [-14.,-10.,10.,14.]:
					bridge.push(Vector2(62.+gap*side,z if absf(gap)<=10 else p.y))
			bridge.push(p)
		lane = bridge
	lane.walk = true
	assign(lane,num,anchor,1.17+float(lanes.size()%4)*.11)

# Four real commuters leave a lay-by at different times and drive back
# there after the rush. The bypass joins on a straight, outside crossings.
# Other road users keep their original route, phase, identity and seed.
const STOPS := {5:Vector2(-73.,-106.),8:Vector2(-195.,26.),11:Vector2(125.,168.),15:Vector2(-69.,-186.)}
static var commutes := {}

static func commuter(original: Lane,at: Vector2) -> Lane:
	var road := Lane.new()
	var station := original.closest(at)
	var p := original.sample(station)
	var axis := original.direction(station)
	var side := -axis.orthogonal()*2.49
	var i := original.knots.bsearch(station)
	assert(station-original.knots[i-1]>16. and original.knots[i]-station>16.)
	for j in original.points.size():
		if j==i:
			for m in range(-15,16):
				var offset := 1.-smoothstep(3.,15.,absf(m))
				road.push(p+axis*m+side*offset)
				if m==0: road.bay = road.length
		road.push(original.points[j])
	return road

static func prepare():
	if lanes:
		return
	B.prepare()
	# Market, post office, the inn and the ferry district.
	block(-20,-12,100,86,true,4,Vector2(-9,-10),6.55)
	block(-124,-106,100,-12,true,4,Vector2(24,-14),7.3)
	block(-195,-12,-20,86,true,3,Vector2(-81,-10),7.12)
	block(100,-106,195,168,false,3,Vector2(98,43),7.5)
	# Long routes link the outer work sites and both sides of the river.
	block(-195,-186,195,168,false,3,Vector2(-197,7),8.35)
	block(-670,-450,-195,440,true,2,Vector2(-394,-448),9.77)
	block(195,-450,670,440,true,2,Vector2(668,-135),9.25)
	block(-670,-12,670,440,false,3,Vector2(344,-14),8.86)
	country(true,2,Vector2(-914,-1145))
	country(false,2,Vector2(1400,883))
	assert(order.size()==CARS)
	for id in STOPS: commutes[id] = commuter(lanes[order[id]],STOPS[id])
	# Follow the shoulders and the existing zebra stripes at z -7, -111, 91.
	# Narrow to 4.05 m off the centre on the timber bridges, inside their rails.
	foot(-118.83,-7,-25.15,80.87,true,3,Vector2(-30,-7))
	foot(-2.699,-7.05,2.699,-.27,false,1,Vector2(-1,-.27))
	foot(-14.86,-100.85,94.85,-17.14,false,3,Vector2(14,-17))
	foot(-189,-111,-25.15,-17.18,true,2,Vector2(-27,-38))
	foot(73.51,-7,152.86,91,false,3,Vector2(94,-7))
	foot(105.14,-100.86,189,-17.14,true,2,Vector2(110,-17))
	foot(-388.8,-179.8,-201.2,-18.2,false,2,Vector2(-246,-18))
	foot(201.2,-5.8,388.8,161.8,true,2,Vector2(320,-6))
	foot(-388.8,174.2,-201.2,433.8,true,2,Vector2(-343,174))
	assert(order.size()==COUNT)
