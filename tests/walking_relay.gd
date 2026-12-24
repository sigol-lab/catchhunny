extends "res://tests/field_replay.gd"
# Work only through player controls. Leave the delivery van at the dock,
# send the labelled parcel down the road on foot and hand it to the partner.
func run():
	await begin(16)
	var van_at: Vector3 = s.van.position
	var box := 0
	var stop_at: Vector3 = s.doorstep(s.address(box))
	await one(0,s.home_spot(box),1.05)
	action(0,"grab")
	action(0,"punch")
	check(s.hand[0]==box,"first courier picks up invoice")
	await one(0,at(-3.31,35.43))
	await one(0,at(-3.31,24.3))
	await one(0,at(0,18.8))
	await one(0,at(0,.5))
	await advance(24)
	action(0,"grab")
	await advance(49)
	check(s.state[box]==s.LOOSE and s.hand==[-1,-1] and g.work_done==0,"roadside handoff")
	await one(0,at(-3,1))
	save_resume()
	await one(1,at(2.76,24.35))
	await one(1,at(0,18.8))
	await one(1,s.goods[box].position,1.16)
	action(1,"grab")
	check(s.hand[1]==box,"partner takes the same parcel after reload")
	if variant:
		action(1,"strap")
	if s.upper(box): action(1,"ride")
	await one(1,at(0,-40.6))
	await one(1,at(stop_at.x,-42))
	await one(1,stop_at+at(0,1.1))
	await advance(25)
	action(1,"grab")
	await advance(110)
	sync()
	check(s.received==1 and g.work_done==1 and peer.work_done==1,"foot delivery")
	check(s.van.position.distance_to(van_at)<.13 and g.book.data.rows.is_empty(),"parked van, no premature payment")
	var walked: float = travel[0]+travel[1]
	check(walked>110.,"actual walk across the lot")
	g.free()
	viewer.free()
	await process_frame
	if failures==0: print("PASS foot relay ",roundi(walked),"m, roadside save, parked van, second courier, variant=",variant)
	quit(int(failures>0))
