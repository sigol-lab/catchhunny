extends "res://tests/starlight_market.gd"

func unseat(p: int,z: float):
	if c.sitting(p): await controls(p,"ride")
	at(p,Vector3(-.616,.0,z))
	await run_for(5)

func upright(b: RigidBody3D):
	b.transform = Transform3D(c.deck.basis,j.mail_origin())
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.reset_physics_interpolation()

func tip():
	var b: RigidBody3D = j.mail()
	upright(b)
	b.basis = b.basis.rotated(b.basis.z,PI)
	await run_for(112)
	check(int(j.sheet().hurt)==1,"damaged "+str([j.sheet(),c.deck.to_local(b.global_position),b.basis.y.y,j.quiet,j.resetting]))

func outside():
	var b: RigidBody3D = j.mail()
	b.global_position = Vector3(84.,.331,-28.)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	await run_for(48)
	check(not j.delivered(),"lost parcel stays lost")

func seat(p: int):
	if c.sitting(p): return
	at(p,Vector3(.0,.0,-3.18-1.14*p))
	await controls(p,"ride")
	check(c.sitting(p),"sit back")

func mail_run():
	await seat(0)
	await seat(1)
	await repeat_mode(3)
	await run_for(14)
	check(j.postal() and j.mail() and j.delivered() and int(j.sheet().hurt)==0,"new package "+str([j.sheet(),h.units.keys()]))

func start():
	await first()
	if errors: return await end("")
	var cash: int = g.book.data.cash
	var count: int = g.book.data.rows.size()
	await mail_run()
	if errors: return await end("")
	var origin: int = rail.dock
	var cancel0: String = "abort/"+str(rail.stamp)
	c.request(cancel0)
	c.request(cancel0)
	await run_for(20)
	check(not j.running() and not j.sheet().live and not j.mail() and not rail.running and rail.dock==origin and not j.sheet().trips[3],"abort loose package at last stop")
	if errors: return await end("")
	await mail_run()
	c.request(cancel0)
	j.finish()
	check(j.postal() and j.mail() and g.book.data.cash==cash,"late cancellation and settlement ignored")
	await tip()
	await unseat(0,2.81)
	switch(0)
	j.request("pack/"+str(j.rev()))
	check(j.sheet().hurt==1,"no remote repair")
	await unseat(1,-4.415)
	await controls(1,"ride")
	check(j.sheet().hurt==0 and not c.sitting(1),"F guest repaired rather than seated")
	await controls(1,"strap")
	check(h.units[56].rig==63,"repaired and tied on rack "+str([h.units[56].rig,c.local_pos(1),h.locate(1,2.)]))
	await seat(0)
	await seat(1)
	if errors: return await end("")
	await final_curve()
	j.finish()
	check(j.sheet().trips==[1,0,0,1] and g.book.data.cash==cash+235 and not j.mail() and not h.aboard(63),"protected parcel paid once")
	await mail_run()
	await tip()
	await final_curve()
	check(j.sheet().trips[3]==2 and g.book.data.cash==cash+370 and not j.mail(),"bruised parcel reduced price")
	await mail_run()
	await outside()
	await final_curve()
	check(j.sheet().trips[3]==3 and g.book.data.cash==cash+370 and not j.mail(),"lost parcel no reward")
	await mail_run()
	await unseat(0,1.)
	await outside()
	switch(0)
	var token: String = "restore/"+str(j.rev())
	j.request(token)
	j.request(token)
	await run_for(6)
	check(j.mail() and h.units.keys().count(56)==1 and j.sheet().hurt==2,"one recall awaiting inspection "+str(j.sheet()))
	await seat(0)
	await final_curve()
	check(j.sheet().trips[3]==4 and g.book.data.cash==cash+370 and not j.mail() and g.book.data.rows.size()==count+2,"no reward on uninspected recall")
	await mail_run()
	await unseat(0,1.)
	await outside()
	switch(0)
	j.request("restore/"+str(j.rev()))
	await unseat(1,-4.25)
	await controls(1,"ride")
	check(j.sheet().hurt==0,"crew accepted recalled item")
	await seat(0)
	await seat(1)
	await final_curve()
	check(j.sheet().trips[3]==5 and g.book.data.cash==cash+605 and g.book.data.rows.size()==count+3 and not j.mail(),"loose upright parcel "+str([j.sheet(),g.book.data.cash]))
	await end("5.0 mail, abort and reissue, two-player F + Q, damaged, missing, recovered only, carried loose after recheck")
