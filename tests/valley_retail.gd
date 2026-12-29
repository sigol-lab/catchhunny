extends "res://tests/contract_play.gd"
const Shops = preload("res://valley/shops.gd")
const Front = Shops.Decor
var shop
var freight
var score := 0

func token(op: String,k: int,suffix:="") -> String:
	return "%s/%d/%d"%[op,shop.rev(),k]+("/"+suffix if suffix else "")

func call_it(op: String,k: int,suffix:=""):
	shop.request(token(op,k,suffix))

func setup_store():
	await town()
	s = g.street()
	shop = g.life.shops
	freight = g.life.haul
	g.book.data.cash = 15500
	score = 15500
	g.solo.assist = false

func at_shop(k: int,p:=0):
	place(p,shop.counter(k)+Vector2(1.81,1.114))
	await frames(29)
	check(shop.parcels.has(k) and shop.by_shop(p,k),"inside "+str(k)+"  "+str(shop.here(p)))

func buy(k: int):
	await at_shop(k)
	var purchase = token("buy",k)
	shop.request(purchase)
	shop.request(purchase)
	score -= Shops.COST[k]
	check(shop.book().stores[k][0]==1 and g.book.data.cash==score,"acquired "+str(k)+" once")

func until(k: int,stage: int,limit: int) -> bool:
	for i in limit:
		if shop.visitors[k].phase==stage: return true
		await step()
	check(false,"customer state "+str(stage)+" k="+str(k)+" "+str(shop.visitors[k])+" "+str(shop.book().stores[k])+" near="+str(shop.here(0)))
	return false

func start():
	await setup_store()
	var pre := Shops.empty()
	pre.v = 1
	check(Shops.valid(JSON.parse_string(JSON.stringify(pre))),"empty JSON store")
	call_it("buy",2)
	check(g.book.data.cash==score,"remote buy")
	for k in 4:
		await buy(k)
		if errors: return await end("")
		check(g.life.valid(JSON.parse_string(JSON.stringify(g.life.state()))),"JSON contract")
		if errors: return await end("")
		var b = g.life.journal
		click(Vector2(612,351))
		await frames(3)
		check(b.visible and b.section==g.life.modules.find(shop) and shop.choices==k,"counter via mouse "+str(k)+" "+shop.cue(0))
		if errors: return await end("")
		shop.rename(k)
		check(b.prompt.visible,"name prompt")
		b.accept_text("입력/오류")
		check(b.prompt.visible,"slash rejected")
		b.accept_text("우리 둘 "+str(k+1)+"호점")
		check(not b.prompt.visible and shop.book().names[k]=="우리 둘 "+str(k+1)+"호점","rename")
		shop.change_hours(k)
		b.accept_text("20-4")
		check(not shop.open(shop.book().stores[k]),"closed at dawn")
		b.close()
		call_it("open",k)
		check(not shop.open(shop.book().stores[k]),"closed hours")
		call_it("sign",k)
		call_it("hours",k,"0/0")
		check(shop.open(shop.book().stores[k]),"24 hours")
		for j in 3:
			call_it("plan",k,"-1/%d/%d/-100/0/1"%[k*3+j,j*192-190])
		call_it("plan",k,"-1/1/0/-100/2/1")
		check(shop.book().rooms[k].size()==3,"overlap rejected "+str(shop.book().rooms[k]))
		var auto := k%2==1
		if auto:
			var slip := token("hire",k)
			shop.request(slip)
			shop.request(slip)
			score -= Shops.WAGES[k]
			check(shop.book().stores[k][5]==6 and g.book.data.cash==score,"single paycheck")
		if not await until(k,Shops.WAIT,645): return await end("")
		check(shop.path.has(k) and shop.path[k].npc.position.z<4.45,"in front")
		if auto:
			if not await until(k,Shops.WORK,194): return await end("")
		else:
			var cmd = shop.local_action(0,"grab")
			click(Vector2(613,345))
			await frames(3)
			shop.request(cmd)
			check(shop.visitors[k].phase==Shops.WORK and shop.visitors[k].service==0,"manual input "+str(k))
		await run_for(48)
		if k>=2: check(shop.path[k].van.body.visible,"service car")
		var loc = Chapter.point(Front.PLOTTED[k])
		await shot("34-store%d"%k,loc+Vector3(1.42,1.6,1.07),loc+Vector3(6.387,10.81,14.887))
		if not await until(k,Shops.LEAVE,240): return await end("")
		score += Shops.INCOME[k]
		check(g.book.data.cash==score and shop.book().stores[k][4]==0 and shop.book().stores[k][5]==(5 if auto else 0),"one sale")
		check(g.book.data.rows[0][2]==Front.TITLES[k]+" · 매출","ledger")
		if errors: return await end("")
	place(0,Vector2(572,-12))
	await run_for(72)
	check(shop.parcels.is_empty() and shop.path.is_empty(),"distant deactivation")
	var state = shop.book().duplicate(true)
	g.calendar.advance(24100.)
	await run_for(112)
	check(Shops.valid(shop.book()) and shop.book()==state and g.book.data.cash==score,"no catch-up")
	await end("3.4 four shops, 12 interiors, Unicode editing, 4 visitors, 2 staff and 2 manual, 10 days without idle expenses")
