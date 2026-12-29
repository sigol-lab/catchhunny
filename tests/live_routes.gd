extends RefCounted
const T = preload("res://valley/ticket.gd")
const K := 30
var timer := 0.
var loss := 0
var travel := 0
var max_error := .0
var previous := Vector3.ZERO
var driving := false
var locked := false
var issued := false
var initial := Vector3.ZERO
var alert := 16.

func pickup(g):
	for r in g.street().rigs:
		if r.available and r.visible and r.pickup: return r
	return null

func prepare(g):
	var r = pickup(g)
	var h = g.life.haul
	var q = g.life.routes
	var a := T.variation(3,1,85,3,0)
	a[T.EVENT] = T.STALL
	a[T.SKY] = T.RAIN
	a[T.PACK] = [[0,0,0,0,0],[5,0,0,0,0]]
	var target := T.end_centre(a)+Vector3.UP*.826
	a[T.PACK][0] = T.pose_row(0,target,.0)
	a[T.PACK][1] = T.pose_row(5,T.beginning(a,1),T.direction(a))
	if not q.save(0,{"n":1,"runs":[a,[]],"wins":0}) or not r: return g.fail("first consignment")
	q.reconcile()
	r.position = Vector3(558.,.043,-12.)
	r.rotation = Vector3(.0,PI*.5,.0)
	r.force_update_transform()
	r.update_gear()
	var d: Dictionary = h.units[K]
	d.b.global_transform = h.hook(r,d).translated_local(Vector3(.243,.135,.04))
	h.latch(K,r.machine_id)
	h.publish()
	q.checkpoint_now()

func step(g,dt: float) -> bool:
	var r = pickup(g)
	var h = g.life.haul
	var q = g.life.routes
	var guest: bool = g.my==1
	var a: Array = q.sheet().runs[0]
	if g.marker>32.:
		g.fail("route timer")
		return false
	if g.marker>alert:
		alert += 6.
		print("Field QA delivery ",g.my," step ",g.step_id," positions ",r.position," ",g.players[1].position," ",q.sheet()," ",q.pack()," ",h.pack()," seat ",g.seat," cursor ",g.life.cursor," flags ",[loss,travel,max_error,timer])
	if a.is_empty() or not r: return false
	if g.step_id<4 and h.body(K) and h.units[K].rig==r.machine_id:
		var gap: float = h.hook(r,h.units[K]).origin.distance_to(h.body(K).global_position)
		if absf(r.speed)>1.61:
			max_error = maxf(max_error,gap)
			travel += 1
		if q.engine(r): loss += 1
	match g.step_id:
		0:
			if not h.body(K) or a[T.DONE]!=1 or h.body(29) or h.units[K].rig!=r.machine_id: return false
			locked = true
			initial = r.position
			if not guest:
				g.set_actor(1,q.flat(r.to_global(Vector3(-1.9,.04,r.spec[5]))))
				g.set_actor(0,Vector2(552.,-20.3))
				g.mark(Vector2(556,-11))
			else:
				if g.life.cursor[0]!=Vector2(556,-11) or not q.near(1,q.flat(r.position),3.): return false
				g.request("ride")
			g.step_id = 1
		1:
			if r.pilot!=1 or not g.seat[1]: return false
			if guest:
				timer += dt
				g.motion[1] = Vector2(.0,-1.)
				if timer<9.514: return false
				g.motion[1] = Vector2.ZERO
				g.mark(Vector2(551,-11))
			elif g.life.cursor[1]!=Vector2(551,-11): return false
			g.step_id = 2
		2:
			if absf(r.speed)>.079 or q.engine(r): return false
			if not int(a[T.EFFECT])&T.APPLIED or loss<100 or max_error>.12 or travel<45 or not locked:
				g.fail("power and grip "+str([a[T.EFFECT],loss,max_error,travel]))
				return false
			if guest: g.request("ride")
			g.step_id = 3
		3:
			if g.seat[1] or r.pilot==1: return false
			if not guest:
				g.set_actor(1,q.flat(r.to_global(Vector3(-1.539,.03,1.41))))
				g.mark(q.flat(r.position).round())
			else:
				var action: String = h.local_action(1,"strap")
				if not action.begins_with("release/30/"): return false
				h.request(action)
				h.request(action)
			g.step_id = 4
		4:
			if not h.body(K) or h.units[K].rig!=-1: return false
			if guest:
				g.mark(q.flat(r.position).round()+Vector2(2,-3))
			elif g.life.cursor[1]==q.flat(r.position).round()+Vector2(2,-3):
				var b: RigidBody3D = h.body(K)
				b.transform = Transform3D(Basis.IDENTITY,T.end_centre(a)+Vector3.UP*1.167)
				b.linear_velocity = Vector3(.232,-.697,.318)
				b.angular_velocity = Vector3.ZERO
				b.sleeping = false
			else: return false
			g.step_id = 5
		5:
			if a[T.DONE]!=3 or h.body(K) or h.body(K-1): return false
			if g.book.data.cash!=130 or q.sheet().wins or q.sheet().n!=1 or a[T.BASE]!=-1 or r.position.distance_to(initial)<12.:
				g.fail("settled too early")
				return false
			print("Receipt 39 side ",g.my," outage ",loss," drive ticks ",travel," deck error ",max_error," metres ",r.position.distance_to(initial)," units ",h.units.size()," before base ",g.book.data.cash)
			return true
	return false
