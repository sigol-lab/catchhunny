extends "res://tests/road.gd"
## Independent drop fixtures cover every size, finish and price. The companion
## continuous walk and two-process cases cover acquisition and transport.
const F = preload("res://valley/finds.gd")
const A = F.A
const Y = F.Yard
var f
var h

func start():
	await town()
	f = g.life.finds
	h = g.life.haul
	place(0,Y.SHOP+Vector2(-2.6,2.5))
	place(1,Y.SHOP+Y.OWNER+Vector2(.72,.44))
	await frames(34)
	var work := 0
	for k in F.COUNT:
		var b = h.make(k,k,32*(k%8),F.point(Y.SHOP,A.SIZE[k].y*.5+.39))
		check(is_instance_valid(b),"drop %d"%k)
		await frames(58)
		check(f.active_pad()==k and not h.body(k),"machine %d docking"%k)
		if errors: return await end("")
		var old = f.tag(k)
		switch(1)
		f.request("sell/"+old)
		f.request("polish/"+old+"/0/0")
		check(not f.sheet().rows[k][F.BITS],"distant work blocked")
		switch(0)
		for j in [2,4,3,0,1]:
			if not A.TASKS[k]&(1<<j): continue
			work += 1
			place(0,Y.SHOP+Y.TOOLS[j]+(Vector2.DOWN if j>=2 else Vector2.RIGHT)*1.37)
			await frames(3)
			if j==3: key(KEY_Q)
			var prior = f.local_action(0,"grab")
			click()
			f.request(prior)
			await frames(5)
			if k==0 and j==0: await shot("31-gold",F.point(Y.SHOP,1.18),F.point(Y.SHOP+Vector2(2.6,4.45),2.48))
			check(f.sheet().rows[k][F.BITS]&(1<<j)!=0,"tool %s reaction %d at %s"%( [prior,k,f.here(0)] ))
		check(f.sheet().rows[k][F.PLACE]==F.STOCK,"repair %d"%k)
		if errors: return await end("")
		place(0,Y.SHOP+Vector2(-2.6,2.5))
	var data = f.sheet().duplicate(true)
	data.rows[0][F.BITS] = 7
	check(not F.valid(data),"no unfinished stock")
	var wealth: int = g.book.data.cash
	switch(1)
	var offered = f.tag(1)
	f.request("offer/"+offered)
	f.request("offer/"+offered)
	check(f.price(1)==896,"one counteroffer")
	f.request("offer/"+f.tag(1))
	f.request("offer/"+f.tag(1))
	check(f.price(1)==780,"offer withdrawn")
	f.request("auction/"+f.tag(1))
	f.request("sell/"+f.tag(1))
	check(g.book.data.cash==wealth and f.sale==1,"no sale during bids")
	await frames(271)
	check(f.sale<0 and f.price(1)==971,"best bid saved")
	var sale = f.tag(1)
	f.request("sell/"+sale)
	f.request("sell/"+sale)
	f.request("reset/"+f.tag(1))
	check(f.sheet().rows[1][0]==F.SOLD and g.book.data.cash==wealth+971,"one credit")
	g.calendar.restore(2401.)
	f.request("reset/"+f.tag(1))
	check(f.sheet().rows[1][0]==F.FIELD and f.sheet().rows[1][F.ROUND]==1,"next morning")
	switch(0)
	g.configure_work(g.Job.HOME,false)
	await frames(35)
	var placed := false
	for x in [-3.,0.,2.,4.]:
		for z in [-2.,-4.,1.]:
			g.players[0].position = Vector3(x,.18,z)
			g.players[0].rotation.y = 0.
			g.players[0].velocity = Vector3.ZERO
			await frames(3)
			f.request("home/"+f.tag(5))
			if f.sheet().rows[5][0]==F.HOUSE:
				placed = true
				break
		if placed: break
	check(placed and f.home_items.has(5),"exhibit at home")
	if not placed: return await end("")
	var key0 = f.tag(5)
	f.request("home/"+f.tag(10))
	check(f.sheet().rows[10][0]==F.STOCK,"overlap blocked")
	g.configure_work(g.Job.VILLAGE,false)
	await frames(23)
	g.configure_work(g.Job.HOME,false)
	await frames(23)
	check(f.home_items.has(5) and f.home_items[5][0].is_inside_tree(),"re-enter restored display")
	f.request("stow/"+key0)
	check(f.home_items.is_empty() and f.sheet().rows[5][0]==F.STOCK,"return to stock")
	await end("3.1 12 physical arrivals, %d operations, retries, 3 offers, auction, one sale, rollover, home/stow"%work)
