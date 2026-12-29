extends "res://tests/contract_play.gd"
func start():
	await town()
	g.solo.assist = false
	var b = g.life.barge
	var s = g.street()
	var pets = s.pets
	var pet := 16
	place(0,Vector2(-12,41))
	pets.animals[pet].pos = Vector2(-12,42.19)
	pets.animals[pet].pace = 0.
	pets.animals[pet].left = 9.
	s.contacts.users[s.traffic.N+pet].retire()
	g.request("liftpet")
	await frames(7)
	check(pets.carried[0]==pet,"pet in arms")
	var a: Vector2 = b.address(b.Art.HELM)+Vector2(-1.,0)
	place(0,a,.694)
	await frames(26)
	key(KEY_F)
	await run_for(6)
	check(b.pilot==0 and pets.carried[0]==pet,"owner holding pet at helm "+str([b.pilot,pets.carried]))
	if errors: return await end("")
	key(KEY_Q)
	await run_for(49)
	for i in 155: await step(Vector2.UP)
	var x0: float = b.point0.x
	check(x0>781 and b.heel>.01 and b.job()<0 and pets.carried[0]==pet,"day cruise without a job")
	b.peer_left(0)
	await run_for(141)
	check(b.pilot<0 and b.anchor and b.point0.x<x0+.2 and b.velocity.length()<.05,"anchor on lost pilot")
	var original: int = g.book.data.cash
	place(1,b.office(1)-Vector2(.73,1.08),.67)
	await frames(8)
	switch(1)
	b.request("call/"+str(b.rev()))
	check(b.point0.x<800.,"refuse occupied recall from other bank")
	place(0,Vector2(836,-184),.027)
	await run_for(7)
	check(b.here(0).x<772. and pets.carried[0]==pet,"pet and player rescued")
	b.request("call/"+str(b.rev()))
	await run_for(35)
	check(b.dock==1 and b.sheet().port==1 and g.book.data.cash==original,"empty ship brought to office")
	place(1,Vector2(939,-182.22),.67)
	for j in 527: await step(Vector2.ZERO,Vector2.RIGHT)
	check(b.here(1).x>969.8,"walk ashore through eastern opening "+str(b.where(1)))
	await end("4.7 pet aboard, pilot exit stops drift, occupied recall refused, water rescue and eastern shore")
