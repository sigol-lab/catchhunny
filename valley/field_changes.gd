extends RefCounted
## Optional on-site variants, selected at the resident. Independent of the
## route sheet, which always owns its own extra delivery and payout rule.
const S = preload("res://valley/shape.gd")
const L = preload("res://village/layout.gd")
const Addresses = preload("res://village/addresses.gd")
const MASK := (1<<3)|(1<<1)|(1<<12)
const WORDS := {3:"현관에 비계가 있어요. 마당 쪽 큰 유리창은 써도 돼요.",1:"짐칸 덮개 아래까지 흙탕물이 튀었어요.",12:"첫 차가 비탈에 옆으로 멈춰 버렸어요."}
var live := {}
var lid: Node3D
var stamp := 0.

func reset():
	for id in live: release(id)
	live.clear()
	lid = null

func release(id: int):
	var item: Dictionary = live[id]
	if id==3 and is_instance_valid(item.get("house")): item.house.use_courtyard(false)
	S.drop(item.root)
	if id==1 and is_instance_valid(item.u):
		for idx in item.points:
			item.u.spots[idx].p = item.points[idx]
			var v: Vector3 = item.points[idx]
			item.u.film.patches[idx] = Vector4(v.x,v.y,v.z,item.u.spots[idx].value)
		item.u.film.material.set_shader_parameter("patches",item.u.film.patches)
		item.u.canopy_closed = false
		lid = null

func offered(g,id: int) -> bool:
	if not g.life.starlight or not WORDS.has(id) or g.life.routes.open_slot(id)<0 or g.shifts.cards.has(id): return false
	# A saved town from an older edition can have an obstacle inside a
	# reserved lot. Do not replace the resident's normal order or scenery.
	var area := Addresses.plot(id).grow(.72)
	for tile in g.village.layout.rows:
		if not tile[L.OUT] or L.C.DATA[tile[L.KIND]][L.C.LAYER]<L.C.SOLID: continue
		if L.intersects(L.point(tile),L.extent(tile),L.yaw(tile),area.get_center(),area.size*.5,.0): return false
	return true

func command(h,p: int,parts: PackedStringArray):
	var g = h.game
	var d: Dictionary = h.sheet().duplicate(true)
	if parts[0]=="lid":
		var unit = g.current(p)
		if not at_lid(unit,p) or parts[1]!=str(unit.round_id) or parts[2]!=str(int(d.flap)): return
		d.flap = 1-int(d.flap)
		h.save(p,d)
		return
	if not parts[1].is_valid_int() or parts[2]!=str(h.rev()): return
	var id := int(parts[1])
	if not offered(g,id) or not h.vacant(p) or g.roster.locked(g.current(p),p): return
	if g.street().nearby_resident(p)!=g.Residents.resident(id): return
	d.variant = int(d.variant)|(1<<id)
	if id==1: d.flap = 0
	if not h.save(p,d): return
	g.roster.take(g,p,id)
	stamp = g.life.pulse
	h.say(p,WORDS[id])

func refresh(h):
	var g = h.game
	var mask := int(h.sheet().variant)
	if mask==0 and live.is_empty(): return
	for id in live.keys():
		var u = live[id].u
		if not is_instance_valid(u) or u.job!=id or live[id].round!=u.round_id or not u.street_plot or not mask&(1<<id):
			release(id)
			live.erase(id)
	for id in WORDS:
		if not mask&(1<<id): continue
		var u = g.roster.find_job(g,id)
		if not u:
			if h.authority() and g.life.pulse-stamp>1. and not g.shifts.cards.has(id):
				var d: Dictionary = h.sheet().duplicate(true)
				d.variant = int(d.variant)&~(1<<id)
				if id==1: d.flap = 0
				h.save(0,d)
			continue
		if u.job!=id or not u.street_plot or live.has(id) or u.finished: continue
		if id==12 and (not u.site or u.site.goods.is_empty() or u.site.start_pose.is_empty()): continue
		if id==3 and (not u.route or u.route.gates.is_empty() or u.route.courtyard_index<0): continue
		var n = g.group(u)
		live[id] = {"root":n,"u":u,"round":u.round_id,"points":{}}
		match id:
			3:
				live[id].house = u.route
				u.route.use_courtyard(true)
				var q := S.fixed(n,u.route.gates[0]+Vector3(.854,0,.785))
				for side in [-1.,1.]:
					for sign0 in [-1.,1.]:
						S.part(g,q,Vector3(.54*side,1.45,.246*sign0),Vector3(.11,2.9,.11),"426572")
					S.part(g,q,Vector3(.54*side,.14,0),Vector3(.24,.08,.71),"d6763e")
				S.part(g,q,Vector3(0,1.46,0),Vector3(1.22,.115,.66),"db9951")
				S.part(g,q,Vector3(0,2.74,0),Vector3(1.22,.115,.66),"db9951")
				S.beam(g,n,q.position+Vector3(-.54,.2,-.25),q.position+Vector3(.54,1.41,-.25),.086,"efbb4f")
				S.shape(q,Vector3(0,.77,0),Vector3(1.,1.46,.42))
			1:
				lid = g.group(u.truck,Vector3(0,1.04,.35))
				live[id].root = lid
				n.queue_free()
				g.box(lid,Vector3(0,0,1.042),Vector3(2.76,.1,2.092),"476965")
				for side in [-1.,1.]:
					g.box(lid,Vector3(side*1.28,.072,1.042),Vector3(.069,.06,2.11),"b4c5bd")
				g.box(lid,Vector3(0,.096,2.),Vector3(.51,.074,.09),"d89a57")
				for j in [4,16]:
					live[id].points[j] = u.spots[j].p
					var v := Vector3(-1.134 if j==4 else 1.134,.82,1.67)
					u.spots[j].p = v
					u.film.patches[j] = Vector4(v.x,v.y,v.z,u.spots[j].value)
					g.ball(lid,Vector3(v.x,-.054,1.47),Vector3(.441,.067,.51),"8b603e")
				u.film.material.set_shader_parameter("patches",u.film.patches)
			12:
				var t = u.site
				var origin: Vector3 = t.spawn_pos(0)
				var q := S.fixed(n,origin)
				bank(g,q)
				var pose := Transform3D(Basis(Vector3.BACK,.13)*Basis(Vector3.UP,PI*.418),origin+Vector3.UP*1.05)
				t.start_pose[0] = pose
				if h.authority() and t.state[0]==t.RESTING and t.goods[0].position.distance_to(origin)<1.6:
					t.pin(0,t.RESTING,pose)

# Two box ramps formerly met the tilted slab with an uphill lip on the
# low side. A sideways bumper snagged there. The three top faces of this
# convex hull share exact vertices and run below the floor at both ends.
func bank(g,q: StaticBody3D):
	var points := PackedVector3Array([
		Vector3(-2.85,-.012,-5.85),Vector3(-2.85,-.012,5.85),
		Vector3(2.85,.733,3.25),Vector3(2.85,.733,-3.25),
		Vector3(2.85,-.012,-5.85),Vector3(2.85,-.012,5.85)])
	var shape0 := ConvexPolygonShape3D.new()
	shape0.margin = .005
	shape0.points = points
	var hull := CollisionShape3D.new()
	hull.shape = shape0
	q.add_child(hull)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [[0,3,2],[0,2,1],[0,4,3],[1,2,5],[4,5,2],[4,2,3]]:
		for k in face: st.add_vertex(points[k])
	st.generate_normals()
	g.piece(q,st.commit(),Vector3.ZERO,"b19572")
	for i in range(-4,5):
		g.box(q,Vector3(2.853,.49,i*.702),Vector3(.022,.092,.434),"f4dd99",.009)
		g.box(q,Vector3(2.53,.698,i*.702),Vector3(.092,.011,.417),"ffe6ae",.004).rotation.z = .13

func at_lid(u,p: int) -> bool:
	if not is_instance_valid(lid) or not live.has(1) or u!=live[1].u or u.job!=1 or u.seat[p]: return false
	return u.players[p].global_position.distance_to(lid.to_global(Vector3(0,0,1.8)))<3.12

func action(h,p: int,key: String) -> String:
	var u = h.game.current(p)
	if key=="strap" and at_lid(u,p): return "lid/%d/%d"%[u.round_id,int(h.sheet().flap)]
	return ""

func cue(h,p: int) -> String:
	if at_lid(h.game.current(p),p): return "Q  짐칸 덮개 "+("내리기" if h.sheet().flap else "받치기")
	return ""

func step(h,dt: float):
	if not is_instance_valid(lid) or not live.has(1): return
	var u = live[1].u
	if not is_instance_valid(u) or u.job!=1: return
	lid.rotation.x = move_toward(lid.rotation.x,-1.1 if h.sheet().flap else .0,dt*2.66)
	u.canopy_closed = lid.rotation.x>-.4
	for j in 2: lid.get_child(4+j).visible = u.spots[4+j*12].value<2.
