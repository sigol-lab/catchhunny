extends "res://tests/contract_play.gd"
var c
var h

func side(p: int):
	place(p,c.flat(c.cart().position)+Vector2(-.26 if p==0 else .68,1.21))
	g.players[p].rotation.y = PI

func start():
	await town()
	g.solo.assist = false
	c = g.life.snacks
	h = g.life.haul
	var coin: int = g.book.data.cash
	for k in 4:
		check(c.venue(c.position_of(k))==k,"site recognition")
	place(0,c.vendor(0)+Vector2(0,1.43))
	await frames(7)
	click()
	await frames(3)
	check(g.life.journal.visible,"real bakery offer")
	g.life.journal.close()
	c.request("hire/0/0")
	c.request("hire/0/0")
	await frames(48)
	check(c.cart()!=null and c.sheet().left==3 and g.book.data.cash==coin-30,"one hire "+str(c.sheet()))
	if not c.cart(): return await end("")
	side(0)
	side(1)
	await frames(6)
	g.life.intercept("ride")
	await frames(8)
	print("Opened ",c.sheet()," P ",c.here(0)," cart ",c.cart().position," booth ",c.counter())
	check(c.opened() and c.meal()==0 and not h.unsecured(52),"open in village")
	if not c.opened(): return await end("")
	for j in 3:
		var p := j%2
		switch(p)
		side(0)
		side(1)
		await frames(9)
		check(c.meal()==j and not c.ready(),"customer order")
		var before: int = c.rev()
		c.request(c.serve_key())
		check(c.rev()==before,"no early sale")
		if j==0:
			g.life.intercept("strap")
			await frames(2)
			click()
			await frames(3)
			var peak: float = c.dish().position.y
			var turn := 1.
			for k in 53:
				await frames(1)
				peak = maxf(peak,c.dish().position.y)
				turn = minf(turn,c.dish().basis.y.y)
			print("Pancake peak ",peak," up dot ",turn," ready ",c.ready()," flight ",c.flight)
			check(peak>c.plate().y+.17 and turn<-.58,"physical flip")
		elif j==1:
			click()
			await frames(190)
			check(not c.ready() and is_zero_approx(c.tilt) and c.amount<.24,"overflow reuses same cup")
			click()
			await frames(92)
			click()
			await frames(8)
		else:
			click()
			await frames(4)
			switch(1)
			click()
			await frames(4)
			g.life.intercept("strap")
			await frames(6)
			switch(p)
		check(c.ready() and c.rev()==before+1,"finished "+str([j,c.sheet(),c.amount,c.squeeze,c.pan,c.flight,c.token]))
		if not c.ready(): return await end("")
		if j==1:
			g.configure_work(g.Job.HOME,false)
			await frames(9)
			g.configure_work(g.Job.VILLAGE,false)
			await frames(28)
			check(c.ready() and c.dish() and h.units.keys().count(c.FOOD)==1,"packed food after interruption")
			side(p)
			await frames(6)
		switch(p)
		click()
		await frames(6)
		check(h.grip[p]==c.FOOD,"picked meal "+str([h.grip,c.dish().position,c.here(p),h.locate(p,1.98)]))
		if j==0:
			place(1,c.flat(c.cart().position)+Vector2(1.46,1.17))
			await frames(4)
			g.life.intercept("punch")
			await frames(3)
			switch(1)
			c.request("catch/"+str(c.rev()))
			await frames(46)
			check(h.grip[1]==c.FOOD,"partner catch "+str([h.grip,c.dish().position]))
			p = 1
		place(p,c.counter()+Vector2(.38,1.04))
		await frames(4)
		var packet0: String = c.serve_key()
		g.life.intercept("ride")
		c.request(packet0)
		await frames(6)
		print("Receipt ",j," ",c.sheet())
		check(c.sheet().served==j+1 and not c.ready() and h.grip[p]<0,"receipt advances once")
		if errors: return await end("")
	check(g.book.data.cash==coin+110 and not c.cart() and not c.dish() and c.sheet().fans==7,"money, cleanup, memory")
	await end("4.6 bakery, toss and catch, overflow, shared press, three customers, restore packed dish and exact receipts")
