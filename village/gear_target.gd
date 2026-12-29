extends RefCounted
## Stable local IDs. There are no networked NodePaths or instance IDs.
## 0 is the continuous shared street; 1+the order number is a job interior.
const Rig = preload("res://jobs/rig.gd")
const D = preload("res://village/directory.gd")
const GOODS := 0
const RIG := 100
const LOAD := 200
const SOFA := 250
const TRUCK := 251
const BOX := 260
const PEOPLE := 290
const PANE := 300
const DOOR := 320
const STAND := 500
const MAX_ANCHOR := 99999995
const TIMBER := 0
const METAL := 1
const FABRIC := 2
const STONE := 3
const FOAM := 4
const GLASS := 5
const DENSITY := [.63,2.46,.46,2.17,.19,1.41]

static func scope(g,p: int) -> int:
	var u = g.current(p)
	if u.job==u.Job.HOME: return -1
	if u.on_road(p) and u.street(): return 0
	return u.job+1

static func room(g,key: int):
	if key==0 or key==g.job+1: return g
	if g.roster.second and key==g.roster.second.job+1: return g.roster.second
	return null

static func origin(g,key: int):
	var u = room(g,key)
	if not u: return null
	if key>0: return u
	var s = u.street()
	return s.scenery if is_instance_valid(s) else null

static func field(g,key: int):
	var u = room(g,key)
	if not u: return null
	if key==0: return u.street()
	return u.site if u.field_job() else null

static func target(g,key: int,index: int):
	if index<0: return null
	var u = room(g,key)
	if not u: return null
	if index>=STAND:
		var n = g.life.rigging.supports.get(index)
		if not is_instance_valid(n) or n.get_parent()!=origin(g,key): return null
		return n
	if index in [PEOPLE,PEOPLE+1]:
		var p := index-PEOPLE
		if scope(g,p)!=key or g.current(p).seat[p]: return null
		return g.current(p).players[p]
	if index<LOAD:
		var s = field(g,key)
		if not is_instance_valid(s): return null
		if index>=RIG:
			var j := index-RIG
			if j>=s.rigs.size(): return null
			var r = s.rigs[j]
			return r if r.visible and r.available and r.collision_layer else null
		if index>=s.goods.size() or s.state[index] not in [s.LOOSE,s.RACK,s.RESTING]: return null
		if not s.can_carry(0,index) and not s.can_carry(1,index): return null
		return s.goods[index]
	if not key:
		if index>=LOAD and index<BOX: return g.life.haul.unsecured(index-LOAD)
		return null
	if index==TRUCK: return u.truck if u.truck.visible and u.truck.collision_layer else null
	if index==SOFA: return u.sofa if u.job==u.Job.MOVE and not u.belted and not u.finished else null
	if index>=BOX and index<PEOPLE:
		var j := index-BOX
		return u.items[j] if u.job==u.Job.CLEAN and j<u.items.size() and not u.disposed[j] else null
	if not u.moving_job(): return null
	if index>=DOOR: return u.route.screens.leaves[index-DOOR] if u.route.ivy and index-DOOR<u.route.screens.leaves.size() else null
	if index>=PANE: return u.route.panels[index-PANE] if u.route.panel_active(index-PANE) and not (u.route.shattered&(1<<(index-PANE))) else null
	var j := index-LOAD
	if j<0 or j>=u.loads.size() or u.bay[j]!=u.FREE: return null
	return u.loads[j]

static func wake(g,key: int,index: int,p: int) -> bool:
	var b = target(g,key,index)
	if not b: return false
	if index<RIG:
		var s = field(g,key)
		if not s.can_carry(p,index): return false
		if s.state[index] in [s.RACK,s.RESTING]:
			s.take(p,index)
			if s.hand[p]!=index: return false
			s.unhold(p)
		s.last_actor = p
		if s.has_method("count_fixed"): s.last_owner[index] = p
	if b is RigidBody3D:
		if b.freeze: return false
		b.sleeping = false
	return true

static func ids(g,key: int,joinery:=false) -> Array:
	var u = room(g,key)
	if not u: return []
	var result := []
	if key and u.moving_job():
		for j in u.loads.size():
			if not joinery or j in u.joinery.FLAT: result.append(LOAD+j)
		if joinery:
			for j in u.route.panels.size():
				if u.route.panel_active(j): result.append(PANE+j)
			if u.route.ivy:
				for j in u.route.screens.leaves.size(): result.append(DOOR+j)
	if joinery: return result
	if not key:
		for j in g.life.haul.units: result.append(LOAD+j)
	if key:
		if u.job==u.Job.MOVE: result.append(SOFA)
		if u.job==u.Job.CLEAN:
			for j in u.items.size(): result.append(BOX+j)
		result.append(TRUCK)
	var s = field(g,key)
	if s:
		for j in s.goods.size(): result.append(j)
		for j in s.rigs.size(): result.append(RIG+j)
	for d in g.life.rigging.devices:
		if d[1]==key: result.append(d[0])
	return result

static func material_of(g,key: int,index: int) -> int:
	if not key and index>=LOAD and index<BOX:
		var b = g.life.haul.unsecured(index-LOAD)
		return int(b.get_meta("fabric",METAL)) if b else METAL
	if index in [TRUCK] or (index>=RIG and index<LOAD): return METAL
	if index in [SOFA,LOAD,LOAD+16,LOAD+19]: return FABRIC
	if index>=LOAD and index<SOFA:
		return METAL if index-LOAD in [2,7,8,9,11,12,13] else TIMBER
	if index>=PANE and index<DOOR: return GLASS
	if index>=RIG: return TIMBER
	var field0 = field(g,key)
	if not field0: return TIMBER
	if field0.has_method("stock_material"): return field0.stock_material(index)
	if field0.code in ["repair","tow","brigade","recycle","civil","depot","lights","park","salvage","machines"]:
		return METAL if (index%3!=1 or field0.code in ["tow","repair","lights"]) else STONE
	if field0.code in ["camp","window"]: return FABRIC
	if field0.code=="piano": return METAL if index in [6,7,8] else TIMBER
	if field0.code=="aquarium": return GLASS if index<10 else FOAM
	return TIMBER

static func name_of(g,key: int,index: int) -> String:
	var b = target(g,key,index)
	if not b: return "빈 곳"
	if index>=STAND: return "설치물"
	if index>=DOOR: return "미닫이문"
	if index>=PANE: return "유리창"
	if index>=PEOPLE: return g.CREW[index-PEOPLE]
	if index>=BOX: return "상자"
	if not key and index>=LOAD: return b.get_meta("label","발견물")
	if index==TRUCK: return "이삿짐 트럭"
	if index==SOFA: return "소파"
	if index>=LOAD: return g.Catalog.DATA[index-LOAD][0]
	if index>=RIG: return Rig.NAMES[b.kind]
	if key==51 and index<10: return "어항 %02d"%(index+1)
	if key==52 and index<3: return "피아노"
	return "짐 %02d"%(index+1)

static func aim(b: Node3D,index: int) -> Vector3:
	if b.has_meta("tow_eye"): return b.to_global(b.get_meta("tow_eye"))
	if index>=STAND: return b.to_global(Vector3(0,b.get_meta("anchor_height",.5),0))
	if index>=PANE: return b.to_global(Vector3.UP*1.07)
	if index>=PEOPLE: return b.global_position+Vector3.UP*1.
	if b is Rig: return b.to_global(Vector3(0,.72,0))
	if index==TRUCK and not b.has_meta("fabric"): return b.to_global(Vector3.UP*.85)
	return b.global_position

static func gap(b: Node3D,index: int,hand: Vector3) -> float:
	var at := aim(b,index)
	if index>=STAND:
		var d := b.to_local(hand)
		return Vector3(d.x,clampf(d.y-.9,-10.,0.),d.z).length()
	if index>=PANE:
		var d := b.to_local(hand)
		return Vector3(d.x,d.y-1.1,maxf(0.,absf(d.z)-.96)).length()
	if b is Rig or (index==TRUCK and not b.has_meta("fabric")):
		var d := b.to_local(hand)
		var half := Vector3(b.spec[0]*.5,.77,b.spec[1]*.5) if b is Rig else Vector3(1.38,.83,2.55)
		d.y -= .78
		return d.distance_to(d.clamp(-half,half))+.5
	if b is RigidBody3D and b.get_child_count()>0 and b.get_child(0) is CollisionShape3D and b.get_child(0).shape is BoxShape3D:
		var d := b.to_local(hand)
		var half: Vector3 = b.get_child(0).shape.size*.5
		return d.distance_to(d.clamp(-half,half))+.36
	return hand.distance_to(at)

static func speed(b: Node3D,index: int) -> Vector3:
	if b is Rig: return -b.global_basis.z*b.speed+b.dynamics.kick
	if b is RigidBody3D: return b.linear_velocity
	if b is CharacterBody3D and index in [PEOPLE,PEOPLE+1]: return b.velocity
	return Vector3.ZERO

static func weight(b: Node3D,index: int) -> float:
	if b is Rig: return maxf(38.,b.dynamics.mass(b))
	if b is RigidBody3D: return maxf(.55,b.mass)
	if index==TRUCK: return 1730.
	if index in [PEOPLE,PEOPLE+1]: return 62.
	return INF

static func impulse(g,key: int,index: int,b: Node3D,value: Vector3,dt: float):
	if not value.is_finite() or value.is_zero_approx(): return
	if b is Rig:
		if b.dynamics.mode!=b.dynamics.ROAD or b.pinned: return
		var effort := Vector3(value.x,0,value.z)
		if b.brake or b.controls_cab.locked(): effort *= .35
		b.dynamics.kick = (b.dynamics.kick+effort.limit_length(17.)*dt).limit_length(13.)
		if absf(value.y)>11.: b.dynamics.tip(b,value.normalized()*3.,b.global_position+Vector3.UP*.81,3.)
	elif b is RigidBody3D and not b.freeze:
		b.sleeping = false
		b.apply_central_force(value.limit_length(45.)*b.mass)
	elif index==TRUCK and not b.has_meta("fabric"):
		var step := Vector3(value.x,0,value.z).limit_length(9.)*dt*.19
		b.move_and_collide(step)
	elif index in [PEOPLE,PEOPLE+1]:
		var p := index-PEOPLE
		var u = room(g,key) if key else g.current(p)
		if u and not u.seat[p]:
			u.impulses[p] += value.limit_length(17.2)*dt
			u.impulses[p] = u.impulses[p].limit_length(21.)
