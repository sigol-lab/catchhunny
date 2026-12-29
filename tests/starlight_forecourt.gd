extends "res://tests/contract_play.gd"
## Approach each public counter from the road before either district has
## been restored. Do not open a district or move cargo through a fence.
var blocks
var heir
var film0
var kitchen
var loads
func outward(block: int) -> Vector2:
	return heir.flat(blocks.pose(block).basis.z).normalized()

func approach(p: int,spot: Vector2,district: int,stand_off: float):
	var outside:=outward(district)
	var first:=spot+outside*7.44
	place(p,first,heir.world(first).y+.087)
	switch(p)
	await run_for(25)
	var aim:=spot+outside*stand_off
	for k in 225:
		var delta: Vector2=aim-heir.here(p)
		if delta.length()<.11: break
		var axis: Vector2=(delta*3.4).limit_length()
		if p==0: await step(axis)
		else: await step(Vector2.ZERO,axis)
	await run_for(13)
	print("Public approach ",p," district ",district," from ",first," to ",heir.here(p)," remain ",heir.here(p).distance_to(aim))
	check(heir.here(p).distance_to(aim)<.214,"walk up to "+str(spot))

func check_fence(n: int):
	var axis:=outward(n)
	var entry: Vector2=blocks.square(n,Vector3(0.,.0,21.))
	place(0,entry,heir.world(entry).y+.083)
	await run_for(26)
	for k in 261: await step(-axis)
	var depth:=axis.dot(heir.here(0)-blocks.square(n,Vector3.ZERO))
	print("Reached barrier along Z ",depth)
	check(depth>8. and depth<10.9 and not blocks.open(n),"shop stays closed, forecourt accessible")

func borrow():
	await approach(1,kitchen.vendor(1),2,1.29)
	if errors: return
	var coins: int=g.book.data.cash
	click()
	await run_for(7)
	var book=g.life.journal
	check(book.visible and book.rows[1][4].text.contains("빌리기"),"tea cart rental button")
	if errors: return
	click(book.rows[1][4].get_global_rect().get_center())
	await run_for(35)
	check(kitchen.cart()!=null and kitchen.sheet().partner==1 and kitchen.sheet().left==3 and g.book.data.cash==coins-30,"tea cart hired exactly once")
	if errors: return
	var spot: Vector2=kitchen.flat(kitchen.cart().position)
	await approach(1,spot,2,1.24)
	key(KEY_F)
	await run_for(11)
	check(kitchen.opened(),"can open the tea cart on the public side")

func start():
	await town()
	g.solo.assist=false
	g.solo.follow=false
	blocks=g.life.commons
	heir=g.life.heirloom
	kitchen=g.life.snacks
	film0=g.life.film
	loads=g.life.haul
	var cash:int=g.book.data.cash
	for n in [1,2]:
		check(not blocks.open(n) and blocks.picked(n),"fresh district "+str(n))
		await check_fence(n)
		if errors: return await end("")
	for i in 2:
		await approach(i,film0.at(0,i),2-i,1.196)
		if errors: return await end("")
		click()
		await run_for(13)
		check(film0.known(0,i),"talk to "+str(i))
		if errors: return await end("")
	await approach(0,heir.flat(heir.patron(0)),2,1.11)
	if errors: return await end("")
	click()
	await run_for(81)
	check(heir.task()==0 and loads.body(50)!=null,"accept from street")
	if errors: return await end("")
	heir.checkpoint_now()
	var old: Array=heir.sheet().pose.duplicate()
	check(old.size()>=3,"checkpoint of the original load")
	g.configure_work(g.Job.HOME,false)
	await frames(12)
	g.configure_work(g.Job.VILLAGE,false)
	await frames(36)
	check(heir.task()==0 and not blocks.open(2) and loads.body(50)!=null,"restored, still locked")
	if errors: return await end("")
	var floor0: Vector2=heir.flat(loads.body(50).position)
	check(floor0.distance_to(Vector2(old[0]*.01,old[2]*.01))<.1,"no forced cargo relocation")
	await approach(0,floor0,2,1.28)
	if errors: return await end("")
	click()
	await run_for(13)
	check(loads.grip[0]==50,"grab the old save from street")
	if errors: return await end("")
	key(KEY_Q)
	await run_for(19)
	for k in 197: await step(outward(2))
	var moved: float = (heir.flat(loads.body(50).position)-floor0).dot(outward(2))
	print("Restored clock moved out ",moved," m")
	check(moved>2.1 and loads.grip[0]==50 and g.book.data.cash==cash,"no free delivery or trapped object")
	click()
	await run_for(24)
	await borrow()
	check(not blocks.open(1) and not blocks.open(2) and g.book.data.cash==cash-30,"no unlock")
	await end("4.2/4.4/4.6 two locked gates, two street clues, old clock out on foot and hot drink stand open")
