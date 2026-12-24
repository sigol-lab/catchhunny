extends "res://tests/field_replay.gd"
# Place the parcel and the courier at the start of the last few metres.
# Nobody invokes drop/deliver or edits the score, address or invoice bits.
func label_box(j: int,p: int,wrap: bool):
	g.players[p].position = s.goods[j].position+at(0,1.,-.27)
	await advance(2)
	check(s.nearest(p)==j,"courier reaches parcel")
	if wrap: action(p,"strap")
	action(p,"punch")
	check(s.ticket&(1<<j)!=0,"invoice applied")
	g.players[p].position = at(2*p-1,36)
	await advance(28)

func shoot(j: int,door: int,z: float,speed: float,y:=.52):
	var origin: Vector3 = s.doorstep(door)+at(0,z,y)
	s.pin(j,s.LOOSE,Transform3D(Basis(Vector3.UP,.19),origin))
	s.goods[j].linear_velocity = Vector3.FORWARD*speed
	await advance(3)
	if speed>1: check(s.state[j]==s.LOOSE,"moving parcel cannot settle instantly")
	await advance(122)
	sync()

func run():
	await begin(16)
	var j := 2
	var door: int = s.address(j)
	await shoot(j,door,1.,0.)
	check(s.received==0,"unlabelled parcel")
	s.return_item(j)
	await label_box(j,0,false)
	if variant:
		await shoot(j,door,1.,0.)
		check(s.received==0,"science equipment needs wrapping")
		s.return_item(j)
		await label_box(j,1,true)
	await shoot(j,1 if door==0 else 0,1.,0.)
	check(s.received==0,"wrong recipient")
	save_resume()
	await shoot(j,door,2.68,3.35)
	check(s.received==1 and s.state[j]==s.STOWED,"slide parcel onto mat "+str(s.goods[j].position))
	var upper := 0 if variant else 1
	await label_box(upper,1,variant)
	await shoot(upper,s.address(upper),1.,0.)
	check(s.received==1,"floor is not upper shelf")
	var next := 3
	await label_box(next,0,variant)
	await shoot(next,s.address(next),1.13,0.,2.35)
	if variant and s.received==1:
		print("stack position ",s.goods[next].position," bottom ",s.goods[upper].position)
		check(s.goods[next].position.y>.77 and s.state[next]==s.LOOSE,"stack cannot count as floor delivery")
		# Push the upper parcel sideways off the obstructing box.
		s.goods[next].apply_central_impulse(Vector3.RIGHT*s.goods[next].mass*3.95)
		await advance(134)
	check(s.received==2,"gravity delivery "+str(s.goods[next].position))
	await advance(130)
	sync()
	check(s.received==2 and g.work_done==2 and g.book.data.rows.is_empty(),"no duplicate or early settlement")
	g.free()
	viewer.free()
	await process_frame
	if failures==0: print("PASS slide, gravity, wrong address, labels, shelf, resume and no early payout, variant=",variant)
	quit(int(failures>0))
