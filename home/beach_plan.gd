extends RefCounted
## A holiday house is its own plot. No inventory, IDs or money from the
## home lot can be moved here. One version guards every furniture edit.
const I = preload("res://village/islet.gd")
const C = preload("res://village/chapter.gd")
const L = preload("res://home/layout.gd")
const PITCH := 3.
const LIMIT := 36
const GROUND := Vector3(968.,.065,-363.)
const PIECES := [41,42,43,44,45,46,47,48,49,50,51,52,54,56,57,58,59,60,
	36,37,38,40,86,87,88,89,90,92,97,99,103,104,106,107,108,110]
const BANDS := ["지붕","외벽","마루","덧문","차양"]
const TINTS := ["크림","노을","바다","햇살","솔잎","라일락","모래"]
const COLORS := ["fff1d9","ce6750","428caa","f0ae42","479985","9678b4","dfb288"]
const BASE := [2,0,6,4,1]
const SAMPLE := [[0,1,0,2],[3,5,0,3],[5,3,0,1],[7,0,0,2],[8,4,0,1],[10,6,0,0],[13,10,0,4],[16,8,0,0],[24,19,0,5],[29,23,0,0],[32,17,2,1],[35,35,2,0]]
enum { BOAT, VIEW, BELL, MARKET, WISH, HOUSE, FIRST }
const ALL := 4095
const SHELLS := 4032

static func empty() -> Dictionary:
	return {"flags":0,"v":0,"skin":BASE.duplicate(),"r":[]}

static func valid(a) -> bool:
	if not a is Dictionary or a.size()!=4 or not C.number(a.get("flags"),0,ALL) or not C.number(a.get("v"),0,9999999): return false
	if not C.ints(a.get("skin"),5,0,6) or not a.get("r") is Array or a.r.size()>LIMIT: return false
	var flags := int(a.flags)
	if flags&(1<<WISH) and flags&SHELLS!=SHELLS: return false
	if not flags&(1<<HOUSE):
		return a.v==0 and C.to_ints(a.skin)==BASE and a.r.is_empty()
	if int(a.v)==0: return false
	var mask := 0
	for item in a.r:
		if not C.ints(item,4,0,35) or item[2]>3 or item[3]>6: return false
		var b := 1<<int(item[0])
		if mask&b: return false
		mask |= b
	return true

static func index_of(rows: Array,k: int) -> int:
	for j in rows.size():
		if rows[j][0]==k: return j
	return -1

static func pos(cell: int) -> Vector3:
	return Vector3((cell%6-2.5)*PITCH,0.,(cell/6-2.5)*PITCH)

static func cell(at: Vector3) -> int:
	var tile := Vector2i((Vector2(at.x,at.z)/PITCH+Vector2(3.,3.)).floor())
	return tile.y*6+tile.x if tile.x>=0 and tile.y>=0 and tile.x<6 and tile.y<6 else -1

static func occupied(g,cell_id: int) -> bool:
	var mid := pos(cell_id)+GROUND
	for p in 2:
		var u = g.current(p)
		var gap: Vector3 = (mid-u.players[p].position-u.road_origin()).abs()
		if gap.x<1.94 and gap.z<1.94 and gap.y<3.6: return true
	for u in [g,g.roster.second]:
		if not u or not u.street(): continue
		var centre: Vector3 = mid-u.road_origin()
		var list := [u.street()]
		if u.street_plot and u.field_job(): list.append(u.site)
		for s in list:
			for car in s.rigs:
				if car.available and car.collision_layer and car.position.distance_to(centre)<2.06+car.spec[1]*.534: return true
				if car.trail and car.trail.position.distance_to(centre)<4.5: return true
			for j in s.goods.size():
				if s.state[j] in [s.LOOSE,s.RACK] and s.goods[j].position.distance_to(centre)<2.28+s.dims[j].length()*.5: return true
		if u.street_plot and u.truck.visible and u.truck.collision_layer and u.truck.position.distance_to(centre)<5.63: return true
	return false
