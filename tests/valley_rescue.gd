extends "res://tests/contract_play.gd"
const Aid = preload("res://valley/rescue.gd")
const A = preload("res://valley/incidents.gd")
var r
var h
var total0 := 0
var initial_cash := 0
var modelled := 0

func setup():
	await town()
	s = g.street()
	r = g.life.rescue
	h = g.life.haul
	initial_cash = g.book.data.cash
	g.solo.assist = false
	g.solo.follow = false
	await run_for(12)

func token(op: String,id: int) -> String:
	return "%s/%d/%d"%[op,r.rev(),id]

func mobilize(id: int) -> bool:
	var start := token("report",id)
	switch(0)
	r.request(start)
	r.request(start)
	if r.current!=id:
		check(false,"cannot call "+str([id,r.book()]))
		return false
	var c: Vector2 = r.center
	place(0,c+Vector2(2.8,8.63))
	place(1,A.SUPPLY[r.book().lot]+Vector2(-2,1) if id==5 else c+Vector2(-6.87,-7.89))
	await run_for(100)
	check(Aid.valid(JSON.parse_string(JSON.stringify(r.book()))),"document "+str(r.book()))
	check(r.book().bits==0 and r.current==id and r.scenery,"premature resolution "+str(r.book()))
	for i in A.OBJECTS[id].size():
		var b = h.body(Aid.FIRST+i)
		if not b:
			check(false,"missing "+str([id,i,r.book(),h.units.keys()]))
			return false
		check(b.mass==A.KG[A.OBJECTS[id][i][0]],"weight")
		modelled += 1
	if images: await shot("35-%d"%id,Chapter.point(c,1.),Chapter.point(c+Vector2(12.,15.),11.))
	return true

func drop(i: int,at: Vector2,y:=.34):
	var b = h.body(Aid.FIRST+i)
	if not b:
		check(false,"missing load "+str([i,r.book()]))
		return
	b.transform = Transform3D(Basis.IDENTITY,Chapter.point(at,y+A.DIMS[r.model(i)].y*.5))
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.sleeping = false
	b.reset_physics_interpolation()

func unload(id: int,i: int):
	var c: Vector2 = r.center
	var b = h.body(Aid.FIRST+i)
	var pos := c+Vector2(i*3.-6.,8.14)
	if id==6:
		drop(i,pos,.09)
		place(0,pos+Vector2(-1.37,0.))
		await run_for(4)
		var stale := "stake/%d/%d"%[r.book().event-1,i]
		r.request(stale)
		check(not r.solved(i) and r.stake(0)==i,"cross-event lock "+str([i,r.book(),r.here(0),r.location(i)]))
		key(KEY_Q)
		await run_for(8)
	elif id in [3,5,7] or id==2 and i==4:
		var socket: int = i
		if id==3: socket = (i+2)%4
		if id==7: socket = (i+1)%3
		drop(i,c+A.TARGETS[id][socket]+Vector2(.16,0))
		await run_for(47)
	else:
		# Horizontal push at the centre of mass. The player never equips gear.
		b.apply_central_impulse(Vector3(0,1.2,12.*(1. if b.position.z>=c.y else -1.))*b.mass)
		await run_for(52)
	check(r.solved(i) and not h.body(Aid.FIRST+i),"failed "+str([id,i,r.book(),b.position if is_instance_valid(b) else "-"]))

func start():
	await setup()
	var village0: Array = g.village.index.fixed.duplicate()
	var motor = g.life.motor
	for id in [7,0,3,6,2,1,4,5]:
		if not await mobilize(id): return await end("")
		var center: Vector2 = r.center
		if id in [0,7]: check(motor.depth(center)>.64,"deep hazard")
		if id in [1,2]: check(motor.soil(center)>.36,"traction")
		if id==6:
			var measure: Vector2 = r.location(0)
			await run_for(38)
			check(measure.distance_to(r.location(0))>.055 and r.book().bits==0,"wind")
		if id==7:
			place(1,center+Vector2(-6,0))
			for t in 224: await step(Vector2.ZERO,Vector2.RIGHT)
			check(not r.solved(3),"no early completion")
			place(1,center+Vector2(-6.44,-7.81))
		for i in range(A.OBJECTS[id].size()-1,-1,-1):
			await unload(id,i)
			if id==0 and i==1: check(motor.depth(center)<.65,"draining")
			if errors: return await end("")
		if id==7:
			check(r.book().bits==7 and motor.depth(center)<.15 and r.level(center)>.42,"no automatic crossing")
			place(1,center+Vector2(-6.,0.))
			await run_for(20)
			for t in 380:
				await step(Vector2.ZERO,Vector2.RIGHT)
				if r.solved(3): break
			check(r.solved(3),"bridge "+str([r.here(1),r.crossed,r.book()]))
		r.checkpoint_now()
		await run_for(125)
		total0 += A.PAY[id]
		check(g.book.data.cash==total0+initial_cash and r.current==-1 and not r.scenery and not r.gusts and not r.bridge,"resolve "+str([id,r.book(),g.book.data.cash,total0]))
		check(motor.dynamic_water.is_empty(),"unload pools")
		if errors: return await end("")
	check(village0==g.village.index.fixed,"no permanent loss")
	check(r.book().won==8 and r.book().event==8,"no duplicate")
	check(g.live_frame().size()<=1076,"frame cap")
	await end("3.5 all eight road emergencies, %d physically resolved objects, wind, drains, crossing and %d paid once"%[modelled,total0])
