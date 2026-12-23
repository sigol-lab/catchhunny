extends RefCounted
## Pump centres in island coordinates. Navigation targets the open lane,
## never a pump, and uses the same bridge-aware network as a job delivery.
const Layout = preload("res://village/layout.gd")
const RATE := 0.010
const CUSTOM := 70
const Rural = preload("res://village/backroads.gd")
static var PUMPS := [
	[Vector2(-36,-38),"광장"],[Vector2(116,28),"강동"],
	[Vector2(-654,-395),"서쪽 고개"],[Vector2(-411,-84),"시장"],
	[Vector2(-654,246),"노을길"],[Vector2(-211,-365),"솔숲"],
	[Vector2(-211,240),"강둑"],[Vector2(179,-343),"목장"],
	[Vector2(411,317),"파도길"],[Vector2(654,108),"해안"],
	[Vector2(654,-128),"동쪽 항구"],[Vector2(411,-400),"풍차길"]]+Rural.STATIONS
var cached := {}
var revision := -1
var start := Vector2.INF
var map_ref

static func list(g) -> Array:
	var pumps := []
	for site in PUMPS:
		pumps.append([site[0],0.0,site[1]+" 주유소",false])
	for row in g.village.layout.rows:
		if row[Layout.KIND]==CUSTOM and row[Layout.OUT]:
			pumps.append([Layout.point(row),Layout.yaw(row),"셀프 주유소",true])
	return pumps

static func curb(centre: Vector2) -> int:
	for place in Rural.STATIONS:
		if centre==place[0]:
			return roundi(centre.x)-16
	for x in Layout.Town.Roads.MERIDIANS+Layout.Town.AVENUES:
		if absf(x-centre.x)==16.0:
			return x
	return roundi(centre.x)

static func approach(s: Array,p: Vector2) -> Vector2:
	var offset := Vector2.RIGHT.rotated(-s[1])*(2.02 if s[3] else 3.38)
	var side := 1 if (p-s[0]).dot(offset)>=0 else -1
	if not s[3] and p.distance_to(s[0])>15.0:
		side = signi(curb(s[0])-roundi(s[0].x))
	return s[0]+offset*side

static func drive_path(roads,p: Vector2,s: Array,to: Vector2) -> PackedVector2Array:
	# Approach the island parallel to its pumps. A line from the nearest
	# road directly into the bay would end nose-first against a pump.
	var relative: Vector2 = (p-s[0]).rotated(s[1])
	var lane: Vector2 = (to-s[0]).rotated(s[1])
	if absf(relative.y)<16.0 and absf(relative.x-lane.x)<1.7 and relative.x*lane.x>0:
		return PackedVector2Array([p,to])
	var best := INF
	var chosen := PackedVector2Array()
	for side in [-1,1]:
		var gate: Vector2 = to+Vector2.DOWN.rotated(-s[1])*side*(5.4 if s[3] else 9.95)
		var front := Vector2.INF if s[3] else Vector2(curb(s[0]),gate.y)
		var candidate: PackedVector2Array = roads.trace(p,gate,front)
		if s[0]==PUMPS[0][0] and not s[3] and side==1:
			# There is also a straight entrance from the plaza road.
			var south: PackedVector2Array = roads.trace(p,gate,Vector2(to.x,-12))
			if distance(south)<distance(candidate):
				candidate = south
		roads.append_point(candidate,to)
		var metres := distance(candidate)
		if metres<best:
			best = metres
			chosen = candidate
	return chosen

static func contains(s: Array,p: Vector2) -> bool:
	var local: Vector2 = (p-s[0]).rotated(s[1]).abs()
	return local.x<=(4.45 if s[3] else 5.8) and local.y<=(3.74 if s[3] else 5.26)

static func distance(path: PackedVector2Array) -> float:
	var metres := 0.0
	for j in range(1,path.size()):
		metres += path[j-1].distance_to(path[j])
	return metres

static func nearest(g,p: Vector2) -> Dictionary:
	var street = g.street()
	if not street:
		# Closed training yards have no road to the island. Limit recovery
		# to a single short manoeuvre, even for a stranded practice vehicle.
		return {"here":false,"point":Vector2.INF,"name":"연습장","metres":60.0,"goal":1.0}
	var best := INF
	var choice := {}
	var pumps := list(g)
	pumps.sort_custom(func(a,b): return p.distance_squared_to(a[0])<p.distance_squared_to(b[0]))
	for pump in pumps:
		if p.distance_to(pump[0])>best+7:
			break
		var here := contains(pump,p)
		var to := approach(pump,p)
		var length := 0.0 if here else distance(drive_path(street.path,p,pump,to))
		if length<best:
			best = length
			# A little room to turn out of the drive and align the filler.
			var goal := ceilf((length*1.07+18.0)*RATE*10.0)/10.0
			choice = {"here":here,"point":to,"name":pump[2],"metres":length,"goal":minf(goal,100.0)}
		if here:
			break
	return choice

func quote(g,cab) -> Dictionary:
	var street = g.street()
	var p: Vector2 = street.map_point(cab.vehicle.position) if street else Vector2.ZERO
	var rev: int = g.village.layout.rev
	if cached.is_empty() or p!=start or revision!=rev or map_ref!=street:
		cached = nearest(g,p)
		revision = rev
		start = p
		map_ref = street
	var result := cached.duplicate()
	var tenths: int = clampi(cab.reserve()-1,0,1000)
	result.units = mini(ceili((1000-tenths)/10.0),int(g.book.data.cash)) if result.here else 0
	result.more = not result.here and tenths<roundi(result.goal*10.0) and tenths<=5
	return result

static func bind(cab,g,tag: String,restore:=true):
	if not cab.motorized or g.my!=0 or not g.book.writable:
		return
	cab.tag = tag
	cab.book = g.book
	if restore:
		restore_tank(cab)

static func restore_tank(cab):
	if not cab.book or not cab.tag:
		return
	var amount = cab.book.data.get("tanks",{}).get(cab.tag,null)
	if amount is float or amount is int:
		cab.fuel = clampf(amount,0,100)
		if not cab.fuel:
			cab.ignition = false

static func track(cab):
	if cab.book and cab.tag and cab.book.writable:
		if not cab.book.data.has("tanks"):
			cab.book.data.tanks = {}
		cab.book.data.tanks[cab.tag] = cab.fuel

static func copy(source,target):
	target.fuel = source.fuel
	target.tag = source.tag
	target.book = source.book

static func restore_unit(g):
	var street = g.street()
	if street:
		for car in street.rigs:
			restore_tank(car.controls_cab)
			var body = street.road_body(car)
			if body!=car:
				var live = g.controls_cab if body==g.truck else body.controls_cab
				copy(car.controls_cab,live)
				restore_tank(live)

func settle(g,cab,p: int,paid: bool) -> bool:
	var wallet = g.book
	if g.my!=0 or not wallet.writable:
		return false
	var q := quote(g,cab)
	if paid and (not q.here or q.units<=0) or (not paid and not q.more):
		return false
	var after: float = minf(100.0,cab.fuel+q.units) if paid else q.goal
	var kind: int = cab.rig.kind if cab.rig else 1
	if not cab.tag:
		bind(cab,g,"local-%d-%d"%[g.job,cab.id()],false)
	var next: Dictionary = wallet.data.duplicate(true)
	if not next.has("tanks"):
		next.tanks = {}
	next.tanks[cab.tag] = after
	var event := {"kind":"rescue","id":kind,"by":p,"tank":cab.tag,"start":cab.fuel}
	if paid:
		var name0: String = cab.rig.NAMES[kind] if cab.rig else "픽업트럭"
		next.cash -= q.units
		next.rows.push_front([Time.get_datetime_string_from_system(false,true),p,
			"%s 주유 · %d칸"%[name0,q.units],-q.units,next.cash])
		event.kind = "fuel"
		event.units = q.units
	else:
		event.metres = q.metres
	if not wallet.save(next,event):
		g.save_error = true
		return false
	cab.fuel = after
	if paid:
		g.sync_book(1)
	if g.street() and not paid:
		# Pin only the person requesting help. A partner may be navigating
		# to another job on the other PC.
		if p==g.my:
			g.street().goal = Vector3(q.point.x,0,q.point.y)
		elif g.online:
			var main = g.hub if g.hub else g
			main.link.send("W",JSON.stringify({"type":"pump","x":q.point.x,"z":q.point.y}).to_utf8_buffer())
	return true
