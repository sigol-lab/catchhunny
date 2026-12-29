extends "res://tests/valley_rescue.gd"
const Rig = preload("res://jobs/rig.gd")

func rig_at(t,at: Vector2,dir: float):
	t.position = Chapter.point(at,.04)
	t.rotation = Vector3(0,dir,0)
	t.speed = 0.
	t.force_update_transform()
	t.update_gear()
	here(0,t.to_global(Vector3(-1.958,.047,t.spec[5])))
	await run_for(12)
	key(KEY_F)
	await run_for(15)
	check(t.pilot==0,"driver "+str([t.kind,t.position,g.players[0].position]))

func start():
	await setup()
	if not await mobilize(0): return await end("")
	var trg := Aid.FIRST
	var b = h.body(trg)
	# Drop a real hand-grabbed log with a left click. No job action or tool.
	place(0,r.location(0)-Vector2(0,1.31))
	g.players[0].rotation.y = 0.
	await run_for(8)
	click()
	await run_for(26)
	check(h.grip[0]==trg,"drain grip "+str(h.grip))
	for t in 68: await step(Vector2.UP)
	check(r.book().bits==0 and h.grip[0]==trg and r.fit(0,r.location(0)).is_finite(),"still carried "+str([r.book(),b.position,r.here(0),h.grip]))
	click()
	await run_for(39)
	check(r.solved(0) and h.grip[0]==-1 and g.life.motor.depth(r.center)<.6,"first log lowers water")
	var id0 = token("quit",0)
	r.request(id0)
	check(g.book.data.cash==initial_cash and g.life.motor.dynamic_water.is_empty(),"cancel")
	if not await mobilize(1): return await end("")
	r.request(id0)
	check(r.current==1,"stale cancel")
	s.bring_out(0,Rig.DOZER)
	var dozer = s.rigs[8]
	await rig_at(dozer,r.center+Vector2(-4.,10.49),0.)
	key(KEY_Q)
	await run_for(42)
	var contacted := false
	var moved := .0
	var rock = h.body(trg)
	var start0: Vector3 = rock.position
	var touch_speed := .0
	for j in 399:
		await step(Vector2.UP)
		if r.solved(0): break
		moved = maxf(moved,rock.position.distance_to(start0))
		touch_speed = maxf(touch_speed,rock.linear_velocity.length())
		if dozer.bucket.global_position.distance_to(rock.global_position)<2.: contacted = true
	print("CHECK dozer ",[dozer.position,dozer.bucket.global_position,dozer.speed,contacted,touch_speed,moved,r.book()])
	check(moved>3.1 and touch_speed>1. and r.solved(0) and contacted,"dozer and 242 kg stone")
	await end("3.5 drain by hand, expired cancellation, bulldozer hit and displaced 242kg rock %.2f m, maximum speed %.2f m/s"%[moved,touch_speed])
