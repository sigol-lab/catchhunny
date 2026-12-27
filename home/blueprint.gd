extends RefCounted
## Each 2 m square can have flooring, four walls, one fitting and a canopy.
## A stair occupies two squares and cuts both squares of the floor above it.
enum { BOARDS, TILES, GRASS, SOLID, WINDOW, DOOR, RAIL, STAIR, POOL, COLUMN, SOFA, TABLE, PLANT, LIGHT, CANOPY, FIREPLACE, BOOKS, DELETE }
const TITLES := ["참나무 마루","모자이크 타일","잔디 바닥","벽","창문","출입문","난간","계단","작은 수영장","기둥","벤치","탁자","큰 화분","스탠드","지붕","벽난로","서가","지우개"]
const COLORS := ["f3e7cc","da835c","51948b","4783b9","be91be","efc450","704d46","324862"]
const PALETTE := ["우유","감","민트","파랑","라일락","꿀","밤","먹"]
const STORY := 3.2
const CENTER := Vector3(-22.,0,0)
const ORDER := [Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT]
const NAMES := ["지하","1층","2층"]
const LIMIT := 384
enum { LEVEL, X, Z, KIND, FACE, TONE, LENGTH }
const Chapter = preload("res://village/chapter.gd")

static func pos(x: int,z: int,floor_k:=0) -> Vector3:
	return Vector3(-29.+2*x,STORY*floor_k,-7.+2*z)

static func cell(x: int,z: int) -> bool:
	return 0<=x and x<8 and 0<=z and z<8

static func at(point: Vector3) -> Vector2i:
	return Vector2i(floori((point.x+30.)*.5),floori((point.z+8.)*.5))

static func level(point: Vector3) -> int:
	return clampi(roundi(point.y/STORY),-1,1)

static func surface(kind: int) -> int:
	if kind<=GRASS or kind==POOL: return 0
	if kind>=SOLID and kind<=RAIL: return 1
	if kind==CANOPY: return 3
	return 2

static func key(r: Array) -> int:
	var kind := int(r[KIND])
	var cell0 := Vector2i(r[X],r[Z])
	var side := int(r[FACE])
	var tag := surface(kind)*5
	if tag==5:
		# A shared edge is one wall, whichever room it was edited from.
		if side>=2:
			cell0 += ORDER[side]
			side -= 2
		tag += side
	return (((int(r[LEVEL])+1)*10+cell0.y)*10+cell0.x)*20+tag

static func sides(r: Array) -> Array:
	var a := Vector2i(r[X],r[Z])
	if r[KIND]!=STAIR: return [a]
	return [a,a+ORDER[r[FACE]]]

static func valid_row(r,erase:=false) -> bool:
	if not Chapter.ints(r,LENGTH,-1,24): return false
	if r[LEVEL]>1 or not cell(r[X],r[Z]) or r[FACE]<0 or r[FACE]>3 or r[TONE]<0 or r[TONE]>=COLORS.size(): return false
	var i := int(r[KIND])
	if i<0 or i>DELETE or i==DELETE and not erase: return false
	if i==STAIR:
		var end: Vector2i = Vector2i(r[X],r[Z])+ORDER[r[FACE]]*2
		if r[LEVEL]==1 or not cell(end.x,end.y): return false
	if i==POOL and r[LEVEL]!=0: return false
	return true

static func clean(v) -> bool:
	if not v is Dictionary or not Chapter.number(v.get("v"),0,9999999): return false
	if not v.get("r") is Array or v.r.size()>LIMIT: return false
	var keys := {}
	for r in v.r:
		if not valid_row(r): return false
		var id := key(r)
		if keys.has(id): return false
		keys[id] = true
	return true

static func inside(r: Array,point: Vector3,margin:=.021) -> bool:
	if point.y<r[LEVEL]*STORY-.6 or point.y>r[LEVEL]*STORY+2.68: return false
	var local := (point-pos(r[X],r[Z],r[LEVEL])).rotated(Vector3.UP,-r[FACE]*PI*.5)
	match surface(r[KIND]):
		0: return absf(local.x)<1.+margin and absf(local.z)<1.+margin
		1: return absf(local.x)<1.+margin and absf(local.z+1.)<.117+margin
		2: return absf(local.x)<.942+margin and absf(local.z+1.)<(2.01+margin) if r[KIND]==STAIR else absf(local.x)<.881+margin and absf(local.z)<.792+margin
	return false

static func check(rows: Array,r: Array,erase: bool,humans: Array) -> String:
	if not valid_row(r): return "층과 계단 방향을 확인해 주세요."
	if r[LEVEL]==0 and r[X]==7 and r[Z] in [5,6] and r[KIND] not in [GRASS,BOARDS,TILES] and not erase:
		return "마당과 연결되는 두 칸은 비워 두세요."
	for p in humans:
		if inside(r,p,.411) or (r[KIND]==STAIR and inside(r,p-Vector3.UP*STORY,.411)):
			return "누군가 이 자리에 있어요."
	if erase: return ""
	var r_side: int = surface(r[KIND])
	var id := key(r)
	var p0 := Vector2i(r[X],r[Z])
	for a in rows:
		if key(a)==id: continue
		if r_side in [0,2] and a[KIND]==STAIR:
			if a[LEVEL]+1==r[LEVEL] and p0 in sides(a): return "계단 위는 비워 두세요."
			if a[LEVEL]==r[LEVEL] and p0 in sides(a) and (r_side==2 or r[KIND]==POOL): return "계단이 지나가는 자리예요."
		if r[KIND]==STAIR:
			var footprint := sides(r)
			var pt := Vector2i(a[X],a[Z])
			if a[LEVEL]==r[LEVEL]+1 and pt in footprint and surface(a[KIND]) in [0,2]:
				return "계단이 통과할 위층 두 칸을 비워 두세요."
			if a[LEVEL]==r[LEVEL] and pt in footprint and (surface(a[KIND]) in [2,3] or a[KIND]==POOL):
				return "계단을 위해 앞쪽 두 칸이 필요해요."
		if a[LEVEL]!=r[LEVEL] or p0!=Vector2i(a[X],a[Z]): continue
		if (a[KIND]==POOL and r_side==2) or (r[KIND]==POOL and surface(a[KIND])==2):
			return "수영장 안은 비워 두세요."
	return ""

static func starter() -> Array:
	var rows := []
	for x in range(1,6):
		for z in range(1,5):
			if x!=1 or z not in [2,3]: rows.append([1,x,z,BOARDS,0,0])
			if z in [1,4]:
				var wall := DOOR if z==4 and x==3 else WINDOW if x%2 else SOLID
				rows.append([0,x,z,wall,0 if z==1 else 2,2])
				rows.append([1,x,z,RAIL,0 if z==1 else 2,0])
			if x in [1,5]:
				rows.append([0,x,z,WINDOW if z%2 else SOLID,1 if x==1 else 3,0])
				rows.append([1,x,z,RAIL,1 if x==1 else 3,0])
	rows += [[0,1,3,STAIR,0,2],[0,4,3,TABLE,0,6],[0,4,1,SOFA,0,3],[0,2,1,LIGHT,0,5],[1,4,1,SOFA,0,2],
		[1,2,2,PLANT,1,1],[-1,4,6,STAIR,1,6],[-1,1,2,BOOKS,0,1],[-1,4,2,LIGHT,2,5],[0,5,6,POOL,0,3],[0,5,7,POOL,0,3]]
	return rows
