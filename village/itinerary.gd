extends RefCounted
## Shared geometry for the folded road map and the next turn. Endpoints are
## projected onto actual street segments, including all river crossings.
const R = preload("res://village/addresses.gd")
const Fuel = preload("res://village/fuel.gd")
const D = preload("res://village/directory.gd")
var walk := preload("res://village/footpath.gd").new()
var on_foot := false
var streets := AStar2D.new()
var nodes := {}
var links := []
# The island roads and their insertion order are fixed. This lookup table
# contains numbers only. Both map instances can share it across lot changes.
const ROAD_TILE := 192.
const LOOK := 200.
static var road_tiles := {}
var route := PackedVector2Array()
var last_start := Vector2.INF
var destination := Vector2.INF
var remaining := 0.0
var caption := ""
var step := Vector2.ZERO

func _init():
	var lanes: Array = R.MERIDIANS+R.CENTRAL
	lanes.sort()
	var north := {}
	for z in R.CROSSINGS:
		var west := -1
		for x in lanes:
			if not R.connects(x,z) or (z in R.LINKS and absi(x)>195):
				continue
			var p := Vector2(x,z)
			var id := nodes.size()
			nodes[p] = id
			streets.add_point(id,p)
			if north.has(x):
				join(north[x],id)
			if west>=0:
				join(west,id)
			west = id
			north[x] = id

	R.Coast.prepare()
	for road in R.Coast.roads+R.Coast.Country.roads:
		var from := -1
		for p in road:
			if not nodes.has(p):
				var id := nodes.size()
				nodes[p] = id
				streets.add_point(id,p)
			if from>=0:
				join(from,nodes[p])
			from = nodes[p]

	if road_tiles.is_empty():
		for part in links:
			var a: Vector2 = part[2]
			var b: Vector2 = part[3]
			var area := Rect2(a,b-a).abs().grow(LOOK+.01)
			var lo := Vector2i((area.position/ROAD_TILE).floor())
			var hi := Vector2i((area.end/ROAD_TILE).floor())
			for x in range(lo.x,hi.x+1):
				for z in range(lo.y,hi.y+1):
					var tile := Vector2i(x,z)
					if not road_tiles.has(tile): road_tiles[tile] = []
					road_tiles[tile].append(part)

func join(a: int,b: int):
	streets.connect_points(a,b)
	links.append([a,b,streets.get_point_position(a),streets.get_point_position(b)])

func nearby_links(p: Vector2) -> Array:
	return road_tiles.get(Vector2i((p/ROAD_TILE).floor()),[])

func anchor(p: Vector2) -> Array:
	var chosen := nearest(p,nearby_links(p))
	if not chosen.is_empty() and p.distance_squared_to(chosen[2])<=LOOK*LOOK:
		return chosen
	# Keep exact projection and bridge rules in remote areas between roads.
	return nearest(p,links)

static func nearest(p: Vector2,segments: Array) -> Array:
	var best := INF
	var chosen := []
	for part in segments:
		var q := Geometry2D.get_closest_point_to_segment(p,part[2],part[3])
		# A player one step from a bank must still use a bridge.
		if absf(p.y)<590 and ((q.x>70 and p.x<54) or (q.x<54 and p.x>70)):
			continue
		var d := p.distance_squared_to(q)
		if d<best:
			best = d
			chosen = [part[0],part[1],q]
	return chosen

func append_point(path: PackedVector2Array,p: Vector2):
	if not path.is_empty() and path[-1].is_equal_approx(p):
		return
	if path.size()>1:
		var a := path[-2].direction_to(path[-1])
		var b := path[-1].direction_to(p)
		if a.dot(b)>0.999:
			path[-1] = p
			return
	path.append(p)

func trace(a: Vector2,b: Vector2,front:=Vector2.INF) -> PackedVector2Array:
	var points := PackedVector2Array([a])
	if a.distance_to(b)<17.2 and not (minf(a.x,b.x)<54 and maxf(a.x,b.x)>70):
		append_point(points,b)
		return points
	var start := anchor(a)
	var finish := anchor(front if front.is_finite() else b)
	var n := nodes.size()
	for edge in [start,finish]:
		var id := streets.get_point_count()
		streets.add_point(id,edge[2])
		streets.connect_points(edge[0],id)
		streets.connect_points(edge[1],id)
	if start[0]==finish[0] and start[1]==finish[1]:
		streets.connect_points(n,n+1)
	var path := streets.get_point_path(n,n+1)
	streets.remove_point(n+1)
	streets.remove_point(n)
	for p in path:
		append_point(points,p)
	append_point(points,b)
	return points

func update(s,pn: int):
	var p: Vector2 = s.map_point(s.here(pn))
	var pickup: bool = s.needs_pickup(pn) and (s.hand[pn]>=s.FIRST_KIT or s.close_to_counter(pn))
	var manual: bool = s.goal.is_finite()
	var target: Vector2
	var front := Vector2.INF
	var station := []
	var lot_entry := false
	var variant := []
	if not manual and s.ticket>=0:
		var world = s.game.hub if s.game.hub else s.game
		if world.life and world.life.bound: variant = world.life.routes.navigation(s,pn)
	if manual:
		target = s.flat(s.goal)
		caption = R.Coast.stop_name(target)
		if caption.is_empty():
			caption = "차량 딜러 토크" if target.is_equal_approx(s.Fleet.ENTRY) else "내 표시"
		for id in R.LOTS:
			if target.is_equal_approx(R.gate(id)+Vector2.DOWN*R.BAY):
				front = R.road(id)
				lot_entry = true
				caption = "%02d번지"%(id+1)
				break
		for pump in Fuel.list(s.game):
			if Fuel.contains(pump,target):
				station = pump
				caption = pump[2]
				break
		if target.is_equal_approx(s.art.belt.depot_at):
			front = Vector2(target.x,-12 if target==R.OFFICE else 168)
			caption = "출동 창고"
	elif not variant.is_empty():
		target = variant[0]
		caption = variant[1]
		front = variant[2]
	elif s.ticket<0 or (s.game.at_site(pn) and not pickup):
		route.clear()
		destination = Vector2.INF
		caption = ""
		step = p
		remaining = 0.
		return
	elif pickup:
		target = s.art.belt.depot_at
		caption = "출동 창고"
		for k in s.kits().size():
			var j: int = s.FIRST_KIT+k
			if s.travelled(k) and s.parked_at_gate(k) and s.distance(s.goods[j].position,s.check_in())<22:
				continue
			if s.state[j]==s.LOOSE and not s.hand.has(j) and s.distance(s.goods[j].position,s.counter())>16:
				target = s.map_point(s.goods[j].position)
				caption = s.kits()[k]
				break
		if target==s.art.belt.depot_at:
			front = Vector2(target.x,-12 if target==R.OFFICE else 168)
			var held: int = s.hand[pn]-s.FIRST_KIT
			# Point a courier carrying a case to the nearest matching vehicle.
			if held>=0:
				var best := 16.0
				for r in s.rigs:
					var body: Node3D = s.road_body(r)
					var gap: float = s.distance(s.here(pn),body.position)
					if gap<best and s.fits(held,r) and s.distance(body.position,s.depot_point())<14:
						best = gap
						target = s.map_point(body.position)
						front = Vector2.INF
						caption = r.NAMES[r.kind]
	elif s.game.seat[pn] and absf(p.x-R.gate(s.job_id()).x)<8.5 and absf(p.y-R.gate(s.job_id()).y)<10.:
		# Once in the driveway, the parking bay is already behind the cab.
		# Keep pointing at the entrance until the active boundary is crossed.
		target = R.gate(s.job_id())
		caption = "현장 입구"
	elif not s.game.seat[pn] and p.distance_to(s.map_point(s.check_in()))<26 and (p.y>=R.gate(s.job_id()).y+2.5 or absf(p.x-R.gate(s.job_id()).x)<7.):
		# After parking each player has their own last stretch on foot.
		target = s.map_point(s.check_in())
		caption = "현장 입구"
	else:
		target = R.gate(s.job_id())+Vector2.DOWN*R.BAY
		front = R.road(s.job_id())
		lot_entry = true
		caption = "현장 입구"
	var walking: bool = not s.game.seat[pn]
	if destination!=target or walking!=on_foot or p.distance_to(last_start)>1.8 or route.is_empty():
		on_foot = walking
		destination = target
		last_start = p
		if not station.is_empty():
			route = Fuel.drive_path(self,p,station,target)
		elif walking and p.distance_to(target)<52 and (not lot_entry or p.y>=target.y-7.) and (maxf(p.x,target.x)<54 or minf(p.x,target.x)>70):
			route = PackedVector2Array([p,target])
		else:
			route = trace(p,target,front)
		if walking: route = walk.approach(s,route)
	# Consume a corner once. With a short threshold the unmodified route
	# would immediately point backwards between two position refreshes.
	if walking:
		while route.size()>2 and p.distance_to(route[1])<=.42:
			route.remove_at(1)
			route[0] = p
	remaining = 0
	step = target
	var seen := false
	for i in range(1,route.size()):
		if not seen and p.distance_to(route[i])>(.42 if walking else 5.6):
			step = route[i]
			seen = true
		remaining += (p if i==1 else route[i-1]).distance_to(route[i])
	if route.size()==1:
		remaining = p.distance_to(target)
