extends "res://tests/contract_play.gd"
## Geometry audit separate from the NPC/character run. Place freight at
## known approach poses; Godot contacts decide stability, orientation,
## target colour, wash time and which bits get saved.
const T = preload("res://valley/ticket.gd")
const JOBS := [3,4,5,8,9,28,22,13]
var routes
var h
var volumes := 0
var dirty := 0

func candidate(kind: int,serial: int) -> Array:
	var family := 0
	for i in T.POOLS.size():
		if kind in T.POOLS[i]:
			family = i
			break
	var a := T.variation(JOBS[family],serial,kind,kind%11,(kind+3)%9)
	a[T.WALL] = int(kind/2)%4
	a[T.EVENT] = kind%3
	a[T.SKY] = kind%5
	a[T.PACK] = [[kind,0,0,0,0]]
	a[T.PACK][0] = T.pose_row(kind,T.beginning(a,0),T.direction(a))
	return a

func sample(tr: Transform3D,local: Vector3,span: Vector3,hint: String):
	var space := g.players[0].get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = span
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = box
	params.collision_mask = 1
	params.transform = s.scenery.global_transform*tr*Transform3D(Basis.IDENTITY,local)
	var hits := space.intersect_shape(params,6)
	volumes += 1
	if hits:
		var ob = hits[0].collider
		check(false,"obstruction "+str([hint,volumes,local,params.transform.origin,ob,ob.get_parent(),hits[0].shape]))

func inspect(a: Array):
	var frame := T.frame(a)
	var end := T.frame(a,true)
	var name := T.tag(a)
	var cellar: bool = T.START[a[T.SOURCE]][0]==T.CELLAR
	var y := T.source_height(a)
	var y2 := T.end_height(a)
	var x := 4.953*float(a[T.SIGN0])
	if cellar:
		# Swing from a side stall into the real central aisle below grade.
		var lane := T.cellar_lane(a)
		for q in 16:
			var f := q/15.
			sample(frame,Vector3(lane.x,1.36,lerpf(-6.71,lane.z,f)),Vector3(3.824,2.44,.31),name)
			sample(frame,Vector3(lerpf(lane.x,13. if a[T.SOURCE]==10 else -13.,f),1.36,lane.z),Vector3(.34,2.44,3.842),name)
	else:
		for j in 26:
			var t := j/25.
			var pos := Vector3(x,1.46+y*(1.-t),-1.224+10.82*t)
			sample(frame,pos,Vector3(3.92,2.46,.26),name)
	for j in 18:
		var t := j/17.
		var p := Vector3(0.,1.46+y2*(1.-t),-3.172+10.47*t)
		if y2==0.: p.z = lerpf(-2.08,2.41,t)
		sample(end,p,Vector3(3.92,2.46,.292),T.tag(a,true))

func trial(kind: int):
	var d = routes.sheet().duplicate(true)
	d.n += 1
	var a := candidate(kind,d.n)
	d.runs[0] = a
	var k := T.start_id(0)
	var family := T.group(a)
	var dim: Vector3 = T.LOADS[kind][T.SIZE]
	check(T.feasible(a) and routes.save(0,d),"plan "+str(kind))
	var at := T.point(a)+Vector2(.0,-4.86)
	place(0,at,T.Ground.elevation(at)+.1)
	await run_for(43)
	var b: RigidBody3D = h.body(k)
	check(b and b.mass==T.LOADS[kind][T.KG] and b.position.distance_to(T.beginning(a,0))<.432,"physical spawn "+str([kind,b.position if b else "-"]))
	if not b: return
	if kind<11: inspect(a)
	if kind in [0,4,7,9]:
		var center := T.frame(a)*Vector3(0.,T.source_height(a)+1.14,-5.6)
		var eye := T.frame(a)*Vector3(4.431,12.23,10.23) if kind!=9 else T.frame(a)*Vector3(.44,3.967,2.535)
		await shot("39_origin_%02d"%kind,s.scenery.to_global(center),s.scenery.to_global(eye))
	var ground := T.end_centre(a)
	var goal := T.frame(a,true)
	var pad := ground+Vector3.UP*(dim.y*.5+.187)
	if family==T.SORT: pad += goal.basis.x*1.938
	if family in [T.LEVEL,T.REPLANT]: b.rotation.z = PI
	b.position = pad
	b.linear_velocity = Vector3(0.,-.673,0.)
	b.angular_velocity = Vector3.ZERO
	place(0,routes.flat(ground)+Vector2(-2.,-1.83),ground.y+.11)
	await run_for(26)
	check(routes.sheet().runs[0][T.DONE]==0,"early "+str(kind))
	if family==T.RINSE:
		check(h.units[k].look&2==0 and routes.pending[0]>.0,"rinsing "+str(kind))
		dirty += 1
	if family in [T.SORT,T.LEVEL,T.REPLANT]:
		await run_for(43)
		check(h.body(k) and routes.sheet().runs[0][T.DONE]==0,"wrong bin or upside down "+str(kind))
		if not h.body(k): return
		b.position = pad-goal.basis.x*3.816 if family==T.SORT else pad
		b.rotation = Vector3(0.,.198,0.)
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.sleeping = false
	if kind in [3,9,21,7]:
		var eye := goal*Vector3(-5.2,8.42,10.48)
		await shot("39_arrival_%02d"%kind,s.scenery.to_global(ground+Vector3.UP*1.189),s.scenery.to_global(eye))
	await run_for(149 if family==T.RINSE else 85)
	check(not h.body(k) and routes.sheet().runs[0][T.DONE]==1,"receipt "+str([kind,routes.sheet(),b.position if h.body(k) else ""]))
	check(g.book.data.rows.size()==start_entries and g.book.data.cash==start_cash,"no job salary")
	d = routes.sheet().duplicate(true)
	d.runs[0] = []
	check(routes.save(0,d),"recycle bay")
	await run_for(3)

func start():
	await town()
	g.solo.assist = false
	start_entries = g.book.data.rows.size()
	start_cash = g.book.data.cash
	s = g.street()
	h = g.life.haul
	routes = g.life.routes
	for k in 24:
		await trial(k)
		if errors>15: break
	check(dirty>0,"rinse")
	check(not g.calendar.after_hours and g.calendar.localized==-1 and g.calendar.driver_weather==[-1,-1],"clock")
	await end("3.9 all 24 rigid shipments, 8 handover rules including wrong bin and inverted item, %d live collision sweeps, %d rinse"%[volumes,dirty])
