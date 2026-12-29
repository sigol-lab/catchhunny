extends "res://tests/starlight_visit.gd"

var c
var h
var bakery:=true
var heir
var restored:=false

func cook():
	var which:int=c.meal()
	var before:int=c.rev()
	switch(0)
	await run_for(9)
	g.life.hud(.18)
	check(g.life.cached_hint==c.cue(0) and g.life.at_kitchen(),"kitchen and HUD agree "+g.life.cached_hint)
	if which==0:
		key(KEY_Q)
		await run_for(6)
		click()
		await run_for(11)
		switch(1)
		key(KEY_F)
		await run_for(54)
	elif which==1:
		click()
		await run_for(10)
		check(c.tilt>.5 and c.amount>0 and heir.task()==-1,"first click pours without accepting a delivery")
		if errors: return
		await run_for(120)
		click()
		await run_for(9)
	else:
		click()
		await run_for(6)
		switch(1)
		click()
		await run_for(6)
		key(KEY_Q)
		await run_for(9)
	print("Cook ",which," ready ",c.ready()," holds ",h.grip," dish ",c.dish().position if c.dish() else "no dish")
	check(c.ready() and before+1==c.rev(),"meal ready "+str([which,c.sheet(),c.token,c.tilt,c.amount,c.squeeze,c.flight,c.cue(0)]))
	if errors: return
	switch(1)
	if h.grip[1]!=c.FOOD:
		click()
		await run_for(9)
	check(h.grip[1]==c.FOOD,"customer order in hand "+str([h.grip,c.here(1),c.dish().position,c.cue(1)]))
	if errors: return
	await walk(1,c.counter()+Vector2(.13,.97))
	if errors: return
	key(KEY_F)
	await run_for(13)
	check(not c.ready() and h.grip[1]==-1,"hand over meal")
	print("Receipt ",which," coins ",g.book.data.cash-initial_money," held ",h.grip)
	if errors or not c.opened(): return
	await walk(1,c.flat(c.cart().position)+Vector2(.62,1.21))

func shift():
	var partner:=0 if bakery else 1
	var shop:Vector2=c.vendor(partner)
	var approach:Vector2=c.flat(g.life.commons.pose(0 if bakery else 2).basis.z).normalized()
	print("Contact ",shop," approach ",approach)
	arrive_on_foot(0,shop+approach*8.45)
	arrive_on_foot(1,shop+approach*8.45+Vector2(3.12,0.))
	await run_for(38)
	await walk(0,shop+approach*1.27)
	if errors: return
	click()
	await run_for(8)
	var ui=g.life.journal
	check(ui.visible and ui.rows[partner][4].text.contains("빌리기"),"borrow food stand")
	if errors: return
	click(ui.rows[partner][4].get_global_rect().get_center())
	await run_for(64)
	check(c.cart()!=null and c.sheet().partner==partner and c.sheet().left==3 and g.book.data.cash==initial_money-30,"one charge")
	if errors: return
	if not bakery:
		var old:Vector2=shop+Vector2(2.49,1.13)
		check(c.flat(c.cart().position).distance_to(c.flat(heir.patron(2)))>5.46,"new counter leaves resident accessible")
		if restored:
			# Reconstruct the old rental point, then round-trip through a
			# real interior and save checkpoint before opening the counter.
			c.cart().position=c.world(old,.575)
			c.cart().linear_velocity=Vector3.ZERO
			await run_for(55)
			g.configure_work(g.Job.HOME,false)
			await run_for(18)
			g.configure_work(g.Job.VILLAGE,false)
			await run_for(39)
			check(c.cart() and c.flat(c.cart().position).distance_to(old)<.16,"pre-move rental position preserved")
			if errors: return
			arrive_on_foot(0,shop+approach*2.43)
			arrive_on_foot(1,shop+approach*8.45+Vector2(3.12,.0))
			await run_for(21)
	var at:Vector2=c.flat(c.cart().position)
	print("Cart at ",at)
	await walk(0,at+Vector2(-.632,1.26))
	if errors: return
	key(KEY_F)
	await run_for(12)
	check(c.opened() and c.meal()==partner and c.sheet().where==0,"opened near vendor "+str(c.sheet()))
	if approach.y<0:
		await walk(1,at+Vector2(2.141,-1.34))
		await walk(1,at+Vector2(2.141,1.86))
	await walk(1,at+Vector2(.62,1.21))
	if restored:
		check(heir.resident(0,heir.flat(heir.patron(2))) and heir.resident(1,heir.flat(heir.patron(2))),"original ambiguous positions")
	for i in 3:
		if errors: return
		check(c.sheet().served==i and c.sheet().left==3-i and c.meal()==(partner+i)%3,"matching order")
		await cook()
		if errors: return
	await run_for(60)
	check(not c.cart() and not c.dish() and c.sheet().fans==7 and c.sheet().served==3,"retire after three sales")
	check(g.book.data.cash==initial_money+110 and g.book.data.rows.size()==initial_count+4,"one cost and exactly three sales")
	check(heir.task()==-1 and not g.life.at_kitchen(),"no surprise job")
	if not bakery and not errors:
		await walk(0,heir.flat(heir.patron(2))+Vector2(1.31,.0))
		if errors: return
		click()
		await run_for(23)
		check(heir.task()==2 and h.body(50) and g.book.data.cash==initial_money+110,"accept water tank after service")

func start():
	await look_around()
	c=g.life.snacks
	heir=g.life.heirloom
	restored="--old-counter" in OS.get_cmdline_user_args()
	h=g.life.haul
	bakery="--tea" not in OS.get_cmdline_user_args()
	await shift()
	measured()
	var venue:="bakery" if bakery else ("restored tea house" if restored else "tea house")
	await end("4.6 approach %s, rent, open, flip, pour and press, carry all three orders and collect payment"%venue)
