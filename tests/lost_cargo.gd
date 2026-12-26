extends "res://tests/field_replay.gd"

func run():
	await begin(16)
	# A thin obstruction separates the field worker from the fallen parcel.
	var wall := StaticBody3D.new()
	s.add_child(wall)
	wall.collision_layer = 1
	wall.position = at(0,16,2.2)
	g.solid(wall,Vector3.ZERO,Vector3(.14,4.8,5.1))
	g.players[0].position = at(-1.25,16,.04)
	g.players[1].position = at(2.06,16,.04)
	var j := 2
	s.pin(j,s.LOOSE,Transform3D(Basis.IDENTITY,at(1.21,16,.48)))
	await advance(31)
	action(1,"grab")
	check(s.hand[1]==j,"other worker has the parcel")
	g.sprinting[0] = true
	action(0,"recover")
	check(s.hand[1]==j and s.state[j]==s.LOOSE,"recall cannot steal")
	action(1,"grab")
	await advance(58)
	g.sprinting[0] = false
	action(0,"recover")
	check(s.state[j]==s.LOOSE and s.goods[j].position.x>0,"no regular recovery through wall")
	g.sprinting[0] = true
	action(0,"recover")
	check(s.state[j]==s.RACK and s.goods[j].position.distance_to(s.start_pose[j].origin)<.01,"obstructed cargo back at source")
	sync()
	await advance(27)
	var stand := StaticBody3D.new()
	s.add_child(stand)
	stand.position = at(-1,14,3.05)
	g.solid(stand,Vector3.ZERO,Vector3(2.1,.16,2.1))
	s.pin(j,s.LOOSE,Transform3D(Basis.IDENTITY,at(-1,14,3.81)))
	await advance(46)
	action(0,"recover")
	check(s.state[j]==s.RACK and s.goods[j].position.distance_to(s.start_pose[j].origin)<.01,"out of reach on canopy")
	save_resume()
	await advance(20)
	sync()
	check(g.work_done==0 and s.hand==[-1,-1] and s.state[j]==s.RACK and g.book.data.rows.is_empty(),"no duplicates, lost progress or money")
	g.free()
	viewer.free()
	await process_frame
	if not failures: print("PASS lost cargo behind barrier, high shelf, other grip protected and resume")
	quit(int(failures>0))
