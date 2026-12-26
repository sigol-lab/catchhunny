extends "res://tests/field_replay.gd"
## Only stage the incoming cargo and workers. No mutation of progress,
## address, credit, or ticket. The host must distinguish a throw from rest.
func incoming(i: int,where: Vector3,vel:=Vector3.ZERO):
	s.pin(i,s.LOOSE,Transform3D(Basis.IDENTITY,where))
	s.goods[i].linear_velocity = vel
	s.goods[i].sleeping = false

func run():
	await begin(44)
	var target: Vector3 = s.mill(s.ticket(0))
	var wrong: Vector3 = s.mill(1-s.ticket(0))
	incoming(0,target+at(0,0,1.82),Vector3.UP*.49)
	await advance(4)
	print("first sample ",s.state[0]," location ",s.goods[0].position," work ",g.work_done)
	check(s.state[0]==s.LOOSE and s.goods[0].position.y>1.5 and g.work_done==0,"weightless apex is not a landing")
	incoming(0,wrong+at(0,0,.82))
	await advance(68)
	check(s.state[0]==s.LOOSE and g.work_done==0,"incorrect weighbridge")
	incoming(0,target+at(0,0,s.dims[0].y*.5+.02))
	await advance(6)
	check(s.state[0]==s.LOOSE and g.work_done==0,"settling not complete")
	# The two handles are on opposite ends. A new grip cancels settling.
	for p in 2:
		g.players[p].position = target+at((2*p-1)*(s.dims[0].x*.5+.66),0,.01)
		g.players[p].force_update_transform()
		action(p,"grab")
	check(s.hand==[0,0],"re-grip before weighing")
	await advance(30)
	check(s.hand==[0,0] and s.state[0]==s.LOOSE and g.work_done==0,"held cargo not booked")
	action(1,"grab")
	await advance(12)
	check(s.hand==[0,-1] and s.state[0]==s.LOOSE,"second worker still holds weight")
	action(0,"grab")
	for p in 2:
		g.players[p].position = target+at((p*2-1)*5.,6.,.01)
		g.players[p].force_update_transform()
	await advance(3)
	check(g.work_done==0,"no stale timer on release")
	incoming(1,target+at(0,-2.6,1.67))
	await advance(122)
	check(s.stage==1 and g.work_done==4 and s.state[0]==s.FIXED and s.state[1]==s.FIXED,"one pair booked when both stop")
	save_resume()
	await advance(91)
	sync()
	check(s.stage==1 and g.work_done==4 and g.book.data.rows.is_empty(),"no early payment after resume")
	g.free()
	viewer.free()
	await process_frame
	if not failures: print("PASS weighbridge apex, wrong zone, interrupted landing, opposite grips, simultaneous cargo and resume")
	quit(int(failures>0))
