extends "res://tests/road.gd"
const B = preload("res://village/motor_book.gd")
const Bay = preload("res://village/service_bay.gd")
const Fleet = B.Fleet
var shop
var ui
var start_cash := 0
var base_count := 0
var shots := false

func start():
	shots = "--pictures" in OS.get_cmdline_user_args()
	await town()
	g.album.folder = "res://.tests/road20/auction_"+str(OS.get_process_id())
	g.album.enabled = false
	ui = g.life.journal
	shop = g.life.workshop
	start_cash = g.book.data.cash
	base_count = g.book.data.rows.size()
	g.life.ask("shop/bid/0/0")
	check(shop.lot<0,"bid from far away")
	place(0,Fleet.ENTRY)
	place(1,B.WORK)
	await frames(8)
	click()
	await frames(2)
	check(g.motor_desk.menu.visible,"dealer button")
	click(Vector2(496,141))
	await frames(3)
	check(ui.visible and g.life.modules[ui.section]==shop,"journal from dealer")
	if not ui.visible:
		print("At ",shop.here(0)," ",g.motor_desk.menu.visible," ",g.life.journal.visible)
		await end("dealer")
		return
	if shots: await shot("bids17")
	key(KEY_1)
	g.life.ask("shop/bid/0/0")
	check(shop.waiting and shop.bid==B.opening(0),"one opening")
	await frames(77)
	check(shop.bid==B.opening(0)+5,"rival")
	key(KEY_1)
	await frames(90)
	ui.refresh()
	key(KEY_1)
	check(shop.row().is_empty() and shop.lot==0 and g.book.data.cash==start_cash,"blocked service platform")
	place(1,B.WORK+Vector2(3.72,-.69))
	await frames(3)
	g.book.data.cash = 9
	key(KEY_1)
	check(shop.row().is_empty(),"insufficient")
	g.book.data.cash = start_cash
	key(KEY_1)
	await frames(5)
	check(shop.row()==[0,158,85,0] and g.book.data.cash==start_cash-158 and g.book.data.rows.size()==base_count+1,"paid once "+str(shop.row())+" "+str(shop.pack())+" "+g.life.notice_line.text)
	key(KEY_ESCAPE)
	if shop.row().is_empty() or errors:
		await end("starter")
		return
	shop.once("strip",0,shop.rev())
	check(not shop.row().is_empty(),"confirm breakdown")
	shop.once("strip",0,shop.rev())
	await frames(4)
	check(shop.data().s==[0,1,0,1,0,1,0,1] and shop.row().is_empty(),"donor stock")
	await bid_for(3)
	if shop.row().is_empty():
		await end("bid")
		return
	if shots: await shot("lot17",Chapter.point(B.WORK,1.52),Chapter.point(B.WORK+Vector2(6.981,7.17),4.126))
	await inspect_car()
	check(shop.bay.marks.size()==8,"eight three-dimensional faults")
	# Both hands choose the same part, then two separate parts. Each
	# invoice references the observed vehicle and current stock.
	shop.once("kit",0,shop.rev())
	switch(1)
	shop.once("kit",0,shop.rev())
	check(shop.requested==[0,-1],"no two charges for same kit")
	shop.once("kit",2,shop.rev())
	check(shop.requested==[0,2],"separate parts")
	await fix(2,1,true)
	await fix(0,0,true)
	for k in [4,5,7]: await fix(k,0)
	var restored := preload("res://wallet.gd").new()
	var save: Dictionary = JSON.parse_string(JSON.stringify(g.book.data))
	check(restored.restore(save) and shop.bay.damage==0 and restored.data.life.market.w[2]==0,"repaired state restored")
	check(g.book.data.cash==start_cash-158-376-23-41-27 and shop.data().s[5]==0 and shop.data().s[7]==0,"salvage and price")
	var prior: int = shop.rev()
	var total: int = g.book.data.cash
	shop.once("sell",0,prior)
	shop.once("sell",0,prior)
	g.life.ask("shop/sell/0/"+str(prior))
	await frames(2)
	check(g.book.data.cash==total+793 and shop.data().sold==1,"sell exactly once")
	if not errors:
		await bid_for(6)
		await inspect_car()
		for k in [0,2,3,4,5,6]: await fix(k,0)
		shop.once("keep",16,shop.rev())
		shop.once("keep",16,shop.rev())
		check(shop.row().is_empty() and (int(g.book.data.garage[0])&(1<<16))!=0 and g.street().quote(16)==0,"converted to permanent title")
		await frames(3)
		check(shop.bay.shape.collision_layer==0 and not is_instance_valid(shop.bay.rig),"lift empty after registering")
		check(restored.restore(JSON.parse_string(JSON.stringify(g.book.data))),"restore title")
	for i in 333:
		var d := B.EMPTY.duplicate(true)
		d.n = i/3
		d.v = d.n*2
		var quoted := B.examine(d,"buy",i)
		check(B.clean(quoted.data) and quoted.amount<0 and B.examine(quoted.data,"sell",0).amount< -quoted.amount,"serial "+str(i))
	if shots:
		g.sound.stop_all()
		g.queue_free()
		await process_frame
		await process_frame
		if not errors: print("PASS market stall photos")
		quit(int(errors>0))
		return
	await end("auction, occupied lift, donor inventory, parallel repair, lost sale, title, 333 quotes")

func bid_for(lot: int):
	switch(0)
	place(0,Fleet.ENTRY)
	await frames(4)
	for j in 7:
		if shop.lot==lot and shop.bid>=B.reserve(lot): break
		var old: int = shop.epoch
		shop.once("bid",lot,old)
		shop.once("bid",lot,old)
		await frames(78)
	shop.once("buy",lot,shop.epoch)
	await frames(8)
	check(shop.lot_id()==lot and shop.bay.shape.collision_layer==1,"won "+str(lot)+" "+g.life.notice_line.text)

func inspect_car():
	switch(0)
	place(0,B.WORK+Vector2.LEFT*2.63)
	await frames(3)
	shop.once("peek",0,shop.rev())
	await frames(2)
	check(not shop.row().is_empty() and shop.row()[3]==1,"diagnosis")

func fix(part: int,p: int,ready:=false):
	switch(p)
	if shop.row().is_empty(): check(false,"no car"); return
	var lot: int = shop.lot_id()
	var old: int = shop.row()[2]
	var value := B.bill(shop.data(),part)
	var cash: int = g.book.data.cash
	if not ready: shop.once("kit",part,shop.rev())
	place(p,Bay.BENCH+Vector2(1.62*p-.77,.954))
	await frames(4)
	click()
	await frames(5)
	check(shop.held[p]==part,"take kit %d at %s, requested=%s"%( [part,shop.here(p),shop.requested]))
	var pos := Bay.spot(B.kind(lot),part)
	place(p,pos)
	await frames(4)
	click()
	g.life.ask("shop/hand/%d/%d/%d"%[lot,part,part])
	await frames(6)
	check(shop.requested[p]<0 and int(shop.row()[2])==(old&~(1<<part)) and g.book.data.cash==cash-value,"replace %d pos %s goal %s held %s, %s"%[part,shop.here(p),pos,shop.held,shop.row()])
