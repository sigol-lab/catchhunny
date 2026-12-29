extends RefCounted
## The garden has its own address space. Integer positions use 1/4 metre,
## rotation uses 15 degrees. No floating point transforms go into save files.
const C = preload("res://village/catalog.gd")
const Town = preload("res://village/directory.gd")
enum { ID, KIND, X, Z, ANGLE, DYE, OUT, REV, WIDTH }
const LIMIT := 1536
const MAX_REV := 9999999
const MAX_ID := 6000000
var fixed := []
var cells := {}

static func empty() -> Dictionary:
	return {"rev":0,"last":0,"rows":[],"night":false}

static func integer(v: Variant,low: int,high: int) -> bool:
	return (v is int or v is float) and is_finite(v) and v>=low and v<=high and int(v)==v

static func clean(source: Variant) -> Dictionary:
	if not source is Dictionary or not source.has_all(["rev","last","night","rows"]):
		return {}
	if not source.night is bool or not source.rows is Array or source.rows.size()>LIMIT:
		return {}
	if not integer(source.rev,0,MAX_REV) or not integer(source.last,0,mini(MAX_ID,source.rev)):
		return {}
	var rows := []
	var ids := {}
	var low := [1,0,-Town.LIMIT.x*4,-Town.LIMIT.y*4,0,0,0,1]
	var high := [source.last,C.DATA.size()-1,Town.LIMIT.x*4,Town.LIMIT.y*4,23,C.COLORS.size()-1,1,source.rev]
	for row in source.rows:
		if not row is Array or row.size()!=WIDTH:
			return {}
		var piece := []
		for i in WIDTH:
			if not integer(row[i],low[i],high[i]):
				return {}
			piece.append(int(row[i]))
		if ids.has(piece[ID]) or not inside(piece):
			return {}
		ids[piece[ID]] = true
		rows.append(piece)
	return {"rev":int(source.rev),"last":int(source.last),"night":source.night,"rows":rows}

static func point(a: Array) -> Vector2:
	return Vector2(a[X],a[Z])*0.25

static func yaw(a: Array) -> float:
	return a[ANGLE]*PI/12

const B = preload("res://village/backroads.gd")
const Woods = preload("res://village/woodland.gd")

static func pose(a: Array) -> Transform3D:
	var p := point(a)
	if B.inner(p):
		return Transform3D(Basis(Vector3.UP,yaw(a)),Town.point(p))
	return B.ground_pose(p,yaw(a),clampf(extent(a).length()*.52,.54,2.64))

static func extent(a: Array) -> Vector2:
	return C.size(a[KIND])*0.5

static func inside(a: Array) -> bool:
	var e := extent(a)
	var v := Vector2.RIGHT.rotated(-yaw(a))
	var corners := point(a).abs()+v.abs()*e.x+v.orthogonal().abs()*e.y
	if corners.x>=Town.LIMIT.x-0.4 or corners.y>=Town.LIMIT.y-0.4:
		return false
	if corners.x<=692 and corners.y<=470:
		return true
	for x in [-1,1]:
		for z in [-1,1]:
			if not Town.Roads.Coast.contains(point(a)+v*(x*(e.x+0.4))+v.orthogonal()*(z*(e.y+0.4))):
				return false
	return true

static func intersects(center: Vector2,half: Vector2,angle: float,other: Vector2,e: Vector2,r: float) -> bool:
	# Four axes suffice for two rotated rectangles. Allow shared edges.
	var d := other-center
	if d.length_squared()>pow(half.length()+e.length(),2):
		return false
	var a := Vector2.RIGHT.rotated(-angle)
	var b := Vector2.RIGHT.rotated(-r)
	var diff := absf(a.dot(b))
	var opposite := absf(a.cross(b))
	return absf(d.dot(a))<half.x+e.x*diff+e.y*opposite-0.001 and absf(d.cross(a))<half.y+e.x*opposite+e.y*diff-0.001 and absf(d.dot(b))<e.x+half.x*diff+half.y*opposite-0.001 and absf(d.cross(b))<e.y+half.x*opposite+half.y*diff-0.001

func reserve(center: Vector2,size: Vector2,title: String,ground_allowed:=false):
	fixed.append([center,size*0.5,title,ground_allowed])

func nearby(p: Vector2) -> Array:
	var result := []
	var key := Vector2i((p/14.0).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			result.append_array(cells.get(key+Vector2i(x,y),[]))
	return result

func index(rows: Array):
	cells.clear()
	for a in rows:
		if not a[OUT]:
			continue
		var key := Vector2i((point(a)/14.0).floor())
		if not cells.has(key):
			cells[key] = []
		cells[key].append(a)

static func find(rows: Array,id: int) -> Array:
	for row in rows:
		if row[ID]==id:
			return row
	return []

func covered(p: Vector2,margin:=0.34) -> bool:
	for a in nearby(p):
		var d := (p-point(a)).rotated(yaw(a)).abs()-extent(a)
		if d.x<margin and d.y<margin:
			return true
	return false

func pick(where: Vector2,layer: int=-1) -> Array:
	var best := []
	var weight := -1
	for a in nearby(where):
		var e := extent(a)
		var v := (where-point(a)).rotated(yaw(a)).abs()
		var priority := mini(2,C.DATA[a[KIND]][C.LAYER])
		if (layer<0 or layer==priority) and v.x<=maxf(e.x,0.32) and v.y<=maxf(e.y,0.32) and priority>weight:
			weight = priority
			best = a
	return best

func problem(a: Array,site) -> String:
	if not inside(a):
		return "마을 경계 밖이에요"
	var kind: int = a[KIND]
	var layer: int = C.DATA[kind][C.LAYER]
	var p := point(a)
	var e := extent(a)
	var r := yaw(a)
	if B.on_bridge(p,e.length()+6.91):
		return "다리 진입로는 비워 두세요"
	if not B.inner(p) and B.land(p):
		var location := pose(a)
		if Woods.obstructs(p,e.length()+.19):
			return "나무나 바위와 겹쳐요"
		if location.basis.y.y<.986:
			return "조금 더 평평한 곳을 찾아보세요"
		for i in [-1,0,1]:
			for j in [-1,0,1]:
				var world := location*Vector3(e.x*i,0,e.y*j)
				var q := Vector2(world.x,world.z)
				if B.gravel(q)>.42 or B.on_bridge(q,7.14):
					return "산길과 진입로는 비워 두세요"
				if absf(B.level(q)-world.y)>.084:
					return "바닥이 고르지 않아요"
	for obstacle in fixed:
		if layer<C.SOLID and obstacle[3]:
			continue
		if intersects(p,e,r,obstacle[0],obstacle[1],0):
			return obstacle[2]
	for b in nearby(p):
		if b[ID]==a[ID]:
			continue
		var other_layer: int = C.DATA[b[KIND]][C.LAYER]
		if mini(C.SOLID,other_layer)!=mini(layer,C.SOLID):
			continue
		if intersects(p,e,r,point(b),extent(b),yaw(b)):
			return "다른 시설과 겹쳐요  ·  "+C.DATA[b[KIND]][C.NAME]
	if layer<C.SOLID or site==null:
		return ""
	var world = site.game.hub if site.game.hub else site.game
	if world.life and world.life.bound and world.life.commons.reserved(p,e,r): return "이웃 가게와 광장 자리는 비워 두세요"
	if world.life and world.life.bound and world.life.routes.reserved(p,e,r): return "변주 의뢰의 통로는 비워 두세요"
	if world.life and world.life.star_reserved(p,e,r): return "별빛 마을의 작업 구역이에요"
	for person in site.game.players:
		if intersects(p,e,r,site.map_point(person.position),Vector2(0.52,0.52),0):
			return "사람이 서 있어요"
	for v in site.rigs:
		var margin := Vector2(v.spec[0],v.spec[1])*0.5+Vector2.ONE*0.22
		var body: Node3D = site.road_body(v)
		if intersects(p,e,r,site.map_point(body.position),margin,body.rotation.y):
			return "차가 서 있어요"
	for b in site.goods:
		if b.visible and intersects(p,e,r,site.map_point(b.position),Vector2.ONE*0.75,0):
			return "짐을 먼저 옮겨 주세요"
	return ""

static func count(rows: Array,kind: int) -> Vector2i:
	var n := Vector2i(int(C.STARTER.get(kind,0)),0)
	for a in rows:
		if a[KIND]==kind:
			n.x -= 1
			n.y += int(not a[OUT])
	return Vector2i(maxi(0,n.x),n.y)

static func price(rows: Array,kind: int) -> int:
	var n := count(rows,kind)
	return 0 if n.x+n.y else C.DATA[kind][C.PRICE]
