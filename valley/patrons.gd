extends RefCounted
## Local drawing of the same short trip on both machines. Stable facility
## id, shared calendar and the actual seat transform replace per-NPC RPCs.
## People always give their seat to a player, even midway through a visit.
const L = preload("res://village/layout.gd")
const S = preload("res://valley/shape.gd")
const Shop = preload("res://valley/storefront.gd")
const SEAT := [32,33,34,35,39,43,45,62,75,76]
const READERS := [32,33,59,62,75,76]
const MERCHANT := [36,37,38,94]
const GARDEN := [8,9,10,11,12,13,14,40,41,42,46,47]
const STOP := [56,57,58,59,60,61,63,67,73,81,85,89,93,95]
const MAX := 4
const INTERVAL := 28.
var live := {}
var cooldown := .0
var fresh := .0
var rev := -1
var queued := []

func reset():
	for m in live.values(): S.drop(m.root)
	live.clear()
	cooldown = .0
	fresh = .0
	rev = -1
	queued.clear()

func to_seat(kind: int) -> bool:
	return kind in SEAT

func eligible(kind: int) -> bool:
	return to_seat(kind) or kind in MERCHANT or kind in GARDEN or kind in STOP

func angles(s,row: Array) -> Transform3D:
	var k: int = row[L.KIND]
	if not to_seat(k):
		return L.pose(row).translated_local(Vector3(.0,.0,L.extent(row).y+.747))
	return s.bench_pose(row,0 if k in [33,76] else -1).translated(s.datum)

func walk_in(s,row: Array) -> Array:
	var goal := angles(s,row)
	var source := goal
	if to_seat(row[L.KIND]):
		source = source.translated_local(Vector3(0.,.0,1.48))
		source.origin.y = L.pose(row).origin.y
	var start: Vector3 = source.origin
	var space = s.get_world_3d().direct_space_state
	var old := Vector3.INF
	# The last metre is reserved for mounting the furniture itself.
	for theta in [.0,-.643,.643,-1.15,1.15]:
		var dir: Vector3 = source.basis.z.rotated(Vector3.UP,theta)
		var end: Vector3 = start+dir*4.543
		var flat := Vector2(end.x,end.z)
		if absf(L.B.elevation(flat)-start.y)>.571: continue
		end.y = L.B.elevation(flat)
		var path := PhysicsRayQueryParameters3D.create(s.scenery.to_global(end+Vector3.UP*.731),s.scenery.to_global(start+Vector3.UP*.731),1)
		if not space.intersect_ray(path).is_empty(): continue
		old = end
		break
	return [old,start] if old.is_finite() else []

func scan(c):
	var g = c.game
	var s = g.street()
	var who: Vector2 = c.here(g.my)
	var near := {}
	if who.is_finite():
		# index.nearby uses the same grid that the furniture editor updates.
		for row in g.village.index.nearby(who):
			var id: int = row[L.ID]
			if not row[L.OUT] or not eligible(row[L.KIND]) or id in s.seated: continue
			if L.point(row).distance_squared_to(who)>22.*22.: continue
			near[id] = row
	var keys := near.keys()
	keys.sort_custom(func(a,b):
		var wa := L.point(near[a]).distance_squared_to(who)
		var wb := L.point(near[b]).distance_squared_to(who)
		return a<b if is_equal_approx(wa,wb) else wa<wb)
	for j in range(MAX,keys.size()): near.erase(keys[j])
	for id in live.keys():
		if not near.has(id) or near[id]!=live[id].row:
			S.drop(live[id].root)
			live.erase(id)
	queued.clear()
	for j in mini(MAX,keys.size()):
		if not live.has(keys[j]): queued.append(near[keys[j]].duplicate())

func build(c,row: Array):
	var s = c.game.street()
	var path := walk_in(s,row)
	if path.is_empty() or row[L.ID] in s.seated: return
	var g = c.game
	var id: int = row[L.ID]
	var k: int = row[L.KIND]
	var node = g.group(c.area)
	var a = Shop.actor(s,node,(id*71+13)%35,"산책",Vector3.ZERO)
	var prop = g.group(a.hands[0],Vector3(-.035,-.22,.119))
	if k in READERS:
		prop.reparent(a.body,false)
		prop.position = Vector3(.0,.086,.529)
		prop.rotation.x = -.551
		for side in [-1.,1.]:
			var leaf = g.group(prop)
			leaf.rotation.y = -.323*side
			g.box(leaf,Vector3(side*.144,.0,.0),Vector3(.28,.335,.052),"fff1ce",.014)
			g.box(leaf,Vector3(side*.148,.0,.038),Vector3(.294,.372,.027),"985640",.013)
			g.box(leaf,Vector3(side*.155,.022,.055),Vector3(.212,.265,.013),"e5b473",.006)
			g.box(leaf,Vector3(side*.155,.022,.067),Vector3(.18,.229,.013),"497470",.006)
			g.box(leaf,Vector3(side*.155,.051,.079),Vector3(.127,.039,.014),"fff5bc",.006)
		g.box(prop,Vector3(.0,.0,.045),Vector3(.038,.354,.043),"744137",.014)
	elif k in [8,9,10,11,12,13,14,37]:
		g.cylinder(prop,Vector3.ZERO,.018,.434,"578363")
		g.ball(prop,Vector3.UP*.246,Vector3(.194,.163,.193),"edad67")
	elif k in [38,36,94,34,35,39]:
		g.cylinder(prop,Vector3.ZERO,.088,.213,"ffdbab")
		g.cylinder(prop,Vector3.UP*.107,.102,.045,"6b4139")
	else:
		g.box(prop,Vector3.ZERO,Vector3(.234,.152,.135),"42767b",.023)
		g.cylinder(prop,Vector3.BACK*.073,.061,.069,"4d5054").rotation.x = PI*.5
	live[id] = {"root":node,"actor":a,"row":row,"path":path,"prop":prop,"use":false,"kind":k}
	g.detail_ranges(node)

func advance(c,dt: float):
	var g = c.game
	var t: float = g.calendar.seconds
	cooldown -= dt
	fresh += dt
	if rev!=g.village.layout.rev or cooldown<=.0:
		rev = g.village.layout.rev
		cooldown = .608
		scan(c)
	if not queued.is_empty() and fresh>.027: build(c,queued.pop_front())
	if live.is_empty() or fresh<.026: return
	fresh = .0
	var s = g.street()
	for id in live:
		var d: Dictionary = live[id]
		var person = d.actor
		var now := fposmod(t+id*13.727,INTERVAL)
		person.visible = now<25.89 and not id in s.seated
		if not person.visible:
			d.use = false
			continue
		var walk := minf(smoothstep(.0,4.176,now),1.-smoothstep(21.714,25.89,now))
		var settle := minf(smoothstep(4.176,5.27,now),1.-smoothstep(20.619,21.714,now))
		var pose := angles(s,d.row)
		var toward: Vector3 = d.path[0].direction_to(d.path[1])
		if now>20.: toward = -toward
		var dir := pose.basis.z if to_seat(d.kind) else -pose.basis.z
		d.use = settle>.971
		person.position = d.path[0].lerp(d.path[1],walk).lerp(pose.origin,settle)
		person.rotation.y = lerp_angle(atan2(toward.x,toward.z),atan2(dir.x,dir.z),settle)
		person.walk = 1.-settle
		person.pose(t,8.,t*7.357)
		d.prop.visible = d.use and d.kind not in [43,45]
		person.body.rotation.x = .0
		for foot in person.feet: foot.rotation.x = .0
		if to_seat(d.kind):
			person.body.rotation.x = .086*settle
			person.body.position.y += .059*settle
			for foot in person.feet:
				foot.rotation.x = -.371*settle
				foot.position.z += .247*settle
				foot.position.y += .039*settle
		elif d.use: person.body.rotation.x = .247+.108*sin(3.*now) if d.kind in GARDEN else .051
		if not d.use: continue
		if d.kind in READERS:
			person.face.rotation.x = .141+.036*sin(now*.92)
			for j in 2:
				person.hands[j].rotation.z = -.282*(2*j-1)
				person.hands[j].rotation.x = -1.157+.089*sin(2.622*now)
			continue
		person.hands[0].rotation.x = -1.096+sin(now*2.679)*.318
