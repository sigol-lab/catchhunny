extends RefCounted
## Public-street loads are not moving-house furniture. Their stable slots
## survive truck tie-downs and origin changes, but a second job can reuse
## a slot. Only the host looks up instance identity (never sent to peers).
const STREET := -1
const LAST := 57

static func point(h,k: int,side: int) -> Vector3:
	var b: RigidBody3D = h.body(k)
	if not b: return Vector3.INF
	var box: Vector3 = h.units[k].size
	return b.to_global(Vector3(box.x if box.x>=box.z else .0,.0,box.z if box.z>box.x else .0)*(.46*side))

static func token(h,k: int,side: int) -> String:
	return "/%d/%d/%d/%d"%[STREET,h.sequence,k,side]

static func select(g,mouse: Vector2) -> String:
	var p: int = g.my
	var h = g.life.haul
	if not g.life.extended or not h.roads() or not g.in_village(p) or g.current(p).seat[p]: return ""
	if h.busy(p):
		var k: int = h.grip[p]
		var a: Vector3 = h.hands[p]
		var v: Vector3 = h.units[k].size
		return token(h,k,-1 if (a.x if v.x>=v.z else a.z)>0. else 1)
	var best := 98.
	var result := ""
	for k in h.units:
		var b: RigidBody3D = h.unsecured(k)
		if not b or g.current(p).players[p].global_position.distance_squared_to(b.global_position)>25.: continue
		for side in [-1,1]:
			var pos := point(h,k,side)
			if g.cam.is_position_behind(pos): continue
			var distance: float = g.cam.unproject_position(pos).distance_to(mouse)
			if distance<best:
				best = distance
				result = token(h,k,side)
	return result

static func resolve(g,p: int,parts: PackedStringArray) -> Dictionary:
	var h = g.life.haul
	var u = g.current(p)
	if not g.life.extended or not h.roads() or not g.in_village(p) or u.seat[p]: return {}
	if not parts[5].is_valid_int() or not parts[6].is_valid_int() or parts[7] not in ["-1","1"]: return {}
	var k := int(parts[6])
	var seen := int(parts[5])
	if k<0 or k>LAST or seen<0 or seen>h.sequence: return {}
	var b: RigidBody3D = h.unsecured(k)
	if not b or u.players[p].global_position.distance_squared_to(b.global_position)>36.: return {}
	if p==1 and not g.solo and seen<int(h.units[k].born): return {}
	return {"job":STREET,"round":h.units[k].model,"item":k,"end":int(parts[7]),"source":b.get_instance_id()}

static func load_body(g,a: Dictionary) -> RigidBody3D:
	var h = g.life.haul
	if not h.roads(): return null
	var b: RigidBody3D = h.unsecured(a.item)
	if not b or a.round!=h.units[a.item].model or a.get("source",b.get_instance_id())!=b.get_instance_id(): return null
	return b

static func position(g,a: Dictionary) -> Vector2:
	var b := load_body(g,a)
	if not b: return a.at
	return Vector2(b.position.x,b.position.z)
